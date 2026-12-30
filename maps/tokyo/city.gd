extends Node3D
const Plan=preload("res://maps/tokyo/plan.gd")
const Retail=preload("res://maps/tokyo/retail_display.gd")
const Storefront=preload("res://maps/tokyo/storefront.gd")
const BLOCKS="res://maps/tokyo/blocks.dat"
const SHADOW_REACH:=[0.,72.,95.]
var plan := Plan.new()
var render := true
var quality := 1
var basic:=false
var _clouds:=0.
var retail:Retail
var fronts:={}
var door_state:=0
var terrain := StaticBody3D.new()
var supports:=StaticBody3D.new()
var _shape_cache:={}
var gravel := StaticBody3D.new()
var active := {}
var _box := BoxMesh.new()
var _blocks: FileAccess
var _last := Vector3.INF
var _prefix := []
const CELL:=112.
var _cells:={}
var _resident:={}
var _pending := []
const LOAD_PER_FRAME:=2
const CACHE_LIMIT:=8
var _recent:={}
var architecture := ShaderMaterial.new()
var ground := ShaderMaterial.new()
var sun: DirectionalLight3D
var environment := Environment.new()
var sky := ProceduralSkyMaterial.new()
var mirror: SubViewport
var reflected: Camera3D
var rain: GPUParticles3D
var daylight := 0.0
var wetness := 0.0
var weather := 0.0
var elapsed := 0.0
var roof:=Image.create(1024,1024,false,Image.FORMAT_R8)
var roof_height:ImageTexture
var sheltered:=false
var _roof_sensor:=Vector3.INF
var hours := 20.5
var _world: WorldEnvironment

func _ready() -> void:
	terrain.name="Cidade"
	terrain.set_meta("surface","dry")
	gravel.name="Cascalho"
	gravel.set_meta("surface","gravel")
	_collision([0,-.25,0,1024,.5,1024,0,0,"dry"])
	for dims in plan.boxes:
		_collision(dims)
		if dims[1]>2.4 and dims[4]<=2.0 and minf(dims[3],dims[5])>3. and absf(dims[6])<.01 and absf(dims[7])<.01:
			var covered:=Rect2i(roundi(dims[0]-dims[3]*.5)+512,roundi(dims[2]-dims[5]*.5)+512,roundi(dims[3]),roundi(dims[5]))
			roof.fill_rect(covered.intersection(Rect2i(0,0,1024,1024)),Color(minf(1.,(dims[1]+dims[4]*.5)/32.),0,0))
	# Assemble once before entering the space, so registering many supports
	# does not rebuild the static Jolt body for every identical pole.
	terrain.set_meta("roof",roof)
	add_child(terrain)
	add_child(gravel)
	supports.name="Postes"
	add_child(supports)
	_shape_cache.clear()
	if render:
		roof_height=ImageTexture.create_from_image(roof)
		retail=Retail.new()
		add_child(retail)
		retail.configure(plan)
		_visuals()
	# Obstacles in the terminal, plus two residential speed tables.
	_ribbon(146,246,10,16,2.5,true)
	for i in 8:
		_ribbon(175+(.78 if i%2 else -.78),263-4*i,1.18,1.25,.048+.006*i,false)
	if render:_flush_bumps()
	for z in [-182,-156]:
		_ribbon(224,z,11.7,2.6,.086,false)
	if render:_flush_bumps()
	for key in plan.addresses:
		if plan.addresses[key].kind!="clothes":continue
		var front:=Storefront.new()
		front.name="Vitrine_"+key
		front.position=plan.addresses[key].pos
		add_child(front)
		front.build(render)
		front.basic_lighting(basic)
		fronts[key]=front
	if render:
		stream(Vector3(0,0,-112),true)
		climate(hours,0,0,0,0)

