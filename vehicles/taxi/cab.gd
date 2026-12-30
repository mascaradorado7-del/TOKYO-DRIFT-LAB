## Original metropolitan hybrid taxi. Local -Z is the front.
## Graphics are cached across the fleet. Contact uses a single capsule-like box.
extends AnimatableBody3D
const Plan=preload("res://maps/tokyo/plan.gd")
const TAXI_LENGTH:=4.68
const FLEET_COLORS:=["19273c","f3aa18","16565e","eee9db","30273c"]
const CHROME=Color("b0c3da")
const INK=Color("131928")
const GLASS=Color("263950")
const TYRE=Color("141522")
const IVORY=Color("fcf4dd")
static var cache:={}
static var wheel_mesh:ArrayMesh
static var lamp_mesh:ArrayMesh
var speed:=0.
var travel:=Vector3.ZERO
var heading:=Vector3.FORWARD
var route:=PackedVector3Array()
var step:=0
var destination:=""
var status:="free"
var duration:=0.
var brake:=false
var signal_dir:=0
var serial:=0
var waiting:=0.
var active:=true
var _tool:SurfaceTool
var _brakes:StandardMaterial3D
var _signals:Array=[]
var _wheels:=MultiMesh.new()
var _mounts:Array[Transform3D]=[]
var _body:MeshInstance3D
var _front:StandardMaterial3D
var activated:=false
var pickup_at:=Vector3.ZERO
var stopped:=0.
var parking_at:=Vector3.ZERO
var reserved_for:=0
var progress:=0.
var signal_stop:=false
var stops:=0
var legs:=0
var turning:=0.
var collision:=CollisionShape3D.new()
var graphics:=true
var door_time:=0.

func _ready()->void:
	sync_to_physics=false
	collision_layer=1
	collision_mask=2|4
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(1.78,1.39,4.54)
	collision.position.y=.829
	add_child(collision)
	if graphics:_model()

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	_tool.set_color(col)
	_tool.add_vertex(a)
	_tool.add_vertex(b)
	_tool.add_vertex(c)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _box(pos:Vector3,size:Vector3,col:Color)->void:
	var h:=size*.5
	for basis in [Basis.IDENTITY,Basis(Vector3.UP,PI*.5),Basis(Vector3.RIGHT,PI*.5)]:
		for s:float in [-1,1]:
			var a:Vector3=basis.x*h*s
			var b:Vector3=basis.y*h
			var c:Vector3=pos+basis.z*h*s
			_face(c-a-b,c-a+b,c+a+b,c+a-b,col)

func _layer(a:Array)->PackedVector3Array:
	var x:float=a[1]
	var y:float=a[0]
	var z:float=a[2]
	var v:float=a[3]
	return PackedVector3Array([Vector3(-x+.18,y,z),Vector3(x-.18,y,z),Vector3(x,y,z+.23),Vector3(x,y,v-.22),Vector3(x-.18,y,v),Vector3(-x+.18,y,v),Vector3(-x,y,v-.22),Vector3(-x,y,z+.23)])

func _form(levels:Array,colors:Array)->void:
	for k in range(1,levels.size()):
		var p:=_layer(levels[k-1])
		var q:=_layer(levels[k])
		for i in 8:
			_face(p[i],p[(i+1)%8],q[(i+1)%8],q[i],colors[k-1])
			if k==levels.size()-1:
				_tri(q[i],q[(i+1)%8],(q[0]+q[4])*.5,colors[-1])

func _begin()->void:
	_tool=SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func _end()->ArrayMesh:
	_tool.generate_normals()
	_tool.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.32
	mat.metallic=.22
	_tool.set_material(mat)
	var m:=_tool.commit()
	_tool=null
	return m

