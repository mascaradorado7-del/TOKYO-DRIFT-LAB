## Third-person visibility around real obstructions, independent of the HUD.
## Use -- /absolute/folder with a renderer to capture the identical shots.
extends "res://tests/city_suite.gd"
const Cam=preload("res://controls/camera.gd")
const Meter=preload("res://tests/camera_meter.gd")
var car:=Car.new()
var cam:=Cam.new()
var bound:AABB
var out:=""
var previous:=Vector3.ZERO
var first_frame:=true
var worst_jump:=0.
var smallest:=INF
var blocked:=0
var closest:=INF
var cropped:=0
var ticks:=0
var last_clear:=0.
var safety:=PhysicsShapeQueryParameters3D.new()

func reset_probe()->void:
	first_frame=true
	worst_jump=0.
	smallest=INF
	blocked=0
	closest=INF
	cropped=0
	ticks=0

func measure(dt:float)->void:
	cam._process(dt)
	var pose:=car.get_global_transform_interpolated()
	var arm:=cam.global_position-pose.origin
	var m:=1.
	var size:=root.get_visible_rect().size
	for i in 8:
		var p:=pose*bound.get_endpoint(i)
		if cam.is_position_behind(p):
			m=-2.
			break
		var uv:=cam.unproject_position(p)/size
		# Match a 16:9 handset even on the square headless dummy viewport.
		uv.x=.5+(uv.x-.5)*size.aspect()/(16./9.)
		m=minf(m,minf(minf(uv.x,uv.y),minf(1.-uv.x,1.-uv.y)))
	safety.transform.origin=cam.global_position
	if cast(pose.origin+Vector3.UP*.48,cam.global_position) or not city.get_world_3d().direct_space_state.intersect_shape(safety,1).is_empty():
		blocked+=1
	if not first_frame:worst_jump=maxf(worst_jump,previous.distance_to(arm))
	first_frame=false
	previous=arm
	smallest=minf(smallest,m)
	closest=minf(closest,arm.length())
	if m<0.:cropped+=1
	ticks+=1
	last_clear=m

func report(title:String)->void:
	print("VIEW ",title," frames=",ticks," cropped=",cropped," blocked=",blocked," min_margin=",snappedf(smallest,.001)," nearest_m=",snappedf(closest,.001)," step_m=",snappedf(worst_jump,.001))
	check(cropped==0 and smallest>.012 and closest>3.6,title+" • contorno dentro da imagem")
	check(blocked==0,title+" • centro visível e câmera fora das paredes")

func at(p:Vector3,rotation:float)->void:
	car.freeze=true
	car.reposition(p)
	car.rotation.y=rotation
	car.reset_physics_interpolation()
	# The interpolated transform is cached within each draw frame. After a
	# teleport, wait for the new physics transform before sampling this pose.
	await physics_frame
	await physics_frame
	await process_frame
	cam.follow(car,false,true)
	reset_probe()

func capture(label:String)->void:
	if out.is_empty():return
	city.stream(car.position,true)
	city.climate(15.5,0.,0.,.12,0.)
	city.follow_camera(cam)
	for n in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	var ok:=root.get_texture().get_image().save_png(out.path_join(label+".png"))
	print("IMAGE ",label," ",ok," eye=",cam.global_position," target=",car.position)

func run()->void:
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name()!="headless":
		out=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(out)
	var template:=Meter.new()
	bound=template.box
	template.free()
	var lens:=SphereShape3D.new()
	lens.radius=.11
	safety.shape=lens
	safety.collision_mask=1
	city.render=not out.is_empty()
	city.quality=2
	root.add_child(city)
	root.add_child(car)
	if city.render:car.add_child(Rig.new())
	root.add_child(cam)
	cam.car=car
	cam.set_process(false)
	await physics_frame
	await physics_frame
	# The player pulls away from the lamp at x=9.6, z=-142. From 2.65 m
	# until almost 6 m the line from the focus to the nominal eye hits it.
	await at(Vector3(6.95,.515,-142.),PI/2.)
	for i in 5:measure(1./60.)
	await capture("poste")
	car.freeze=false
	car.linear_velocity=Vector3.LEFT*3.9
	for wheel in car.wheels:wheel.spin=3.9/Car.S.RADIUS
	for i in 200:
		await physics_frame
		measure(1./120.)
	report("Saída junto ao poste")
	check(car.position.x<1.35 and car.damage.body>.999,"Trajeto sem impacto",car.position)
	check(worst_jump<.24 and absf(previous.length()-6.04)<.36,"Retorno amortecido",previous)
	# Parallel to the tunnel, rear very close to a wall. The roof over the
	# subject rules out unconstrained upwards displacement.
	await at(Vector3(-280,.502,-276.27),0.)
	for i in 20:measure(1./30.)
	await capture("tunel")
	report("Parede sob o teto")
	check(cam.position.y<5.38,"Abaixo da laje",cam.position)
	# Pan across a narrow obstruction. Look both ways, at 30 and 60 Hz.
	for hz:float in [30.,60.]:
		await at(Vector3(6.17,.51,-142.),0.)
		cam.mode=0
		cam.elevation=.21
		var count:=roundi(hz*4.)
		for i in count:
			cam.yaw=PI*.5+.68*cos(TAU*i/count)
			measure(1./hz)
		report("Órbita a %d Hz"%hz)
		check(worst_jump<18./hz,"Sem salto durante a órbita",worst_jump)
	# Drive parallel to tunnel wall and through the underpass. The latter
	# has enough headroom for the normal raised view.
	for pos:Vector3 in [Vector3(-280,.5,-275.45),Vector3(0,.50,56)]:
		await at(pos,PI/2.)
		measure(1./60.)
		check(not cam.obstructed and absf(previous.y-1.78)<.001,"Sem elevação lateral",previous)
		cam.cycle()
		for i in 72:measure(1./60.)
		report("Vista elevada "+str(pos))
		check(worst_jump<.26 and previous.x>6.6,"Teto limita apenas a altura",previous)
	await at(Vector3(-280,.50,-275.45),PI/2.)
	cam.mode=0
	cam.elevation=.05
	for i in 500:
		cam.yaw=TAU*i/500
		measure(1./60.)
	report("Órbita rasante no túnel")
	check(worst_jump<.42,"Travessia contínua junto ao teto",worst_jump)
	# Re-enter chase mode in open space. Detect any stale correction.
	await at(Vector3(179,.5,280),0.)
	measure(1./60.)
	check(not cam.obstructed and previous.distance_to(Vector3(0,1.78,5.77))<.0005,"Retorno ao raio original no porto",previous)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
