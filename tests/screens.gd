## Optional deterministic visual review, requires a graphic display.
extends SceneTree
const Tokyo = preload("res://main.gd")
var app: Tokyo
var directory := "/tmp"

func _initialize() -> void:
	run.call_deferred()

func capture(label: String,frames:=3) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := directory.path_join(label+".png")
	var rc := root.get_texture().get_image().save_png(path)
	print("CAPTURE ",path, " ",rc)

func run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		directory = OS.get_cmdline_user_args()[0]
	app = Tokyo.new()
	root.add_child(app)
	await capture("cockpit_lab",48)
	app.action("detail")
	await capture("wheel_data")
	app.action("detail")
	app.action("menu")
	await capture("stations")
	app.action("help")
	await capture("controls")
	app.action("menu")
	app.action("menu")
	app.action("touch")
	await capture("phone")
	app.action("telemetry")
	await capture("phone_instruments")
	app.action("touch")
	app.action("camera")
	await capture("chase")
	app.action("camera")
	await capture("driver")
	app.camera.reset()
	app.action("telemetry")
	app.action("cutaway")
	await capture("mechanical")
	app.action("cutaway")
	app.action("station5")
	app.camera.mode=1
	await capture("ramp")
	app.action("station6")
	app.camera.mode=1
	await capture("wall")
	quit()
