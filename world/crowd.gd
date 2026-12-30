## Sidewalk graph and lightweight routines. Residents are data, nearby characters
## borrow an articulated mesh from a bounded pool.
extends Node3D
const Plan=preload("res://maps/tokyo/plan.gd")
const Visit=preload("res://world/shop_visit.gd")
const Paths=preload("res://world/footpaths.gd")
const Aid=preload("res://world/assistance.gd")
var paths:=Paths.new()
var aid:=Aid.new(self)
const Avatar=preload("res://characters/avatar.gd")
const ORIGINS=["home","apt1","apt2","apt3","villa"]
const VISITS=["clothes","market","dealer","plaza","w1","north","cafe","industry","garden","waste","park"]
var plan:Plan
var nodes:=PackedVector3Array()
var net:=AStar3D.new()
var residents:=[]
var shops:={}
var bodies:Array[Avatar]=[]
var occupied:=PackedInt32Array()
var _pool:=[]
var _rng:=RandomNumberGenerator.new()
var _elapsed:=0.
var _bucket:=0
var _near:=[]
var _open:=true
var _hour:=12.
var _rain:=0.
var _population:=0
var active:=0
var crossings:=0
var waited:=0
var meetings:=0
var purchases:=0
var shelters:=0
var graphics:=true
var cap:=18
var contacts:=[]
signal pedestrian_event(id:int,speed:float)

class Resident:
	var id:=0
	var pos:=Vector3.ZERO
	var goal:=""
	var shop:Visit
	var workplace:Visit
	var steps:=PackedVector4Array()
	var gesture:=0.
	var path:=PackedVector3Array()
	var next:=0
	var home:=""
	var purpose:=""
	var pace:=1.35
	var speed:=0.
	var heading:=0.
	var state:="walking"
	var timer:=0.
	var sick:=0.
	var bump:=0.
	var bag:=false
	var stop:=0.
	var shift:=0.
	var group:=0
	var avatar:Avatar
	var phase:=0
	var start_hour:=6.
	var end_hour:=18.
	var last_segment:=Vector3.ZERO
	var last_visible:=false
	var visible:=true
	var journey:=0.
	var side:=1.
	var lock_time:=0.

func configure(blueprint:Plan,draw:=true)->void:
	plan=blueprint
	graphics=draw
	_rng.seed=1182
	for v in plan.nodes:
		var j:=nodes.size()
		for side in 4:
			var x:=1. if side&1 else -1.
			var z:=1. if side&2 else -1.
			var p:=v+Vector3((Plan.half_width(v.x)+2.49)*x,0,(Plan.half_width(v.z)+2.49)*z)
			net.add_point(nodes.size(),p)
			nodes.append(p)
		for k in 4:
			if k%2==0:net.connect_points(j+k,j+k+1)
			if k<2:net.connect_points(j+k,j+k+2)
	for edge in plan.edges:
		var p:=int(edge[0])*4
		var q:=int(edge[1])*4
		if nodes[q].x>nodes[p].x:
			net.connect_points(p+1,q)
			net.connect_points(p+3,q+2)
		else:
			net.connect_points(p+2,q)
			net.connect_points(p+3,q+1)
	for i in 132:
		var person:=Resident.new()
		person.id=i
		person.group=i/2 if i%6<2 else i
		person.home=ORIGINS[person.group%ORIGINS.size()]
		person.start_hour=_rng.randf_range(5.55,9.45)
		person.end_hour=_rng.randf_range(17.5,22.88)
		person.pace=_rng.randf_range(1.14,1.7)
		person.shift=(i%3-1)*.48
		person.purpose=VISITS[(person.group*5+3)%VISITS.size()]
		var start:=int((_rng.randi()%plan.nodes.size())*4)+i%4
		if i<32:
			start=plan.graph.get_closest_point(Vector3(((i%3)-1)*112,0,-112*(1+(i/12)%2)))*4+i%4
		person.pos=nodes[start]+Vector3(person.shift,0,0)
		_assign(person,person.purpose)
		if person.path.size()>1:
			person.pos=person.path[0].lerp(person.path[1],_rng.randf()*.85)
			person.next=1
		residents.append(person)
	occupied.resize(residents.size())
	for key in plan.addresses:
		var venue:Dictionary=plan.addresses[key]
		if venue.kind not in ["store","clothes"]:continue
		var shop:=Visit.new(venue)
		shops[key]=shop
		var worker:Resident=residents[residents.size()-shops.size()]
		worker.workplace=shop
		shop.staff_id=worker.id
		worker.goal=key
		worker.pos=venue.pos+Vector3(-.18,0,-6.12)
		worker.heading=PI
		worker.state="staff"

func _sidewalk(place:Dictionary)->Vector3:
	return Vector3(place.x,0,place.street-Plan.half_width(place.street)-2.49 if place.id!="port" else 325.)