func _coach(tone:Color)->ArrayMesh:
	_begin()
	_form([[.147,.823,-2.22,2.24],[.26,.897,-2.345,2.335],[.57,.91,-2.34,2.31],[.75,.912,-2.26,2.29],[.852,.867,-1.46,2.09]], [INK,tone,tone,tone])
	_form([[.837,.85,-1.36,1.98],[.89,.841,-1.26,1.91],[1.49,.737,-.69,1.33],[1.56,.667,-.54,1.21]],[CHROME,GLASS,tone])
	for s:float in [-1,1]:
		_box(Vector3(s*.895,.69,0),Vector3(.05,.136,4.16),Color("e4b142"))
		_box(Vector3(.91*s,.734,0),Vector3(.026,.052,4.),IVORY)
		_box(Vector3(.92*s,.506,.46),Vector3(.018,.265,.55),IVORY)
		for k in 3:_box(Vector3(.933*s,.5,.34+k*.108),Vector3(.011,.154,.057),INK)
		for k in [-1.14,.2,1.65]:
			var x:=.854*s
			_face(Vector3(x,.88,k-.04),Vector3(x,.88,k+.04),Vector3(.734*s,1.49,k*.68+.052),Vector3(.734*s,1.49,k*.68-.052),tone)
		for k in [.09,1.21]:_box(Vector3(.911*s,.775,k),Vector3(.041,.033,.218),CHROME)
		_box(Vector3(s*.946,.99,-.751),Vector3(.22,.116,.201),tone)
		_box(Vector3(s*.96,.995,-.648),Vector3(.164,.08,.022),CHROME)
		for end in [-1,1]:
			_box(Vector3(s*.92,.32,end*1.395),Vector3(.022,.5,.703),INK)
		_box(Vector3(s*.58,.637,-2.308),Vector3(.409,.145,.091),IVORY)
		_box(Vector3(s*.584,.72,2.252),Vector3(.425,.211,.109),Color("bd112b"))
	_box(Vector3(0,.457,-2.34),Vector3(.795,.32,.035),INK)
	for k in range(5):_box(Vector3(0,.353+k*.05,-2.365),Vector3(.753,.015,.025),CHROME)
	for end in [-1,1]:
		_box(Vector3(0,.45,end*2.35),Vector3(.42,.176,.041),Color("194c36"))
		for j in range(4):_box(Vector3(-.123+.08*j,.45,end*2.375),Vector3(.03,.071,.018),IVORY)
	_box(Vector3(0,1.58,.22),Vector3(.56,.075,.28),INK)
	_box(Vector3(0,1.69,.22),Vector3(.476,.18,.24),IVORY)
	return _end()

func _wheel()->ArrayMesh:
	_begin()
	for i in 16:
		var uv:=Vector2.from_angle(TAU*i/16)
		var v:=Vector3(0,uv.x,uv.y)
		uv=Vector2.from_angle(TAU*(i+1)/16)
		var u:=Vector3(0,uv.x,uv.y)
		var x:=Vector3.RIGHT*.105
		_face(v*.324-x,v*.324+x,u*.324+x,u*.324-x,TYRE)
		_face(v*.324+x,v*.226+x,u*.226+x,u*.324+x,TYRE)
		_tri(x,v*.226+x,u*.226+x,CHROME if i%2 else INK)
	return _end()

# LOD 0..4: full, no lettering, no indicators, no bulbs, body only.
# Godot evaluates disabled-fade margins as hysteresis per viewport.
const LOD_END:=[60.,125.,160.,181.,290.]
const LOD_MARGIN:=5.
func _range_limit(n:GeometryInstance3D,tier:int)->void:
	n.visibility_range_end=LOD_END[tier]
	n.visibility_range_end_margin=LOD_MARGIN

func _node(mesh:Mesh,pos:Vector3)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.position=pos
	_range_limit(n,3)
	add_child(n)
	return n

func _bulb(at:Vector3,size:Vector3,tone:Color,source:StandardMaterial3D=null)->StandardMaterial3D:
	if not lamp_mesh:
		_begin()
		_box(Vector3.ZERO,Vector3.ONE,IVORY)
		lamp_mesh=_end()
	var n:=_node(lamp_mesh,at)
	n.scale=size
	_range_limit(n,1 if tone==Color("ff8811") else 2)
	var mat:=source
	if not mat:
		mat=StandardMaterial3D.new()
		mat.albedo_color=tone
		mat.emission_enabled=true
		mat.emission=tone
		mat.emission_energy_multiplier=.52
	n.material_override=mat
	return mat

func _model()->void:
	var k:=serial%FLEET_COLORS.size()
	if not cache.has(k):cache[k]=_coach(Color(FLEET_COLORS[k]))
	_body=_node(cache[k],Vector3.ZERO)
	_range_limit(_body,4)
	if not wheel_mesh:wheel_mesh=_wheel()
	_wheels.transform_format=MultiMesh.TRANSFORM_3D
	_wheels.mesh=wheel_mesh
	_wheels.instance_count=4
	var axles:=MultiMeshInstance3D.new()
	axles.multimesh=_wheels
	_range_limit(axles,3)
	add_child(axles)
	for s:float in [-1,1]:
		for e:float in [-1,1]:
			var mount:=Transform3D(Basis(Vector3.UP,PI if s<0 else 0.),Vector3(.838*s,.323,e*1.395))
			_wheels.set_instance_transform(_mounts.size(),mount)
			_mounts.append(mount)
		_front=_bulb(Vector3(s*.576,.629,-2.354),Vector3(.35,.116,.029),Color("d0f8ff"),_front)
		_brakes=_bulb(Vector3(s*.57,.722,2.312),Vector3(.353,.118,.026),Color("ff1735"),_brakes)
		var blink:=_bulb(Vector3(s*.777,.69,2.275),Vector3(.076,.106,.111),Color("ff8811"))
		_signals.append(blink)
		_bulb(Vector3(s*.767,.62,-2.315),Vector3(.066,.105,.124),Color("ff8811"),blink)
	_bulb(Vector3(0,1.697,.22),Vector3(.49,.161,.252),Color("ffd979"))
	var signboard:=Label3D.new()
	signboard.font=preload("res://ui/InterVariable.ttf")
	signboard.text="TAXI"
	signboard.position=Vector3(0,1.692,.35)
	signboard.modulate=INK
	signboard.font_size=45
	signboard.pixel_size=.00363
	signboard.outline_size=0
	_range_limit(signboard,0)
	add_child(signboard)

