extends RigidBody3D
const S = preload("res://vehicles/silvia_s15/spec.gd")
const Drivetrain = preload("res://physics/drivetrain.gd")
const Wheel = preload("res://physics/wheel.gd")
const Condition = preload("res://damage/condition.gd")

signal impact(point: Vector3, inward: Vector3, energy: float, zone: String)
signal touchdown(index: int, speed: float)
signal changed_gear
var power := Drivetrain.new()
var damage := Condition.new()
var wheels: Array[Wheel] = []
var pedal := 0.0
var clutch := 0.0
var brake := 0.0
var hand := 0.0
var steering := 0.0
var rack := 0.0
var rack_speed := 0.0
var aligning := 0.0
var abs_enabled := true
var speed := 0.0
var drift_angle := 0.0
var scrape := 0.0
var tick_us := 0
var _last_velocity := Vector3.ZERO
var _last_omega := Vector3.ZERO
var _cooldown := 0.0
var _last_zone := ""


func _ready() -> void:
	mass = S.MASS
	inertia = Vector3(1660, 1810, 515)
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	can_sleep = false
	continuous_cd = true
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp = 0
	collision_layer = 2
	collision_mask = 1
	max_contacts_reported = 12
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.42
	physics_material_override.bounce = 0.06
	# Sills, tapered overhangs, upper cabin, roof.
	_hull(Vector3(1.64, 0.47, 3.48), Vector3(0, -0.135, S.OFFSET))
	_hull(Vector3(1.55, 0.405, 0.49), Vector3(0, -0.143, S.OFFSET - 1.97))
	_hull(Vector3(1.57, 0.54, 0.49), Vector3(0, -0.07, S.OFFSET + 1.97))
	_hull(Vector3(1.52, 0.24, 3.21), Vector3(0, 0.192, S.OFFSET + 0.12))
	_hull(Vector3(1.31, 0.44, 1.55), Vector3(0, 0.492, S.OFFSET + 0.29))
	_hull(Vector3(1.14, 0.09, 1.16), Vector3(0, 0.735, S.OFFSET + 0.34))
	for i in 4:
		wheels.append(Wheel.new(i))

func _hull(size: Vector3, pos: Vector3) -> void:
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	c.position = pos
	add_child(c)

func shift(direction: int) -> bool:
	# Do not engage an unsynchronised reverse against a moving output shaft.
	if power.gear==0 and direction<0 and (wheels[2].spin+wheels[3].spin)*S.RADIUS*.5 > 1.25:
		return false
	if power.shift(direction, clutch):
		changed_gear.emit()
		return true
	return false

func _contacts(state: PhysicsDirectBodyState3D) -> void:
	_cooldown -= state.step
	scrape = 0
	var best := 0.0
	var where := Vector3.ZERO
	var inward := Vector3.ZERO
	var pose := state.transform
	for i in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		var p := state.get_contact_local_position(i)
		var r := p - pose.origin
		var v := _last_velocity + _last_omega.cross(r) - state.get_contact_collider_velocity_at_position(i)
		var closing := -v.dot(normal)
		scrape = maxf(scrape, v.slide(normal).length())
		if closing < 1.05:
			continue
		var axis := r.cross(normal)
		var inv_mass := 1.0 / mass + axis.dot(state.inverse_inertia_tensor * axis)
		# Jolt handles the actual impulse and restitution. Estimate absorbed work once per zone.
		var impulse := state.get_contact_impulse(i).length()
		var energy := 0.5 * closing * maxf(impulse, closing / inv_mass)
		# Another dynamic body can move and rotate too. Estimate the
		# normal work of the pair, then allocate this body's share only.
		# Do not reapply an impulse. Jolt already solved the contact.
		var other := state.get_contact_collider_object(i) as RigidBody3D
		if other and not other.freeze:
			var center := other.global_transform * other.center_of_mass
			var lever := state.get_contact_collider_position(i) - center
			var other_axis := lever.cross(normal)
			var other_inv := 1.0 / other.mass + other_axis.dot(other.get_inverse_inertia_tensor() * other_axis)
			var pair_work := 0.5 * closing * closing / (inv_mass + other_inv)
			energy = pair_work * other.mass / (mass + other.mass)
		if energy > best:
			best = energy
			where = pose.affine_inverse() * p
			inward = pose.basis.inverse() * normal
	if best > 530 and (_cooldown <= 0 or damage.zone(where) != _last_zone):
		_last_zone = damage.strike(where, best)
		_cooldown = 0.14
		impact.emit(where, inward, best, _last_zone)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var start := Time.get_ticks_usec()
	var dt := state.step
	var v := state.linear_velocity
	var pose := state.transform
	var local_v := pose.basis.inverse() * v
	speed = Vector2(local_v.x, local_v.z).length()
	drift_angle = atan2(local_v.x, maxf(0.6, absf(local_v.z)))
	_contacts(state)
	_last_velocity = v
	_last_omega = state.angular_velocity
	# Steering column with a driver spring, viscous resistance and pneumatic trail.
	var target := steering * 0.556
	var effort := (target - rack) * (3100.0 if absf(steering) > 0.01 else 510.0)
	rack_speed += (effort + aligning - rack_speed * 117.0) * dt / 2.65
	rack_speed = clampf(rack_speed, -2.55, 2.55)
	rack = clampf(rack + rack_speed * dt, -0.57, 0.57)
	var space := get_world_3d().direct_space_state
	for w in wheels:
		w.toe = damage.alignment[w.id]
		w.condition = damage.suspension[w.id]
		w.probe(space, pose, v, state.angular_velocity, rack, dt)
		if w.landing > 0.9:
			damage.land(w.id, w.landing)
			touchdown.emit(w.id, w.landing)
	for w in wheels:
		var arb: float = S.ARB[w.axle] * (w.compression - wheels[w.id ^ 1].compression)
		w.prepare(dt, arb, brake, hand, abs_enabled)
	power.health = damage.engine
	power.prepare(dt, pedal, clutch)
	var h := dt / Wheel.SOLVER_STEPS
	var l := wheels[2]
	var r := wheels[3]
	for k in Wheel.SOLVER_STEPS:
		power.couple(h, l.spin, r.spin, l.friction, r.friction)
		wheels[0].integrate(h, 0)
		wheels[1].integrate(h, 0)
		l.integrate(h, power.rear_torque.x)
		r.integrate(h, power.rear_torque.y)
	aligning = 0
	for w in wheels:
		w.finish(dt)
		if not w.touching:
			continue
		var force := w.normal * w.vertical + w.forward * w.fx + w.right * w.fy
		state.apply_force(force, w.contact_point - pose.origin)
		if not w.axle:
			aligning += w.aligning
	# CdA ~0.62 m². No yaw or drift correction.
	state.apply_central_force(-0.5 * 1.225 * 0.62 * v.length() * v)
	tick_us = Time.get_ticks_usec() - start

func reposition(at: Vector3) -> void:
	# Position reset preserves permanent damage and separated parts.
	global_transform = Transform3D(Basis.IDENTITY,at)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	_last_omega = Vector3.ZERO
	_cooldown = 0
	_last_zone = ""
	power = Drivetrain.new()
	power.health = damage.engine
	if damage.engine<=0.08:
		power.running = false
		power.omega = 0
		power.rpm = 0
	for i in 4:
		wheels[i] = Wheel.new(i)
	steering = 0
	rack = 0
	rack_speed = 0
	aligning = 0
	pedal = 0
	brake = 0
	hand = 0
	clutch = 0
	speed = 0
	reset_physics_interpolation()
