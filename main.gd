extends Node3D
const Play=preload("res://net/play.gd")
var online:Play
var join_city:=false
var alias:="default"
var mp_port:=Play.Channel.PORT
const City=preload("res://maps/tokyo/city.gd")
const Plan=City.Plan
const Boutique=preload("res://world/boutique.gd")
const Car=preload("res://physics/vehicle.gd")
const Stand=preload("res://vehicles/stand.gd")
const Fleet=preload("res://vehicles/fleet.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
const Equipment=preload("res://vehicles/silvia_s15/equipment.gd")
const Crash=preload("res://damage/crumple.gd")
const Driver=preload("res://controls/driver.gd")
const View=preload("res://controls/camera.gd")
const Hud=preload("res://telemetry/hud.gd")
const Fx=preload("res://vfx/effects.gd")
const Sfx=preload("res://Audio/soundscape.gd")
const Crowd=preload("res://world/crowd.gd")
const Dispatch=preload("res://world/dispatch.gd")
const Mobility=preload("res://world/mobility.gd")
const Clock=preload("res://world/clock.gd")
const Walker=preload("res://characters/walker.gd")
const Account=preload("res://economy/account.gd")
const Catalog=preload("res://world/catalog.gd")
var city:=City.new()
var crowd:=Crowd.new()
var services:=Dispatch.new(city.plan)
var transit:=Mobility.new()
var clock:=Clock.new()
var camera:=View.new()
var driver:=Driver.new()
var hud:=Hud.new()
var sounds:=Sfx.new()
var effects:=Fx.new()
var walker:=Walker.new()
var car:Car
var rig:Rig
var parts:Equipment
var crash:Crash
var account:Account
var guide:Catalog
var place:Dictionary={}
var destination:=""
var route:=PackedVector3Array()
var pending:={}
var event_points:=0.
var contest:=false
var chain:=0.
var volume:=.73
var temporary:=false
var loan:=true
var showroom:=Fleet.STOCK
var display_car:Car
var _saved_yaw:=0.
var safe:=Vector3.ZERO
var _age:=0.
var _nearby:={}
var _cooldown:=""
var _timer:=0.
var _ticks:=0
var _marker:=Node3D.new()
var _held_time:=0.
var _warning:=false
var _preview_base:=0
var _trial:=0.
var _test_passed:=false
var _passenger:=false
var _last_car:=Vector3.ZERO
var _accident_delay:=0.
var _moving:=0.
var _furniture:={}
var _moved:=false
var _rng:=RandomNumberGenerator.new()
var _choice:=0

func _ready()->void:
	var start:=Time.get_ticks_msec()
	_rng.randomize()
	if "--join" in OS.get_cmdline_user_args():
		join_city=true
		alias=Play.Channel.option("profile","default")
		mp_port=int(Play.Channel.option("port",str(mp_port)))
	if join_city:temporary=true
	_profile()
	hud.app=self
	hud.driver=driver
	driver.ui=hud
	hud.camera=camera
	guide=Catalog.new(self)
	city.render=DisplayServer.get_name()!="headless"
	if OS.has_feature("mobile"):
		hud.quality=0
		hud.destruction=1
		driver.automatic=true
	else:hud.quality=2
	_preferences()
	city.quality=hud.quality
	add_child(city)
	add_child(transit)
	transit.configure(city.plan,city.render)
	transit.dispatch.connect(_taxi_event)
	add_child(crowd)
	crowd.configure(city.plan,city.render)
	crowd.pedestrian_event.connect(_contact)
	services.service.connect(_service)
	add_child(effects)
	add_child(sounds)
	add_child(driver)
	add_child(camera)
	add_child(walker)
	add_child(_marker)
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(hud)
	driver.action.connect(action)
	driver.notice.connect(hud.notice)
	driver.orbit.connect(camera.orbit)
	driver.zoom.connect(camera.zoom)
	var home:Vector3=city.plan.addresses.home.pos
	walker.avatar.dress(maxi(0,account.base),account.equipped)
	walker.rotation.y=PI
	walker.warp((home if account.position==Vector3.ZERO else account.position)+Vector3.UP*.035)
	camera.follow(walker,true,true)
	clock.advance(0)
	city.climate(clock.hour,clock.wet,clock.rain,clock.clouds,clock.seconds)
	for key in account.furniture:_furnish(key)
	_spawn()
	_quality()
	apply_audio()
	get_window().focus_exited.connect(_focus_lost)
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	if join_city:
		online=Play.new()
		add_child(online)
		online.configure(self,mp_port,alias)
	elif account.base<0:
		walker.rotation.y=.29
		hud.show_page("create")
	elif account.work!="":_guide_job()
	else:hud.notice("N  •  Abra o celular para traçar uma rota")
	print("TOKYO_READY 08 | ",Car.S.MASS," kg | ",Engine.physics_ticks_per_second," Hz | ",OS.get_name()," | ",Time.get_ticks_msec()-start," ms")

func _profile()->void:
	if temporary:
		account=Account.new(159999)
		return
	var path:="user://local-profile.bin"
	var id:=0
	if FileAccess.file_exists(path):
		var file:=FileAccess.open(path,FileAccess.READ)
		id=file.get_32()
		file.close()
	if id<100000 or id>999999:
		id=_rng.randi_range(100000,999999)
		var file:=FileAccess.open(path,FileAccess.WRITE)
		file.store_32(id)
		file.close()
	account=Account.new(id,"user://residente-%d.save"%id)
	account.load_save()
	for key in account.cars:
		var v:Dictionary=account.cars[key]
		if v.get("transit",false):services.request("tow",v.parked,account.uid,1,key)

func _preferences()->void:
	var c:=account.controls
	driver.assist=c.get("assist",driver.assist)
	driver.automatic=c.get("auto",driver.automatic)
	driver.tc=c.get("tc",false)
	hud.quality=int(c.get("quality",hud.quality))
	hud.destruction=c.get("damage",hud.destruction)
	hud.minimal=c.get("minimal",false)
	hud.custom=c.get("buttons",{})
	hud.sound=c.get("sound",true)
	camera.offset=c.get("offset",0.)
	camera.sensitivity=c.get("sens",1.)
	volume=c.get("volume",volume)
	sounds.skid_volume=clampf(c.get("skid",1.),0.,1.)

func _checkpoint()->void:
	if online:return
	if not account or account.base<0:return
	if driver.walking and not _passenger and walker.position.y>=-.02:account.position=walker.position
	_sync()
	account.controls={"assist":driver.assist,"auto":driver.automatic,"tc":driver.tc,"quality":hud.quality,"damage":hud.destruction,"minimal":hud.minimal,"buttons":hud.custom,"sound":hud.sound,"offset":camera.offset,"sens":camera.sensitivity,"volume":volume,"skid":sounds.skid_volume}
	if not account.save():hud.notice("Falha ao salvar • confira o armazenamento")

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		_checkpoint()
		sounds.shutdown()
		if online:online.client.leave()
		# Let the audio driver retire the generator before the scene is freed.
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		action("menu")
	elif what==NOTIFICATION_APPLICATION_PAUSED and is_node_ready():_checkpoint()

func _focus_lost()->void:
	_checkpoint()
	driver.clear_inputs()
	if not driver.walking:
		car.pedal=0
		car.brake=1
		car.clutch=1
	if hud.page=="":_page("settings")

func _spawn(force_place:=Vector3.INF)->void:
	if is_instance_valid(car):car.queue_free()
	var addr:Vector3=city.plan.addresses.dealer.pos
	var entry:=account.vehicle()
	loan=entry.is_empty() or entry.get("held",false) or entry.get("listing",false)
	car=Car.new()
	var visual:=showroom if loan else Fleet.civilian(entry.get("model",Fleet.STOCK))
	car.name="Silvia" if visual==Fleet.STOCK else visual
	car.position=addr+Vector3.UP*.54
	car.rotation.y=PI
	car.hand=1.
	if not loan and entry.parked!=Vector3.ZERO:
		car.position=entry.parked
		car.rotation.y=entry.yaw
	if force_place!=Vector3.INF:
		car.position=force_place
		car.rotation.y=0
	add_child(car)
	car.power.running=false
	car.power.omega=0
	car.power.rpm=0
	rig=Rig.new()
	rig.skin_id=visual
	rig.name="Nissan_Silvia_S15" if visual==Fleet.STOCK else "Exterior_"+visual
	rig.quality=1 if hud.quality==Hud.SMOOTH else hud.quality
	car.add_child(rig)
	parts=Equipment.new()
	car.add_child(parts)
	parts.attach(car,rig)
	parts.basic=hud.quality==Hud.SMOOTH
	if not loan:
		parts.fuel=entry.fuel
		parts.install(entry.mods)
		for k in entry.health:
			if k=="suspension":
				car.damage.suspension=entry.get("corners",[1.,1.,1.,1.]).duplicate()
				car.damage.alignment=entry.get("toe",[0.,0.,0.,0.]).duplicate()
			else:car.damage.set(k,entry.health[k])
	crash=Crash.new()
	car.add_child(crash)
	crash.bind(car,rig)
	crash.level=hud.destruction
	effects.bind(car,crash)
	sounds.bind(car,parts)
	crash.break_glass.connect(sounds.breaking)
	camera.car=car
	driver.car=car
	hud.car=car
	hud.cutaway=false
	hud.opened=false
	car.impact.connect(_impact)
	car.reset_physics_interpolation()
	_held_time=0.
	_warning=false
	if not driver.walking:
		rig.seat_driver(account.base,account.equipped)
		camera.follow(car,false,true)

func _sync()->void:
	if online:return
	if loan or not is_instance_valid(car):return
	var entry:=account.vehicle()
	if entry.is_empty() or entry.held:return
	entry.fuel=parts.fuel
	entry.health=car.damage.record()
	entry.corners=car.damage.suspension.duplicate()
	entry.toe=car.damage.alignment.duplicate()
	entry.parked=car.position
	entry.yaw=car.rotation.y

func _impact(_p:Vector3,_direction:Vector3,energy:float,_zone:String)->void:
	hud.flash=minf(.4,energy/180000)
	if online:return
	chain=0.
	if contest:event_points=maxf(0,event_points-105)
	if not driver.walking:
		hud.notice("Impacto   •   %.1f kJ"%(energy/1000.0))
		if energy>7000 and not _on_track() and _accident_delay<=0:
			account.fine(clampi(int(energy*.12),650,48000),"Impacto urbano")
			services.request("police",car.position,account.uid,1,"collision")
			if car.damage.engine<.08:services.request("fire",car.position,account.uid,2,"engine")
			_accident_delay=4.

func _contact(person:int,speed:float)->void:
	if _passenger or driver.walking:return
	if _on_track():return
	var ticket:=services.request("rescue",car.position,account.uid,3,str(person))
	if not crowd.aid.begin(crowd.residents[person],ticket):return
	account.fine(clampi(int(speed*510),2800,26000),"Ocorrência com pedestre")
	hud.notice("Socorro solicitado • consulte as ocorrências")

func _service(stage:String,_id:int,event:Dictionary)->void:
	if event.kind=="rescue":
		crowd.aid.service(stage,_id,event)
		if stage=="treat":hud.notice("Equipe de socorro no local")
		if stage=="done":hud.notice("Atendimento concluído")
		return
	if event.kind=="tow" and stage=="done":
		if account.cars.has(event.subject):
			account.cars[event.subject].transit=false
			account.save()
		hud.notice("Guincho chegou ao depósito")

func _quality()->void:
	var q:=hud.budget
	var basic:=hud.quality==Hud.SMOOTH
	rig.quality=1 if basic else q
	parts.basic=basic
	camera.set_cull_mask_value(19,not basic)
	effects.collisions_only=basic
	var view:=get_viewport()
	view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]
	view.scaling_3d_scale=(.87 if OS.has_feature("mobile") else 1.) if basic else [.74,.87,1.0][q]
	view.mesh_lod_threshold=[4.,2.,1.][q]
	city.quality_level(hud.quality)
	crowd.cap=[8,15,23][q]
	effects.limit=[48,96,160][q]