func entrances(dt:float,business:bool,shops:Dictionary,remote:=-1)->void:
	door_state=0
	var shift:=0
	for key in fronts:
		var f:Storefront=fronts[key]
		var visiting:bool=shops.has(key) and not shops[key].active.is_empty()
		var replica:=((remote>>shift)&255)/255. if remote>=0 else -1.
		f.advance(dt,business,visiting,replica)
		if shops.has(key):shops[key].entry_clear=f.level>=.55
		door_state|=roundi(255.*f.level)<<shift
		shift+=8

func _collision(b: Array) -> void:
	var body := gravel if b[8]=="gravel" else supports if b[8]=="support" else terrain
	var idx := body.create_shape_owner(body)
	var dims:=Vector3(b[3],b[4],b[5])
	var shape:BoxShape3D=_shape_cache.get(dims)
	if not shape:
		shape=BoxShape3D.new()
		shape.size=dims
		_shape_cache[dims]=shape
	body.shape_owner_add_shape(idx,shape)
	body.shape_owner_set_transform(idx,Transform3D(Basis(Vector3.UP,b[6])*Basis(Vector3.BACK,b[7]),Vector3(b[0],b[1],b[2])))

# Beyond the playable grid the skyline never needs near detail.
# Aggregate neighbouring leaves without losing facade attributes.
const WORLD_HALF:=512.
const SKY_GROUP:=3
func _visuals() -> void:
	_blocks=FileAccess.open(BLOCKS,FileAccess.READ)
	architecture.shader=load("res://maps/tokyo/facade.gdshader")
	architecture.set_shader_parameter("atlas",load("res://maps/tokyo/signs.png"))
	_box.material=architecture
	_box.size=Vector3.ONE
	ground.shader=load("res://maps/tokyo/avenue.gdshader")
	ground.set_shader_parameter("roof_height",roof_height)
	var street:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1024,1024)
	street.mesh=plane
	street.material_override=ground
	street.layers=2
	street.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(street)
	var sea:=MeshInstance3D.new()
	var water:=PlaneMesh.new()
	water.size=Vector2(2300,2300)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("203553")
	mat.roughness=.18
	mat.metallic=.4
	water.material=mat
	sea.mesh=water
	sea.position.y=-1.7
	sea.layers=2
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var horizon:={}
	for chunk in plan.blocks:
		var center:=(Vector2(chunk[0],chunk[1])+Vector2(.5,.5))*CELL
		if chunk[2]==0 and maxf(absf(center.x),absf(center.y))>WORLD_HALF:
			var region:=Vector2i((center/(CELL*SKY_GROUP)).floor())
			if not horizon.has(region):horizon[region]=PackedFloat32Array()
			horizon[region].append_array(_read_data(chunk))
		elif chunk[2]==0:
			_load_chunk(chunk)
		else:
			_prefix.append(chunk)
			var key:=Vector2i(chunk[0],chunk[1])
			if not _cells.has(key):_cells[key]=[]
			_cells[key].append(chunk)
	for region in horizon:
		var skyline:=MultiMeshInstance3D.new()
		skyline.name="Horizonte_%d_%d"%[region.x,region.y]
		skyline.multimesh=_make_mesh(horizon[region])
		skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(skyline)
	_world=WorldEnvironment.new()
	sun=DirectionalLight3D.new()
	_world.environment=environment
	add_child(_world)
	environment.background_mode=Environment.BG_SKY
	environment.sky=Sky.new()
	environment.sky.sky_material=sky
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled=true
	environment.fog_sky_affect=.28
	environment.glow_enabled=true
	environment.glow_intensity=.95
	environment.glow_strength=1.06
	environment.glow_bloom=.05
	environment.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	add_child(sun)
	_setup_rain()
	quality_level(quality)

