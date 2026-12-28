extends SceneTree
const City=preload("res://maps/tokyo/city.gd")
var city:=City.new()
var cam:=Camera3D.new()
var folder: String
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	folder=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "/tmp/views"
	DirAccess.make_dir_recursive_absolute(folder)
	city.quality=2
	root.add_child(city)
	root.add_child(cam)
	cam.current=true
	cam.far=1900
	cam.near=.1
	cam.fov=65
	await view("nishi",Vector3(-3,1.65,-76),Vector3(-1,6,-120))
	await view("day",Vector3(-3,1.65,-76),Vector3(-1,6,-120),12.,0.)
	await view("sky",Vector3(330,685,570),Vector3(0,0,0),9.,0.)
	await view("rain",Vector3(-120,2,-109),Vector3(-82,5,-113),22.,1.,.84)
	await view("pier",Vector3(328,32,357),Vector3(232,1,225),17.7,.3)
	await view("garage",Vector3(-29,1.83,95),Vector3(-34,2.1,85))
	await view("wear",Vector3(33,1.9,-11),Vector3(30,2,-25))
	await view("street",Vector3(-79,2,-110),Vector3(-118,6,-114))
	await view("roof",Vector3(-164,84,-13),Vector3(6,18,-167))
	await view("tunnel",Vector3(-238,1.8,-279),Vector3(-296,2,-280))
	await view("viaduct",Vector3(-280,9,58),Vector3(-220,8,56),14.,0.)
	quit()

func view(label:String,at: Vector3,target: Vector3,hour:=21.,wet:=.86,rain:=0.) -> void:
	city.stream(at,true)
	city.climate(hour,wet,rain,rain,4.)
	if at.y>300:
		city.environment.fog_density=.00009
		for c in city._prefix:
			if not city.active.has(c[3]) and c[2]==1:city._load_chunk(c)
	cam.position=at
	cam.look_at(target)
	for f in 4:
		city.follow_camera(cam)
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var err:=img.save_png(folder.path_join(label+".png"))
	print(label," ",err, " ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
