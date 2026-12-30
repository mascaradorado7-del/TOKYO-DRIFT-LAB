## Whitelist shared by the shop, local cars and the replication layer. Client
## input is always an ID. It can never supply a scene path or a price.
extends RefCounted
const STOCK:="s15"
const PATROL:="interceptor"
const CIVIL:=[STOCK,"e30","stingray","s15_v1","reto"]
const NAMES:={STOCK:"Silvia S15 Spec-R","e30":"BMW M3 E30","stingray":"Corvette Stingray","s15_v1":"Silvia S15 • V1","reto":"Reto Tokio",PATROL:"Thunderbolt ’96"}
const DIRECTORY:="res://vehicles/assets/imported/"
const KEEP:=["Chassis","CabinFloor","SR20DET","Turbo","Radiator","Transmission","Differential","Subframes","Exhaust","Dashboard","Tacho","Speedometer","Fuel","GearLever","Handbrake","SteeringWheel","ClutchPedal","BrakePedal","ThrottlePedal","FrontSeatL","RearSeatL","FrontSeatR","RearSeatR","RearviewMirror","Wheel","Spring","Damper","Piston"]
# Per-body lens centres in metres, measured on the right-hand side.
# X, Y, Z, Y rotation in radians. Mirrors use symmetric yaw.
const LIGHTS:={
	"reto":[Vector4(.60,.595,-1.935,-.51),Vector4(.64,.67,2.058,.47),Vector4(.39,.705,2.123,.18),Vector4(.51,.69,2.097,.24)],
	"interceptor":[Vector4(.6,.595,-1.958,-.56),Vector4(.64,.67,2.087,.38),Vector4(.39,.705,2.128,.09),Vector4(.51,.69,2.114,.15)],
	"stingray":[Vector4(.6,.595,-1.878,-.61),Vector4(.64,.67,2.091,.48),Vector4(.39,.705,2.151,.32),Vector4(.51,.69,2.13,.22)],
	"e30":[Vector4(.66,.566,-1.953,-.53),Vector4(.64,.67,2.121,.1),Vector4(.39,.705,2.133,.04),Vector4(.51,.69,2.129,.05)],
	"s15_v1":[Vector4(.6,.595,-2.026,-.43),Vector4(.64,.67,2.09,.4),Vector4(.39,.705,2.144,.13),Vector4(.51,.69,2.125,.19)]
}
const WINDOWS:=["GlassL","GlassR","Windshield","Backlight"]

static func label(id:String)->String:
	return NAMES.get(id,NAMES[STOCK])

static func civilian(value:Variant)->String:
	return value if value is String and value in CIVIL else STOCK

static func title(entry:Dictionary)->String:
	var id:=civilian(entry.get("model",STOCK))
	return "S15 Spec-R" if id==STOCK else label(id)

static func next(id:String)->String:
	return CIVIL[(CIVIL.find(id)+1)%CIVIL.size()]

static func mount(body:Node3D,id:String)->bool:
	if id==STOCK:return true
	if not NAMES.has(id):return false
	var scene:=load(DIRECTORY+id+".glb") as PackedScene
	if not scene:return false
	var source:=scene.instantiate() as Node3D
	var wheel:=body.get_node("Wheel")
	for part in ["Rim","Tyre"]:
		var rolled:=source.get_node_or_null(part) as MeshInstance3D
		var item:=wheel.get_node(part+"/"+part+"Mesh") as MeshInstance3D
		# The supplied interceptor already combines rubber and rim.
		# Reto is a scan. Preserve the rolling S15 tread behind its wheel face.
		if id=="reto" and part=="Tyre":continue
		if rolled:item.mesh=rolled.mesh
		else:item.visible=false
	for node in body.get_children():
		if node.name in KEEP:continue
		_fit_panel(source,node)
		if node.name in ["DoorL","DoorR"]:
			for piece in node.get_children():
				if piece is Node3D and not piece is MeshInstance3D:
					_fit_panel(source,piece,node.position)
	# Extra geometry is visual only. All pivots, mount points and mass stay on
	# the original chassis. The cabin is not included in destructible panels.
	for key in ["Cabin","Lightbar"]:
		var item:=source.get_node_or_null(key) as MeshInstance3D
		if item:
			item.owner=null
			source.remove_child(item)
			body.add_child(item)
	# Keep the stock undertray inside the donor wheel arches. The pipework
	# already ends in an outlet on the body shell of each imported car.
	body.get_node("Chassis").scale.x=.90
	body.get_node("Chassis").scale.y=.893
	body.get_node("Exhaust").scale.z=.817
	if id=="interceptor":
		for key in ["FrontSeatL","FrontSeatR","RearSeatL","RearSeatR","Dashboard","SteeringWheel"]:
			body.get_node(key).get_child(0).visible=false
	if id=="stingray":
		body.get_node("Dashboard").position.y-=.083
		body.get_node("SteeringWheel").position.y-=.075
		for key in ["FrontSeatL","FrontSeatR","RearSeatL","RearSeatR","RearviewMirror"]:
			body.get_node(key).position.y-=.085
	source.free()
	return true

static func _fit_panel(source:Node3D,pivot:Node3D,offset:=Vector3.ZERO)->void:
	var item:=pivot.get_node_or_null(str(pivot.name)+"Mesh") as MeshInstance3D
	if not item:return
	var replacement:=source.get_node_or_null(NodePath(pivot.name)) as MeshInstance3D
	if replacement:
		item.mesh=replacement.mesh
		item.position=-pivot.position-offset
		if pivot.name in WINDOWS:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		item.visible=false
