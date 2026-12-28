extends SceneTree
const Lab = preload("res://maps/test_lab/lab.gd")
const Car = preload("res://physics/vehicle.gd")
const Rig = preload("res://vehicles/silvia_s15/rig.gd")
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var lab := Lab.new()
	root.add_child(lab)
	var car := Car.new()
	car.position.y = 0.50
	root.add_child(car)
	var rig := Rig.new()
	car.add_child(rig)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 28
	cam.near = 0.035
	var n := 0
	for pos in [Vector3(3.54,1.5,-5.59), Vector3(-3.95,1.54,5.66),Vector3(6.35,1.04,0),Vector3(0,1,-4.99),Vector3(-3,4.02,-5.4),Vector3(.36,1.047,.215)]:
		cam.position = pos
		cam.look_at(Vector3(0,0.62,0))
		if n==5:
			cam.fov = 74
			cam.look_at(Vector3(.36,.70,-3))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/car%d.png" % n)
		n+=1
	quit()