func apply_audio()->void:
	sounds.enabled=hud.sound
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume if hud.sound else 0.)))

func location()->Vector3:
	if _passenger and transit.assigned:return transit.assigned.position
	return walker.position if driver.walking else car.position

func network_label()->String:
	return online.label() if online else "Local"

func _on_track()->bool:
	return Rect2(128,128,192,192).has_point(Vector2(car.position.x,car.position.z))

func _display(show:bool)->void:
	if is_instance_valid(display_car):
		if camera.subject==display_car:
			camera.follow(walker,true)
			camera.yaw=_saved_yaw
		display_car.queue_free()
		display_car=null
	if show and driver.walking and place.get("kind")=="dealer":
		_saved_yaw=camera.yaw
		display_car=Stand.display(self,showroom,{})
		camera.follow(display_car,false)
		camera.showcase="lot"

func _page(id:String)->void:
	if online and (id not in Play.Trading.TITLES or id=="board"):online.desk.discard()
	hud.message_time=0.
	if hud.page in ["confirm","outfit"]:
		parts.cosmetic(parts.options)
		if hud.page=="outfit":
			camera.end_fit()
			walker.avatar.rotation.y=0.
		camera.showcase=""
		walker.avatar.dress(maxi(0,account.base),account.equipped)
	if id=="dealer" or is_instance_valid(display_car):
		_display(id=="dealer" or (id=="confirm" and pending.get("op")=="buy"))
	hud.show_page(id)
	if not driver.walking and id!="":
		car.pedal=0
		car.steering=0
		car.clutch=1.
		car.brake=.6 if car.speed>.6 else 1.
	if id=="":_checkpoint()

