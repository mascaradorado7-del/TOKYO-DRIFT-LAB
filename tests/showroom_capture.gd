## Actual dealer interaction, no UI mock or asset compositing.
extends "res://tests/gameplay_suite.gd"

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.hud.quality=2
	app._quality()
	app.clock.seconds=13.65*150
	app.clock.override=0
	app.action("start")
	var dest:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	await visit("dealer")
	if app.hud.page!="dealer":
		push_error("Dealer page missing")
		quit(1)
		return
	for i in Tokyo.Fleet.CIVIL.size():
		for k in (14 if i==0 else 4):
			await process_frame
			await RenderingServer.frame_post_draw
		var path:=dest+"/loja_"+app.showroom+".jpg"
		print(path," ",root.get_texture().get_image().save_jpg(path,.95))
		app.action("cycle_model")
	quit()
