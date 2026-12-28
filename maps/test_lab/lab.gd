extends Node3D
const STATIONS := [
	["Aceleração", 0.0, 199.0, "Reta de 400 m"],
	["Frenagem", 0.0, 90.0, "Freie na faixa laranja"],
	["Suspensão", -33.0, 91.0, "Ondulações alternadas"],
	["Curvas", 182.0, 94.0, "Raio de 46 m"],
	["Derrapagem", -97.0, -109.0, "Círculo de 54 m"],
	["Rampa", -68.0, 69.0, "Aproxime-se em linha reta"],
	["Colisão", 82.0, -47.0, "Barreira a 83 m"],
	["Molhado", -135.0, 197.0, "Baixa aderência"],
	["Cascalho", -177.0, 197.0, "Solo solto"]
]
const ORANGE := Color("ff5023")
const INK := Color("222d34")
const WHITE := Color("f2f5f5")
var render := true
var materials := {}
var batches := {}
var label_font: Font
var sun: DirectionalLight3D

static func spawn_point(id: int) -> Vector3:
	return Vector3(STATIONS[id][1], 0.54, STATIONS[id][2])

func _ready() -> void:
	if render:
		label_font = load("res://ui/InterVariable.ttf")
		_lighting()
	var ground := _box(Vector3(0,-0.25,0), Vector3(512,0.5,512), WHITE, true, "dry", false)
	if render:
		var surface := MeshInstance3D.new()
		surface.mesh = PlaneMesh.new()
		surface.mesh.size = Vector2(512,512)
		var material := ShaderMaterial.new()
		material.shader = load("res://maps/test_lab/floor.gdshader")
		surface.material_override = material
		surface.position.y = 0.25
		ground.add_child(surface)
	for side in [-1,1]:
		_box(Vector3(255.8*side,0.6,0),Vector3(0.4,1.2,512),WHITE)
		_box(Vector3(0,0.6,255.8*side),Vector3(512,1.2,0.4),WHITE)
		if render:
			_box(Vector3(255.59*side,0.84,0),Vector3(0.03,0.2,512),INK,false)
			_box(Vector3(0,0.84,255.59*side),Vector3(512,0.2,0.03),INK,false)
			for i in range(-250,251,10):
				_box(Vector3(255.57*side,0.84,i),Vector3(0.05,0.2,2),ORANGE,false)
				_box(Vector3(i,0.84,255.57*side),Vector3(2,0.2,0.05),ORANGE,false)
	_box(Vector3(-135,0.005,100), Vector3(28,0.01,175),Color("849fae"),true,"wet")
	_box(Vector3(-177,0.006,100), Vector3(28,0.012,175),Color("bba891"),true,"gravel")
	_box(Vector3(82,1.3,-130), Vector3(17,2.6,1.6),INK)
	_ribbon(-68.0, 16.0, 10.0, 16.0, 2.5, true)
	for i in 8:
		_ribbon(-33 + (0.78 if i % 2 else -0.78),65 - 4*i,1.18,1.25,0.048+0.006*i,false)
	if render:
		_markings()
		_commit_batches()

func _material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.28 if color == Color("849fae") else 0.82
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[color] = m
	return materials[color]

func _box(pos: Vector3, size: Vector3, color: Color, solid := true, surface := "dry", draw_mesh := true) -> StaticBody3D:
	var body: StaticBody3D
	if solid:
		body = StaticBody3D.new()
		body.set_meta(&"surface", surface)
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = size
		body.add_child(c)
		body.position = pos
		add_child(body)
	if render and draw_mesh:
		if not batches.has(color):
			batches[color] = []
		batches[color].append(Transform3D(Basis.from_scale(size),pos))
	return body

func _commit_batches() -> void:
	for color in batches:
		var vis := MultiMeshInstance3D.new()
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = BoxMesh.new()
		m.mesh.material = _material(color)
		m.instance_count = batches[color].size()
		for i in m.instance_count:
			m.set_instance_transform(i, batches[color][i])
		vis.multimesh = m
		add_child(vis)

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
		var mesh := MeshInstance3D.new()
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pt in vertices:
			builder.add_vertex(pt)
		builder.generate_normals()
		mesh.mesh = builder.commit()
		mesh.material_override = _material(Color("82909b") if ramp else ORANGE)
		body.add_child(mesh)
		if ramp:
			for side: int in [-1,1]:
				for i in 9:
					_box(Vector3(x + side * (width*0.5+0.1),0.26+height*pow(i/8.0,2), z-i*2),Vector3(0.1,0.52,0.1),ORANGE,false)

func _text(pos: Vector3, value: String, pixel: float, flat := false, color := WHITE) -> void:
	var label := Label3D.new()
	label.font = label_font
	label.font_size = 96
	label.outline_size = 0
	label.text = value
	label.modulate = color
	label.pixel_size = pixel
	label.position = pos
	label.visibility_range_end = 110
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if flat:
		label.rotation.x = -PI/2
	add_child(label)

func _markings() -> void:
	for i in STATIONS.size():
		var station := spawn_point(i)
		var p := Vector3(station.x-7.55, 0, station.z-10)
		_box(p+Vector3(0,0.81,0),Vector3(3.5,1.62,0.16),INK)
		_box(p+Vector3(-1.7,0.81,0.1),Vector3(0.1,1.62,0.055),ORANGE,false)
		_text(p+Vector3(0,1.10,0.095),"0%d    /    TOKYO" % (i+1),0.0034,false,ORANGE)
		_text(p+Vector3(0,0.60,0.095), str(STATIONS[i][0]).to_upper(),0.004)
		if i != 1:
			_text(Vector3(station.x,0.009,station.z-8), "0%d" % (i+1),0.027,true,Color("687880"))
	for i in range(0,401,50):
		var z := 195.0-i
		_text(Vector3(4.0,0.012,z-0.52),"%03d" % i,0.006,true,INK)
		for sign_x in [-1,1]:
			_box(Vector3(6.3*sign_x,0.25,z),Vector3(0.14,0.5,0.14),INK,false)
			_box(Vector3(6.3*sign_x,0.54,z),Vector3(0.15,0.14,0.15),ORANGE,false)
	for i in 17:
		_box(Vector3(74+i,0.57,-129.18),Vector3(0.96,0.72,0.04),ORANGE if i%2 else WHITE,false)
	_text(Vector3(82,1.75,-129.16),"07     /     IMPACT",0.012)
	for cx in [136,-151]:
		var radius := 51.5 if cx>0 else 59.5
		for j in 48:
			var a := TAU*j/48.0
			var p := Vector3(cx+radius*cos(a),0.09,(94 if cx>0 else -109)+radius*sin(a))
			_box(p,Vector3(0.18,0.18,0.18),ORANGE if j%2 else INK,false)
	for x in [-135,-177,-33,82,-68]:
		for side in [-1,1]:
			_box(Vector3(x+side*4.8,0.018,80 if x!=82 else -90),Vector3(0.075,0.007,130 if x!=82 else 76),WHITE if x < -100 else INK,false)

func _lighting() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://maps/test_lab/studio.gdshader")
	environment.sky.sky_material = sky_mat
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_256
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e9f1fc")
	environment.ambient_light_energy = 0.39
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_density = 0.0025
	environment.fog_light_color = Color("dde4ea")
	environment.fog_sky_affect = 0.05
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, 144, 0)
	sun.light_color = Color("fff5e9")
	sun.light_energy = 0.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 15.0
	sun.shadow_normal_bias = 1.3
	sun.shadow_bias = 0.14
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