func pose(seconds:float,night:bool)->void:
	if not graphics:return
	_brakes.emission_energy_multiplier=3.8 if brake else .42
	_front.emission_energy_multiplier=2.7 if night else .08
	for i in _signals.size():
		_signals[i].emission_energy_multiplier=3. if signal_dir==i*2-1 and fposmod(seconds,.82)<.42 else .035
	var angle:=fposmod(progress/.324,TAU)
	for i in _mounts.size():
		_wheels.set_instance_transform(i,_mounts[i].rotated_local(Vector3.RIGHT,angle if i<2 else -angle))

func lane_path(plan:Plan,end:Vector3)->PackedVector3Array:
	var path:=plan.route(position,end)
	var result:=PackedVector3Array()
	if path.size()<2:return result
	for i in range(1,path.size()):
		var forward:=path[i-1].direction_to(path[i])
		if forward==Vector3.ZERO:continue
		var left:=Vector3.UP.cross(forward)
		var distance:=path[i-1].distance_to(path[i])
		var offset:=left*2.92
		if i==1:
			var a:=path[0]+offset+forward*minf(5.,distance*.23)
			if position.distance_to(a)>1.2:result.append(a)
		var b:=path[i]+offset
		if i==path.size()-1:
			result.append(b)
		else:
			var after:=path[i].direction_to(path[i+1])
			if forward.dot(after)>.99:
				result.append(b)
				continue
			var arc:=minf(7.,minf(distance*.44,path[i].distance_to(path[i+1])*.44))
			var delta:=Vector3.UP.cross(after)*2.92
			var intersection:=b+delta
			var enter:=b-forward*arc
			var leave:=path[i]+delta+after*arc
			result.append(enter)
			for s in range(1,6):
				var t:=s*.2
				result.append(enter.lerp(intersection,t).lerp(intersection.lerp(leave,t),t))
	return result

func direct(plan:Plan,point:Vector3,id:String,role:String)->void:
	route=lane_path(plan,point)
	destination=id
	step=0
	status=role
	duration=0
	signal_stop=false
	stopped=0.
	waiting=0.
	legs+=1

func simulate(dt:float,seconds:float,obstacles:Array,pedestrians:Array,other:Vector3,weather:float)->bool:
	if step>=route.size():
		speed=0.
		brake=true
		return true
	var target:=route[step]
	var dir:=position.direction_to(target)
	var distance:=target.distance_to(position)
	var closing:=step==route.size()-1
	var desired:=minf(12.5-weather*3.,sqrt(7.*distance) if closing else 12.5)
	var horizontal:=absf(dir.x)>.85
	var line:=position.x if horizontal else position.z
	var sign_d:=signf(dir.x if horizontal else dir.z)
	var crossing:=roundf(line/112)*112
	var ahead:=(crossing-line)*sign_d
	var gap:=ahead-Plan.half_width(crossing)-7.6
	var green:=Plan.green(seconds,horizontal)
	var previous:=signal_stop
	signal_stop=not green and gap>=-.05 and gap<31
	if signal_stop:
		desired=minf(desired,sqrt(6.*maxf(0.,gap)))
		if not previous:stops+=1
	signal_dir=0
	if step+1<route.size() and distance<22:
		var following:=target.direction_to(route[step+1])
		var cross:=dir.cross(following).y
		if absf(cross)>.03:
			desired=minf(desired,5.8)
			signal_dir=-int(signf(cross))
	for taxi:Node3D in obstacles:
		if taxi==self or position.distance_squared_to(taxi.position)>900:continue
		var diff:Vector3=taxi.position-position
		var along:=diff.dot(dir)
		if along>0 and absf(diff.cross(dir).y)<2.1:
			desired=minf(desired,sqrt(7.*maxf(0,along-6.2)))
	for p:Vector3 in pedestrians:
		var diff:=p-position
		if absf(diff.y)<2.4 and diff.dot(dir)>.0 and absf(diff.cross(dir).y)<1.42:
			desired=minf(desired,sqrt(8.*maxf(0,diff.dot(dir)-3.32)))
	var relative:=other-position
	if absf(relative.y)<2.5 and relative.dot(dir)>0 and absf(relative.cross(dir).y)<2.2:
		desired=minf(desired,sqrt(7.*maxf(0.,relative.dot(dir)-5.88)))
	brake=desired<speed-.16 or desired<.3
	speed=move_toward(speed,desired,dt*(7.1 if brake else 2.76))
	duration+=dt
	stopped=stopped+dt if speed<.1 else 0.
	var moved:=minf(distance,speed*dt)
	if moved>0:
		position+=dir*moved
		progress+=moved
		heading=dir
		rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),1.-exp(-dt*10))
	if distance-moved<=.13:
		step+=1
		if step>=route.size():
			speed=0
			brake=true
			return true
	return false