func _assign(p:Resident,key:String)->void:
	if p.shop:p.shop.cancel(p)
	var target:Dictionary=plan.addresses[key]
	var dest:=_sidewalk(target)
	var origin:=p.pos
	p.path=PackedVector3Array([p.pos])
	p.next=1
	p.state="walking"
	p.goal=key
	p.timer=0
	p.journey=0.
	if p.last_segment!=Vector3.ZERO and origin.distance_to(p.last_segment)>1.:
		p.path.append(p.last_segment)
		origin=p.last_segment
	var route:=net.get_point_path(net.get_closest_point(origin),net.get_closest_point(dest))
	for node in route:
		var v:=node+Vector3(p.shift,0,p.shift)
		if origin.distance_to(v)>.32:
			p.path.append(v)
			origin=v
	p.path.append(dest+Vector3(p.shift,0,p.shift))
	p.last_segment=p.path[-1]
	var at:Vector3=target.pos
	if target.kind=="park":at+=Vector3(4 if p.id%2 else -4,0,2.33)
	if target.kind=="dealer":at+=Vector3(4,0,0)
	if target.kind in ["clothes","store"]:
		p.path.append(at+Visit.ENTRY)
		return
	p.path.append(at+Vector3(p.shift,0,1.17 if target.kind!="park" else 0.))

func _arrive(p:Resident)->void:
	p.speed=0
	p.timer=_rng.randf_range(8,28)
	var kind:String=plan.addresses[p.goal].kind
	if p.goal==p.home:
		p.state="home"
		p.bag=false
		p.visible=false
		p.timer=35.
	elif shops.has(p.goal):
		var shop:Visit=shops[p.goal]
		if (kind=="clothes" and not _open) or not shop.enter(p,_rain>.44):
			_assign(p,p.home)
		elif _rain>.44:shelters+=1
	elif _rain>.44:
		p.state="shelter"
		shelters+=1
	elif kind=="park":
		p.state="seated" if p.id%2 else "talk"
		p.heading=PI
		meetings+=1
	else:p.state="talk"

func _next(p:Resident)->void:
	var off:=_hour<p.start_hour or _hour>p.end_hour
	if p.id%9==0:off=false
	if off and p.goal==p.home:
		p.timer=16.
		return
	p.visible=true
	var key:=p.home
	if not off and (p.goal==p.home or p.phase%3!=2):
		key=VISITS[(p.phase+p.group*5+4)%VISITS.size()]
		if _rain>.44:key=plan.nearest(p.pos,["store","dealer"]).id
		if plan.addresses[key].kind=="clothes" and not _open:key="market"
	if key==p.goal:key=p.home
	p.phase+=1
	_assign(p,key)

func _travel(p:Resident,h:float,time:float,player:Vector3,car:Vector3,cars:Array,near:bool)->void:
	if aid.advance(p,h):return
	p.gesture=maxf(0.,p.gesture-h)
	if p.workplace:
		p.workplace.work(p,h,time,_hour)
		return
	if p.shop:
		var result:=p.shop.advance(p,h,p.shop.shop.kind=="store" or _open)
		if result==Visit.Result.PAID:purchases+=1
		if result==Visit.Result.OUTSIDE:_next(p)
		return
	if p.timer>0:
		p.timer-=h
		if p.timer<=0:
			if p.state=="reroute":_assign(p,p.goal)
			else:_next(p)
		return
	if p.next>=p.path.size():
		_arrive(p)
		return
	var target:=p.path[p.next]
	var dir:=p.pos.direction_to(target)
	var horizontal:=absf(dir.x)>.9
	var crossing:=false
	if p.next>0:
		var a:=p.path[p.next-1]
		var len:=a.distance_to(target)
		var mid:=a.lerp(target,.5)
		var across:=mid.x if horizontal else mid.z
		crossing=len>=15.6 and len<24. and absf(across-snappedf(across,112.))<1.0 and p.next+1<p.path.size()
		if crossing and p.pos.distance_to(a)<1. and not Plan.green(time,horizontal):
			p.state="waiting"
			p.speed=0.
			waited+=1
			return
	p.state="cross" if crossing else "walking"
	var hurry:bool=(_rain>.4 or (_hour>17.65 and _hour<18. and plan.addresses[p.goal].kind=="clothes"))
	var speed:=p.pace*(1.74 if hurry else 1.)
	var nudge:=Vector3.ZERO
	if near:
		var objects:=[player,car]
		for other in cars:
			if other.position.distance_squared_to(p.pos)<32:objects.append(other.position)
		for other in objects:
			var v:Vector3=Plan.flat(other)-p.pos
			var buffer:=.64 if other==player else 2.32
			if v.length()<buffer+.64 and v.dot(dir)>0.:
				if other==player:p.bump=.35
				if crossing and other!=player:speed=0.
				else:nudge+=Vector3.UP.cross(dir)*signf(.00001+dir.cross(v).y)*.73
		for j in _near:
			var o:Resident=residents[j]
			if p==o or not o.visible:continue
			var delta:=p.pos-o.pos
			if delta.length_squared()<.44 and delta.dot(dir)<0.:
				nudge+=delta.normalized()*.46+Vector3.UP.cross(dir)*.34
				if delta.length_squared()<.18:p.bump=.32
	p.speed=speed
	p.journey+=h
	p.heading=lerp_angle(p.heading,atan2(-dir.x,-dir.z),minf(1.,h*8.))
	var step:=p.pos.move_toward(target,speed*h)-p.pos+nudge*h
	if near and is_inside_tree():
		step=paths.step(get_world_3d().direct_space_state,p,step,target,h,crossing)
		p.speed=step.length()/h
		if step.length_squared()>.00001:
			p.heading=lerp_angle(p.heading,atan2(-step.x,-step.z),minf(1.,h*9.))
	p.pos+=step
	if p.pos.distance_to(target)<.34:
		if crossing:crossings+=1
		p.next+=1
		p.journey=0.
	if p.journey>125.:
		# A blocked route cannot be cleared by skipping a crossing or a wall.
		p.journey=0.
		p.timer=1.2
		p.state="reroute"
		p.last_segment=Vector3.ZERO

