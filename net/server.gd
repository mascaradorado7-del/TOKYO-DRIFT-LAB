## Single owner of the authoritative Jolt scene. No client-selected transforms.
extends Node3D
const Channel=preload("res://net/channel.gd")
const Exchange=preload("res://economy/market.gd")
const Social=preload("res://net/social.gd")
const Registry=preload("res://net/registry.gd")
const Actor=preload("res://net/actor.gd")
const City=preload("res://maps/tokyo/city.gd")
const Clock=preload("res://world/clock.gd")
const Crowd=preload("res://world/crowd.gd")
const Transit=preload("res://world/mobility.gd")
const Dispatch=preload("res://world/dispatch.gd")
const FAR:=Vector3(4000,0,4000)
const INTEREST:=145.
const STORE:="user://city-server-v1"
var channel:=Channel.new()
var social:Social
var market:Exchange
var _request_uid:=0
var registry:Registry
var city:=City.new()
var clock:=Clock.new()
var crowd:=Crowd.new()
var traffic:=Transit.new()
var dispatch:=Dispatch.new(city.plan)
var accounts:={}
var by_peer:={}
var _controls:={}
var guests:={}
var ticks:=0
var accepted:=0
var refused:=0
var peak:=0
var reconnects:=0
var snapshot_count:=0
var _port:=Channel.PORT
var _store_path:=STORE
var _open:=false
var _districts:={}
var _frame_seconds:=0.
var _last_report:=0
var _safe_until:=0.
var _run_time:=0.
var _expiry:=0

func _ready()->void:
	_port=int(Channel.option("port",str(_port)))
	if "--ephemeral" in OS.get_cmdline_user_args():
		_store_path=""
		channel.latency=clampi(int(Channel.option("server-lag","0")),0,250)
		channel.loss=clampf(float(Channel.option("server-loss","0")),0.,.5)
	registry=Registry.new(_store_path)
	social=Social.new(accounts,channel,_store_path)
	market=Exchange.new(registry,accounts)
	if market.storage.locked:
		push_error("Não foi possível recuperar o registro de propriedade. Servidor bloqueado.")
		set_physics_process(false)
		return
	market.inform.connect(_market_event)
	city.render=false
	add_child(city)
	add_child(traffic)
	traffic.configure(city.plan,false)
	traffic.shared.connect(_taxi_event)
	add_child(crowd)
	crowd.configure(city.plan,false)
	dispatch.service.connect(_service)
	channel.connected.connect(_connection)
	channel.departed.connect(_drop)
	channel.delivered.connect(_packet)
	if _port<1024 or _port>65535 or channel.open(true,_port)!=OK:
		push_error("Porta local indisponível")
		set_physics_process(false)
		return
	_open=true
	_last_report=Time.get_ticks_msec()
	clock.advance(0.)
	city.climate(clock.hour,clock.wet,clock.rain,clock.clouds,clock.seconds)
	print("CITY_SERVER ready 127.0.0.1 ",_port," version=",Channel.VERSION," districts=4")

func _connection(id:int)->void:
	guests[id]=_run_time

func _drop(id:int)->void:
	guests.erase(id)
	if not by_peer.has(id):return
	var a:Actor=by_peer[id]
	by_peer.erase(id)
	_controls.erase(id)
	if a.trip_id>=0:_end_taxi(a,a.passenger)
	a.drop()
	social.on_leave(a.uid)
	market.on_leave(a.uid)

func _error(peer:int,reason:String)->void:
	refused+=1
	channel.send(peer,[Channel.ERROR,reason])

func _authenticate(id:int,packet:Array)->void:
	if not guests.has(id) or packet.size()!=4 or packet[1]!=Channel.VERSION or not packet[2] is int or not packet[3] is PackedByteArray:
		_error(id,"Sessão incompatível")
		return
	guests[id]=_run_time-7.
	var identity:=registry.auth(packet[2],packet[3])
	if identity.is_empty():
		_error(id,"Sessão inválida")
		return
	var uid:int=identity[0]
	var actor:Actor=accounts.get(uid)
	if actor:
		if actor.client:
			_error(id,"Conta já conectada")
			return
		reconnects+=1
	else:
		var account:=registry.profile(uid,packet[2]==0)
		if not account:
			_error(id,"Conta indisponível")
			return
		actor=Actor.new()
		actor.begin(self,account,city.plan,clock,dispatch)
		actor.notify.connect(_notification_for)
		actor.collision.connect(_collision)
		accounts[uid]=actor
		for key in account.cars:
			var v:Dictionary=account.cars[key]
			if v.get("transit",false):dispatch.request("tow",v.parked,uid,1,key)
	actor.join(id)
	by_peer[id]=actor
	guests.erase(id)
	peak=maxi(peak,by_peer.size())
	channel.send(id,[Channel.WELCOME,uid,identity[1],actor.account.snapshot(),actor.point(),actor.driving,actor.trial,clock.seconds,clock.wet,actor.seated,clock.override,actor.model_id])
	social.sync(uid)
	for friend in actor.account.contacts:social.sync(friend)

