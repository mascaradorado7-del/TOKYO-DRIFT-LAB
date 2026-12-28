extends Camera3D
const Car = preload("res://physics/vehicle.gd")
const NAMES := ["Órbita","Perseguição","Piloto","Capô","Roda","Aérea"]
var car: Car
var mode := 0
var yaw := -2.526
var elevation := .16
var distance := 6.73
var heading := Vector3.FORWARD
var original := true
var mobile := OS.has_feature("mobile")
var _initialized := false

func _ready() -> void:
	near = .038
	far = 620
	current = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func cycle() -> void:
	original = false
	mode = (mode+1)%NAMES.size()
	_initialized = false

func reset() -> void:
	mode = 0
	yaw = -2.526
	elevation = .16
	distance = 6.73
	original = true
	_initialized = false
	heading = Vector3.FORWARD

func orbit(delta: Vector2) -> void:
	original = false
	if mode!=0:
		yaw = 0
		mode = 0
	yaw -= .006*delta.x
	elevation = clampf(elevation+delta.y*.004,-.055,1.44)

func zoom(amount: float) -> void:
	original = false
	mode = 0
	distance = clampf(distance+amount,2.9,11.0)

func _process(dt: float) -> void:
	if not is_instance_valid(car):
		return
	var pose := car.get_global_transform_interpolated()
	var forward := -pose.basis.z
	var flat := Vector3(forward.x,0,forward.z).normalized()
	if flat.length_squared()>.8:
		if not _initialized or heading.dot(flat)<-.85:
			heading = flat
		else:
			heading = heading.slerp(flat,1-exp(-7.3*dt)).normalized()
	_initialized = true
	if original and car.speed>0.75:
		mode = 1
		original = false
	var at := pose.origin
	var next: Vector3
	var aim: Vector3
	match mode:
		0:
			fov = 33 if mobile else 28.0
			next = at + Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))*distance
			aim = at + Vector3.UP*(.008 if not mobile else -.32)
			var screen_right := (aim-next).normalized().cross(Vector3.UP).normalized()
			var offset := screen_right*(.405 if not mobile else .195)
			aim += offset
			next += offset
		1:
			fov = 54 + minf(4,car.speed*.08)
			next = at - heading*5.98 + Vector3.UP*2.03
			aim = at + heading*3.2 + Vector3.UP*.54
		2:
			fov = 74
			global_transform = pose.translated_local(Vector3(.36,.561,.347))
			rotate_object_local(Vector3.RIGHT,-.1)
			return
		3:
			fov = 62
			global_transform = pose.translated_local(Vector3(0,.419,-.89))
			rotate_object_local(Vector3.RIGHT,-.08)
			return
		4:
			fov = 60
			next = pose*Vector3(1.26,.14,.016)
			aim = pose*Vector3(.735,-.155,-1.22)
		5:
			fov = 55
			next = at + Vector3(0,17,1)
			aim = at + Vector3(0,0,-2)
	next.y = maxf(next.y,.16)
	if mode in [0,1,5]:
		var ray := PhysicsRayQueryParameters3D.create(at,next,1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			next = hit.position+hit.normal*.16
	global_position = next
	if next.distance_squared_to(aim)>.01:
		look_at(aim)
