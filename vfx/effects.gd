## Fixed population pools; world-space skid ribbons, vapour, sparks and splinters.
extends Node3D
const Car = preload("res://physics/vehicle.gd")
const Crash = preload("res://damage/crumple.gd")
var car: Car
var rng := RandomNumberGenerator.new()
var cloud: MultiMesh
var solids: MultiMesh
var stripes: MultiMesh
var particles: Array[Particle] = []
var cursor := 0
var marks := 0
var collisions_only:=false:
	set(value):
		collisions_only=value
		if value:
			clear_trails()
			marks=0
			if stripes:stripes.visible_instance_count=0
			if cloud:cloud.visible_instance_count=0
			for i in range(particles.size()-1,-1,-1):
				if not particles[i].solid:particles.remove_at(i)
var live := 0
var limit := 160:
	set(value):
		limit = clampi(value,0,160)
		if particles.size()>limit:
			particles.resize(limit)
var last_marks := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var timers := [0.0,0.0,0.0,0.0]
var damage_timer := 0.0
var scrape_timer := 0.0

class Particle:
	var point: Vector3
	var velocity: Vector3
	var age: float
	var life: float
	var size: float
	var colour: Color
	var solid: bool

func _pool(mesh: Mesh, material: Material, amount: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.mesh = mesh
	pool.instance_count = amount
	pool.visible_instance_count = 0
	node.multimesh = pool
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return pool

func _ready() -> void:
	var soft := ShaderMaterial.new()
	soft.shader = preload("res://vfx/puff.gdshader")
	cloud = _pool(QuadMesh.new(),soft,160)
	var solid := StandardMaterial3D.new()
	solid.vertex_color_use_as_albedo = true
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solids = _pool(BoxMesh.new(),solid,160)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	stripes = _pool(QuadMesh.new(),paint,768)
	rng.randomize()

func bind(vehicle: Car, crash: Crash) -> void:
	car = vehicle
	car.impact.connect(_impact)
	crash.break_glass.connect(_shatter)
	crash.shed_part.connect(_shed)
	clear_trails()

func clear_trails() -> void:
	last_marks.fill(Vector3.ZERO)
	for i in 4:
		timers[i] = 0.0

func _emit(p: Vector3, v: Vector3, size: float, color: Color, life: float, solid := false) -> void:
	if limit <= 0:
		return
	var particle: Particle
	if particles.size() < limit:
		particle = Particle.new()
		particles.append(particle)
	else:
		particle = particles[cursor%limit]
		cursor += 1
	particle.point = p
	particle.velocity = v
	particle.size = size
	particle.colour = color
	particle.life = life
	particle.age = 0
	particle.solid = solid

func _scatter(p: Vector3, count: int, color: Color, size: float) -> void:
	for i in count:
		var kick := Vector3(rng.randf_range(-3,3),rng.randf_range(1,5),rng.randf_range(-3,3))
		_emit(p,kick+car.linear_velocity*.38,size*rng.randf_range(.39,1.36),color,rng.randf_range(.30,1.23),true)

func _impact(p: Vector3, _axis: Vector3, energy: float, _zone: String) -> void:
	_scatter(car.to_global(p),clampi(int(energy*.00035),2,34),Color("ffb94a"),.015)

func _shatter(p: Vector3) -> void:
	_scatter(car.to_global(p),25,Color("acccd2"),.032)

func _shed(p: Vector3) -> void:
	_scatter(car.to_global(p),13,Color("414950"),.046)

func _mark(i: int, p: Vector3, up: Vector3, intensity: float) -> void:
	var last: Vector3 = last_marks[i]
	if last==Vector3.ZERO or last.distance_to(p)>2.5:
		last_marks[i] = p
		return
	var gap := last.distance_to(p)
	if gap < 0.115:
		return
	var direction := (p-last).normalized()
	var across := direction.cross(up).normalized()
	var tr := Transform3D(Basis(across*.195,direction*(gap+.018),up),p.lerp(last,.5)+up*.009)
	var idx := marks%stripes.instance_count
	stripes.set_instance_transform(idx,tr)
	stripes.set_instance_color(idx,Color(.048,.054,.059,clampf(intensity*.59,.18,.73)))
	marks += 1
	stripes.visible_instance_count = mini(marks,stripes.instance_count)
	last_marks[i] = p

func _physics_process(dt: float) -> void:
	if not is_instance_valid(car):
		return
	for w in car.wheels:
		if collisions_only:break
		var i := w.id
		var heat := clampf((w.slip_work-900)/12500,0.0,1.0)
		var dust := w.surface=="gravel"
		if not w.touching or (heat<.07 and not dust):
			last_marks[i] = Vector3.ZERO
			continue
		if dust:
			heat = maxf(heat,smoothstep(.8,13,car.speed))
		elif w.surface=="dry":
			_mark(i,w.contact_point,w.normal,heat)
		timers[i] += dt*heat*(29 if limit>72 else 15)
		if timers[i]>=1.0:
			timers[i] -= 1
			var c := Color(.72,.59,.44,.64) if dust else Color(.92,.935,.95,.61)
			var v := Vector3(rng.randf_range(-.6,.6),rng.randf_range(.48,1.25),rng.randf_range(-.4,.4))
			_emit(w.contact_point+.09*w.normal,v+car.linear_velocity*.11,.56+.54*heat,c,rng.randf_range(.87,1.8))
	scrape_timer -= dt
	if car.scrape>1.7 and scrape_timer<0:
		scrape_timer=.075
		_scatter(car.global_position-Vector3.UP*.23,4,Color("ffbb55"),.012)
	damage_timer -= dt
	if not collisions_only and damage_timer<0 and car.damage.radiator<.72:
		var failure := 1.0-car.damage.radiator
		damage_timer = .083/maxf(.28,failure)
		var col := Color(.91,.943,.978,.57) if car.damage.engine>.46 else Color(.19,.22,.24,.63)
		_emit(car.to_global(Vector3(-.19,.27,-1.24)),Vector3(.15,1.07,0)+car.linear_velocity*.15,.59,col,1.49)

func _process(dt: float) -> void:
	var gas := 0
	var debris := 0
	for p in particles:
		if p.age>=p.life:
			continue
		p.age += dt
		var t := clampf(p.age/p.life,0,1)
		p.point += p.velocity*dt
		if p.solid:
			p.velocity.y -= 9.80665*dt
			if p.point.y<0:
				p.point.y = .006
				p.velocity.y = absf(p.velocity.y)*.36
			var b := Basis.from_euler(Vector3(t*7,p.life*14,t*19)).scaled_local(Vector3(.75,.34,2.1)*p.size)
			solids.set_instance_transform(debris,Transform3D(b,p.point))
			solids.set_instance_color(debris,p.colour)
			debris += 1
		else:
			var c := p.colour
			c.a *= 1-t
			var size := p.size*(.56+t*2.5)
			cloud.set_instance_color(gas,c)
			cloud.set_instance_transform(gas,Transform3D(Basis.from_scale(Vector3.ONE*size),p.point))
			gas += 1
	cloud.visible_instance_count = gas
	solids.visible_instance_count = debris
	live = gas+debris
