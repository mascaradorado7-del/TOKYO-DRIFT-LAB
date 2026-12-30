## Client adapter. Account mutations cross the reliable channel, movement
## remains predicted locally and is reconciled to the last acknowledged input.
extends Node
const Trading=preload("res://net/trading.gd")
var desk:Trading
const Phone=preload("res://net/phone.gd")
const Voice=preload("res://Audio/voice.gd")
var voice:=Voice.new()
var phone:Phone
const Client=preload("res://net/client.gd")
const Replicas=preload("res://net/replicas.gd")
const Channel=Client.Channel
var client:=Client.new()
var images:=Replicas.new()
var app
var profile:=""
var failure:=""
var _last_time:=-1
var _ticks:=0
var _spawned:=false
var _last_op:=""
var _closing:=false

func configure(game,port:int,alias:String)->void:
	app=game
	profile=alias
	phone=Phone.new(app,client)
	desk=Trading.new(app,client)
	add_child(voice)
	voice.configure(app,client)
	add_child(images)
	images.initialize(game,client)
	client.identified.connect(_joined)
	client.response.connect(_response)
	client.rejected.connect(_issue)
	client.dropped.connect(_disconnected)
	client.event.connect(_event)
	app.hud.show_page("joining")
	var result:=client.start(port,profile)
	if result!=OK:_issue("Falha de conexão • confira o perfil")

func _joined()->void:
	app.account.uid=client.uid
	app.account.restore(client.snapshot)
	app.clock.seconds=client.hour_seconds
	app.clock.wet=client.weather
	app.clock.override=client.sky_override
	app.clock.advance(0.)
	app.walker.warp(client.state.position)
	if app.account.base>=0:app.walker.rotation.y=PI
	app.walker.avatar.dress(maxi(0,app.account.base),app.account.equipped)
	for key in app.account.furniture:
		if not app._furniture.has(key):app._furnish(key)
	_apply_world("join")
	app._page("create" if app.account.base<0 else "")
	app.hud.notice("Conectado • UID %06d"%client.uid)
	print("CITY_JOINED online")

func _issue(text:String)->void:
	failure=text
	app.hud.notice(text)
	if not client.ready:
		desk.discard()
		app.hud.show_page("disconnected")

func _disconnected()->void:
	if _closing:return
	app.driver.clear_inputs()
	_issue("Conexão interrompida • sessão em espera")

func _event(p:Array)->void:
	if p.size()!=5:return
	if p[1]==client.uid:
		app.hud.flash=minf(.4,p[4]/180000.)
		if app.car.damage.last_impact<500:app.crash.enqueue(p[2],p[3],p[4],app.car.damage.zone(p[2]))
	elif images.vehicles.has(p[1]):
		var row:Dictionary=images.vehicles[p[1]]
		row.crash.enqueue(p[2],p[3],p[4],row.body.damage.zone(p[2]))

func _apply_world(op:String)->void:
	var data:=client.state
	var driving:bool=data.driving
	var passenger:bool=data.passenger
	var seat:bool=data.seated
	var changed:bool=app.driver.walking==driving or app._passenger!=passenger
	var was:bool=app._passenger
	app.contest=data.race
	app._passenger=passenger
	app.walker.avatar.seated=seat
	if data.trip.is_empty():
		if app.transit.assigned:app.transit.release()
		app.account._fare=0
	else:
		var t:Dictionary=data.trip
		var cab=app.transit.fleet[t.serial]
		app.transit.assigned=cab
		cab.status=t.status
		app.transit.destination=t.destination
		app.transit.pickup=t.pickup
		app.account._fare=t.fare
		app.destination=t.destination
		app._reroute()
	if op in ["join","test","buy","sell","select","recover","tow","repair"] or (op=="publish" and not data.spawned and not app.loan) or (app.loan!=data.trial and driving):
		if data.trial:app.showroom=app.Fleet.civilian(data.get("model",app.Fleet.STOCK))
		app._spawn()
		images.reset_prediction()
	if app.loan and (data.trial or driving):
		app.car.visible=true
		app.car.collision_layer=2
	app.rig.seat_driver(app.account.base if driving else -1,app.account.equipped)
	if changed or op=="join" or op=="sit":
		jump_frames=0
		app.driver.walking=not driving
		app.walker.sit(driving or passenger)
		app.driver.reset()
		images.reset_prediction()
		if passenger:
			app.camera.follow(app.transit.assigned,false)
		elif driving:
			app.car.position=data.position
			app.car.reset_physics_interpolation()
			app.car.clutch=1.
			app.car.hand=0.
			app.parts.opening=.95
			app.camera.follow(app.car,false)
		else:
			app.walker.warp(data.position)
			if not seat:app.camera.follow(app.walker,true,op=="join")
			app.parts.opening=.95 if changed and not was else 0.
			app.car.hand=1.
			app.car.clutch=1.
			app.car.pedal=0.
			app._reroute()