func _close()->void:
	if hud.page=="create":return
	if online and hud.page in Play.Phone.TITLES:
		_page("phone" if hud.page=="social" else "social")
		return
	if hud.page=="confirm":_page(pending.get("back",""))
	elif hud.page=="outfit":_page("clothes")
	elif hud.page in ["parts","repairs"]:_page("garage")
	elif hud.page=="help":_page("settings")
	else:_page("")

func _available()->Dictionary:
	var p:=city.plan.nearest(location(),[],17)
	if p.is_empty():return {}
	if p.kind in ["garage","fuel","track"] and driver.walking:return {}
	if p.kind not in ["garage","track","fuel"] and not driver.walking:return {}
	if p.kind=="clothes" and not clock.open:return {}
	if not Plan.within_service(p,location()):return {}
	return p

func prompt()->String:
	if _passenger:return "Descer do táxi" if transit.assigned and transit.assigned.speed<.3 else ""
	if transit.assigned and transit.assigned.status=="waiting" and walker.position.distance_to(transit.assigned.position)<5.2:return "Embarcar no táxi"
	if walker.avatar.seated:return "Levantar"
	if not driver.walking and car.speed>1:return ""
	if not _nearby.is_empty():
		if _nearby.kind=="home" and not _moved:return "Sair de casa • rota para concessionária"
		var garment:=Boutique.displayed(_nearby,location())
		if garment!="" and account.work!="fashion":return "Experimentar • "+Account.CLOTHES[garment][0]
		return _nearby.label
	if driver.walking and location().distance_to(car.position)<3.6:return "Entrar • "+Fleet.label(rig.skin_id)
	if not driver.walking and not driver.touch:return "Sair do veículo"
	return ""

