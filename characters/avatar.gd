## Articulated original streetwear figure. Forward is -Z; all meshes in metres.
extends Node3D
const Account=preload("res://economy/account.gd")
const DARK=Color("171927")
const SOLE=Color("e7ebec")
const FABRIC=Color("323546")
static var library:={}
static var cloth:StandardMaterial3D
static var contact:PlaneMesh
var joints:={}
var hip:=Node3D.new()
var style:={}
var phase:=0.
var breath:=0.
var pace:=0.
var stagger:=0.
var gesture:=0.
var fitting:=0.
var seated:=false
var carrying:=false
var chatting:=false
var build:=0
var _tool:SurfaceTool
var _key:=""
var _mesh:MeshInstance3D

func _init()->void:
	if not cloth:
		cloth=StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo=true
		cloth.roughness=.73
		cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	hip.position.y=.91
	add_child(hip)

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	# A shared, depth-tested contact shade beneath the soles. Interior lamps
	# remain shadowless, including on the low graphics preset.
	if not contact:
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0.,.27,.67,1.])
		gradient.colors=PackedColorArray([Color("050516a8"),Color("06071782"),Color("0b102233"),Color("0b102200")])
		var texture:=GradientTexture2D.new()
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(.5,.5)
		texture.fill_to=Vector2(1.,.5)
		texture.width=64
		texture.height=64
		texture.gradient=gradient
		var shade:=StandardMaterial3D.new()
		shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.albedo_texture=texture
		contact=PlaneMesh.new()
		contact.size=Vector2(.94,1.12)
		contact.material=shade
	var instance:=MeshInstance3D.new()
	instance.mesh=contact
	instance.layers=1<<18
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end=43.
	instance.position=Vector3(0,.021,-.04)
	add_child(instance)

func _start(id:String,parent:Node3D,origin:Vector3)->bool:
	_mesh=MeshInstance3D.new()
	_mesh.name=id
	_mesh.position=origin
	parent.add_child(_mesh)
	joints[id]=_mesh
	_tool=SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if library.has(_key+id):
		_mesh.mesh=library[_key+id]
		return false
	return true

func _end()->void:
	_tool.generate_normals()
	_tool.index()
	_mesh.mesh=_tool.commit()
	_mesh.material_override=cloth
	_mesh.mesh.surface_set_material(0,cloth)
	if library.size()<640:library[_key+_mesh.name]=_mesh.mesh

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	_tool.set_color(col)
	_tool.add_vertex(a)
	_tool.add_vertex(b)
	_tool.add_vertex(c)

func _ring(r:Array,i:int,n:int)->Vector3:
	var t:=TAU*i/n
	return Vector3(r[1]*sin(t),r[0],r[2]*cos(t)) + Vector3(r[4] if r.size()>4 else 0,0,r[3] if r.size()>3 else 0)

func _loft(rings:Array,col:Color,n:=12)->void:
	for j in range(1,rings.size()):
		for i in n:
			var a:=_ring(rings[j-1],i,n)
			var b:=_ring(rings[j-1],i+1,n)
			var c:=_ring(rings[j],i+1,n)
			var d:=_ring(rings[j],i,n)
			_tri(a,c,b,col)
			_tri(a,d,c,col)
	for i in range(1,n-1):
		_tri(_ring(rings[0],0,n),_ring(rings[0],i,n),_ring(rings[0],i+1,n),col)
		_tri(_ring(rings[-1],0,n),_ring(rings[-1],i+1,n),_ring(rings[-1],i,n),col)

func _trim(x:float,y:float,z:float,w:float,h:float,d:float,col:Color)->void:
	_loft([[y-h*.5,w*.51,d*.51,z,x],[y+h*.5,w*.51,d*.51,z,x]],col,8)

func _color(slot:String,otherwise:Color)->Color:
	return Color(Account.CLOTHES[style[slot]][2]) if style.has(slot) else otherwise

