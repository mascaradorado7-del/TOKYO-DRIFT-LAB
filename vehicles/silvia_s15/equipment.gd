## Driver options, lighting and bolt-ons. Never set chassis orientation or wheel speeds.
extends Node3D
const Car=preload("res://physics/vehicle.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
const Account=preload("res://economy/account.gd")
var car:Car
var rig:Rig
var fuel:=3150.
var indicator:=0
var _flash:=0.
var front:=SpotLight3D.new()
var lamps:=[]
var reverse:=[]
var turn:=[]
var finish:={}
var paint:Array=[]
var lip:=MeshInstance3D.new()
var dipped:=true
var basic:=false
var consumption:=0.
var options:={}
var opening:=0.
var _door:=0.
var elapsed:=0.

func _lamp(at:Vector3,size:Vector3,tone:Color,yaw:=0.)->StandardMaterial3D:
	var n:=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	n.mesh.size=size
	n.position=at
	n.rotation.y=yaw
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tone
	mat.emission=tone
	mat.emission_enabled=true
	mat.emission_energy_multiplier=.015
	n.material_override=mat
	add_child(n)
	return mat

func attach(vehicle:Car,model:Rig)->void:
	car=vehicle
	rig=model
	add_child(front)
	if not model:
		# A dedicated server only runs the mechanical part.
		add_child(lip)
		return
	front.position=Vector3(0,.15,-2.04)
	front.rotation.x=-.164
	front.spot_range=35
	front.spot_angle=36
	front.spot_attenuation=.52
	front.light_energy=3.6
	for s:float in [-1,1]:
		if Rig.Fleet.LIGHTS.has(rig.skin_id):
			var seats:Array=Rig.Fleet.LIGHTS[rig.skin_id]
			for i in 3:
				var seat:Vector4=seats[i]
				var at:=Vector3(seat.x*s,seat.y,seat.z)+rig.target_offset
				var tint:=Color("ff850a") if i<2 else Color("e6f7ff")
				var group:=turn if i<2 else reverse
				group.append(_lamp(at,Vector3(.086,.021,.031),tint,s*seat.w))
			continue
		turn.append(_lamp(Vector3(.664*s,.104,-1.893),Vector3(.096,.028,.04),Color("ff7206")))
		turn.append(_lamp(Vector3(.653*s,.198,2.187),Vector3(.135,.026,.025),Color("ff850a")))
		reverse.append(_lamp(Vector3(.278*s,.161,2.306),Vector3(.081,.028,.024),Color("e6f7ff")))
	lip.mesh=BoxMesh.new()
	lip.mesh.size=Vector3(1.67,.071,.266)
	lip.position=Vector3(0,-.344,-2.093)
	lip.material_override=StandardMaterial3D.new()
	lip.material_override.albedo_color=Color("111520")
	add_child(lip)
	for child in rig.find_children("*","MeshInstance3D",true,false):
		if not child.mesh:continue
		for i in child.mesh.get_surface_count():
			var original:Material=child.mesh.surface_get_material(i)
			if not original:continue
			var key:=original.resource_name
			if key.begins_with("Pearl white"):key="body"
			if key not in ["body","Bulb","Alcantara","Alloy"]:continue
			if key=="Alloy" and "Rim" not in child.name:continue
			if not finish.has(key):finish[key]=[original,original.duplicate()]
			child.set_surface_override_material(i,finish[key][1])
	cosmetic({})

func cosmetic(mods:Dictionary)->void:
	if not rig:return
	for key in finish:
		var src:StandardMaterial3D=finish[key][0]
		var mat:StandardMaterial3D=finish[key][1]
		mat.albedo_color=src.albedo_color
		mat.roughness=src.roughness
		mat.metallic=src.metallic
		match key:
			"body":
				if rig.skin_id=="reto":mat.albedo_texture=null if mods.has("paint") else src.albedo_texture
				match mods.get("paint",""):
					"white":mat.albedo_color=Color("f0f2f6") if rig.skin_id!=Rig.Fleet.STOCK else src.albedo_color
					"paint":
						mat.albedo_color=Color("185bcc")
						mat.metallic=.52
					"matte":
						mat.albedo_color=Color("414253")
						mat.roughness=.79
					"red":
						mat.albedo_color=Color("d92243")
						mat.roughness=.16
			"Alloy":
				if mods.has("rims"):mat.albedo_color=Color("cf9656")
			"Alcantara":
				if mods.has("seat"):mat.albedo_color=Color("732030")
	front.light_color=Color("93caff") if mods.has("light") else Color("fff2d8")
	lip.visible=mods.has("aero")

func install(mods:Dictionary)->void:
	options=mods.duplicate()
	cosmetic(options)
	for w in car.wheels:
		w.compound=mods.get("tire","road")
		w.spring_factor=1.14 if mods.has("spring") else 1.
		w.brake_factor=1.1 if mods.has("brakes") else 1.

func _physics_process(dt:float)->void:
	if not car:return
	var engine:=car.power
	elapsed+=dt
	if engine.running:
		var kilowatts:=maxf(0,engine.torque*engine.omega/1000.)
		# Approximate gasoline BSFC. 0.8 L/h at idle, richer under boost.
		consumption=.8+.000105*maxf(0.,engine.rpm-850.)+kilowatts*(.345+.082*engine.boost)
		fuel=maxf(0.,fuel-consumption*dt/36.)
	else:consumption=0
	if fuel<=0:
		engine.cranking=false
		engine.running=false
	engine.map_gain=1.06 if options.has("ecu") else 1.
	engine.clutch_factor=car.damage.gearbox
	if options.has("aero"):
		var airflow:=car.linear_velocity.dot(-car.global_basis.z)
		car.apply_central_force(-car.global_basis.y*.086*airflow*airflow-car.linear_velocity*.021*absf(airflow))
	for w in car.wheels:
		w.spring_factor=1.14 if options.has("spring") else 1.
		w.compound=options.get("tire","road")
		w.brake_factor=1.1 if options.has("brakes") else 1.
		w.service=car.damage.brakes
		w.integrity=car.damage.rubber
	if not rig:return
	var lit:=dipped and engine.running
	front.visible=lit and not basic
	if finish.has("Bulb"):
		var bulb:StandardMaterial3D=finish.Bulb[1]
		bulb.emission_enabled=true
		bulb.emission=front.light_color
		bulb.emission_energy_multiplier=(0.36 if basic else 2.7) if lit else .05
	for j in turn.size():
		var blink:bool=(indicator==(-1 if j<2 else 1)) and fposmod(elapsed,.79)<.406
		turn[j].emission_energy_multiplier=4.6 if blink else .016
	for m in reverse:m.emission_energy_multiplier=2.8 if engine.gear==-1 else .016
	opening=maxf(0.,opening-dt)
	_door=move_toward(_door,1. if opening>.4 else 0.,dt*3.2)
	if _door>0. and not rig.open_panels and car.speed<.5:
		var door:=rig.body.get_node_or_null("DoorR") as Node3D
		if door:door.rotation.y=_door*.87