func _enter()->void:
	if car.speed>1.1 or _passenger:return
	if driver.walking and walker.position.distance_to(car.position)>4.9:
		hud.notice("Aproxime-se do veículo")
		return
	walker.avatar.seated=false
	account.position=walker.position
	walker.sit(true)
	rig.seat_driver(account.base,account.equipped)
	driver.walking=false
	if transit.assigned:_taxi_event("cancel")
	driver.reset()
	car.hand=0
	car.clutch=1
	parts.opening=.95
	if not car.power.running:car.power.ignition()
	camera.follow(car,false)
	safe=car.position
	_page("")
	hud.notice("Teste de condução   •   G para sair" if loan else Fleet.label(rig.skin_id))

func _leave()->void:
	if car.speed>1.1:
		hud.notice("Pare antes de sair")
		return
	var exit:=Vector3.INF
	for s:float in [1.,-1.]:
		var target:=car.to_global(Vector3(1.66*s,.43,.18))
		var space:=get_world_3d().direct_space_state
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(car.position,target,1)).is_empty():continue
		var ground:=space.intersect_ray(PhysicsRayQueryParameters3D.create(target,target-Vector3.UP*2.,1))
		if ground:
			exit=ground.position+Vector3.UP*.04
			break
	if not exit.is_finite():
		hud.notice("Falta espaço para sair")
		return
	parts.opening=.95
	car.pedal=0.
	car.hand=1.
	car.clutch=1.
	car.brake=0.
	car.power.running=false
	car.power.cranking=false
	driver.walking=true
	driver.reset()
	walker.sit(false)
	rig.seat_driver(-1)
	walker.warp(exit)
	walker.rotation.y=car.rotation.y
	camera.follow(walker,true)
	_finish_run()
	_page("")

func _furnish(id:String)->void:
	if _furniture.has(id):return
	var origin:Vector3=city.plan.addresses[id].pos
	var set_root:=StaticBody3D.new()
	set_root.position=origin
	add_child(set_root)
	_furniture[id]=set_root
	for data in [[Vector3(-5,.19,-3),Vector3(3.1,.38,2.1),"363958"],[Vector3(-5,.48,-3),Vector3(3.1,.21,2.1),"7280aa"],[Vector3(-5,.73,-4),Vector3(3.1,1.24,.23),"2a2b40"],[Vector3(5,.36,-2),Vector3(2.74,.72,1.),"805851"],[Vector3(-5,.65,-3.58),Vector3(1.44,.16,.54),"f5eee5"]]:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=BoxMesh.new()
		mesh.mesh.size=data[1]
		mesh.position=data[0]
		mesh.material_override=StandardMaterial3D.new()
		mesh.material_override.albedo_color=Color(data[2])
		set_root.add_child(mesh)
		var col:=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=data[1]
		col.position=data[0]
		set_root.add_child(col)

