## Street dispatcher. One confirmed trip can reserve the player's funds at a time.
extends Node3D
const Cab=preload("res://vehicles/taxi/cab.gd")
const Plan=preload("res://maps/tokyo/plan.gd")
var fleet:Array[Cab]=[]
var plan:Plan
var assigned:Cab
var destination:=""
var pickup:=Vector3.ZERO
var stops:=[]
var elapsed:=0.
var _step:=0.
var _turn:=0
var _seed:=RandomNumberGenerator.new()
var graphics:=true
var _nearest:=INF
var pedestrians:Array=[]
var trip_duration:=0.
var over_time:=false
var cooldown:=0.
signal dispatch(event:String)
signal shared(owner:int,event:String)
var bookings:={}
var riders:={}
var obstacles:=[]

func reserve(owner:int,from:Vector3,to:String)->int:
	if bookings.has(owner) or assigned or not request(from,to,owner):return -1
	var serial:=assigned.serial
	bookings[owner]={"cab":assigned,"destination":destination,"pickup":pickup}
	assigned=null
	destination=""
	return serial

func enter_reserved(owner:int,from:Vector3)->bool:
	if not bookings.has(owner):return false
	var entry:Dictionary=bookings[owner]
	var cab:Cab=entry.cab
	if cab.status!="waiting" or from.distance_to(cab.position)>5.2:return false
	cab.direct(plan,plan.addresses[entry.destination].curb,entry.destination,"rider")
	cab.door_time=.58
	return true

func leave_reserved(owner:int)->void:
	if not bookings.has(owner):return
	var cab:Cab=bookings[owner].cab
	cab.reserved_for=0
	cab.waiting=1.1
	cab.status="parked"
	bookings.erase(owner)
	riders.erase(owner)

func _announce(c:Cab,event:String)->void:
	if c==assigned:dispatch.emit(event)
	elif bookings.has(c.reserved_for):shared.emit(c.reserved_for,event)


func configure(data:Plan,visuals:=true)->void:
	plan=data
	graphics=visuals
	_seed.seed=1255
	stops=plan.addresses.keys()
	var start:=["dealer","garage","print","k1","home","k2","w1","market","garden","yard","tow","sw","se","ne","nw","industry","park","k4","k3","depot","waste","clothes","north","cafe"]
	for i in start.size():
		var cab:=Cab.new()
		cab.name="Taxi%02d"%i
		cab.serial=i
		cab.graphics=visuals
		cab.position=plan.addresses[start[i]].curb+Vector3(0,0,-2.92 if i%2==0 else 2.92)
		cab.rotation.y=-PI*.5 if i%2==0 else PI*.5
		cab.heading=-cab.transform.basis.z
		fleet.append(cab)
		add_child(cab)
		cab.reset_physics_interpolation()
		_roam(cab)

func _roam(c:Cab)->void:
	var k:String=stops[_seed.randi_range(0,stops.size()-1)]
	if k==c.destination or c.position.distance_to(plan.addresses[k].curb)<30.:
		k="home" if c.position.z>0 else "garage"
	c.direct(plan,plan.addresses[k].curb,k,"free")

func request(pos:Vector3,goal:String,owner:int)->bool:
	if assigned or not plan.addresses.has(goal):return false
	var projection:=plan.project(pos)
	pickup=projection.v
	# Do not stop within an intersection. Move the stop along the selected edge.
	var a:Vector3=plan.nodes[projection.a]
	var b:Vector3=plan.nodes[projection.b]
	if pickup.distance_to(a)<21:pickup=a.move_toward(b,21.)
	if pickup.distance_to(b)<21:pickup=b.move_toward(a,21.)
	_nearest=INF
	for c in fleet:
		if c.status not in ["free","parked"] or not c.active:continue
		var d:=c.position.distance_to(pickup)
		if d<_nearest:
			_nearest=d
			assigned=c
	if not assigned:return false
	destination=goal
	assigned.reserved_for=owner
	assigned.direct(plan,pickup,"pickup","pickup")
	# A cab already at the requested curb must not cross the street to
	# cover the last few centimetres of a projected route backwards.
	if assigned.position.distance_to(pickup)<3.76 and assigned.speed<.65:
		assigned.route.clear()
		pickup=assigned.position
	if not assigned.route.is_empty():pickup=assigned.route[-1]
	assigned.pickup_at=pickup
	trip_duration=0.
	return true

func board(pos:Vector3)->bool:
	if not assigned or assigned.status!="waiting" or pos.distance_to(assigned.position)>5.2:return false
	assigned.direct(plan,plan.addresses[destination].curb,destination,"rider")
	assigned.door_time=.58
	return true

func release()->void:
	if assigned:
		assigned.reserved_for=0
		assigned.waiting=1.1
		assigned.status="parked"
	assigned=null
	destination=""

func dispatch_tick(dt:float,seconds:float,weather:float,traffic:float,player:Vector3,other:Vector3)->void:
	_step+=dt
	if _step<1./30.-.00001:return
	var h:=_step
	_step=0.
	_turn+=1
	var walkers:=pedestrians.duplicate()
	if not assigned or assigned.status not in ["rider","waiting","arrived"]:walkers.append(player)
	var count:=roundi(5+traffic*19.)
	for human in riders.values():walkers.append(human)
	var vehicles:Array=fleet
	if not obstacles.is_empty():
		vehicles=[]
		vehicles.append_array(fleet)
		for vehicle in obstacles:
			if is_instance_valid(vehicle):vehicles.append(vehicle)
	for c in fleet:
		if not c.reserved_for and c.serial>=count and c.status=="parked":continue
		if c.status=="parked":
			c.waiting-=h
			if c.waiting<=0:_roam(c)
			continue
		if c.status in ["waiting","arrived"]:
			c.waiting+=h
			if c.status=="waiting" and c.waiting>100.:
				_announce(c,"timeout")
			continue
		if c.reserved_for:
			trip_duration+=h
			if c.door_time>0.:
				c.door_time-=h
				continue
		var finished:=c.simulate(h,seconds,vehicles,walkers,other,weather)
		# Riders can wait on the route marker itself. The driver must stop
		# short of the pedestrian and still offer boarding within reach.
		if c.reserved_for and c.status=="pickup" and c.speed<.15 and not c.signal_stop:
			var rider:Vector3=riders.get(c.reserved_for,player)
			if c.position.distance_to(rider)<4.8 and c.position.distance_to(c.pickup_at)<4.2:
				finished=true
				c.speed=0.
				c.brake=true
				if c==assigned:pickup=c.position
				c.pickup_at=c.position
		if _turn%2==0 and c.position.distance_squared_to(player)<28000:
			c.pose(seconds,fposmod(seconds,3600.)>2700 or fposmod(seconds,3600.)<900)
		if c.stopped>35 and not c.signal_stop and not c.reserved_for:
			_roam(c)
		if finished:
			if c.reserved_for:
				if c.status=="pickup":
					c.status="waiting"
					c.waiting=0.
					_announce(c,"waiting")
				elif c.status=="rider":
					c.status="arrived"
					_announce(c,"arrived")
			else:
				c.status="parked"
				c.waiting=_seed.randf_range(2.,16.)
