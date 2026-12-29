## Hybrid damage. Contact resolution stays with Jolt; mesh edits occur only on impact.
extends Node
const Car = preload("res://physics/vehicle.gd")
const Rig = preload("res://vehicles/silvia_s15/rig.gd")
const PANELS := ["FrontBumper","RearBumper","Hood","Trunk","FenderL","FenderR",
	"DoorL","DoorR","QuarterL","QuarterR","LampL","LampR","TailL","TailR","Roof","RockerL","RockerR","BeltL","BeltR"]
signal break_glass(local_position: Vector3)
signal shed_part(local_position: Vector3)
var level := 2
var rig: Rig
var car: Car
var debris: Array[RigidBody3D] = []
var cracks: MeshInstance3D
var bent_vertices := 0
var glass_broken := false
var damaged_pane := ""
var broken_panes: Array[String] = []
var _rest := {}
var _recoils := {}
var _jobs: Array = []
var _rng := RandomNumberGenerator.new()

func bind(vehicle: Car, visual: Rig) -> void:
	car = vehicle
	rig = visual
	_rng.seed = 1599
	car.impact.connect(enqueue)
	for id in PANELS:
		_rest[id] = rig.body.get_node(id).position

func enqueue(p: Vector3, inward: Vector3, energy: float, zone: String) -> void:
	if not level:
		return
	_jobs.append([p,inward,energy,zone])

func _process(dt: float) -> void:
	if not _jobs.is_empty():
		var values: Array = _jobs.pop_front()
		apply_hit.callv(values)
	for id in _recoils.keys():
		var entry: Array = _recoils[id]
		entry[0] += dt
		var node := rig.body.get_node_or_null(id) as Node3D
		if is_instance_valid(node):
			node.position = _rest[id]+entry[1]*cos(28.0*entry[0])*exp(-13.0*entry[0])
		if entry[0] > 0.45:
			if is_instance_valid(node):
				node.position = _rest[id]
			_recoils.erase(id)

func apply_hit(p: Vector3, inward: Vector3, energy: float, zone: String) -> void:
	var nose := zone == "nose"
	var profile := 1.0 if nose or zone=="tail" else 0.62
	var depth := minf(0.56, maxf(energy-1400.0,0) / 165000.0)*profile
	var radius := clampf(0.47+sqrt(energy)/312,0.55,1.68)
	var elastic := minf(0.065,sqrt(energy)*0.00043)
	var count := 0
	for id in PANELS:
		var panel := rig.body.get_node_or_null(id) as Node3D
		if not panel:
			continue
		var child := panel.get_node(id+"Mesh") as MeshInstance3D
		if not child.visible:continue
		var relative := rig.body.transform * panel.transform * child.transform
		var bounds := relative * child.get_aabb()
		if not bounds.grow(radius).has_point(p):
			continue
		if level == 1 and count >= 3:
			break
		_recoils[id] = [0.0, inward*elastic]
		if depth>0:
			count += 1
			_deform(child,relative,p,inward,depth,radius)
	if car.damage.glass < 0.96:
		var pane := "Windshield"
		match zone:
			"tail": pane = "Backlight"
			"left": pane = "GlassL"
			"right": pane = "GlassR"
		if pane not in broken_panes:
			if car.damage.glass <= 0.12 and (not glass_broken or energy>18500):
				_shatter(pane)
			elif not is_instance_valid(cracks):
				_crack(p,pane)
	if level == 2:
		var total: float = car.damage.zones[zone]
		if nose and total > 52000:
			_detach("FrontBumper",Vector3(1.54,.36,.25),p,inward)
		elif zone=="tail" and total > 50000:
			_detach("RearBumper",Vector3(1.54,.34,.23),p,inward)
		elif zone in ["left","right"]:
			var suffix := "L" if zone=="left" else "R"
			if total>14000:
				_detach("Door"+suffix+"/Mirror"+suffix,Vector3(.22,.12,.13),p,inward)
			if total>81000:
				_detach("Door"+suffix,Vector3(.15,.62,1.23),p,inward)
		if nose and total>122000:
			_detach("Hood",Vector3(1.11,.08,1.17),p,inward)

