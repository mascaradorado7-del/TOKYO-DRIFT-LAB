## HUMAN figures. Each instance owns its pose, all figures share visual assets.
extends Node3D
const Account=preload("res://economy/account.gd")
const ASSETS:="res://characters/assets/"
const JACKET:=[Color("dde4e5"),Color("d55238"),Color("425269"),Color("087d76"),Color("b382b1"),Color("dfab42")]
const SKIN:=[Color("dba988"),Color("a87555"),Color("e9b290"),Color("865c46")]
static var library:={}
static var dyes:={}
static var contact:PlaneMesh
var joints:={}
var figure:Node3D
var skeleton:Skeleton3D
var shade:MeshInstance3D
var bag:Node3D
var style:={}
var phase:=0.
var breath:=0.
var pace:=0.
var stagger:=0.
var gesture:=0.
var fitting:=0.
var seated:=false
var driving:=false
var steering:=0.
var carrying:=false
var chatting:=false
var _aid_label:Label3D
var receiving_help:=false:
	set(v):
		receiving_help=v
		if v and not _aid_label:
			_aid_label=Label3D.new()
			_aid_label.font=preload("res://ui/InterVariable.ttf")
			_aid_label.font_size=32
			_aid_label.text="+  Atendimento"
			_aid_label.modulate=Color("83ffe2")
			_aid_label.outline_size=9
			_aid_label.outline_modulate=Color("141428")
			_aid_label.position.y=2.035
			_aid_label.pixel_size=.0043
			_aid_label.visibility_range_end=30.
			_aid_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			add_child(_aid_label)
		if _aid_label:_aid_label.visible=v
var build:=0
var _variation:=-1
var _head:BoneAttachment3D
var _outfit:MeshInstance3D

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
	shade=MeshInstance3D.new()
	shade.mesh=contact
	shade.layers=1<<18
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.visibility_range_end=43.
	shade.position=Vector3(0,.021,-.04)
	add_child(shade)
	shade.visible=not driving

static func _load_piece(id:String)->Node3D:
	# IDs are chosen inside the wardrobe. Neither the network nor a save can
	# instruct us to load an arbitrary path.
	if not library.has(id):library[id]=load(ASSETS+id+".glb")
	return (library[id] as PackedScene).instantiate() as Node3D

static func _dye(color:Color)->StandardMaterial3D:
	var key:=color.to_rgba32()
	if not dyes.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.roughness=.72
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		dyes[key]=mat
	return dyes[key]

func _attach(bone:String)->BoneAttachment3D:
	var holder:=BoneAttachment3D.new()
	holder.name=bone+"Mount"
	skeleton.add_child(holder)
	holder.bone_name=bone
	return holder

func _accessory(parent:Node3D,at:Vector3,extent:Vector3,col:Color,rounded:=false)->void:
	var item:=MeshInstance3D.new()
	var key:=str(extent)+str(rounded)
	if not library.has(key):
		if rounded:
			var shell:=SphereMesh.new()
			shell.radial_segments=16
			shell.rings=8
			shell.radius=.5
			shell.height=1.
			library[key]=shell
		else:
			library[key]=BoxMesh.new()
	item.mesh=library[key]
	item.material_override=_dye(col)
	item.position=at
	item.scale=extent
	parent.add_child(item)

func _color(slot:String,otherwise:Color)->Color:
	var item:String=style.get(slot,"")
	return Color(Account.CLOTHES[item][2]) if Account.SLOT.get(item,"")==slot else otherwise

func _base(base:int)->void:
	if figure:figure.free()
	joints.clear()
	build=base
	figure=_load_piece("human_f" if build==1 else "human_m")
	figure.name="Human"
	add_child(figure)
	skeleton=figure.get_node("Skeleton3D")
	for i in skeleton.get_bone_count():
		joints[String(skeleton.get_bone_name(i))]=i
	_head=_attach("Head")
	var wrist:=_attach("Hand1")
	bag=Node3D.new()
	bag.name="Shopping"
	wrist.add_child(bag)
	_accessory(bag,Vector3(.312,.028,0),Vector3(.275,.163,.23),Color("d7be94"))
	_accessory(bag,Vector3(.167,.028,0),Vector3(.052,.014,.136),Color("292637"))
	bag.visible=false
	scale=Vector3(.94,.959,.95) if build==1 else Vector3.ONE

func _clothing()->void:
	if _outfit:_outfit.free()
	var basic:=skeleton.get_node("Basics") as MeshInstance3D
	basic.visible=true
	var suit:String=style.get("outfit","")
	if suit in ["gala","metro"]:
		var donor:=_load_piece(suit)
		_outfit=donor.get_node("Skeleton3D/"+suit.capitalize())
		_outfit.owner=null
		_outfit.get_parent().remove_child(_outfit)
		_outfit.skeleton=NodePath("..")
		skeleton.add_child(_outfit)
		donor.free()
		basic.visible=false
	var skin:Color=SKIN[_variation%SKIN.size()]
	var palette:={"Skin":skin,"Hands":_color("gloves",skin),"Hair":_color("hair",Color("241f28")),
		"Jacket":_color("coat",JACKET[_variation%JACKET.size()]),"Trouser":_color("legs",Color("323546")),
		"Shoes":_color("shoes",Color("e7ebec")),"Accent":Color("41cbd3") if _variation%2==0 else Color("fe9341")}
	for mesh in skeleton.get_children():
		if not mesh is MeshInstance3D or not mesh.visible:continue
		for i in mesh.mesh.get_surface_count():
			var key:String=mesh.mesh.surface_get_material(i).resource_name
			if palette.has(key):mesh.set_surface_override_material(i,_dye(palette[key]))

