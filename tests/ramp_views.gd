## Side view of physical suspension and contact shadows during a live ascent.
extends "res://tests/city_suite.gd"
func run()->void:
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.msaa_3d=Viewport.MSAA_4X
	city.quality=2
	root.add_child(city)
	city.stream(Vector3(146,0,242),true)
	city.climate(16.,0.,0.,.55,0.)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=31.
	camera.current=true
	camera.near=.035
	camera.far=450
	camera.position=Vector3(151.3,2.55,237)
	camera.look_at(Vector3(146,2.,232))
	await physics_frame
	var car:=Car.new()
	car.position=Vector3(146,.5,257)
	car.linear_velocity=Vector3.FORWARD*19.
	root.add_child(car)
	var rig:=Rig.new()
	car.add_child(rig)
	for w in car.wheels:w.spin=19./Car.S.RADIUS
	for t in 164:await physics_frame
	rig.update_pose(1./120.)
	print("RAMP ",car.global_position," ",car.rotation," ",rig.hubs[2].global_position)
	car.freeze=true
	car.linear_velocity=Vector3.ZERO
	car.angular_velocity=Vector3.ZERO
	car.reset_physics_interpolation()
	camera.position=car.position+Vector3(5.4,-.24,3.31)
	camera.look_at(car.position-Vector3.UP*.07)
	city.follow_camera(camera)
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	print("IMAGE ",root.get_texture().get_image().save_png(out.path_join("rampa.png")))
	quit()