func _deform(obj: MeshInstance3D, frame: Transform3D, hit: Vector3, axis: Vector3, depth: float, radius: float) -> void:
	var old := obj.mesh
	var mesh := ArrayMesh.new()
	var inv := frame.affine_inverse()
	var changed := false
	for s in old.get_surface_count():
		var arrays := old.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in points.size():
			var at := frame * points[j]
			var rr := at.distance_squared_to(hit) / (radius*radius)
			if rr >= 1.0:
				continue
			var falloff := (1.0-rr)*(1.0-rr)
			var crease := sin(at.dot(Vector3(19.0,34.0,11.0))) * sin(at.dot(Vector3(13.0,21.0,9.0)))
			var displacement := axis*(1.0+0.21*crease)+Vector3.UP*(0.20+0.21*crease)
			points[j] = inv * (at + displacement * depth * falloff)
			bent_vertices += 1
			changed = true
		arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(s,old.surface_get_material(s))
	if changed:
		obj.mesh = mesh

func _detach(path: String, size: Vector3, hit: Vector3, axis: Vector3) -> void:
	var piece := rig.body.get_node_or_null(path) as Node3D
	if not piece:
		return
	car.damage.lost.append(piece.name)
	var loose := RigidBody3D.new()
	loose.mass = 1.2 if size.x < 0.3 else 9.0
	loose.collision_layer = 4
	loose.collision_mask = 1
	loose.continuous_cd = true
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = size
	loose.add_child(box)
	var center := Vector3.ZERO
	for obj in piece.get_children():
		if obj is MeshInstance3D:
			center = obj.transform * obj.get_aabb().get_center()
	var target := piece.global_transform.translated_local(center)
	car.get_parent().add_child(loose)
	loose.global_transform = target
	piece.reparent(loose,true)
	piece.visible = true
	loose.linear_velocity = car.linear_velocity+car.global_basis*(axis*1.5+Vector3.UP*2.2)
	loose.angular_velocity = Vector3(2.1,1.7,-1.8)
	loose.reset_physics_interpolation()
	debris.append(loose)
	shed_part.emit(hit)

func _screen(uv: Vector2, pane: String) -> Vector3:
	var u := clampf(uv.x,-0.96,0.96)
	var t := clampf(uv.y,0.05,0.94)
	if pane=="Backlight":
		return Vector3(u*lerpf(.718,.577,t),lerpf(.843-.007*u*u,1.204-.033*u*u,t)+.029*sin(t*PI)+.006,
			lerpf(1.536-.21*u*u,.876-.038*u*u,t)+.013*sin(t*PI)+.005)
	if pane in ["GlassL","GlassR"]:
		var q := (u+1)*.3485
		var x := .762-.152*t+.012*sin(t*PI)+.006
		return Vector3(-x if pane=="GlassL" else x,lerpf(.805+.024*q,1.176-.023*q+.069*sin(PI*q),t),
			lerpf(-.768+.656*t,1.268-.467*t,q))
	return Vector3(u*lerpf(.753,.604,t),lerpf(.812-.009*u*u,1.234-.034*u*u,t)+.035*sin(t*PI)+.004,
		lerpf(-.872+.094*u*u,-.203+.062*u*u,t)-.033*sin(t*PI)-.006)

func _crack(hit: Vector3, pane: String) -> void:
	var window := rig.body.find_child(pane,true,false)
	if not is_instance_valid(window):
		return
	damaged_pane = pane
	var lines := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("c4e1eb")
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	var center := Vector2(clampf(hit.z if pane in ["GlassL","GlassR"] else hit.x,-.55,.55),.37)
	for i in 13:
		var p := center
		var a := TAU * i/13.0
		var length := _rng.randf_range(.024,.088)
		for j in 7:
			var next := p + Vector2.from_angle(a+_rng.randf_range(-.32,.32))*length
			lines.surface_add_vertex(_screen(p,pane))
			lines.surface_add_vertex(_screen(next,pane))
			p = next
	lines.surface_end()
	cracks = MeshInstance3D.new()
	cracks.mesh = lines
	window.add_child(cracks)
	# Side glass inherits the door pivot. Points above use body coordinates.
	cracks.global_transform = rig.body.global_transform

func _shatter(pane: String) -> void:
	var window := rig.body.find_child(pane,true,false)
	if not is_instance_valid(window):
		return
	window.visible = false
	glass_broken = true
	car.damage.lost.append(pane)
	broken_panes.append(pane)
	if pane == damaged_pane and is_instance_valid(cracks):
		cracks.queue_free()
	break_glass.emit(rig.body.transform*_screen(Vector2(0,.5),pane))

func _exit_tree() -> void:
	for part in debris:
		if is_instance_valid(part) and not part.is_queued_for_deletion():
			part.queue_free()
