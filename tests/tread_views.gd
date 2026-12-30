extends "res://tests/city_suite.gd"
func run()->void:
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.msaa_3d=Viewport.MSAA_4X
	city.quality=2
	root.add_child(city)
	city.stream(Vector3(-8.,0,-21.),true)
	city.climate(15.1,0.,0.,.34,0.)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=23.5
	camera.current=true
	camera.near=.035
	camera.far=450
	camera.position=Vector3(-8.35,.331,-18.3)
	camera.look_at(Vector3(-8.89,.31,-20.265))
	city.follow_camera(camera)
	await physics_frame
	var car:=Car.new()
	car.position=Vector3(-3,.5,-21)
	car.rotation.y=PI/2.
	car.linear_velocity=Vector3.LEFT*4.
	root.add_child(car)
	var rig:=Rig.new()
	car.add_child(rig)
	for w in car.wheels:w.spin=4./Car.S.RADIUS
	var t:=0
	while t<179:
		await physics_frame
		t+=1
	# Preserve the last simulated pose just before the center wheel ray
	# reaches the raised pavement, leaving Jolt's solution untouched.
	rig.update_pose(1./120.)
	print("WHEEL ",rig.hubs[0].global_position," ",car.wheels[0].contact_point)
	car.freeze=true
	car.linear_velocity=Vector3.ZERO
	car.angular_velocity=Vector3.ZERO
	car.reset_physics_interpolation()
	for i in 2:
		rig.show_cutaway(i==1)
		for a in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		print("IMAGE ",i," ",root.get_texture().get_image().save_png(out.path_join("pneu%d.png"%i)))
	quit()