func _allocate(p:Resident)->void:
	if not graphics:return
	if not p.avatar:
		if _pool.size():p.avatar=_pool.pop_back()
		elif bodies.size()<cap:
			p.avatar=Avatar.new()
			bodies.append(p.avatar)
			add_child(p.avatar)
		else:return
		var wardrobe:={}
		match p.id%19:
			3:wardrobe={"outfit":"gala"}
			11:wardrobe={"outfit":"metro"}
			8:wardrobe={"hat":"cap","coat":"lime"}
			14:wardrobe={"hair":"hair","coat":"sakura"}
		p.avatar.dress(p.id%2,wardrobe,p.id%12)
		p.avatar.visible=true
		p.avatar.position=p.pos
		p.avatar.reset_physics_interpolation()

func _release(p:Resident)->void:
	if p.avatar:
		p.avatar.visible=false
		_pool.append(p.avatar)
		p.avatar=null

func advance(dt:float,time:float,hour:float,rain:float,focus:Vector3,car:Vector3,velocity:float,cars:Array,walking:bool,body:RigidBody3D=null)->void:
	_elapsed+=dt
	if _elapsed<.05-.00001:return
	var h:=_elapsed
	_elapsed=0.
	_bucket=(_bucket+1)%8
	_near.clear()
	contacts.clear()
	_hour=hour
	_open=hour>=6 and hour<18
	_rain=rain
	var nearby:=[]
	for p:Resident in residents:
		var d:=p.pos.distance_squared_to(focus)
		if p.visible and d<85*85:nearby.append([d,p.id])
		elif p.avatar:_release(p)
		if p.visible and d<136*136:_near.append(p.id)
	nearby.sort_custom(func(a,b):return a[0]<b[0])
	active=mini(cap,nearby.size())
	for i in range(active,nearby.size()):_release(residents[nearby[i][1]])
	for i in active:_allocate(residents[nearby[i][1]])
	for p:Resident in residents:
		var near:=p.pos.distance_squared_to(focus)<136*136
		if not near and p.id%8!=_bucket:continue
		var delta:=h if near else h*8
		p.bump=maxf(0,p.bump-delta)
		_travel(p,delta,time,focus if walking else Vector3(5000,0,5000),car,cars,near)
		if near and p.visible:
			if not walking and velocity>2.6 and Aid.touches(p,car,body):
				pedestrian_event.emit(p.id,velocity)
			if p.visible:contacts.append(p.pos)
		if p.avatar:
			if not p.visible:
				_release(p)
				continue
			var probe:=PhysicsRayQueryParameters3D.create(p.pos+Vector3.UP*.42,p.pos-Vector3.UP*.18,1)
			var floor_hit:=get_world_3d().direct_space_state.intersect_ray(probe)
			var height:float=floor_hit.position.y if floor_hit else 0.
			p.avatar.position=p.pos+Vector3.UP*(height+.005)
			p.avatar.rotation.y=p.heading
			p.avatar.stagger=p.bump
			p.avatar.gesture=p.gesture
			p.avatar.seated=p.state=="seated"
			p.avatar.carrying=p.bag
			p.avatar.chatting=p.state in ["talk","assist","aid"]
			p.avatar.receiving_help=p.sick>0.
			p.avatar.pose(delta,p.speed)
