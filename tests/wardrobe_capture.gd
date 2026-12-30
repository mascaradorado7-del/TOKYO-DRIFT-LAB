## Physical counter in the actual city. No modifications to the local profile.
extends "res://tests/gameplay_suite.gd"

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.hud.quality=2
	app._quality()
	app.clock.seconds=16.2*150.
	app.clock.override=1
	app.action("female")
	app.action("start")
	# Fixture credit to try all four items in one temporary session.
	app.account._entry(300000,"Teste de provador")
	var dest:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var point:Vector3=app.city.plan.addresses.clothes.pos
	for item in ["metro","oni","gala","mask"]:
		var x:float=Tokyo.Boutique.COUNTER[item]
		app.walker.warp(point+Vector3(x,.13,-3.72))
		await frames(28)
		app.action("use")
		for j in 15:await process_frame
		await RenderingServer.frame_post_draw
		var result:=root.get_texture().get_image().save_jpg(dest.path_join(item+".jpg"),.96)
		if result!=OK or app.hud.page!="outfit" or app.hud.chosen!=item:failures+=1
		var price:int=Account.CLOTHES[item][1]
		var balance:=app.account.balance
		app.action("purchase")
		if app.account.balance!=balance-price or not item in app.account.inventory:failures+=1
		print("DISPLAY ",item," ",app.account.equipped," ",price," ",app.account.balance)
		if item=="oni":
			app.action("use")
			app.action("equip:basic")
	app.free()
	await process_frame
	quit(1 if failures else 0)
