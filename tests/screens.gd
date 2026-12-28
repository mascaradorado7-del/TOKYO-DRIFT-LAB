## Captures from a running scene, no interaction with the local on-disk profile.
extends SceneTree
const Tokyo=preload("res://main.gd")
var app:Tokyo
var directory:="/tmp/tokyo-scenes"

func _initialize()->void:run.call_deferred()

func capture(label:String,frames:=4)->void:
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	var path:=directory.path_join(label+".png")
	var rc:=root.get_texture().get_image().save_png(path)
	print("CAPTURE ",path," ",rc)

func run()->void:
	if OS.get_cmdline_user_args().size()>0:directory=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(directory)
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	await capture("create",7)
	app.action("start")
	await capture("home")
	app.action("phone")
	await capture("phone",6)
	app.action("gps")
	await capture("gps",6)
	app.action("close")
	app.walker.warp(Vector3(-3,.05,-84))
	app.walker.rotation.y=0.
	app.camera.follow(app.walker,true,true)
	app.clock.seconds=21.2*150.
	app.clock.wet=.88
	app.clock.override=3
	app.destination=""
	app.route.clear()
	await capture("nishi",8)
	app.action("menu")
	await capture("settings",6)
	app.action("close")
	app.walker.warp(app.city.plan.addresses.dealer.pos+Vector3(3,.05,4.5))
	app.camera.follow(app.walker,true,true)
	await capture("dealer",6)
	app.action("use")
	await capture("dealer_offer",6)
	app.action("test")
	app.car.reposition(Vector3(-114,.52,-73))
	app.camera.reset()
	app.car.hand=1
	await capture("vehicle",14)
	app.action("telemetry")
	await capture("telemetry")
	app.action("camera")
	app.action("touch")
	await capture("mobile",12)
	quit()
