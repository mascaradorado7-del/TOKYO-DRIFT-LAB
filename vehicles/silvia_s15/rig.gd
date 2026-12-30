extends Node3D
const Car = preload("res://physics/vehicle.gd")
const S = Car.S
const Human=preload("res://characters/avatar.gd")
var occupant:Human
var occupied:=false
const Fleet=preload("res://vehicles/fleet.gd")
var skin_id:=Fleet.STOCK
var beacons:Array[StandardMaterial3D]=[]
var pursuing:=false
var _flash_time:=0.
const Model = preload("res://vehicles/silvia_s15/silvia.glb")
var car: Car
var body: Node3D
var hubs: Array[Node3D] = []
const Tread=preload("res://vehicles/silvia_s15/tread.gd")
var treads:Array[Tread]=[]
var _probe:=Tread.sensor()
var springs: Array[Node3D] = []
var dampers: Array[Node3D] = []
var pistons: Array[Node3D] = []
var under_hood: Array[Node3D] = []
var concealed: Array[Node3D] = []
var light_material: StandardMaterial3D
var quality := 2
var brake_lit := false
var _previous_lod := -1
var _rest_engine_y:=0.
var phase := 0.0
var cutaway := false
var inspection := 0.0
var open_panels := false
var target_offset := Vector3(0,-S.CG,S.OFFSET)
var cockpit := false
var shadow := MeshInstance3D.new()

func _ready() -> void:
	car = get_parent()
	shadow.mesh = PlaneMesh.new()
	shadow.layers = 1<<18
	shadow.mesh.size = Vector2(3.6,6.4)
	shadow.material_override = ShaderMaterial.new()
	shadow.material_override.shader = load("res://vehicles/silvia_s15/contact.gdshader")
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	shadow.top_level = true
	body = Model.instantiate()
	if not Fleet.mount(body,skin_id):skin_id=Fleet.STOCK
	if skin_id==Fleet.PATROL:_lightbar()
	body.position = target_offset
	add_child(body)
	_rest_engine_y=body.get_node("SR20DET").position.y
	for item in ["Wheel","Spring","Damper","Piston"]:
		var template: Node3D = body.get_node(item)
		body.remove_child(template)
		for i in 4:
			var node := template.duplicate() as Node3D
			node.name = item+str(i)
			add_child(node)
			match item:
				"Wheel": hubs.append(node)
				"Spring": springs.append(node)
				"Damper": dampers.append(node)
				"Piston": pistons.append(node)
		template.free()
	for hub in hubs:treads.append(Tread.new(hub))
	for id in ["Turbo","Radiator","SR20DET","Subframes","Transmission","Differential"]:
		under_hood.append(body.get_node(id))
	for id in ["GearLever","ClutchPedal","BrakePedal","ThrottlePedal","Handbrake","Speedometer","Tacho","Fuel","RearviewMirror"]:
		concealed.append(body.get_node(id))
	for part in ["TailL","TailR","Trunk"]:
		var light := body.get_node(part+"/"+part+"Mesh") as MeshInstance3D
		if not light.visible:continue
		for j in light.mesh.get_surface_count():
			var mat := light.mesh.surface_get_material(j)
			if mat.resource_name=="Red":
				if not light_material:
					light_material = mat.duplicate()
					light_material.emission_enabled = true
					light_material.emission = Color("ff260e")
					light_material.emission_energy_multiplier = .038
				light.set_surface_override_material(j,light_material)
	if not light_material:
		var seat:Vector4=Fleet.LIGHTS[skin_id][3]
		for s:float in [-1.,1.]:
			light_material=_lens(Vector3(.156,.044,.026),Vector3(seat.x*s,seat.y,seat.z),Color("ed2215"),light_material,seat.w*s)
	for child in find_children("*","MeshInstance3D",true,false):
		child.lod_bias = 0.9
		if "Glass" in child.name or child.name in ["WindshieldMesh","BacklightMesh"]:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_pose(0)