# Unit boxes, row-major Transform3D + color + shader data.
# Keep the bounds in batch space so all cameras can cull independently.
const STRIDE:=20
static func _bounds(data:PackedFloat32Array)->AABB:
	var low:=Vector3.INF
	var high:=-Vector3.INF
	for i in range(0,data.size(),STRIDE):
		var center:=Vector3(data[i+3],data[i+7],data[i+11])
		var half:=Vector3(
			absf(data[i])+absf(data[i+1])+absf(data[i+2]),
			absf(data[i+4])+absf(data[i+5])+absf(data[i+6]),
			absf(data[i+8])+absf(data[i+9])+absf(data[i+10]))*.5
		low=low.min(center-half)
		high=high.max(center+half)
	return AABB(low,high-low).grow(.01)

func _read_mesh(c:Array)->MultiMesh:
	if _recent.has(c[3]):
		var cached:MultiMesh=_recent[c[3]]
		_recent.erase(c[3])
		return cached
	return _make_mesh(_read_data(c))

func _read_data(c:Array)->PackedFloat32Array:
	_blocks.seek(int(c[3]))
	return _blocks.get_buffer(int(c[4])*STRIDE*4).to_float32_array()

func _make_mesh(data:PackedFloat32Array)->MultiMesh:
	var model:=MultiMesh.new()
	model.transform_format=MultiMesh.TRANSFORM_3D
	model.use_colors=true
	model.use_custom_data=true
	model.mesh=_box
	model.instance_count=floori(float(data.size())/STRIDE)
	model.custom_aabb=_bounds(data)
	model.buffer=data
	return model

func _load_chunk(c: Array) -> void:
	var model:=_read_mesh(c)
	var batch:=MultiMeshInstance3D.new()
	batch.multimesh=model
	batch.name="Quadra_%d_%d_%d"%[c[0],c[1],c[2]]
	if c[2]>0:
		active[c[3]]=batch
		_resident[c[3]]=c
	if c[2]==2:
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

# Distance from cell center in metres, per quality. Keep loaded data
# around longer than the visible range to avoid reloading at the edge.
const PRIMARY_RADIUS:=[154.,221.,302.]
const DETAIL_RADIUS:=[84.,127.,164.]
const KEEP_MARGIN:=44.
const DRAW_MARGIN:=34.
const CHECK_STEP:=16.

func stream(p: Vector3, immediate:=false) -> void:
	if not render:
		return
	if immediate or _last.distance_to(p)>CHECK_STEP:
		_last=p
		_pending.clear()
		var reach:=maxf(PRIMARY_RADIUS[quality],DETAIL_RADIUS[quality])
		# Include former residents for eviction, even after a teleport.
		var candidates:=_resident.duplicate()
		for x in range(floori((p.x-reach)/CELL),floori((p.x+reach)/CELL)+1):
			for z in range(floori((p.z-reach)/CELL),floori((p.z+reach)/CELL)+1):
				for c in _cells.get(Vector2i(x,z),[]):
					candidates[c[3]]=c
		for c in candidates.values():
			var dist:=Vector2((c[0]+.5)*CELL-p.x,(c[1]+.5)*CELL-p.z).length()
			var radius: float=PRIMARY_RADIUS[quality] if c[2]==1 else DETAIL_RADIUS[quality]
			if active.has(c[3]):
				var node:MultiMeshInstance3D=active[c[3]]
				node.visible=dist<=radius+(DRAW_MARGIN if node.visible else 0.)
			if dist>radius+KEEP_MARGIN and active.has(c[3]):
				if CACHE_LIMIT>0:
					if _recent.size()>=CACHE_LIMIT:_recent.erase(_recent.keys()[0])
					_recent[c[3]]=active[c[3]].multimesh
				active[c[3]].queue_free()
				active.erase(c[3])
				_resident.erase(c[3])
			if dist<=radius and not active.has(c[3]):
				_pending.append([dist,c])
		_pending.sort_custom(func(a,b):return a[0]>b[0])
	for i in (_pending.size() if immediate else mini(_pending.size(),LOAD_PER_FRAME)):
		_load_chunk(_pending.pop_back()[1])