func dress(base:int,equipment:Dictionary,variation:=0)->void:
	for c in hip.get_children():c.free()
	joints.clear()
	style=equipment.duplicate()
	build=base
	_key=str([base,style,variation])
	var slim:=base==1
	scale=Vector3(.94,.959,.95) if slim else Vector3.ONE
	var skin:Color=[Color("dba988"),Color("a87555"),Color("e9b290"),Color("865c46")][variation%4]
	var jacket:=_color("coat",[Color("dde4e5"),Color("d55238"),Color("425269"),Color("087d76"),Color("b382b1"),Color("dfab42")][variation%6])
	var denim:=_color("legs",FABRIC)
	var hair:=_color("hair",Color("241f28"))
	var shoes:=_color("shoes",SOLE)
	var accent:=Color("41cbd3") if variation%2==0 else Color("fe9341")
	if _start("Torso",hip,Vector3.ZERO):
		_loft([[-.084,.182,.123],[.092,.181,.11]],denim)
		_loft([[-.024,.198,.143],[.028,.212,.149],[.131,.179 if slim else .195,.125],
			[.335,.214,.147,-.014],[.406,.229,.126],[.487,.178,.109],[.51,.082,.095]],jacket,16)
		_loft([[-.026,.20,.146],[.014,.21,.15]],DARK)
		_loft([[.455,.078,.073],[.601,.074,.067]],skin)
		_loft([[.364,.142,.07,.096],[.488,.176,.109,.066],[.541,.126,.088,.049]],jacket.darkened(.19))
		_trim(0,.243,-.149,.022,.41,.037,DARK)
		_trim(0,.276,.136,.211,.124,.029,DARK)
		for i in 3:
			_trim(-.062+i*.06,.27,.156,.036,.081-i*.014,.012,accent)
		for s:float in [-1,1]:
			_trim(.086*s,.105,-.114,.095,.06,.031,jacket.darkened(.12))
			_trim(.041*s,.392,-.151,.013,.128,.018,SOLE)
		_end()
	if _start("Head",joints.Torso,Vector3(0,.54,0)):
		_loft([[0,.058,.068,-.047],[.063,.105,.114,-.019],[.16,.126,.125],[.232,.115,.121],[.28,.056,.069]],skin,16)
		_loft([[.183,.136,.148],[.234,.146,.147],[.288,.118,.123],[.31,.063,.059]],hair,16)
		_loft([[.008 if not slim else -.13,.096,.045,.075],[.146,.137,.086,.063],[.263,.133,.093,.049]],hair,12)
		for s:float in [-1,1]:
			_trim(.047*s,.127,-.126,.033,.018,.01,DARK)
			_trim(.047*s,.156,-.125,.056,.012,.012,hair)
			_trim(.118*s,.119,.001,.036,.063,.051,skin)
			_trim(.112*s,.16,-.04,.03,.123,.08,hair)
		_trim(0,.055,-.136,.043,.007,.012,Color("985348"))
		if style.has("mask"):
			_trim(0,.097,-.127,.215,.195,.074,SOLE)
			_trim(0,.082,-.175,.042,.043,.034,Color("dd1b53"))
			for s:float in [-1,1]:
				_trim(s*.045,.128,-.166,.049,.027,.022,DARK)
				_trim(s*.041,.047,-.166,.036,.011,.012,Color("ce1146"))
			_trim(0,.038,-.17,.068,.013,.011,Color("ce1146"))
		if style.has("hat"):
			var hat:=_color("hat",DARK)
			_loft([[.192,.153,.163],[.28,.144,.144],[.332,.08,.095]],hat)
			_trim(0,.196,-.131,.294,.023,.211,hat)
			if style.hat=="helmet":
				_trim(0,.145,-.114,.29,.11,.15,DARK)
		_end()
	for k in 2:
		var s:float=k*2-1
		var id:=str(k)
		if _start("Arm"+id,joints.Torso,Vector3(s*.209,.409,0)):
			_loft([[-.292,.071,.069],[-.206,.078,.083],[.006,.092,.094],[.063,.047,.05]],jacket)
			_loft([[-.128,.087,.089],[-.096,.088,.09]],DARK)
			_end()
		if _start("Sleeve"+id,joints["Arm"+id],Vector3(0,-.267,0)):
			_loft([[-.237,.054,.051],[-.17,.072,.076],[-.042,.078,.081],[.024,.061,.069]],jacket)
			_loft([[-.251,.054,.056],[-.2,.065,.066]],DARK)
			_loft([[-.352,.029,.038],[-.308,.048,.058],[-.22,.041,.043]],_color("gloves",skin),8)
			_end()
		if _start("Leg"+id,hip,Vector3(s*.103,0,0)):
			_loft([[-.443,.071,.074,-.02],[-.353,.085,.093,-.012],[-.123,.102,.117],[.026,.099,.109]],denim)
			_trim(s*.076,-.26,0,.047,.124,.123,denim.lightened(.13))
			_end()
		if _start("Shin"+id,joints["Leg"+id],Vector3(0,-.412,-.018)):
			_loft([[-.391,.064,.067,.019],[-.312,.074,.077,.022],[-.141,.082,.096,.035],[.021,.076,.077]],denim)
			_loft([[-.46,.089,.161,-.052],[-.43,.091,.151,-.057],[-.38,.079,.104,-.018],[-.33,.066,.072,.011]],shoes)
			_loft([[-.492,.09,.158,-.054],[-.455,.093,.165,-.054]],SOLE)
			_trim(0,-.437,.095,.093,.028,.019,accent)
			_end()
	if _start("Bag",joints.Sleeve1,Vector3(.035,-.35,0)):
		_trim(0,-.21,0,.18,.29,.28,Color("d7be94"))
		_trim(0,-.05,0,.025,.1,.18,DARK)
		_end()
	joints.Bag.visible=carrying

func pose(dt:float,speed:float)->void:
	if joints.is_empty():return
	pace=lerpf(pace,clampf(speed/1.25,0,1),1.-exp(-13*dt))
	phase=fposmod(phase+dt*clampf(3.+speed*3.42,4.,14.),TAU)
	breath+=dt
	gesture=maxf(0,gesture-dt)
	stagger=maxf(0,stagger-dt)
	fitting=maxf(0,fitting-dt)
	var hurry:=smoothstep(2,4.5,speed)
	var walk:=sin(phase)*pace
	var change:=sin(PI*clampf(fitting,0,1))
	hip.position.y=.91+absf(walk)*.043+sin(breath*2)*.005-.32*float(seated)
	joints.Torso.rotation=Vector3(-.135*hurry-.3*stagger,-walk*.094,.033*walk+stagger*.26)
	joints.Head.rotation.y=.127*sin(breath*.87)+walk*.05
	joints.Bag.visible=carrying
	for k in 2:
		var s:float=k*2-1
		var id:=str(k)
		var a:float=sin(phase+PI*k)
		var stride:=a*pace
		var hand:Node3D=joints["Arm"+id]
		hand.rotation=Vector3(-stride*(.46+.23*hurry)+change*2.57+gesture*.93+.25*float(chatting),0,s*(.108+.37*stagger))
		if k==1 and carrying:hand.rotation.x*=.19
		joints["Sleeve"+id].rotation.x=.19+.77*hurry+(.82*gesture if k==0 else 0.)
		joints["Leg"+id].rotation.x=1.48 if seated else stride*(.53+hurry*.24)+.067*pace
		joints["Shin"+id].rotation.x=-1.46 if seated else -maxf(0.,cos(phase+PI*k))*(.64+hurry*.6)*pace
