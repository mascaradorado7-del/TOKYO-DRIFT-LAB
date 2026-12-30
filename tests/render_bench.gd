# Run with a real GL display, --disable-vsync --resolution 960x540
extends SceneTree
const City=preload("res://maps/tokyo/city.gd")
const Cab=preload("res://vehicles/taxi/cab.gd")
const FRAMES=96
var city:=City.new()
var camera:=Camera3D.new()

func _initialize()->void:
	run.call_deferred()

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.scaling_3d_scale=.74
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.mesh_lod_threshold=4
	city.quality=0
	root.add_child(city)
	root.add_child(camera)
	camera.far=920
	camera.near=.085
	camera.fov=65
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 4:
		var cab:=Cab.new()
		cab.serial=i
		cab.position=Vector3(-2,0,-89-28*i)
		root.add_child(cab)
		cab.pose(0,true)
	await measure("nishi",Vector3(-3,1.65,-76),Vector3(-1,6,-120))
	await measure("porto",Vector3(175,3,273),Vector3(175,0,226))
	await measure("elevada",Vector3(-280,9,58),Vector3(-220,8,56))
	await measure("centro",Vector3(-164,84,-13),Vector3(6,18,-167))
	quit()

func measure(label:String,at:Vector3,target:Vector3)->void:
	camera.position=at
	camera.look_at(target)
	city.stream(at,true)
	city.climate(19.,.35,0.,0.,4.)
	city.follow_camera(camera)
	for i in 10:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if OS.get_cmdline_user_args().size():
		img.save_png(OS.get_cmdline_user_args()[0].path_join(label+".png"))
	var start:=Time.get_ticks_usec()
	var calls:=0
	var objects:=0
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		calls+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		objects+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
	RenderingServer.force_sync()
	print("BENCH %s %.1f %.1f %.2f"%[label,float(calls)/FRAMES,float(objects)/FRAMES,FRAMES*1e6/(Time.get_ticks_usec()-start)])
