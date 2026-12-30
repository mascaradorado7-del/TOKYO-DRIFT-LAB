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
var daylight:=1.
var _time:=0.
var _first_mark:=0
var _next_fade:=0.
var _birth:=PackedFloat32Array()
var _opacity:=PackedFloat32Array()
const ROAD_PRINT:=Color(.048,.054,.059)
const MARKS:=768
var collisions_only:=false:
	set(value):
		collisions_only=value
		if value:
			clear_trails()
			marks=0
			_first_mark=0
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
	var shear:Vector2
	var texture_phase:float

func _pool(mesh: Mesh, material: Material, amount: int, custom:=false) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.use_custom_data=custom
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
	# One seamless noise tile for every puff. No texture work per frame.
	var noise:=FastNoiseLite.new()
	noise.seed=1297
	noise.frequency=.061
	noise.fractal_octaves=4
	var field:=noise.get_seamless_image(128,128,false,false,.18)
	field.generate_mipmaps()
	soft.set_shader_parameter("turbulence",ImageTexture.create_from_image(field))
	soft.render_priority=2
	cloud = _pool(QuadMesh.new(),soft,160,true)
	var solid := StandardMaterial3D.new()
	solid.vertex_color_use_as_albedo = true
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solids = _pool(BoxMesh.new(),solid,160)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://vfx/tyre_strip.gdshader")
	paint.render_priority=-4
	stripes = _pool(QuadMesh.new(),paint,MARKS)
	_birth.resize(MARKS)
	_opacity.resize(MARKS)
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

func _emit(p: Vector3, v: Vector3, size: float, color: Color, life: float, solid := false, shear:=Vector2.ZERO) -> void:
	if limit <= 0:
		return
	var particle: Particle
	if particles.size() < limit:
		particle = Particle.new()
		particles.append(particle)
	else:
		# Prefer an expired slot. Dense smoke must never erase fresh impact
		# fragments, which share this fixed-size pool.
		var best:=-1
		var age:=-1.
		for k in limit:
			var j:=(cursor+k)%limit
			var other:=particles[j]
			if other.age>=other.life:
				best=j
				break
			if other.solid:continue
			var progress:=other.age/other.life
			if progress>age:
				age=progress
				best=j
		if best<0:
			if not solid:return
			best=cursor%limit
		particle=particles[best]
		cursor=(best+1)%limit
	particle.point = p
	particle.velocity = v
	particle.size = size
	particle.colour = color
	particle.life = life
	particle.age = 0
	particle.solid = solid
	particle.shear=shear
	particle.texture_phase=fposmod(p.z*.531+p.x*.71+life*3.22,1.)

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
	var tr := Transform3D(Basis(across*.205,direction*(gap+.001),up),p.lerp(last,.5)+up*.009)
	var idx := marks%stripes.instance_count
	stripes.set_instance_transform(idx,tr)
	_birth[idx]=_time
	_opacity[idx]=clampf(intensity*.58,.13,.61)
	stripes.set_instance_color(idx,Color(ROAD_PRINT,_opacity[idx]))
	marks += 1
	stripes.visible_instance_count = mini(marks,stripes.instance_count)
	last_marks[i] = p

# Age the tail of the ring both by time and by remaining capacity. The
# latter keeps a continuous drift from deleting fully dark stripes at once.
func _retire_marks()->void:
	if marks==0 or _time<_next_fade:return
	_next_fade=_time+.066
	_first_mark=maxi(_first_mark,marks-MARKS)
	for i in range(_first_mark,marks):
		var j:=i%MARKS
		var fade:=maxf(smoothstep(11.,16.,_time-_birth[j]),smoothstep(620.,767.,float(marks-i)))
		if fade<=0.:break
		stripes.set_instance_color(j,Color(ROAD_PRINT,_opacity[j]*(1.-fade)))
		if fade>=1.:_first_mark=i+1
	if _first_mark==marks:
		_first_mark=0
		marks=0
		stripes.visible_instance_count=0

func _physics_process(dt: float) -> void:
	_time+=dt
	_retire_marks()
	_advance(dt)
	if not is_instance_valid(car):
		return
	for w in car.wheels:
		if collisions_only:break
		var i := w.id
		var dust:=w.surface=="gravel"
		var spray:=w.surface=="wet"
		var heat:=smoothstep(800.,13800.,w.slip_work)
		if dust:heat=maxf(heat,smoothstep(.8,13.,car.speed))
		if not w.touching or heat<.025:
			last_marks[i]=Vector3.ZERO
			timers[i]=0.
			continue
		if not dust and not spray:_mark(i,w.contact_point,w.normal,heat)
		else:last_marks[i]=Vector3.ZERO
		var motion:=car.linear_velocity+car.angular_velocity.cross(w.contact_point-car.position)
		var speed:=motion.length()
		var reduced:=limit<=72
		var hz:=lerpf(9.,clampf(11.+speed*2.98,24.,63.),smoothstep(.03,.8,heat))
		if reduced:hz*=.49
		timers[i]+=dt*hz
		if timers[i]<1.:continue
		timers[i]-=1.
		var shade:=Color(.61,.69,.83).lerp(Color(.91,.92,.94),daylight)
		if dust:shade=Color(.69,.58,.45)
		if spray:shade=Color(.54,.68,.79)
		shade.a=lerpf(.035,.32,heat)*(.69 if spray else 1.)
		var drift:=Vector3(rng.randf_range(-.43,.43),rng.randf_range(.44,1.08),rng.randf_range(-.43,.43))
		var life:=rng.randf_range(.75,1.13)*(.66 if spray else 1.)
		var size:=lerpf(.54,1.03,heat)*rng.randf_range(.87,1.19)
		if reduced:size*=1.16
		var swept:=Vector2(motion.x,motion.z).limit_length(hz*1.65)/hz
		_emit(w.contact_point+w.normal*.113,drift+motion*.095,size,shade,life,false,swept)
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

# Integrate once per physics tick, including when several ticks share the
# same rendered frame. The renderer only streams the latest particle states.
func _advance(dt:float)->void:
	for p in particles:
		if p.age>=p.life:
			continue
		p.age += dt
		p.point += p.velocity*dt
		if p.solid:
			p.velocity.y -= 9.80665*dt
			if p.point.y<0:
				p.point.y = .006
				p.velocity.y = absf(p.velocity.y)*.36

func _process(_dt: float) -> void:
	var gas:=0
	var debris:=0
	for p in particles:
		if p.age>=p.life:continue
		var t:=clampf(p.age/p.life,0,1)
		if p.solid:
			var b := Basis.from_euler(Vector3(t*7,p.life*14,t*19)).scaled_local(Vector3(.75,.34,2.1)*p.size)
			solids.set_instance_transform(debris,Transform3D(b,p.point))
			solids.set_instance_color(debris,p.colour)
			debris += 1
		else:
			var c := p.colour
			c.a*=1.-smoothstep(.06,1.,t)
			var size:=p.size*(.89+t*1.76)
			cloud.set_instance_custom_data(gas,Color(.113+p.age*p.velocity.y,p.texture_phase,.5+.25*p.shear.x,.5+.25*p.shear.y))
			cloud.set_instance_color(gas,c)
			cloud.set_instance_transform(gas,Transform3D(Basis.from_scale(Vector3.ONE*size),p.point))
			gas += 1
	cloud.visible_instance_count = gas
	solids.visible_instance_count = debris
	live = gas+debris