func _headwear()->void:
	for item in _head.get_children():item.free()
	var mask:String=style.get("mask","")
	if mask in ["mask","oni"]:
		var piece:=_load_piece("clown" if mask=="mask" else "oni")
		piece.name="Mask"
		_head.add_child(piece)
	var hat:String=style.get("hat","")
	skeleton.get_node("Coiffure").visible=hat!="helmet"
	if hat=="helmet":
		_accessory(_head,Vector3(0,.122,.0),Vector3(.255,.317,.298),_color("hat",Color("136778")),true)
		_accessory(_head,Vector3(0,.116,-.084),Vector3(.246,.108,.185),Color("141527"),true)
	elif hat=="cap":
		var fabric:=_color("hat",Color.TEAL)
		_accessory(_head,Vector3(0,.219,0),Vector3(.233,.148,.258),fabric,true)
		_accessory(_head,Vector3(0,.176,-.12),Vector3(.224,.022,.181),fabric,true)

func dress(base:int,equipment:Dictionary,variation:=0)->void:
	if figure and build==base and _variation==variation and equipment==style:return
	if not figure or build!=base:_base(base)
	_variation=variation
	style=equipment.duplicate()
	_clothing()
	_headwear()
	pose(0.,0.)

func _turn(bone:String,r:Quaternion)->void:
	skeleton.set_bone_pose_rotation(joints[bone],r)

func pose(dt:float,speed:float)->void:
	if not skeleton:return
	pace=lerpf(pace,clampf(speed/1.25,0,1),1.-exp(-13*dt))
	phase=fposmod(phase+dt*clampf(3.+speed*3.42,4.,14.),TAU)
	breath+=dt
	gesture=maxf(0,gesture-dt)
	stagger=maxf(0,stagger-dt)
	fitting=maxf(0,fitting-dt)
	var hurry:=smoothstep(2,4.5,speed)
	var walk:=sin(phase)*pace
	var change:=sin(PI*clampf(fitting,0,1))
	var seat:=driving or seated
	var height:=.536 if seat else 0.
	var lean:=-.135*hurry-.3*stagger
	if seat:lean=-.071 if driving else .067
	else:lean+=.009*sin(2.*breath)
	_turn("Torso",Quaternion.from_euler(Vector3(lean,-walk*.094,.033*walk+stagger*.26)))
	_turn("Head",Quaternion.from_euler(Vector3(-lean*.76,steering*-.25 if driving else .124*sin(breath*.87)+walk*.05,0)))
	bag.visible=carrying and not seat
	if shade:shade.visible=not driving
	for k in 2:
		var side:float=k*2-1
		var id:=str(k)
		var stride:=walk if k==0 else -walk
		var reach:=-stride*(.46+.23*hurry)+change*2.47+gesture*.93+.25*float(chatting)
		var elbow:=.19+.77*hurry+(.82*gesture if k==0 else 0.)
		var spread:=.13+.37*stagger
		if k==1 and carrying:
			reach*=.19
			spread=.25
		if seat:
			reach=.295+side*steering*.29 if driving else .17
			elbow=1.415-side*steering*.21 if driving else .76
			spread=.045 if driving else .127
		var arm:=Quaternion(Vector3.RIGHT,reach)*Quaternion(Vector3.BACK,side*(spread-PI/2.))
		_turn("Arm"+id,arm)
		_turn("Sleeve"+id,Quaternion(Vector3.UP,side*elbow))
		_turn("Hand"+id,Quaternion(Vector3.UP,-side*(.63 if driving else .14)))
		# Settle the pelvis on the supporting sole. In the original cycle the
		# hips rose during extension and both feet cleared the sidewalk.
		var swing:=maxf(0.,cos(phase+PI*k))
		var thigh:=stride*(.31+hurry*.29)+swing*(.24+hurry*.31)*pace
		var knee:=-swing*(.64+hurry*.81)*pace
		var toe:=swing*.33*pace
		if seat:
			thigh=1.603 if driving else 1.5
			knee=-.55 if driving else -1.5
			toe=.58 if driving else 0.
		else:
			var support:=.45*cos(thigh)-.01*sin(thigh)+.402*cos(thigh+knee)+.02*sin(thigh+knee)
			height=maxf(height,support+.087*cos(toe)+maxf(-.197*sin(toe),.101*sin(toe))+.002)
		_turn("Leg"+id,Quaternion(Vector3.RIGHT,thigh))
		_turn("Shin"+id,Quaternion(Vector3.RIGHT,knee))
		_turn("Foot"+id,Quaternion(Vector3.RIGHT,toe-thigh-knee))
	skeleton.set_bone_pose_position(joints.Hips,Vector3(0,height,0))
