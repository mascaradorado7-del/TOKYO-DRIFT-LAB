## Engine and dry clutch. All angular speeds are in rad/s, torques in Nm.
extends RefCounted
const S = preload("res://vehicles/silvia_s15/spec.gd")
const CURVE := [Vector2(0, 0), Vector2(500, 78), Vector2(900, 117),
	Vector2(1600, 155), Vector2(2200, 194), Vector2(2800, 233),
	Vector2(3400, 259), Vector2(4200, 272), Vector2(4800, 275),
	Vector2(5500, 274.9), Vector2(6100, 274.6), Vector2(6400, 274.36),
	Vector2(6800, 251), Vector2(7200, 221), Vector2(7600, 180),
	Vector2(8300, 90)]
var omega := 850.0 / S.RPM
var rpm := 850.0
var gear := 0
var running := true
var cranking := false
var cut := false
var throttle := 0.0
var boost := 0.0
var engagement := 1.0
var torque := 0.0
var clutch_torque := 0.0
var load_ratio := 0.0
var map_gain:=1.0
var clutch_factor:=1.0
var health := 1.0
var shift_seconds := 0.0
var drive_ratio := 0.0
var stall_count := 0
var rear_torque := Vector2.ZERO

static func full_torque(revs: float) -> float:
	for i in range(1, CURVE.size()):
		var b: Vector2 = CURVE[i]
		if b.x >= revs:
			var a: Vector2 = CURVE[i - 1]
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, revs))
	return 0.0

func ignition() -> void:
	if running or cranking:
		running = false
		cranking = false
	else:
		cranking = health > 0.08

func shift(direction: int, clutch: float) -> bool:
	if shift_seconds > 0 or clutch < 0.68:
		return false
	var target := clampi(gear + direction, -1, 6)
	if target == gear:
		return false
	gear = target
	drive_ratio = S.GEARS[gear] * S.FINAL
	shift_seconds = 0.095
	return true

func prepare(dt: float, pedal: float, clutch: float) -> void:
	shift_seconds = maxf(0, shift_seconds - dt)
	throttle = move_toward(throttle, pedal, dt * (5.0 if pedal > throttle else 8.0))
	engagement = smoothstep(0.25, 0.89, 1.0 - clutch)
	rpm = omega * S.RPM
	if cranking and rpm >= 530:
		running = true
		cranking = false
	if running and (rpm < 415 or health <= 0.08):
		running = false
		stall_count += 1
	cut = rpm >= (7190.0 if cut else S.LIMIT)
	var firing := running and not cut
	var request := smoothstep(1450, 3700, rpm) * throttle * throttle if firing else 0.0
	boost = lerpf(boost, request, 1.0 - exp(-dt / (0.39 if request > boost else 0.16)))
	var drag := 12.0 + rpm * 0.0041 + 0.00000026 * rpm * rpm
	var na := minf(192.0, full_torque(rpm))
	var available := lerpf(na, full_torque(rpm), boost)
	var idle := clampf(drag + (850 - rpm) * 0.30, 0, 78)
	var combustion := maxf(throttle * (available * map_gain + drag), idle) if firing else 0.0
	torque = combustion * health - drag * clampf(rpm / 130.0, 0, 1)
	if not running:
		# Extra pumping/compression losses without combustion.
		torque -= minf(13.0, rpm * 0.13)
		if rpm < 3.0 and not cranking:
			omega = 0
	if cranking:
		torque += 67.0
	load_ratio = combustion / 330.0

func couple(h: float, left: float, right: float, grip_left: float, grip_right: float) -> void:
	# Impulse to eliminate relative speed of flywheel and reflected rear inertia.
	# The pressure plate limits that impulse at the biting point.
	omega = maxf(0.0, omega + h * torque / S.ENGINE_I)
	clutch_torque = 0.0
	if gear != 0 and shift_seconds <= 0:
		var mismatch := omega - 0.5 * (left + right) * drive_ratio
		var inv_mass := 1.0 / S.ENGINE_I + 0.5 * drive_ratio * drive_ratio / S.WHEEL_I
		var capacity := 405.0 * engagement * clutch_factor
		clutch_torque = clampf(mismatch / (h * inv_mass), -capacity, capacity)
		omega = maxf(0, omega - h * clutch_torque / S.ENGINE_I)
	var half := 0.5 * drive_ratio * clutch_torque * (0.91 if clutch_torque > 0 else 1.0)
	# Torque-bias approximation of a helical LSD. Limited by less loaded side.
	var limit := minf(absf(half) * 0.43, minf(grip_left, grip_right) * S.RADIUS * 0.58)
	var transfer := clampf((left - right) * 28, -limit, limit)
	rear_torque = Vector2(half - transfer, half + transfer)
	rpm = omega * S.RPM
