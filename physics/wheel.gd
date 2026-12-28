## Ray suspension with a three-point circular contact envelope.
## Wheel forces act at the contact patch, not at the centre of mass.
extends RefCounted
const S = preload("res://vehicles/silvia_s15/spec.gd")
const SOLVER_STEPS := 8
const OFFSETS := [0.0, -0.115, 0.115]
const SURFACES := {
	"dry": Vector3(1.02, 0.013, 0.0),
	"wet": Vector3(0.64, 0.015, 0.0),
	"gravel": Vector3(0.52, 0.045, 1.0)
}
var compound:="road"
var spring_factor:=1.
var brake_factor:=1.
var integrity:=1.
var service:=1.
var id: int
var axle: int
var mount: Vector3
var ray := PhysicsRayQueryParameters3D.new()
var touching := false
var contact_point := Vector3.ZERO
var normal := Vector3.UP
var forward := Vector3.FORWARD
var right := Vector3.RIGHT
var compression := 0.0
var bump_speed := 0.0
var vertical := 0.0
var landing := 0.0
var surface := "dry"
var friction := 0.0
var rolling := 0.0
var v_long := 0.0
var v_lat := 0.0
var spin := 0.0
var angle := 0.0
var steer := 0.0
var toe := 0.0
var condition := 1.0
var slip := 0.0
var alpha := 0.0
var fx := 0.0
var fy := 0.0
var aligning := 0.0
var utilization := 0.0
var abs_pressure := 1.0
var abs_active := false
var locked := false
var slip_work := 0.0
var _deflection := Vector2.ZERO
var _lateral := 0.0
var _speed_scale := 1.0
var _relax := 0.0
var _brake := 0.0

func _init(index: int) -> void:
	id = index
	axle = id >> 1
	mount = S.mount(id)
	ray.collision_mask = 1

func probe(space: PhysicsDirectSpaceState3D, pose: Transform3D, velocity: Vector3,
		angular: Vector3, rack: float, dt: float) -> void:
	steer = toe
	if axle == 0 and absf(rack) > 0.00001:
		var radius := S.BASE / tan(absf(rack))
		steer += signf(rack) * atan(S.BASE / (radius - signf(rack) * mount.x))
	var up := pose.basis.y
	forward = (-pose.basis.z).rotated(up, -steer)
	var top := pose * mount
	var drop := S.FREE_DROP
	var was_touching := touching
	touching = false
	for offset: float in OFFSETS:
		var reach := sqrt(S.RADIUS * S.RADIUS - offset * offset)
		ray.from = top + forward * offset + up * 0.12
		ray.to = top + forward * offset - up * (S.FREE_DROP + reach)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or up.dot(hit.normal) < 0.40:
			continue
		var distance: float = (top - hit.position).dot(up) - reach
		if distance < drop:
			drop = distance
			contact_point = hit.position
			normal = hit.normal
			touching = true
			surface = hit.collider.get_meta(&"surface", "dry")
	landing = 0
	if not touching:
		# A released wheel returns under spring force, with viscous rebound.
		# The body and hub share gravity in free fall. Solve the relative
		# spring-mass-damper equation by backward Euler up to the droop stop.
		var hub_mass: float = S.UNSPRUNG[axle]
		var k: float = S.RATES[axle] * spring_factor * (0.55 + 0.45 * condition)
		var c: float = S.REBOUND[axle] * (0.20 + 0.80 * condition)
		bump_speed = (hub_mass*bump_speed - dt*k*compression)/(hub_mass+dt*c+dt*dt*k)
		compression = clampf(compression + bump_speed*dt,0.0,S.TRAVEL)
		if compression<=0.00005 or compression>=S.TRAVEL:
			bump_speed = 0.0
		vertical = 0.0
		normal = up
		v_long = 0
		v_lat = 0
		_deflection = Vector2.ZERO
		return
	var patch_v := velocity + angular.cross(contact_point - pose.origin)
	bump_speed = -patch_v.dot(normal) / maxf(0.4, up.dot(normal))
	if not was_touching:
		landing = maxf(0, bump_speed)
	var raw := S.FREE_DROP - drop
	compression = clampf(raw, 0, S.TRAVEL)
	var rate: float = S.RATES[axle] * spring_factor * (0.55 + 0.45 * condition)
	var damping: float = S.BUMP[axle] if bump_speed >= 0 else S.REBOUND[axle]
	var damper := damping * (0.20 + 0.80 * condition) * bump_speed / (1.0 + 0.16 * absf(bump_speed))
	var stop := 1850000.0 * pow(maxf(raw - 0.151, 0), 2) + 320000 * maxf(0, raw - S.TRAVEL)
	vertical = maxf(0, rate * compression + damper + stop)
	right = forward.cross(normal).normalized()
	forward = normal.cross(right)
	v_long = patch_v.dot(forward)
	v_lat = patch_v.dot(right)