func _interact()->void:
	if _passenger:
		if transit.assigned.speed<.3:_taxi_event("arrived")
		return
	if transit.assigned and transit.board(walker.position):
		_passenger=true
		walker.sit(true)
		camera.follow(transit.assigned,false)
		destination=transit.destination
		_reroute()
		return
	if walker.avatar.seated:
		walker.avatar.seated=false
		return
	if car.speed>1.1 and not driver.walking:return
	place=_available()
	if place.is_empty():
		if driver.walking:_enter()
		else:_leave()
		return
	if place.kind=="home" and not _moved:
		_moved=true
		navigate("dealer")
		hud.notice("Atravesse a porta iluminada • siga o GPS")
		return
	if loan and place.kind in ["garage","fuel"]:
		hud.notice("O teste não inclui alterações ou abastecimento")
		return
	_sync()
	walker.avatar.gesture=.77
	hud.amount=mini(1000,Account.TANK-ceili(parts.fuel))
	var garment:=Boutique.displayed(place,location())
	if garment!="" and account.work!="fashion":
		action("fit:"+garment)
	else:_page(place.kind)
	_cooldown=place.id

func navigate(key:String)->void:
	if key!="vehicle" and key not in city.plan.addresses:return
	destination=key
	_reroute()
	hud.notice(destination_label()+"   •   %d m"%roundi(distance_left()))

func _reroute()->void:
	if transit.assigned and not _passenger:
		route=city.plan.route(location(),transit.pickup)
		route.append(transit.pickup)
		return
	if destination=="":return
	var target:Vector3=car.position if destination=="vehicle" else city.plan.addresses[destination].curb
	route=city.plan.route(location(),target)
	if destination!="vehicle":route.append(city.plan.addresses[destination].pos)

func distance_left()->float:
	var length:=0.
	var here:=Plan.flat(location())
	for p in route:
		length+=p.distance_to(here)
		here=p
	return length

func destination_label()->String:
	if transit.assigned and not _passenger:return "Embarque • táxi %02d"%transit.assigned.serial
	if destination=="vehicle":return Fleet.label(rig.skin_id)
	return city.plan.addresses.get(destination,{}).get("label","Toque em um destino")

func fare_label()->String:
	if transit.assigned:return "Em viagem" if _passenger else "Cancelar"
	if not city.plan.addresses.has(destination):return "Escolher destino"
	return "F$ 10" if Plan.sector(location())==Plan.sector(city.plan.addresses[destination].pos) else "F$ 20"

func task_label()->String:
	var target:=account.job_target()
	return city.plan.addresses.get(target,{}).get("label",target)

func _guide_job()->void:
	if account.work=="":return
	if account.work in ["fashion","sales"]:
		var nearest:=city.plan.nearest(location(),[Account.JOBS[account.work][1]])
		navigate(nearest.id)
	else:navigate(account.job_target())

func _buy(op:String,item:String,label:String,cost:int)->void:
	pending={"op":op,"item":item,"cost":cost,"label":label,"back":hud.page}
	_page("confirm")
	if op=="mod":
		var opts:=parts.options.duplicate()
		opts["paint" if item in ["paint","white","red","matte"] else item]=item
		parts.cosmetic(opts)
		camera.showcase=item
	elif op=="repair":camera.showcase=item

func _order(op:String,item:="",amount:=0)->bool:
	if online:
		online.request(op,item,amount)
		return false
	var at:=_available()
	if op not in ["base","job"] and at.get("id","")!=place.get("id",""):
		hud.notice("Volte ao ponto de atendimento")
		return false
	if op in ["mod","repair","fuel"] and (driver.walking or loan or car.speed>.5):return false
	_sync()
	var error:=account.order(account.last_seq+1,op,item,amount,at,clock.open)
	if error!="":
		hud.notice(error)
		return false
	match op:
		"clothes","equip","base":
			walker.avatar.dress(account.base,account.equipped)
			walker.avatar.fitting=1.
		"buy","sell","select","recover":_spawn()
		"mod":parts.install(account.vehicle().mods)
		"repair":
			var pos:=car.position
			var yaw:=car.rotation.y
			_spawn(pos)
			car.rotation.y=yaw
			car.power.ignition()
		"fuel":parts.fuel=account.vehicle().fuel
		"furnish":_furnish(item)
		"job":_guide_job()
	_page("")
	hud.notice("Registro salvo   •   "+Account.money(account.balance))
	return true

