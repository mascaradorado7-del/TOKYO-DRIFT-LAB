## One shared garment surface and one instanced draw per boutique. The trim and
## cloth are generated in metres around the hook so the rail stays at 2.12 m.
extends Node3D
const Account=preload("res://economy/account.gd")
const TRIM=Color(.103,.113,.142)
const STITCH=Color(.75,.76,.78)
const Avatar=preload("res://characters/avatar.gd")
var counter:Node3D
const Boutique=preload("res://world/boutique.gd")
var _tool:SurfaceTool
var cloth:ArrayMesh
var shops:=[]
var displays:Array[MultiMeshInstance3D]=[]
var lights:Array[OmniLight3D]=[]
var quality:=2
var _last:=Vector3.INF

func _vertex(p:Vector3,n:Vector3,color:Color)->void:
	_tool.set_normal(n)
	_tool.set_color(color)
	_tool.add_vertex(p)

func _patch(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,color:Color)->void:
	for p in [a,b,c,a,c,d]:_vertex(p,n,color)

func _loop(at:Vector3,rx:float,rz:float,sides:int,pleat:float)->PackedVector3Array:
	var ring:=PackedVector3Array()
	for j in sides:
		var a:=TAU*j/sides
		ring.append(at+Vector3(cos(a)*rx,0,sin(a)*rz+pleat*cos(6.*a)))
	return ring

func _sew(rings:Array,colors:Array)->void:
	var n:int=rings[0].size()
	for j in range(1,rings.size()):
		var top:PackedVector3Array=rings[j-1]
		var foot:PackedVector3Array=rings[j]
		for k in n:
			var end:=(k+1)%n
			var normal:=(foot[k]-top[k]).cross(top[end]-top[k]).normalized()
			_patch(top[k],foot[k],foot[end],top[end],-normal,colors[j-1])

func _garment()->ArrayMesh:
	_tool=SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fabric:=Color.WHITE
	var body:=[]
	for row in [[.035,.113,.09],[-.046,.124,.105],[-.119,.272,.106],
		[-.32,.241,.134],[-.64,.231,.117],[-.735,.226,.119],[-.794,.212,.106]]:
		body.append(_loop(Vector3(0,row[0],0),row[1],row[2],16,.009))
	_sew(body,[TRIM,fabric,fabric,fabric,fabric,TRIM])
	for side in [-1.,1.]:
		var arm:=[]
		for row in [[-.095,.214,.049],[-.147,.258,.088],[-.223,.279,.092],
			[-.25,.287,.092],[-.424,.322,.082],[-.578,.348,.071],[-.65,.352,.059]]:
			arm.append(_loop(Vector3(side*row[1],row[0],0),row[2],row[2],8,.003))
		_sew(arm,[fabric,fabric,TRIM,fabric,fabric,TRIM])
		# Diagonal pocket welt.
		var start:=Vector3(.099*side,-.51,.137)
		var end:=Vector3(.179*side,-.636,.102)
		_patch(start,end,end+Vector3.UP*.018,start+Vector3.UP*.018,Vector3.BACK,TRIM)
	for j in range(1,body.size()):
		var a:Vector3=body[j-1][4]+Vector3.BACK*.005
		var b:Vector3=body[j][4]+Vector3.BACK*.005
		var dx:=Vector3.RIGHT*.008
		_patch(a-dx,a+dx,b+dx,b-dx,Vector3.BACK,STITCH)
	_tool.index()
	var mesh:=_tool.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.91
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	_tool=null
	return mesh

func _rack(place:Vector3)->void:
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.mesh=cloth
	m.instance_count=36
	var index:=0
	for side in [-1.,1.]:
		for z in [-3.,3.]:
			for j in 9:
				var at:=Vector3(7.*side-2.4+j*Boutique.PITCH,1.997,z)
				var b:=Basis(Vector3.UP,-side*(.77+.08*sin(float(index))))
				b=b.scaled(Vector3(1.,.97+.035*(j%3),1.))
				var key:=Boutique.key_at(side,z,j)
				var color:=Color(Account.CLOTHES[key][2])
				if j%3==0:color=color.darkened(.49)
				if j%3==2:color=color.lerp(Color("fff1dc"),.67)
				m.set_instance_transform(index,Transform3D(b,at))
				m.set_instance_color(index,color)
				index+=1
	var node:=MultiMeshInstance3D.new()
	node.multimesh=m
	node.position=place
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	displays.append(node)
	add_child(node)