func prepare(dt: float, anti_roll: float, brake: float, hand: float, abs_enabled: bool) -> void:
	vertical = clampf(vertical + anti_roll, 0, 62000) if touching else 0.0
	var material: Vector3 = SURFACES[surface]
	# Sublinear force versus normal load, transient tread deformation.
	friction = vertical * material.x * clampf(pow(maxf(vertical, 450) / 3000, -0.105), 0.76, 1.16)
	if compound=="rain":friction*=1.12 if surface=="wet" else .95
	elif compound=="sport":friction*=1.07 if surface=="dry" else .84
	if integrity<1.:friction*=.56+.44*integrity
	rolling = vertical * material.y * S.RADIUS
	_speed_scale = maxf(1.9, absf(v_long))
	alpha = atan2(v_lat, _speed_scale)
	_lateral = -v_lat / _speed_scale / 0.145
	var braking_slip := -slip * signf(v_long)
	abs_active = abs_enabled and brake > 0.01 and touching and absf(v_long) > 2.3 and braking_slip > 0.16
	if abs_active:
		abs_pressure = maxf(0, abs_pressure - dt * 18)
	else:
		abs_pressure = minf(1, abs_pressure + dt * (4.2 if brake > 0 else 20.0))
	_brake = brake * 2350 * (S.BRAKE_BIAS if axle == 0 else 1.0 - S.BRAKE_BIAS) * abs_pressure * brake_factor * service
	if axle:
		_brake += hand * 1750
	_relax = 1.0 - exp(-dt / SOLVER_STEPS * maxf(12, absf(v_long)) / 0.19)
	fx = 0
	fy = 0

func integrate(h: float, motor: float) -> void:
	var longitudinal := 0.0
	if touching:
		slip = (spin * S.RADIUS - v_long) / _speed_scale
		var demand := Vector2(slip / 0.112, _lateral)
		# Rapidly unload the contact patch when the direction of slip reverses.
		var k := maxf(_relax, 0.39) if demand.dot(_deflection) < 0 else _relax
		_deflection = _deflection.lerp(demand.limit_length(12.0), k)
		var d := _deflection.length()
		if d > 0.00001:
			var scale := friction * sin(1.52 * atan(1.66 * d)) / d
			longitudinal = _deflection.x * scale
			fx += longitudinal / SOLVER_STEPS
			fy += _deflection.y * scale / SOLVER_STEPS
	else:
		slip = 0
	spin += h * (motor - longitudinal * S.RADIUS) / S.WHEEL_I
	spin = move_toward(spin, 0, h * (_brake + rolling + 0.025 * absf(spin)) / S.WHEEL_I)

func finish(dt: float) -> void:
	angle = fposmod(angle + spin * dt, TAU)
	locked = touching and absf(spin) < 0.35 and absf(v_long) > 1.2
	utilization = Vector2(fx, fy).length() / maxf(friction, 1)
	aligning = -fy * (0.018 + 0.044 / (1 + _deflection.length_squared()))
	slip_work = absf(fx * (spin * S.RADIUS - v_long)) + absf(fy * v_lat)
