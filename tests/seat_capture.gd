## Close exterior views to inspect seating, steering and roof clearance.
extends "res://tests/gameplay_suite.gd"

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.set_physics_process(false)
	app.driver.set_physics_process(false)
	app.camera.set_process(false)
	app.hud.visible=false
	app.hud.quality=2
	app._quality()
	app.city.climate(14.,0.,0.,0.,0.)
	var dest:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var p:=Vector3(-2.,.5,-81.)
	app.city.stream(p,true)
	app.camera.fov=29.
	for id in Tokyo.Fleet.CIVIL+[Tokyo.Fleet.PATROL]:
		var c:=Tokyo.Car.new()
		c.position=p
		app.add_child(c)
		var r:=Tokyo.Rig.new()
		r.skin_id=id
		c.add_child(r)
		c.hand=1.
		var i:=Tokyo.Fleet.CIVIL.find(id)
		var style:Dictionary=[{"mask":"oni","outfit":"gala"},{"outfit":"metro"},{"coat":"sakura","mask":"mask"},{"coat":"lime"},{"outfit":"gala"},{"coat":"cobalt"}][i]
		r.seat_driver(absi(i)%2,style)
		for v in [Vector3(1.31,1.15,-3.63),Vector3(2.91,.92,-.81)]:
			app.camera.position=p+v
			app.camera.look_at(p+Vector3(.22,.28,-.18))
			for k in 3:
				await process_frame
				await RenderingServer.frame_post_draw
			var path:String=dest+"/"+id+("_front" if v.z< -2 else "_side")+".jpg"
			print(path," ",root.get_texture().get_image().save_jpg(path,.955))
		c.free()
		await process_frame
	app.free()
	await process_frame
	quit()