func action(id:String)->void:
	var verb:=id.get_slice(":",0)
	var arg:=id.get_slice(":",1)
	if online and online.handle(verb,arg):return
	match verb:
		"prev","next":
			if hud.items.size():hud.selection=posmod(hud.selection+(1 if verb=="next" else -1),hud.items.size())
		"select":
			if hud.selection<hud.items.size():action(hud.items[hud.selection])
		"menu":
			if hud.page=="create":return
			if hud.page=="" or hud.page=="phone":_page("settings")
			else:_close()
		"phone":
			if hud.page=="":_page("phone")
			else:_close()
		"close","cancel","resume":_close()
		"male","female":
			_choice=int(verb=="female")
			walker.avatar.dress(_choice,{})
			hud.selection=_choice
		"start":
			if _order("base","",_choice):
				walker.rotation.y=PI
				navigate("dealer")
				_moved=true
				hud.notice("Saia pela porta e siga a rota para Tōto Motors")
		"jump":
			if driver.walking and not driver.in_menu and not _passenger and walker.jump():
				if online:online.jump_frames=4
		"use":_interact()
		"vehicle":
			if driver.walking:_enter()
			else:_leave()
		"test":
			if not loan:action("vehicle")
			else:
				_spawn()
				walker.warp(car.position+Vector3(1.6,0,0))
				_enter()
		"cycle_model":
			if hud.page=="dealer" and driver.walking and _available().get("kind")=="dealer":
				showroom=Fleet.next(showroom)
				_display(true)
		"buy":_buy("buy",showroom,Fleet.label(showroom),Account.CAR_PRICE)
		"sell":_buy("sell",account.active,"Venda ao estabelecimento",Account.RESALE)
		"selectcar":_order("select",arg)
		"pin":
			navigate(arg)
			_page("")
		"locate":
			navigate("vehicle" if arg==account.active and not loan else "depot" if account.cars[arg].held else "dealer")
			_page("")
		"more","prior":
			var count:int=city.plan.addresses.size() if hud.page=="gps" else guide.options().size()
			hud.index=posmod(hud.index+(1 if verb=="more" else -1),ceili(count/7.))
			hud.selection=0
		"phonecars","assets","balance","gps","help","jobs","wardrobe","parts","repairs","exam":
			_page("vehicle" if verb=="phonecars" else verb)
		"job":
			if _order("job",arg):_guide_job()
		"task":
			if _available().get("id")!=place.get("id"):return
			var msg:=account.perform(place,location())
			walker.avatar.gesture=.91
			walker.avatar.carrying=account.work=="waste" and account.task%3!=0
			_page("")
			_guide_job()
			hud.notice(msg)
		"fit":
			if arg not in Account.CLOTHES or _available().get("kind")!="clothes":return
			hud.chosen=arg
			_page("outfit")
			var style:=Account.fitting(account.equipped,arg)
			walker.avatar.dress(account.base,style)
			walker.avatar.fitting=1.
			camera.start_fit(walker,location()-place.pos)
		"purchase":_order("clothes",hud.chosen)
		"equip":_order("equip",arg)
		"property":_buy("property",place.id,place.label,int(place.price)*100)
		"furnish":_buy("furnish",place.id,"Mobília",14000)
		"mod":_buy("mod",arg,Account.SERVICES[arg][0],Account.SERVICES[arg][1])
		"repair":_buy("repair",arg,"Reparação",account.quote(arg))
		"commit":_order(pending.op,pending.item)
		"plus","minus","fill":
			var free:=Account.TANK-ceili(parts.fuel)
			hud.amount=clampi(hud.amount+(100 if verb=="plus" else -100),0,free) if verb!="fill" else free
		"payfuel":_order("fuel","",hud.amount)
		"pay","recover":_order(verb)
		"answer":
			if _test_passed and account.fines==0:
				account.licensed=true
				hud.notice("Exame aprovado • habilitação local")
			else:hud.notice("Conclua o percurso do porto e quite suas multas")
			_page("")
		"wrong":hud.notice("A ocorrência precisa de revisão")
		"sit":
			walker.avatar.seated=true
			walker.rotation.y=PI
			walker.warp(place.pos+Vector3(4,.12,2.42))
			_page("")
		"compete":
			_page("")
			if clock.hour>=20 or clock.hour<5:
				contest=true
				event_points=0.
				chain=0.
				_trial=0.
				hud.notice("Drift • permaneça dentro do anel")
			else:hud.notice("Treino livre • prova das 20h às 05h")
		"tow":
			if loan or not driver.walking:hud.notice("Saia do seu veículo para solicitar")
			else:_tow(5000)
		"taxi":_request_taxi()
		"reset":
			if _on_track() and car.speed<.75:
				car.reposition(Vector3(224,.56,304))
				car.rotation.y=0
				camera.follow(car,false,true)
				effects.clear_trails()
			else:hud.notice("Reposição somente parado no terminal")
		"ignition":car.power.ignition()
		"left_signal","right_signal":
			var s:=-1 if verb=="left_signal" else 1
			parts.indicator=s if parts.indicator!=s else 0
		"menu_slot","category":hud.category=int(arg)
		"camera":
			camera.cycle()
			hud.notice(View.NAMES[camera.mode])
		"telemetry":hud.telemetry=not hud.telemetry
		"detail":
			hud.telemetry=true
			hud.detail=not hud.detail
		"abs":car.abs_enabled=not car.abs_enabled
		"tc":driver.tc=not driver.tc
		"auto":driver.automatic=not driver.automatic
		"assist":driver.assist=not driver.assist
		"panels":
			if car.speed<.45:rig.open_panels=not rig.open_panels
			else:hud.notice("Pare para abrir os painéis")
		"cutaway":
			rig.show_cutaway(not rig.cutaway)
			hud.cutaway=rig.cutaway
		"quality":
			hud.quality=(hud.quality+1)%Hud.QUALITY_NAMES.size()
			_quality()
		"damage":
			hud.destruction=(hud.destruction+1)%3
			crash.level=hud.destruction
		"shadow":
			if city.sun and hud.quality!=Hud.SMOOTH:city.sun.shadow_enabled=not city.sun.shadow_enabled
		"glow":
			if hud.quality!=Hud.SMOOTH:city.environment.glow_enabled=not city.environment.glow_enabled
		"skid_level":
			sounds.skid_volume=1. if sounds.skid_volume<=0. else maxf(0.,sounds.skid_volume-.25)
		"mute","louder","quieter","maxvol":
			if verb=="mute":hud.sound=not hud.sound
			elif verb=="maxvol":volume=1.
			else:volume=clampf(volume+(.1 if verb=="louder" else -.1),0,1)
			apply_audio()
		"privacy":account.privacy=not account.privacy
		"minimal":hud.minimal=not hud.minimal
		"sens":camera.sensitivity=.5 if camera.sensitivity>=2. else camera.sensitivity+.25
		"zoomdist":camera.offset=0. if camera.offset>=2. else camera.offset+.5
		"touch","layout":
			if verb=="touch":
				driver.clear_inputs()
				driver.touch=not driver.touch
			camera.mobile=driver.touch
			hud.telemetry=false
		"layout_edit":hud.begin_edit()
		"edit_save","edit_clear","edit_size","edit_alpha":hud.edit_action(verb)
	hud.queue_redraw()