func _state(a:Actor)->Dictionary:
	var cab:=a.trip_id
	var trip:={}
	if cab>=0:
		var c:Transit.Cab=traffic.fleet[cab]
		trip={"serial":cab,"destination":traffic.bookings[a.uid].destination,"status":c.status,"pickup":c.pickup_at,"fare":a.account._fare}
	return {"model":a.model_id,"driving":a.driving,"trial":a.trial,"seated":a.seated,"position":a.point(),"passenger":a.passenger,"trip":trip,"race":a.race,"spawned":a.car!=null}

func _receipt(a:Actor,seq:int,op:String,error:String)->void:
	if not a.client:return
	if op in Social.OPS or op in ["","listings"]:
		channel.send(a.client,[Channel.RESULT,seq,op,error,a.message])
		a.message=""
		return
	a.sync()
	var profile:=a.account.snapshot()
	profile.history=profile.history.slice(maxi(0,profile.history.size()-32))
	channel.send(a.client,[Channel.RECEIPT,seq,op,error,profile,_state(a),a.message])
	a.message=""

func _notification_for(uid:int,reason:String)->void:
	if not accounts.has(uid):return
	var a:Actor=accounts[uid]
	a.message=reason
	_receipt(a,-1,"event","")

func _collision(uid:int,pos:Vector3,normal:Vector3,energy:float)->void:
	var a:Actor=accounts[uid]
	for other:Actor in by_peer.values():
		if other.point().distance_squared_to(a.point())<90.*90.:
			channel.send(other.client,[Channel.EVENT,uid,pos,normal,energy])

func _service(stage:String,_id:int,event:Dictionary)->void:
	if event.kind=="rescue":
		crowd.aid.service(stage,_id,event)
		if stage in ["treat","done"] and accounts.has(event.owner):
			_notification_for(event.owner,"Atendimento concluído" if stage=="done" else "Equipe de socorro no local")
		return
	if stage!="done" or event.kind!="tow" or not accounts.has(event.owner):return
	var a:Actor=accounts[event.owner]
	if a.account.cars.has(event.subject):
		a.account.cars[event.subject].transit=false
		a.account.save()
		_notification_for(a.uid,"Remoção concluída • depósito")

func _taxi(a:Actor,destination:String)->String:
	if a.driving or a.seated or a.passenger or a.account.base<0:return "Solicite a pé"
	if a.trip_id>=0:
		_end_taxi(a,false)
		return ""
	if not city.plan.addresses.has(destination):return "Selecione um endereço pelo GPS"
	if not a.account.reserve_fare(a.point(),city.plan.addresses[destination].pos):return "Saldo insuficiente"
	a.trip_id=traffic.reserve(a.uid,a.point(),destination)
	if a.trip_id<0:
		a.account.end_ride(false)
		return "Sem táxi disponível"
	a.message="Táxi %02d chamado"%a.trip_id
	return ""

func _end_taxi(a:Actor,arrived:bool)->void:
	if a.trip_id<0:return
	if a.passenger:
		var c:Transit.Cab=traffic.fleet[a.trip_id]
		a.walker.sit(false)
		a.walker.warp(c.position+Vector3.UP.cross(c.heading)*2.2+Vector3.UP*.25)
		a.account.position=a.walker.position
	a.passenger=false
	a.account.end_ride(arrived)
	traffic.leave_reserved(a.uid)
	a.trip_id=-1

func _taxi_event(uid:int,event:String)->void:
	if not accounts.has(uid):return
	if event in ["arrived","timeout"]:_end_taxi(accounts[uid],event=="arrived")
	_notification_for(uid,{"arrived":"Chegada • tarifa debitada","timeout":"Tempo de espera esgotado","waiting":"Táxi aguardando • embarque"}[event])

func _market_event(uid:int,message:String,refresh:bool)->void:
	if not accounts.has(uid) or not accounts[uid].client:return
	var player:Actor=accounts[uid]
	if uid==_request_uid:
		player.message=message
	elif refresh:
		player.message=message
		_receipt(player,-1,"sale_event","")
	else:channel.send(player.client,[Channel.SOCIAL,"notice",message])