func quality_level(q: int) -> void:
	basic=q==3
	quality=0 if basic else clampi(q,0,2)
	if not render:return
	_last=Vector3.INF
	retail.level(quality)
	for f in fronts.values():f.basic_lighting(basic)
	for m in [ground,architecture]:m.set_shader_parameter("basic",basic)
	_roof_sensor=Vector3.INF
	environment.fog_enabled=not basic
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR if basic else Environment.TONE_MAPPER_FILMIC
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if basic else Environment.REFLECTION_SOURCE_SKY
	environment.background_mode=Environment.BG_COLOR if basic else Environment.BG_SKY
	environment.background_color=Color("b4c4d4")
	climate(hours,wetness,weather,_clouds,elapsed)
	sun.shadow_enabled=quality>0
	if quality>0:sun.directional_shadow_max_distance=SHADOW_REACH[quality]
	environment.glow_enabled=quality>0
	if quality==2 and not mirror and DisplayServer.get_name()!="headless":
		mirror=SubViewport.new()
		mirror.size=Vector2i(640,360)
		mirror.transparent_bg=false
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(mirror)
		reflected=Camera3D.new()
		reflected.cull_mask=1
		reflected.far=230
		reflected.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		mirror.add_child(reflected)
		ground.set_shader_parameter("mirror",mirror.get_texture())
	if mirror:
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	ground.set_shader_parameter("reflect",false)

func follow_camera(cam: Camera3D) -> void:
	if not render:return
	stream(cam.global_position)
	retail.follow(cam.global_position)
	rain.global_position=cam.global_position
	if not _roof_sensor.is_finite() or _roof_sensor.distance_squared_to(cam.global_position)>.135:
		_roof_sensor=cam.global_position
		sheltered=under_roof(_roof_sensor)
		rain.visible=not basic and not sheltered
		rain.emitting=rain.visible and weather>.01
	if mirror:
		var on:=quality==2 and cam.position.y<65 and cam.position.y>0
		ground.set_shader_parameter("reflect",on)
		if on:
			var v:=get_viewport().get_visible_rect().size
			mirror.size=Vector2i(640,roundi(640*v.y/v.x))
			var t:=cam.global_transform
			var flip:=Vector3(1,-1,1)
			reflected.global_transform=Transform3D(Basis(-t.basis.x*flip,t.basis.y*flip,t.basis.z*flip),t.origin*flip)
			reflected.fov=cam.fov
			mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

