## One pair of glazed, sliding panels per Yokaze shop. Physics stays loaded
## when the visual part of the block leaves the camera's streaming range.
extends Node3D
const WIDTH:=3.25
const HEIGHT:=3.64
const DEPTH:=8.13
const TRAVEL_SECONDS:=1.84
var panels:Array[AnimatableBody3D]=[]
var level:=0.
var target:=false
var _initialized:=false
var _check:=0.
var _occupied:=false
var _sensor:=PhysicsShapeQueryParameters3D.new()
var _inside:=BoxShape3D.new()
var _threshold:=BoxShape3D.new()
var _pane:StandardMaterial3D
var _metal:StandardMaterial3D
var _strip:StandardMaterial3D

func _material(hex:String,glowing:=false)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=.24
	if glowing:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=1.68
	return m

func _form(body:PhysicsBody3D,dims:Vector3,point:Vector3)->void:
	var box:=BoxShape3D.new()
	box.size=dims
	var shape:=CollisionShape3D.new()
	shape.shape=box
	shape.position=point
	body.add_child(shape)

func _part(parent:Node3D,dims:Vector3,point:Vector3,m:StandardMaterial3D)->void:
	var mesh:=BoxMesh.new()
	mesh.size=dims
	mesh.material=m
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=point
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end=110.
	parent.add_child(instance)

func basic_lighting(enabled:bool)->void:
	if _strip:_strip.emission_enabled=not enabled

func build(draw:bool)->void:
	var outer:=StaticBody3D.new()
	outer.name="Vitrine"
	outer.collision_mask=0
	add_child(outer)
	_form(outer,Vector3(20.8,1.28,.18),Vector3(0,4.3,8.))
	if draw:
		_pane=_material("5fb4da24")
		_pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_pane.metallic=.26
		_metal=_material("192232")
		_strip=_material("67edff",true)
	for n in 2:
		var direction:=2.*n-1.
		var side:=Vector3(direction*6.825,HEIGHT*.5,7.92)
		_form(outer,Vector3(7.15,HEIGHT,.085),side)
		var door:=AnimatableBody3D.new()
		door.name="Painel%d"%n
		door.sync_to_physics=false
		door.collision_mask=0
		add_child(door)
		panels.append(door)
		_form(door,Vector3(WIDTH,HEIGHT,.096),Vector3.ZERO)
		if draw:
			_part(outer,Vector3(7.14,HEIGHT,.04),side,_pane)
			_part(door,Vector3(WIDTH-.03,HEIGHT,.04),Vector3.ZERO,_pane)
			for edge in [-1.,1.]:
				_part(door,Vector3(.054,HEIGHT,.102),Vector3(edge*(WIDTH*.5-.028),0,0),_metal)
				_part(door,Vector3(WIDTH,.105,.106),Vector3(0,edge*(HEIGHT*.5-.06),0),_metal)
			_part(door,Vector3(.027,1.23,.113),Vector3(-direction*(WIDTH*.5-.028),-.49,0),_strip)
			_part(door,Vector3(WIDTH-.1,.023,.052),Vector3(0,-.76,0),_strip)
	_inside.size=Vector3(25.,3.,14.5)
	_threshold.size=Vector3(13.4,3.,2.08)
	_sensor.collision_mask=2|4
	_move(0.)

func _move(progress:float)->void:
	level=clampf(progress,0.,1.)
	var x:=WIDTH*.5+smoothstep(0.,1.,level)*(WIDTH+.02)
	for n in 2:panels[n].position=Vector3((n*2-1)*x,HEIGHT*.5,DEPTH)

func _body_present(shape:BoxShape3D,z:float)->bool:
	_sensor.transform=Transform3D(Basis.IDENTITY,global_position+Vector3(0,1.5,z))
	_sensor.shape=shape
	return not get_world_3d().direct_space_state.intersect_shape(_sensor,1).is_empty()

func advance(dt:float,business:bool,visiting:bool,replica:float)->void:
	var previous:=level
	if replica>=0.:
		# The authority also sees customers and cars behind the local camera.
		var value:=move_toward(level,replica,dt*1.3) if _initialized else replica
		if previous!=value:_move(value)
	else:
		_check-=dt
		if business or visiting:
			_occupied=false
			_check=0.
		elif _check<=0.:
			_occupied=_body_present(_inside,-.11) or (level>0. and _body_present(_threshold,DEPTH))
			_check=.08 if level>0. else .35
		target=business or visiting or _occupied
		var goal:=float(target)
		if level!=goal:_move(move_toward(level,goal,dt/TRAVEL_SECONDS) if _initialized else goal)
	if not _initialized:
		for door in panels:door.reset_physics_interpolation()
		_initialized=true