func _execute(a:Actor,op:String,item:String,amount:int)->String:
	if op=="listings":
		var page:=market.browse(a,amount)
		if page.is_empty():return "Vá até a loja ou o imóvel"
		channel.send(a.client,[Channel.CATALOG,page])
		return ""
	if op in Exchange.OPS:
		_request_uid=a.uid
		var error:=market.execute(a,op,item,amount)
		_request_uid=0
		return error
	if op=="furnish" and market.furnishing_locked(a.available().get("id","")):return "Retire o anúncio antes de alterar a casa"
	if op in Social.OPS:return social.command(a,op,item,amount)
	match op:
		"taxi":return _taxi(a,item)
		"board":
			if a.trip_id<0:return "Solicite o táxi"
			if a.passenger:
				if traffic.fleet[a.trip_id].speed>.3:return "Aguarde a parada"
				_end_taxi(a,true)
				return ""
			if not traffic.enter_reserved(a.uid,a.point()):return "Aproxime-se do táxi"
			a.passenger=true
			a.taxi_pos=traffic.fleet[a.trip_id].position
			a.walker.sit(true)
			return ""
	return a.command(op,item,amount)

func _packet(id:int,p:Array)->void:
	if market.storage.locked:return
	if p[0]==Channel.HELLO:
		_authenticate(id,p)
		return
	if not by_peer.has(id):return
	var a:Actor=by_peer[id]
	match p[0]:
		Channel.CONTROL:
			if p.size()==3 and p[1] is int and p[2] is PackedFloat32Array and p[1]>a.last_input:
				# Apply the newest available sample once per physics step, even
				# after a burst that crosses the two delivery modes.
				if not _controls.has(id) or p[1]>_controls[id][1]:_controls[id]=p
		Channel.ACTION:
			if p.size()!=5 or not p[1] is int or not p[2] is String or not p[3] is String or not p[4] is int:return
			if p[1]!=a.sequence+1 or p[2].length()>22 or p[3].length()>52 or p[4]<0 or p[4]>100000000:
				refused+=1
				_receipt(a,p[1],"","Operação fora de ordem")
				return
			a.sequence=p[1]
			if a.request_allowance<1.:
				refused+=1
				_receipt(a,p[1],"","Aguarde antes da próxima ação")
				return
			a.request_allowance-=1.
			var error:=_execute(a,p[2],p[3],p[4])
			if p[2]=="base":social.sync(a.uid)
			if error.is_empty():accepted+=1
			else:refused+=1
			_receipt(a,p[1],p[2],error)
		Channel.AUDIO:
			if p.size()==2 and p[1] is PackedByteArray:social.relay(a,p[1])
		Channel.PING:
			if p.size()==2 and p[1] is int:channel.send(id,[Channel.PONG,p[1]],3)
		Channel.BYE:_drop(id)

func _bin(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/INTEREST),floori(p.z/INTEREST))

func _index()->void:
	_districts.clear()
	for a:Actor in accounts.values():
		a.capture()
		var cell:=_bin(a.point())
		if not _districts.has(cell):_districts[cell]=[]
		_districts[cell].append(a)

func _state_frame(a:Actor)->void:
	var origin:=a.point()
	var people:=PackedByteArray()
	var shown:={}
	var cell:=_bin(origin)
	var cars:=PackedByteArray()
	for x in range(-1,2):
		for y in range(-1,2):
			var group:Array=_districts.get(cell+Vector2i(x,y),[])
			for b:Actor in group:
				var d:=b.point().distance_squared_to(origin)
				if d>INTEREST*INTEREST:continue
				shown[b.uid]=b.inventory_version
				if a.neighborhood.get(b.uid,-1)!=b.inventory_version:
					channel.send(a.client,[Channel.STYLE,b.uid,b.account.equipped,b.account.vehicle().get("mods",{}),b.model_id])
				people.append_array(b.net_state)
	# Match the maximum visual vehicle pool. The local authoritative
	# state is always included and never quantized. Parked vehicles are
	# relevant by their own position, independent of the owner.
	var ranked:=PackedInt64Array()
	for b:Actor in accounts.values():
		if not b.car or a==b:continue
		var distance:=b.car.position.distance_squared_to(origin)
		if distance<INTEREST*INTEREST:
			ranked.append((roundi(distance*1000.)<<20)|b.uid)
	ranked.sort()
	for i in mini(Actor.VehicleCodec.REMOTE_LIMIT,ranked.size()):
		var b:Actor=accounts[ranked[i]&1048575]
		cars.append_array(b.remote_state)
		if not shown.has(b.uid):
			if a.neighborhood.get(b.uid,-1)!=b.inventory_version:
				channel.send(a.client,[Channel.STYLE,b.uid,b.account.equipped,b.account.vehicle().get("mods",{}),b.model_id])
			shown[b.uid]=b.inventory_version
	a.neighborhood=shown
	channel.send(a.client,[Channel.FRAME,ticks,a.last_input,clock.seconds,clock.wet,people,by_peer.size(),a.score,a.combo,clock.override,city.door_state],1)
	if not cars.is_empty() or not a.veh_state.is_empty():
		channel.send(a.client,[Channel.VEHICLES,ticks,a.veh_state,cars],2)
		a.sent_cars=true
	elif a.sent_cars:
		channel.send(a.client,[Channel.VEHICLES,ticks,a.veh_state,cars])
		a.sent_cars=false
	snapshot_count+=1