func under_roof(at:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(at,at+Vector3.UP*40.,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider==terrain

func climate(hour: float, wet: float, rain_rate: float, clouds: float, seconds: float) -> void:
	hours=hour
	wetness=clampf(wet,0,1)
	weather=rain_rate
	_clouds=clouds
	elapsed=seconds
	terrain.set_meta("surface","wet" if wetness>=.43 else "dry")
	daylight=smoothstep(-.14,.26,-cos(hour*PI/12))
	if not render:return
	rain.visible=not basic and not sheltered
	rain.emitting=rain.visible and rain_rate>.01
	rain.amount_ratio=0. if basic else rain_rate*[.32,.62,1.0][quality]
	for m in [architecture,ground]:
		m.set_shader_parameter("day",1. if basic else daylight)
		m.set_shader_parameter("wet",0. if basic else wetness)
		m.set_shader_parameter("clock",seconds)
	if basic:
		environment.ambient_light_color=Color.WHITE
		environment.ambient_light_energy=.57
		sun.rotation_degrees=Vector3(-55.,40.,0.)
		sun.light_color=Color.WHITE
		sun.light_energy=.87
		return
	var dusk:=(1-absf(2*daylight-1))*(1-clouds*.5)
	var dark:=Color("11132d")
	var night:=Color("313866")
	var noon:=Color("6bc2fc").lerp(Color("818998"),clouds)
	var horizon:=night.lerp(Color("deebff").lerp(Color("99abc0"),clouds),daylight).lerp(Color("fd937b"),dusk*.81)
	sky.sky_top_color=dark.lerp(noon,daylight)
	sky.sky_horizon_color=horizon
	sky.ground_horizon_color=horizon
	sky.ground_bottom_color=Color("10172b").lerp(Color("657282"),daylight)
	environment.ambient_light_color=Color("9eb4f3").lerp(Color("e3efff"),daylight)
	environment.ambient_light_energy=.47+daylight*.33
	environment.fog_light_color=horizon
	environment.fog_density=.0021-.0012*daylight+rain_rate*.0046
	sun.rotation_degrees=Vector3(-19-48*daylight,35+hour*9,0)
	sun.light_color=Color("a9caff").lerp(Color("fff4d8"),daylight).lerp(Color("ff975c"),dusk)
	sun.light_energy=.31+daylight*1.19*(1-.62*clouds)

func _setup_rain() -> void:
	rain=GPUParticles3D.new()
	rain.amount=4200
	rain.emitting=false
	rain.lifetime=1.03
	rain.preprocess=1
	rain.visibility_aabb=AABB(Vector3(-20,-16,-20),Vector3(40,41,40))
	var p:=ParticleProcessMaterial.new()
	p.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(16,1,16)
	p.emission_shape_offset=Vector3(0,11,0)
	p.direction=Vector3(-.07,-1,.025)
	p.spread=2
	p.initial_velocity_min=18
	p.initial_velocity_max=24
	p.gravity=Vector3(0,-7,0)
	rain.process_material=p
	var drop:=BoxMesh.new()
	drop.size=Vector3(.009,.26,.009)
	var m:=ShaderMaterial.new()
	m.shader=load("res://maps/tokyo/rain.gdshader")
	m.set_shader_parameter("roof_height",roof_height)
	drop.material=m
	rain.draw_pass_1=drop
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.layers=2
	add_child(rain)
func _ribbon(x: float, z: float, width: float, length_m: float, height: float, ramp: bool) -> void:
	# Use the same triangles for the tyre rays and the visible test profile.
	var vertices := PackedVector3Array()
	var prev := Vector3(x, 0, z)
	var half := Vector3.RIGHT * width * 0.5
	for i in range(1,22):
		var t := i / 20.0
		var y := (t*t if ramp else 0.5 - 0.5*cos(TAU*t)) * height
		var next := Vector3(x, y, z - length_m*t)
		if i == 21:
			if not ramp:
				break
			next = Vector3(x,0,z-length_m)
		vertices.append_array([prev-half,next-half,next+half,prev-half,next+half,prev+half])
		if ramp:
			for side: int in [-1,1]:
				var a := prev + half * side
				var b := next + half * side
				var c := Vector3(a.x,0,a.z)
				var d := Vector3(b.x,0,b.z)
				if i < 21:
					if i > 1:
						vertices.append_array([a,b,c])
					vertices.append_array([c,b,d])
		prev = next
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = ConcavePolygonShape3D.new()
	collider.shape.backface_collision = true
	collider.shape.set_faces(vertices)
	body.add_child(collider)
	add_child(body)
	if render:
		if ramp:_draw_profile(vertices,true)
		else:_bumps.append_array(vertices)

var _bumps:=PackedVector3Array()
func _flush_bumps()->void:
	_draw_profile(_bumps,false)
	_bumps.clear()

func _draw_profile(vertices:PackedVector3Array,ramp:bool)->void:
	var mesh := MeshInstance3D.new()
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in vertices:
		builder.add_vertex(pt)
	builder.generate_normals()
	mesh.mesh = builder.commit()
	var rubber:=StandardMaterial3D.new()
	rubber.albedo_color=Color("606674") if ramp else Color("ffae30")
	rubber.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=rubber
	add_child(mesh)