func _lens(dimensions:Vector3,point:Vector3,tint:Color,material:StandardMaterial3D=null,yaw:=0.)->StandardMaterial3D:
	var lens:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=dimensions
	lens.mesh=box
	lens.position=point
	lens.rotation.y=yaw
	if not material:
		material=StandardMaterial3D.new()
		material.albedo_color=tint.darkened(.44)
		material.emission=tint
		material.emission_enabled=true
		material.emission_energy_multiplier=.035
	lens.material_override=material
	lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(lens)
	return material

func _lightbar()->void:
	for dir in [-1.,1.]:
		beacons.append(_lens(Vector3(.35,.095,.294),Vector3(dir*.266,1.445,.356),Color("fb173e" if dir<0. else "1c63fd")))

## The seat and uniform are visual only. No second character collider or
## rigid body is parented to the car. Keep the player root available on foot.
func seat_driver(base:int,style:Dictionary={},variation:=0)->void:
	occupied=base>=0
	if not occupied:
		if occupant:occupant.visible=false
		return
	if not occupant:
		occupant=Human.new()
		occupant.name="Driver"
		occupant.driving=true
		body.add_child(occupant)
	occupant.dress(base,style,variation)
	var anchor:Vector3=body.get_node("FrontSeatR").position
	var fit:=.792 if base==0 else .764
	if style.get("mask")=="oni":fit-=.063
	if skin_id=="s15_v1":fit-=.04
	if skin_id=="reto":fit-=.024
	var width:=.822 if base==0 else .794
	occupant.scale=Vector3(width,fit,width)
	occupant.position=anchor+Vector3(0,.156-.536*fit,-.031)
	occupant.visible=not cutaway
	occupant.reset_physics_interpolation()

## Fit the contact decal to the actual support polygon. A horizontal
## plane at mean wheel height used to slice the rear wheel on the ramp.
const SHADOW_GAP:=.009
var _support:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
func _contact_shadow()->void:
	var total:=0
	var center:=Vector3.ZERO
	var mean:=Vector3.ZERO
	for wheel in car.wheels:
		if not wheel.touching:continue
		_support[total]=wheel.contact_point
		center+=wheel.contact_point
		mean+=wheel.normal
		total+=1
	shadow.visible=total>0
	if total==0:
		shadow.material_override.set_shader_parameter("strength",0.)
		return
	center/=total
	mean=mean.normalized()
	var up:=mean
	if total>=3:
		var along:=_support[2]-_support[0]
		var across:=_support[1]-_support[0]
		if total==4:
			along+=_support[3]-_support[1]
			across+=_support[3]-_support[2]
		up=along.cross(across).normalized()
		if up.dot(mean)<0.:up=-up
	elif total==2:
		up=mean.slide(_support[0].direction_to(_support[1])).normalized()
	if up.dot(mean)<.84:up=mean
	var side:=car.global_basis.x.slide(up).normalized()
	if side.is_zero_approx() or up.is_zero_approx():
		shadow.visible=false
		return
	var rear:=side.cross(up)
	var strength:=(1.-smoothstep(.55,1.55,(car.global_position-center).dot(up)))*total*.25
	# When the pavement has a discontinuity, reduce the decal rather than
	# drawing a hard line across an unsupported wheel.
	var mismatch:=0.
	for i in total:mismatch=maxf(mismatch,absf((_support[i]-center).dot(up)))
	strength*=1.-smoothstep(.012,.05,mismatch)
	shadow.global_transform=Transform3D(Basis(side,up,rear),center+up*SHADOW_GAP)
	shadow.material_override.set_shader_parameter("strength",strength)