func _city_frame(a:Actor)->void:
	var here:=a.point()
	var riders:=PackedFloat32Array()
	var cabs:=PackedFloat32Array()
	for p:Crowd.Resident in crowd.residents:
		if not p.visible or p.pos.distance_squared_to(here)>94.*94.:continue
		var flag:=int(p.bag)+2*int(p.state=="seated")+4*int(p.state in ["talk","assist","aid"])+8*int(p.gesture>.1)+16*int(p.sick>0.)
		riders.append_array(PackedFloat32Array([p.id,p.pos.x,p.pos.z,p.heading,p.speed,flag,p.bump]))
	for cab:Transit.Cab in traffic.fleet:
		if cab.serial!=a.trip_id and cab.position.distance_squared_to(here)>195.*195.:continue
		cabs.append_array(PackedFloat32Array([cab.serial,cab.position.x,cab.position.z,cab.rotation.y,cab.speed,cab.signal_dir,int(cab.brake),cab.progress]))
	channel.send(a.client,[Channel.CROWD,ticks,riders,cabs],3)

func _urban(dt:float)->void:
	var focus:=city.plan.addresses.home.pos as Vector3
	if accounts.size():focus=accounts.values()[0].point()
	crowd.advance(dt,clock.seconds,clock.hour,clock.rain,focus,FAR,0.,traffic.fleet,false)
	city.entrances(dt,clock.open,crowd.shops)
	if ticks%4==0:
		traffic.pedestrians.clear()
		traffic.obstacles.clear()
		traffic.riders.clear()
		for person:Crowd.Resident in crowd.residents:
			if person.visible:traffic.pedestrians.append(person.pos)
		for a:Actor in accounts.values():
			if not a.driving and not a.passenger:
				traffic.riders[a.uid]=a.point()
			if a.car:traffic.obstacles.append(a.car)
			if a.driving and a.car.speed>2.6 and not a.on_course():
				for person:Crowd.Resident in crowd.residents:
					if Crowd.Aid.touches(person,a.point(),a.car):
						var ticket:=dispatch.request("rescue",a.point(),a.uid,3,str(person.id))
						if crowd.aid.begin(person,ticket):
							a.account.fine(clampi(int(a.car.speed*510),2800,26000),"Ocorrência com pedestre")
							_notification_for(a.uid,"Socorro acionado")
	traffic.dispatch_tick(dt,clock.seconds,clock.rain,clock.traffic,FAR,FAR)
	dispatch.advance(dt)
	if ticks%12==0:city.climate(clock.hour,clock.wet,clock.rain,clock.clouds,clock.seconds)

func _physics_process(dt:float)->void:
	ticks+=1
	_run_time+=dt
	channel.advance()
	if not _open:return
	if market.storage.locked:
		shutdown()
		push_error("Persistência interrompida. Reinicie o servidor para recuperar a operação.")
		return
	for peer in _controls:
		var input:Array=_controls[peer]
		by_peer[peer].accept_input(input[1],input[2])
	_controls.clear()
	clock.advance(dt)
	social.advance(dt)
	market.advance(dt)
	_urban(dt)
	for id in guests.keys():
		if _run_time-guests[id]>12.:
			guests.erase(id)
			channel.wire.disconnect_peer(id)
	for a:Actor in accounts.values():
		if a.passenger:a.taxi_pos=traffic.fleet[a.trip_id].position
		a.advance(dt)
		if not a.client and a.disconnected>Actor.GRACE and (not a.driving or a.car.speed<.5 or a.disconnected>45.):
			if a.driving:a.exit_car()
			a.retire()
			accounts.erase(a.uid)
	if by_peer.size() and ticks%8==0:
		_index()
		for a:Actor in by_peer.values():
			_state_frame(a)
			if ticks%24==0:_city_frame(a)
	if Time.get_ticks_msec()-_last_report>=10000:
		_last_report=Time.get_ticks_msec()
		print("CITY_SERVER peers=",by_peer.size()," peak=",peak," tick=",ticks," frames=",snapshot_count," out=",channel.sent," in=",channel.received," receipts=",accepted," refused=",refused," rejoined=",reconnects," dropped=",channel.lost," largest=",channel.largest_datagram)
	if _expiry>0 and _run_time>_expiry:get_tree().quit()

func shutdown()->void:
	if not _open:return
	_open=false
	for a:Actor in accounts.values():
		if a.trip_id>=0:_end_taxi(a,a.passenger)
		a.retire()
	accounts.clear()
	by_peer.clear()
	channel.close()

func _exit_tree()->void:
	shutdown()