func _response(op:String,error:String,message:String)->void:
	if desk.result(op,error):return
	if phone.result(op,error):
		if error or message:app.hud.notice(error if error else message)
		return
	if not error.is_empty():
		app.hud.notice(error)
		return
	app.account.restore(client.snapshot)
	_apply_world(op)
	match op:
		"base","clothes","equip":
			app.walker.avatar.dress(app.account.base,app.account.equipped)
			app.walker.avatar.fitting=1.
			if op=="base":
				app.walker.rotation.y=PI
				app.navigate("dealer")
				app._moved=true
				message="Saia pela porta e siga a rota para Tōto Motors"
		"job","task":
			app._guide_job()
			app.walker.avatar.gesture=.72
			app.walker.avatar.carrying=app.account.work=="waste" and app.account.task%3!=0
		"mod":app.parts.install(app.account.vehicle().mods)
		"furnish","purchase_lot","sale_event","approve":
			for key in app._furniture.keys():
				if not app.account.furniture.has(key):
					app._furniture[key].queue_free()
					app._furniture.erase(key)
			for key in app.account.furniture:
				if not app._furniture.has(key):app._furnish(key)
		"fuel":app.parts.fuel=app.account.vehicle().fuel
		"tow":app.navigate("depot")
	if op not in ["event","privacy","ignition"] and app.hud.page!="":app._page("")
	if message!="":app.hud.notice(message)
	elif op not in ["event","board","enter","test","sit","leave","ignition"]:app.hud.notice("Confirmado • "+app.Account.money(app.account.balance))

func label()->String:
	if not client.ready:return "Sem conexão" if failure else "Conectando"
	return "%d na cidade   /   %d ms"%[client.server_pop,maxi(0,client.ping)]

func request(op:String,item:="",amount:=0)->bool:
	if not client.command(op,item,amount):
		app.hud.notice("Aguarde a confirmação" if client.ready else "Sem conexão")
		return false
	_last_op=op
	return true

func handle(verb:String,arg:String)->bool:
	if not client.ready:
		if verb=="retry":app.get_tree().reload_current_scene()
		return true
	if desk.handle(verb,arg):return true
	if phone.handle(verb,arg):return true
	if verb in ["task","test","sit","compete","privacy","answer","tow","reset","ignition"]:
		if verb=="test" and not app.loan:request("enter")
		elif verb=="test":request(verb,app.showroom)
		else:request(verb)
		return true
	if verb=="taxi":
		if not app.transit.assigned and not app.city.plan.addresses.has(app.destination):app._page("gps")
		else:request("taxi",app.destination)
		return true
	if verb=="vehicle":
		request("enter" if app.driver.walking else "leave")
		return true
	if verb=="use":
		if app._passenger or (app.transit.assigned and app.transit.assigned.status=="waiting"):
			request("board")
			return true
		if app.walker.avatar.seated:
			request("sit")
			return true
		if app._available().is_empty():
			request("enter" if app.driver.walking else "leave")
			return true
	return false

# Repeat the jump edge for four input packets. The server only consumes
# the rising edge, and uses the same contact checks as offline play.
var jump_frames:=0

func step(dt:float)->void:
	_ticks+=1
	client.advance()
	if not client.ready:return
	if _last_time!=client.last_tick:
		_last_time=client.last_tick
		app.clock.seconds=client.hour_seconds
		app.clock.wet=client.weather
		app.clock.override=client.sky_override
		app.event_points=client.score
		app.chain=client.combo
	app.clock.advance(dt)
	app.city.entrances(dt,app.clock.open,{},client.doors)
	images.update(dt)
	var d=app.driver
	var actor=app.walker
	if d.walking and not app._passenger:
		actor.input=d.foot_axis() if not d.in_menu else Vector2.ZERO
		actor.yaw=app.camera.yaw
		actor.running=d.sprint()
	if _ticks%4==0:
		var c=app.car
		var input:PackedFloat32Array=PackedFloat32Array([actor.input.x,actor.input.y,wrapf(actor.yaw,-PI,PI),int(actor.running)+(2 if jump_frames>0 else 0),c.steering,c.pedal,c.brake,c.hand,c.clutch,c.power.gear,app.parts.indicator,int(c.abs_enabled)])
		jump_frames=maxi(0,jump_frames-1)
		client.move(input)
		images.remember(client.input_tick)
	if _ticks%12==0:
		app.city.climate(app.clock.hour,app.clock.wet,app.clock.rain,app.clock.clouds,app.clock.seconds)
		app.parts.dipped=not app.clock.open or app.clock.rain>.25
		app._nearby=app._available()
		if app._nearby.get("id","")!=app._cooldown:
			app._cooldown=""
			if app._nearby.get("kind")=="fuel" and not app.loan and app.car.speed<.4 and app.hud.page=="":app._interact()
		if app.hud.page in ["clothes","outfit"] and not app.clock.open:app._page("")
		if _ticks%60==0:app._reroute()

func _exit_tree()->void:
	_closing=true
	client.leave()
