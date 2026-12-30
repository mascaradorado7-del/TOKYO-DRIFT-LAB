## Screenshots from the same Tokyo scene. Only the camera, clock and last
## leg of six residents' walking routes are staged, never a purchase or a pose.
extends SceneTree
const App=preload("res://main.gd")
const Crowd=preload("res://world/crowd.gd")
const FAR:=Vector3(9000,0,9000)
var app:=App.new()
var folder:="/tmp/tokyo-shops"
var place:=Vector3.ZERO
var focus:=Vector3.ZERO
var group:=[]
var failures:=0

func _initialize()->void:run.call_deferred()

func shot(label:String,eye:Vector3,target:Vector3,fov:float)->void:
	var at:=place+eye
	app.camera.fov=fov
	app.camera.global_position=at
	app.camera.look_at(place+target)
	app.camera.reset_physics_interpolation()
	app.city.stream(at,true)
	for j in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var ok:=img.save_png(folder.path_join(label+".png"))
	if ok!=OK:failures+=1
	var poses:=[]
	for p:Crowd.Resident in group:poses.append([p.id,p.state,p.bag])
	print("CAPTURE ",label," ",ok," ",img.get_size()," quality=",app.city.quality," ",app.clock.time_label()," ",poses)

func tick()->void:
	app.clock.advance(.05)
	app.crowd.advance(.05,app.clock.seconds,app.clock.hour,app.clock.rain,focus,FAR,0.,app.transit.fleet,true)
	app.city.entrances(.05,app.clock.open,app.crowd.shops)
	app.city.climate(app.clock.hour,app.clock.wet,app.clock.rain,app.clock.clouds,app.clock.seconds)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size():folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.hud.visible=false
	app.camera.set_process(false)
	app.camera.set_physics_process(false)
	app.set_physics_process(false)
	app.hud.quality=2
	app._quality()
	app.clock.seconds=17.45*150.
	app.clock.override=1
	var crowd:=app.crowd
	place=app.city.plan.addresses.clothes.pos
	focus=place+Vector3(11.58,0,4.)
	app.walker.warp(focus+Vector3.UP*.1)
	var displays:=app.city.retail.displays
	if displays.size()!=2 or displays[0].multimesh.instance_count!=36 or displays[0].multimesh.mesh!=displays[1].multimesh.mesh:failures+=1
	for quality in 3:
		app.hud.quality=quality
		app._quality()
		app.city.retail.follow(focus)
		var lit:=app.city.retail.lights.filter(func(value):return value.visible).size()
		print("BUDGET ",quality," lamps=",lit)
		if lit!=quality:failures+=1
		app.city.retail.follow(FAR)
		if app.city.retail.lights.any(func(value):return value.visible):failures+=1
	var line:=false
	var bag:=false
	var start:=crowd.shops.clothes.purchases as int
	for t in 1410:
		if t%24==0 and group.size()<6:
			var p:Crowd.Resident=crowd.residents[19+group.size()]
			p.pos=crowd._sidewalk(app.city.plan.addresses.clothes)
			crowd._assign(p,"clothes")
			p.pos=place+Crowd.Visit.ENTRY
			p.next=p.path.size()
			p.pace=[1.18,1.53,1.32,1.6,1.48,1.29][group.size()]
			p.visible=true
			group.append(p)
		tick()
		if t==166:
			await shot("yokaze",Vector3(.18,2.07,7.38),Vector3(0,2.05,-1),54)
		if t==246:
			await shot("araras",Vector3(3.,1.74,1.),Vector3(7.,1.26,-.9),56)
			await shot("balcao",Vector3(0,2.12,1.81),Vector3(0,1.89,-4.96),37.)
		var waiting:int=crowd.shops.clothes.line.size()
		if not line and waiting>=3:
			line=true
			await shot("atendimento",Vector3(-3.58,2.05,1.9),Vector3(.37,1.39,-4.05),40)
		if not bag and crowd.shops.clothes.purchases>start+1:
			for p:Crowd.Resident in group:
				var z:float=p.pos.z-place.z
				if p.state=="leaving" and p.bag and z>3.6 and z<5.42:
					bag=true
					await shot("sacolas",Vector3(-.17,1.28,7.31),Vector3(-.9,1.05,2.18),46)
					break
		if t>900 and crowd.shops.clothes.active.is_empty():break
	focus=place+Vector3(12.,0,13.4)
	app.walker.warp(focus+Vector3.UP*.16)
	await physics_frame
	await physics_frame
	app.clock.seconds=20.68*150.
	app.clock.override=3
	app.clock.wet=.9
	for t in 60:tick()
	await shot("vitrine",Vector3(-8.,2.14,22.),Vector3(0,2.79,6.),35.)
	print("YOKAZE compras=",crowd.shops.clothes.purchases-start," fila=",line," saída=",bag," abertura=",app.city.fronts.clothes.level)
	if not line or not bag or app.city.fronts.clothes.level>.001:failures+=1
	app.clock.seconds=15.*150.
	app.clock.override=1
	focus=place+Vector3(7.,0,1.47)
	app.walker.warp(focus+Vector3.UP*.1)
	for t in 49:tick()
	app.camera.set_process(true)
	app.hud.visible=true
	app.set_physics_process(true)
	for t in 5:await process_frame
	app.action("use")
	for t in 16:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var result:=img.save_png(folder.path_join("provador.png"))
	print("FITTING ",app.hud.page," ",app.hud.chosen," ",app.walker.avatar.style," ",app.account.balance)
	if result!=OK or app.hud.page!="outfit" or app.hud.chosen!="lime" or app.account.balance!=100000:failures+=1
	app.action("cancel")
	app.sounds.shutdown()
	quit(1 if failures else 0)