func update_pose(dt: float) -> void:
	if occupant and occupant.visible:
		occupant.steering=clampf(car.rack/.55,-1.,1.)
		occupant.pose(dt,0.)
	if not beacons.is_empty():
		_flash_time=fposmod(_flash_time+dt,.64)
		for i in 2:
			var t:=fposmod(_flash_time+i*.32,.64)
			beacons[i].emission_energy_multiplier=4.8 if pursuing and t<.285 and fmod(t,.16)<.095 else .04
	if car.wheels.size() != 4:
		return
	var space:=get_world_3d().direct_space_state
	_contact_shadow()
	for i in 4:
		var w := car.wheels[i]
		var h := hubs[i]
		h.position = w.mount + Vector3.DOWN * (S.FREE_DROP - w.compression)
		var flip := i%2==0
		h.rotation.y = -w.steer + (PI if flip else 0.0)
		for object in [&"Tyre",&"Rim",&"Disc"]:
			h.get_node(NodePath(object)).rotation.x = w.angle if flip else -w.angle
		treads[i].update(space,_probe,w.touching)
		var x := signf(h.position.x)
		var lower := h.position - Vector3(x*0.156,0.047,0)
		var upper := Vector3(w.mount.x - x*0.231,0.183,w.mount.z)
		var axis := (upper-lower).normalized()
		var basis_up := Basis(Quaternion(Vector3.UP,axis))
		dampers[i].transform = Transform3D(basis_up,lower)
		pistons[i].transform = Transform3D(basis_up,upper)
		var length_m := lower.distance_to(upper) - 0.092
		springs[i].transform = Transform3D(basis_up.scaled_local(Vector3(1,length_m,1)),lower+axis*0.086)
	if brake_lit != (car.brake>.04):
		brake_lit = not brake_lit
		light_material.emission_energy_multiplier = 1.75 if brake_lit else .038
	var expose := open_panels or inspection>.001 or car.damage.body<.94
	var lod := int(expose)+2*int(cutaway)+4*int(cockpit)+8*quality
	if lod!=_previous_lod:
		_previous_lod = lod
		for node in under_hood:
			node.visible = expose or cutaway or quality==2
		for node in concealed:
			node.visible = not cutaway and (expose or cockpit or quality!=0)
		# Keep physical raycasts and solver substeps identical at every detail level.
		for i in 4:
			springs[i].visible = quality>0 or cutaway or expose
			pistons[i].visible = springs[i].visible
			dampers[i].visible = springs[i].visible
	phase = fposmod(phase+dt*car.power.rpm*TAU/30,TAU)
	var amplitude := 0.0007 + 0.0035*(1.0-car.damage.engine)
	body.get_node("SR20DET").position.y = _rest_engine_y + (sin(phase)*amplitude if car.power.running else 0.0)
	inspection = move_toward(inspection,1.0 if open_panels else 0.0,dt*1.8)
	body.get_node("SteeringWheel").rotation.z = -car.rack*15.2
	body.get_node("Tacho").rotation.z = 0.52 - minf(car.power.rpm/8000,1)*4.65
	body.get_node("Speedometer").rotation.z = 0.52 - minf(car.speed*3.6/180,1)*4.65
	body.get_node("BrakePedal").rotation.x = 0.32*car.brake
	body.get_node("ClutchPedal").rotation.x = 0.37*car.clutch
	body.get_node("ThrottlePedal").rotation.x = 0.29*car.power.throttle
	body.get_node("Handbrake").rotation.x = 0.54*car.hand
	body.get_node("GearLever").rotation.x = 0 if car.power.gear==0 else (-0.34 if car.power.gear%2 else 0.34)
	body.get_node("GearLever").rotation.z = 0 if car.power.gear==0 else (1-floorf((car.power.gear-1)/2.0))*0.32
	for item in ["Hood","DoorL","DoorR","Trunk"]:
		var n := body.get_node_or_null(item) as Node3D
		if n:
			if item == "Hood":
				n.rotation.x = inspection*0.99
			elif item == "Trunk":
				n.rotation.x = -inspection*0.89
			else:
				n.rotation.y = (-1 if item=="DoorL" else 1)*inspection*0.94

func show_cutaway(enable: bool) -> void:
	cutaway = enable
	if occupant:occupant.visible=occupied and not enable
	_previous_lod = -1
	for n in body.get_children():
		if n==occupant:continue
		if n.name not in ["Differential","Transmission","SR20DET","Turbo","Exhaust","Radiator","Subframes"]:
			n.visible = not enable and not (n.name in car.damage.lost)

func _physics_process(dt: float) -> void:
	if car.speed > 0.45:
		open_panels = false
	update_pose(dt)
