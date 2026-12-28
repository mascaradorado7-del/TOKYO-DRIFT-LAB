extends SceneTree
const App=preload("res://main.gd")
var app:=App.new()
var folder:="/tmp/social"
func _initialize()->void:run.call_deferred()
func shot(label:String,at:Vector3,aim:Vector3,frames:=5)->void:
	app.camera.global_position=at
	app.camera.look_at(aim)
	app.city.stream(at,true)
	for j in frames:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	print("CAPTURE ",label," ",img.save_png(folder.path_join(label+".png"))," ",app.crowd.active)
func run()->void:
	if OS.get_cmdline_user_args().size():folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.hud.visible=false
	app.camera.set_process(false)
	app.camera.fov=44
	app.clock.seconds=21.4*150
	app.clock.wet=.91
	app.clock.override=1
	app.walker.warp(Vector3(30,.04,-117.1))
	app.action("taxi")
	var cab:=app.transit.assigned
	for f in 95:
		await process_frame
		if f>16 and cab.status=="waiting":break
	var curb:=Vector3.UP.cross(cab.heading)
	app.walker.warp(cab.position+curb*2.97+Vector3.UP*.18)
	app.walker.rotation.y=atan2(curb.x,curb.z)
	print("TAXI ",cab.status," ",app.prompt())
	var p:=cab.position
	await shot("cab",p+Vector3(-5.5,1.18,-4.8),p+Vector3.UP*.8)
	app.hud.visible=true
	await shot("boarding",p+Vector3(-6,2.3,-5.5),p+Vector3.UP*.73)
	app.action("use")
	print("BOARDED ",app._passenger)
	app.hud.visible=false
	if app._passenger:
		for i in 29:await process_frame
		var at:=cab.position
		await shot("journey",at-cab.heading*5.-curb*3.+Vector3.UP*2.42,at+cab.heading*3.+Vector3.UP)
		app._taxi_event("arrived")
	app.camera.fov=57
	app.walker.warp(Vector3(-118,.05,-138))
	await shot("intersection",Vector3(-117.3,1.8,-138.2),Vector3(-111,4,-94),12)
	app.camera.fov=39
	await shot("crosswalk",Vector3(-110,1.45,-99),Vector3(-120,2.1,-121))
	quit()
