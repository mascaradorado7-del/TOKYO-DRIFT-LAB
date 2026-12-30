## Fixed incident, no input or real profile. Record the public state transitions
## around a city response. Reuse this script against the previous game code.
extends "res://tests/crowd_suite.gd"

func run()->void:
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.action("test")
	var args:=OS.get_cmdline_user_args()
	var shot:=not args.is_empty() and DisplayServer.get_name()!="headless"
	if shot:
		app.hud.quality=2
		app._quality()
		app.clock.seconds=16.2*150.
		app.clock.override=1
		app.camera.set_process(false)
		app.hud.visible=false
	await physics_frame
	var person:App.Crowd.Resident=app.crowd.residents[5]
	var other:App.Crowd.Resident=app.crowd.residents[6]
	var at:=Vector3(65.,0.,-112.)
	for p:App.Crowd.Resident in [person,other]:
		p.visible=true
		p.pos=at if p==person else at+Vector3.RIGHT*4.75
		p.state="waiting"
		p.timer=12.
		p.speed=0.
	app.car.reposition(at+Vector3(0,.51,4.))
	app.car.linear_velocity=Vector3.FORWARD*4.5
	for wheel in app.car.wheels:wheel.spin=4.5/App.Car.S.RADIUS
	var last:=""
	var seen:=false
	for t in 11000:
		await physics_frame
		if app.services.records.is_empty():continue
		var ticket:Dictionary=app.services.records[0]
		if ticket.kind!="rescue" or ticket.subject!=str(person.id):
			print("UNRELATED ",t," ",ticket," ",app.car.position," ",person.pos)
			break
		if not seen:
			print("DISTANCE ",snappedf(app.car.position.distance_to(at),.001))
			seen=true
			# Hold the test car after registration to isolate this call from subsequent property contacts.
			app.car.freeze=true
			app.car.linear_velocity=Vector3.ZERO
			app.car.speed=0.
		var state:=str([ticket.state,person.visible,person.state,other.state,app.account.incidents.size()])
		if state!=last:
			print("OBSERVATION ",snappedf(t/120.,.01)," ",state)
			last=state
		if shot and t>720 and person.visible and person.avatar and person.sick>0.:
			var target:=person.pos.lerp(other.pos,.41)
			app.camera.position=target+Vector3(4.65,1.47,-2.85)
			app.camera.look_at(target+Vector3.UP*1.06)
			app.camera.fov=29.
			app.camera.reset_physics_interpolation()
			app.city.stream(target,true)
			for i in 4:
				await process_frame
				await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(args[0])
			var ok:=root.get_texture().get_image().save_png(args[0].path_join("apoio.png"))
			print("CARE ",ok," ",person.pos," ",other.pos," ",ticket.state)
			break
		if ticket.state=="done":break
	print("EVENT ",seen," fines=",app.account.fines," tickets=",app.services.records.size())
	app.sounds.shutdown()
	quit(0 if seen else 1)
