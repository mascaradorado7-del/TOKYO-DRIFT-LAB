## One instance is the server, the second an input-driven client and the
## third the camera client. Only the server may select the start positions.
extends SceneTree
const App=preload("res://main.gd")
const Server=preload("res://net/server.gd")
const Channel=Server.Channel
const DRIVER:=Vector3(-29.45,.18,-130.86)
const SPOT:=Vector3(-34.15,.18,-129.9)
var authority:Server
var app:App
var recording:=false
var folder:=""
var clock:=0
var failures:=0
var trace:={}
var stage:=0
var _driving:=false
var _elapsed:=0.
var people:=0
var snapshots:=0
var test_mode:=false

func _initialize()->void:run.call_deferred()
func run()->void:
	folder=Channel.option("shots","")
	test_mode="--assert-net" in OS.get_cmdline_user_args()
	if "--authority" in OS.get_cmdline_user_args():
		authority=Server.new()
		authority._store_path=""
		authority._port=29442
		root.add_child(authority)
		authority.clock.seconds=22.*150.
		authority.clock.wet=.75
		authority.clock.override=4
		return
	app=App.new()
	app.join_city=true
	app.alias=""
	app.mp_port=29442
	root.add_child(app)
	for i in 1800:
		if app.online.client.ready:break
		await physics_frame
	if not app.online.client.ready:fail("Falha ao conectar")
	recording="--observer" in OS.get_cmdline_user_args()
	if recording:app.action("female")
	app.action("start")
	for i in 3600:
		if app.online.images.peers.size()==1 and app.online.client.snapshot.base>=0:break
		await physics_frame
	if app.online.images.peers.size()!=1:
		fail("Personagem remoto ausente")
		return
	print("NET_TWO_VISIBLE")
	if recording:await observe()
	else:await drive()

func fail(msg:String)->void:
	failures+=1
	print("FAIL ",msg)
	quit(1)

func take(label:String,at:Vector3,aim:Vector3)->void:
	if folder=="" or DisplayServer.get_name()=="headless":return
	app.camera.global_position=at
	app.camera.look_at(aim)
	app.camera.fov=52
	app.city.stream(at,true)
	for j in 5:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(folder)
	print("NET_SHOT ",label," result=",img.save_png(folder.path_join(label+".png"))," population=",app.online.client.server_pop)

func observe()->void:
	app.camera.set_process(false)
	app.destination=""
	app.route.clear()
	app.hud.message_time=0.
	for i in 142:await physics_frame
	await take("duo",Vector3(-32.3,1.49,-124.82),Vector3(-31.8,1.26,-130.))
	print("NET_OBSERVER ",app.walker.position," peers=",app.online.images.peers.size())
	for i in 4400:
		if not app.online.images.vehicles.is_empty():break
		await physics_frame
	if app.online.images.vehicles.is_empty():
		fail("Veículo não replicado")
		return
	var other=app.online.images.vehicles.values()[0]
	var p:Vector3=other.body.position
	print("NET_REMOTE_CAR ",p," wheel=",other.body.wheels[1].compression)
	await take("two_car",Vector3(-37.8,2.2,-119.8),Vector3(-31.,.9,-129.))
	var distance:=0.
	for i in 800:
		await physics_frame
		if not is_instance_valid(other.body):break
		distance=maxf(distance,other.body.position.distance_to(p))
		if distance>3.2:break
	print("NET_MOVED ",distance)
	if distance<1.:fail("Movimento remoto ausente")
	else:
		print("NET_OBSERVER_OK")
		app.sounds.shutdown()
		await process_frame
		await process_frame
		quit()

func drive()->void:
	# Leave a few seconds of real time for the other client's capture.
	var start:=Time.get_ticks_msec()
	var delay:=1300 if test_mode else 10000
	while Time.get_ticks_msec()-start<delay:await physics_frame
	app.action("use")
	if app.hud.page!="dealer":
		fail("Concessionária inacessível "+str(app.walker.position))
		return
	app.action("test")
	for i in 440:
		if not app.driver.walking:break
		await physics_frame
	if app.driver.walking:
		fail("Negativa do servidor "+str(app.online.client.receipts))
		return
	var p:=app.car.position
	print("NET_DRIVING ",app.car.position)
	app.driver.automatic=true
	app.driver.assist=true
	for i in 48:await physics_frame
	app.driver.keys[KEY_W]="gas"
	for i in 920:
		await physics_frame
		if app.car.position.distance_to(p)>10.:break
	app.driver.keys.clear()
	app.driver.keys[KEY_S]="brake"
	var d:=app.car.position.distance_to(p)
	print("NET_DRIVE_DISTANCE ",d," gear=",app.car.power.gear," rpm=",app.car.power.rpm)
	if d<3.2:fail("Carro parado")
	for i in 600:await physics_frame
	if app.car.speed<.6:
		app.action("vehicle")
		for i in 60:await physics_frame
		if app.driver.walking:print("NET_EXIT_OK")
		else:fail("Não saiu do carro")
	else:fail("Não parou")
	quit(1 if failures else 0)

func _physics_process(dt:float)->bool:
	_elapsed+=dt
	if authority:
		for a:Server.Actor in authority.accounts.values():
			if a.account.base<0 or trace.has(a.uid):continue
			trace[a.uid]=true
			a.walker.warp(DRIVER if a.account.base==0 else SPOT)
			a.walker.rotation.y=PI if a.account.base==0 else 0.
			a.account.position=a.walker.position
			print("NET_FIXTURE base=",a.account.base)
		if trace.size()>=2 and authority.by_peer.size()==0 and _elapsed>6.:quit()
	if _elapsed>100.:fail("Timeout")
	return false