# These products share one display between stores. Keep it on the sealed
# glass case, outside the working area and the route of visiting customers.
func _stand(at:Vector3,w:float,h:float)->void:
	var base:=MeshInstance3D.new()
	var disc:=CylinderMesh.new()
	disc.radial_segments=20
	disc.top_radius=w
	disc.bottom_radius=w
	disc.height=h
	base.mesh=disc
	base.position=at+Vector3.UP*h*.5
	base.material_override=Avatar._dye(Color("29354a"))
	counter.add_child(base)

func _case()->void:
	counter=Node3D.new()
	counter.name="Counter"
	add_child(counter)
	for id in Boutique.COUNTER:
		var foot:=Vector3(Boutique.COUNTER[id],1.36,-5.02)
		var outfit:bool=Account.SLOT[id]=="outfit"
		_stand(foot,.356 if outfit else .18,.049)
		if outfit:
			var mannequin:=Avatar.new()
			counter.add_child(mannequin)
			mannequin.dress(int(id=="metro"),{"outfit":id})
			mannequin.scale*=.87
			mannequin.rotation.y=PI+signf(foot.x)*.27
			mannequin.position=foot+Vector3.UP*.049
			if mannequin.shade:mannequin.shade.visible=false
			mannequin.skeleton.get_node("Coiffure").visible=false
			for part in ["Portrait","Hands"]:
				mannequin.skeleton.get_node(part).material_override=Avatar._dye(Color("b8b8c3"))
		else:
			_stand(foot,.022,.416)
			_stand(foot+Vector3.UP*.416,.102,.15)
			var mask:=Avatar._load_piece("oni" if id=="oni" else "clown")
			counter.add_child(mask)
			mask.position=foot+Vector3.UP*.361
			mask.rotation.y=PI

func configure(plan)->void:
	cloth=_garment()
	var cover:=BoxMesh.new()
	cover.size=Vector3(7.,.34,1.17)
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("70c1de30")
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness=.19
	glass.metallic=.18
	cover.material=glass
	for store in plan.addresses.values():
		if store.kind not in ["clothes","store"]:continue
		shops.append(store)
		var display:=MeshInstance3D.new()
		display.mesh=cover
		display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		display.visibility_range_end=56.
		display.position=store.pos+Vector3(0,1.19,-5.)
		add_child(display)
		if store.kind=="clothes":_rack(store.pos)
	for i in 2:
		var light:=OmniLight3D.new()
		light.omni_range=10.4 if i==0 else 8.86
		light.omni_attenuation=1.28
		light.light_specular=.16
		light.shadow_enabled=false
		light.visible=false
		add_child(light)
		lights.append(light)
	level(quality)

func level(value:int)->void:
	quality=value
	if value==0:
		for lamp in lights:lamp.visible=false
	_last=Vector3.INF
	for node in displays:node.visibility_range_end=[38.,56.,74.][value]

func follow(point:Vector3)->void:
	if _last.is_finite() and _last.distance_squared_to(point)<.52:return
	_last=point
	var nearest:Dictionary={}
	var distance:=40.
	for shop in shops:
		var d:=point.distance_to(shop.pos)
		if d<distance:
			nearest=shop
			distance=d
	var show_case:bool=nearest.get("kind")=="clothes" and distance<[19.,25.,33.][quality]
	if show_case and not counter:_case()
	if counter:
		counter.visible=show_case
		if show_case:counter.position=nearest.pos
	var fade:=1.-smoothstep(23.,39.,distance)
	for i in lights.size():
		var lamp:=lights[i]
		lamp.visible=i<quality and fade>0.
		if not lamp.visible:continue
		var fashion:bool=nearest.kind=="clothes"
		lamp.position=nearest.pos+(Vector3(.7,3.43,-2.9) if i==0 else Vector3(-.7,3.14,4.23))
		lamp.light_energy=(8.7 if i==0 else 8.1)*fade
		lamp.light_color=Color("ffb6da" if i==0 else "87f4ff") if fashion else Color("ffebc4" if i==0 else "8bffea")