func _request_taxi()->void:
	if _passenger or not driver.walking:
		hud.notice("Solicite o táxi a pé")
		return
	if transit.assigned:
		_taxi_event("cancel")
		_page("")
		return
	if not city.plan.addresses.has(destination):
		_page("gps")
		return
	if not account.reserve_fare(location(),city.plan.addresses[destination].pos):
		hud.notice("Saldo insuficiente")
		return
	if transit.request(location(),destination,account.uid):
		_page("")
		_reroute()
		hud.notice("Táxi %02d a caminho • siga o GPS até a rua"%transit.assigned.serial)
	else:
		account.end_ride(false)
		hud.notice("Sem táxi disponível")

func _taxi_event(event:String)->void:
	var c:=transit.assigned
	if not c:return
	if event=="waiting":
		hud.notice("Táxi %02d chegou • aproxime-se para embarcar"%c.serial)
		return
	var arrived:=event=="arrived"
	if arrived:
		var left:=Vector3.UP.cross(c.heading)
		var at:=c.position+left*2.2+Vector3.UP*.25
		_passenger=false
		walker.sit(false)
		walker.warp(at)
		walker.rotation.y=c.rotation.y
		camera.follow(walker,true)
		driver.clear_inputs()
		hud.notice("Viagem   •   "+Account.money(account._fare))
		account.position=at
	else:hud.notice("Chamada cancelada • sem cobrança")
	account.end_ride(arrived)
	transit.release()
	_reroute()

