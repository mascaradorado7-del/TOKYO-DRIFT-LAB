extends SceneTree
const Car = preload("res://physics/vehicle.gd")
var car: Car
var tick := 0

func _initialize() -> void:
	var ground := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	ground.add_child(c)
	root.add_child(ground)
	car = Car.new()
	car.position.y = 0.54
	root.add_child(car)

func _physics_process(_dt: float) -> bool:
	tick += 1
	if tick == 240:
		car.clutch = 1
		car.shift(1)
		car.pedal = 0.65
	if tick > 270:
		car.clutch = maxf(0, car.clutch - 0.011)
	if tick == 650:
		car.pedal = 0
		car.brake = 1
	if tick == 750:
		car.clutch = 1
	if tick % 30 == 0:
		var w := car.wheels[0]
		var r := car.wheels[2]
		print("%d z %.2f y %.3f v %.2f rpm %.0f c %.2f load %.0f %.0f slip %.3f %.3f fx %.0f %.0f" % [tick, car.position.z, car.position.y, car.speed * 3.6, car.power.rpm, car.clutch, w.vertical, r.vertical, w.slip, r.slip, w.fx, r.fx])
	return tick >= 1050
