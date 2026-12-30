## Cosmetic compression at a real road edge or suspension stop. Jolt's
## result feeds the tire surface only. No wheel, body or force is adjusted.
extends RefCounted
const S=preload("res://vehicles/silvia_s15/spec.gd")
const Rubber=preload("res://vehicles/silvia_s15/tread.gdshader")
const CLEAR:=Vector4(0.,1.,0.,1.)
var surface:MeshInstance3D
var plane:=CLEAR
var edge:=false
var bead:=.212
var _materials:Array[ShaderMaterial]=[]
var _originals:Array[Material]=[]

static func sensor()->PhysicsShapeQueryParameters3D:
	var probe:=PhysicsShapeQueryParameters3D.new()
	var shape:=SphereShape3D.new()
	shape.radius=S.RADIUS
	probe.shape=shape
	probe.collision_mask=1
	return probe

func _init(hub:Node3D)->void:
	surface=hub.get_node("Tyre/TyreMesh")
	var rim:=hub.get_node("Rim/RimMesh") as MeshInstance3D
	if surface.visible:
		var bounds:=rim.get_aabb()
		bead=maxf(bounds.size.y,bounds.size.z)*.5+.001
	else:
		# The interceptor comes as a single wheel with a rubber outer band.
		surface=rim
		bead=.246

func _prepare()->void:
	for j in surface.mesh.get_surface_count():
		var source:=surface.get_active_material(j) as StandardMaterial3D
		if not source:
			_materials.clear()
			_originals.clear()
			return
		var m:=ShaderMaterial.new()
		m.shader=Rubber
		m.set_shader_parameter("bead",bead)
		m.set_shader_parameter("base_color",source.albedo_color)
		if source.albedo_texture:m.set_shader_parameter("base_map",source.albedo_texture)
		m.set_shader_parameter("rough",source.roughness)
		m.set_shader_parameter("metal",source.metallic)
		m.set_shader_parameter("spec",source.metallic_specular)
		_originals.append(surface.get_surface_override_material(j))
		_materials.append(m)

func _apply(value:Vector4,corner:=false)->void:
	if plane==value and edge==corner:return
	if value!=CLEAR and _materials.is_empty():_prepare()
	if _materials.is_empty():return
	for j in _materials.size():
		if value==CLEAR:
			surface.set_surface_override_material(j,_originals[j])
		else:
			_materials[j].set_shader_parameter("contact_plane",value)
			_materials[j].set_shader_parameter("corner",corner)
			if plane==CLEAR:surface.set_surface_override_material(j,_materials[j])
	plane=value
	edge=corner

# Rest contacts on rounded box edges differ slightly from the visual
# right angle. Recover the exact top edge in support coordinates.
func _edge(hit:Dictionary,center:Vector3)->Vector3:
	var obj:=instance_from_id(hit.collider_id) as StaticBody3D
	if not obj or hit.normal.y>.99999:return Vector3.ZERO
	var rid:=PhysicsServer3D.body_get_shape(hit.rid,hit.shape)
	if PhysicsServer3D.shape_get_type(rid)!=PhysicsServer3D.SHAPE_BOX:return Vector3.ZERO
	var pose:=obj.global_transform*PhysicsServer3D.body_get_shape_transform(hit.rid,hit.shape)
	if pose.basis.y.y<.99999:return Vector3.ZERO
	var size:Vector3=PhysicsServer3D.shape_get_data(rid)
	var p:=pose.affine_inverse()*center
	if p.y<size.y:return Vector3.ZERO
	var offset:=p-p.clamp(-size,size)
	if offset.x==0. and offset.z==0.:return Vector3.ZERO
	return pose.basis*offset

func update(space:PhysicsDirectSpaceState3D,probe:PhysicsShapeQueryParameters3D,grounded:bool)->void:
	if grounded:
		var center:=surface.global_position
		probe.transform.origin=center
		var hit:=space.get_rest_info(probe)
		if hit:
			var n:Vector3=hit.normal
			var distance:=n.dot(center-hit.point)
			if n.y>.25 and distance<S.RADIUS-.001:
				var to_hub:=_edge(hit,center)
				if to_hub!=Vector3.ZERO:
					n=to_hub.normalized()
					distance=to_hub.length()
				var limit:=maxf(0.,distance-.0007)
				_apply(Vector4(n.x,n.y,n.z,limit),to_hub!=Vector3.ZERO)
				return
	_apply(CLEAR)