func _tow(cost:int)->void:
	if loan or not driver.walking:return
	_sync()
	account.vehicle().held=true
	account.vehicle().transit=true
	services.request("tow",car.position,account.uid,1,account.active)
	account.vehicle().debt=cost
	_spawn()
	_page("")
	navigate("depot")
	hud.notice("Remoção solicitada   •   "+Account.money(cost))

func _finish_run()->void:
	if contest and not loan:account.earn_drift(int(event_points))
	contest=false
	event_points=0.
	chain=0.

func _course(dt:float)->void:
	if not _on_track():
		_finish_run()
		return
	var r:=Vector2(car.position.x-235,car.position.z-229)
	var angle:=absf(rad_to_deg(car.drift_angle))
	if r.length()>29 and r.length()<71 and car.speed>5:
		_trial+=absf(r.normalized().cross(Vector2(car.linear_velocity.x,car.linear_velocity.z)))*dt/maxf(1.,r.length())
		if _trial>TAU:_test_passed=true
	if not contest:return
	if r.length()>68 or r.length()<32:
		chain=0.
		event_points=maxf(event_points-dt*30.,0.)
	elif angle>9 and angle<65 and car.speed>6.:
		chain=minf(4.,chain+dt)
		event_points+=angle*car.speed*dt*.089*(1.+chain*.33)*(1.-absf(50.-r.length())/32.)
	else:chain=maxf(0.,chain-dt*2.)
	if event_points>account.record and event_points>=500 and not loan:
		if account.earn_drift(500):hud.notice("Primeiro circuito • F$ 150")

func _physics_process(dt:float)->void:
	if online:
		hud.opened=rig.open_panels
		online.step(dt)
		return
	_ticks+=1
	clock.advance(dt)
	_age+=dt
	_accident_delay=maxf(0.,_accident_delay-dt)
	hud.opened=rig.open_panels
	crowd.advance(dt,clock.seconds,clock.hour,clock.rain,location(),car.position,car.speed,transit.fleet,driver.walking or _passenger,car)
	city.entrances(dt,clock.open,crowd.shops)
	transit.pedestrians=crowd.contacts
	transit.dispatch_tick(dt,clock.seconds,clock.rain,clock.traffic,location(),car.position)
	if driver.walking:
		walker.input=driver.foot_axis() if not driver.in_menu else Vector2.ZERO
		walker.yaw=camera.yaw
		walker.running=driver.sprint()
		car.hand=1
		car.pedal=0
	else:_course(dt)
	var working:=walker.input.length()>.2 and walker.velocity.length()>.2 if driver.walking else car.speed>1.
	account.tick(dt,working and not driver.in_menu)
	if _ticks%12==1:
		services.advance(.1)
		city.climate(clock.hour,clock.wet,clock.rain,clock.clouds,clock.seconds)
		parts.dipped=not clock.open or clock.rain>.25
		_nearby=_available()
		if _nearby.get("id","")!=_cooldown:
			_cooldown=""
			if _nearby.get("kind")=="fuel" and not loan and car.speed<.4 and hud.page=="":_interact()
		if hud.page in ["clothes","outfit"] and not clock.open:_page("")
		if _ticks%60==1:
			_reroute()
			if _age>20:
				_checkpoint()
				_age=0.
			if not loan and car.speed<.2 and (driver.walking or parts.fuel<=0):
				var projection:=city.plan.project(car.position)
				if projection.v.distance_to(Plan.flat(car.position))<4.2:
					_held_time+=.5
					if _held_time>90 and not _warning:
						hud.notice("Via obstruída • remova o carro em 30 s")
						_warning=true
					if _held_time>120:
						account.fine(1250 if parts.fuel<=0 else 2500,"Obstrução")
						if not driver.walking:_leave()
						_tow(5000)
				else:_held_time=0.
			else:
				_held_time=0.
				_warning=false
	if walker.position.y < -4:walker.warp(city.plan.addresses.home.pos+Vector3.UP)
	if car.position.y < -5:car.reposition(city.plan.addresses.dealer.pos+Vector3.UP*.54)

func _process(_dt:float)->void:
	effects.daylight=city.daylight
	city.follow_camera(camera)
