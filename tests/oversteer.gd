## Prescribed test driver, shared by the comparison test and replay camera.
## Only driver commands are written once the initial rolling state is set.
extends RefCounted
const Car=preload("res://physics/vehicle.gd")
const S=Car.S

static func start(car: Car) -> void:
	car.reposition(Vector3(-150,.50,-85))
	car.linear_velocity = Vector3.FORWARD*15
	for w in car.wheels:
		w.spin = 15/S.RADIUS
	car.clutch=1
	car.shift(1)

static func step(car: Car, tick: int, throttle: float) -> void:
	if tick==15:
		car.shift(1)
		car.power.omega=15/S.RADIUS*car.power.drive_ratio
	if tick>=15:
		car.clutch = maxf(0,car.clutch-.045)
		if tick < 115:
			car.pedal = .38
			car.steering = .365
		else:
			car.pedal = throttle
			car.steering = clampf(.365+car.drift_angle*2.7,-1,1)
