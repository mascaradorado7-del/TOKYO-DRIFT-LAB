## Only the local player predicts motion. Remote avatars and vehicles follow
## filtered measurements. Their collision response is solved by the server.
extends Node3D
const Client=preload("res://net/client.gd")
const Avatar=preload("res://characters/avatar.gd")
const Car=preload("res://physics/vehicle.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
const Parts=preload("res://vehicles/silvia_s15/equipment.gd")
const Crash=preload("res://damage/crumple.gd")
var app
var peers:={}
var vehicles:={}
var _drivers:={}
var guests:={}
var cabs:={}
var applied:=-1
var vehicle_frame:=-1
var city_frame:=-1
var client:Client
var timer:=0.
var _car_age:=0.
var _city_age:=0.
var _first:=true
var _correction:=Vector3.ZERO
var _history:={}
var _last_pose:=Vector3.ZERO
var _age:=0.
var _snap:=false
var _display:=true
var _car_stream:={}
var _net_pose:=Vector3.ZERO
var _previous_mark:=false
var _real_y:={}
var last_gap:=0.

func initialize(game,link:Client)->void:
	app=game
	client=link
	for cab in app.transit.fleet:
		cab.visible=false
		cab.collision_layer=0
		cab.collision_mask=0
	for person in app.crowd.residents:person.visible=false

func remember(seq:int)->void:
	_history[seq]=app.location()
	for k in _history.keys():
		if seq-k>90:_history.erase(k)

func reset_prediction()->void:
	_correction=Vector3.ZERO
	_history.clear()
	_snap=true

func _resident(uid:int,at:Vector3,base:int,uid_version:int)->Dictionary:
	var body:=Avatar.new()
	add_child(body)
	body.position=at
	body.reset_physics_interpolation()
	var label:=Label3D.new()
	label.font=preload("res://ui/InterVariable.ttf")
	label.text="●   UID %06d"%uid
	label.font_size=32
	label.modulate=Color("a8ffde")
	label.outline_size=9
	label.outline_modulate=Color("05081d")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=.0043
	label.visibility_range_end=26.
	label.position=Vector3(0,2.035,0)
	body.add_child(label)
	var record:={"avatar":body,"point":at,"heading":0.,"speed":0.,"version":uid_version,"base":base,"style":client.styles.get(uid,[{},{}])[0]}
	body.dress(maxi(0,base),record.style)
	return record

func _avatars()->void:
	applied=client.last_tick
	_drivers.clear()
	var d:=client.avatars
	var active:={}
	for i in range(0,d.size(),9):
		var uid:=int(d[i])
		var pos:=Vector3(d[i+1],d[i+2],d[i+3])
		var version:=int(d[i+8])
		var base:=int(d[i+6])
		var flags:=int(d[i+7])
		if uid==client.uid:
			if app.driver.walking and not app._passenger and flags&5==0:
				var old:Vector3=_history.get(client.last_ack,app.walker.position)
				var gap:=pos-old
				last_gap=gap.length()
				if last_gap>2.5:
					app.walker.warp(pos)
					_history.clear()
					_correction=Vector3.ZERO
				elif last_gap>.025:
					_correction=gap
			continue
		if base>=0 and flags&1:_drivers[uid]=base
		if base<0 or flags&5:continue
		active[uid]=true
		if not peers.has(uid):peers[uid]=_resident(uid,pos,base,version)
		var row:Dictionary=peers[uid]
		row.point=pos
		row.heading=d[i+4]
		row.speed=d[i+5]
		row.avatar.seated=bool(flags&2)
		var style:Dictionary=client.styles.get(uid,[{},{}])[0]
		if row.version!=version or row.base!=base or row.style!=style:
			row.avatar.dress(base,style)
			row.version=version
			row.style=style
			row.base=base
	for uid in peers.keys():
		if not active.has(uid):
			peers[uid].avatar.queue_free()
			peers.erase(uid)

func _model_id(uid:int)->String:
	var style:Array=client.styles.get(uid,[])
	return Rig.Fleet.civilian(style[2]) if style.size()>2 else Rig.Fleet.STOCK

func _vehicle(uid:int,t:Transform3D)->Dictionary:
	var c:=Car.new()
	c.freeze=true
	c.transform=t
	add_child(c)
	c.collision_mask=0
	c.collision_layer=0
	var model:=Rig.new()
	model.quality=0
	model.skin_id=_model_id(uid)
	c.add_child(model)
	var kit:=Parts.new()
	c.add_child(kit)
	kit.attach(c,model)
	kit.install(client.styles.get(uid,[{},{}])[1])
	var dents:=Crash.new()
	c.add_child(dents)
	dents.level=mini(1,app.hud.destruction)
	dents.bind(c,model)
	return {"body":c,"model":model,"kit":kit,"crash":dents,"uid":uid,"target":t,"velocity":Vector3.ZERO,"last":timer}

func _measure(c:Car,kit:Parts,data:PackedFloat32Array,offset:int,predict:bool)->void:
	var k:=offset
	var e:=c.power
	if not predict or absf(data[k+15]-e.rpm)>480 or e.running!=(data[k+18]>.5):
		e.rpm=data[k+15]
		e.omega=e.rpm/Car.S.RPM
		e.running=data[k+18]>.5
		if e.running:e.cranking=false
		e.torque=data[k+16]
		e.boost=data[k+17]
	if not predict or absf(float(e.gear)-data[k+14])>1 or (e.shift_seconds<=0 and c.clutch<.3):
		e.gear=int(data[k+14])
		e.drive_ratio=Car.S.GEARS[e.gear]*Car.S.FINAL
	kit.fuel=data[k+20]
	if not predict:
		c.speed=Vector3(data[k+8],data[k+9],data[k+10]).length()
		kit.indicator=int(data[k+21])
		kit.dipped=not app.clock.open or app.clock.rain>.25
		c.rack=data[k+19]
		c.brake=data[k+22]
		c.hand=data[k+23]
		c.drift_angle=data[k+31]
	var damage:=c.damage
	damage.engine=data[k+24]
	damage.body=data[k+25]
	damage.radiator=data[k+26]
	damage.glass=data[k+27]
	damage.gearbox=data[k+28]
	damage.brakes=data[k+29]
	damage.rubber=data[k+30]
	for i in 4:
		var j:=k+32+8*i
		var w:=c.wheels[i]
		if not predict:
			w.compression=data[j]
			w.spin=data[j+1]
			w.angle=data[j+2]
			w.steer=data[j+3]
			w.slip=data[j+4]
			w.alpha=data[j+5]
		damage.suspension[i]=data[j+6]
		damage.alignment[i]=data[j+7]

func _cars()->void:
	vehicle_frame=client.last_cars
	_car_age=0.
	var d:=client.vehicles
	var near:=[]
	for k in range(0,d.size(),64):
		var uid:=int(d[k])
		var pos:=Vector3(d[k+1],d[k+2],d[k+3])
		var q:=Quaternion(d[k+4],d[k+5],d[k+6],d[k+7]).normalized()
		var t:=Transform3D(Basis(q),pos)
		var speed:=Vector3(d[k+8],d[k+9],d[k+10])
		if uid==client.uid:
			var mine:Car=app.car
			var gap:=t.origin-mine.position
			var moving:bool=not app.driver.walking
			var correction:=clampf(float(client.ping)*.0005,0.,.13)
			gap+=speed*correction
			if _snap or gap.length()>2.2:
				mine.transform=t
				mine.linear_velocity=speed
				mine.angular_velocity=Vector3(d[k+11],d[k+12],d[k+13])
				mine.reset_physics_interpolation()
				_snap=false
			else:
				if gap.length()>.025:
					mine.position+=gap*.36
					mine.quaternion=mine.quaternion.slerp(q,.36)
				mine.linear_velocity=mine.linear_velocity.lerp(speed,.36)
				mine.angular_velocity=mine.angular_velocity.lerp(Vector3(d[k+11],d[k+12],d[k+13]),.4)
			_measure(mine,app.parts,d,k,moving)
			_display=false
		else:near.append([pos.distance_squared_to(app.location()),uid,t,speed,k])
	near.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(near.size(),[3,6,10][app.hud.budget]):
		var record:Array=near[i]
		var uid:int=record[1]
		if vehicles.has(uid) and vehicles[uid].model.skin_id!=_model_id(uid):
			vehicles[uid].body.queue_free()
			vehicles.erase(uid)
		if not vehicles.has(uid):vehicles[uid]=_vehicle(uid,record[2])
		var row:Dictionary=vehicles[uid]
		var build:int=_drivers.get(uid,-1) if record[0]<42.*42. else -1
		var wardrobe:Dictionary=client.styles.get(uid,[{},{}])[0]
		if row.get("driver",-1)!=build or row.get("clothes",{})!=wardrobe:
			row.model.seat_driver(build,wardrobe)
			row.driver=build
			row.clothes=wardrobe
		row.kit.basic=app.hud.quality==app.hud.SMOOTH
		row.target=record[2]
		row.velocity=record[3]
		row.last=timer
		var opts:Dictionary=client.styles.get(uid,[{},{}])[1]
		if row.kit.options!=opts:row.kit.install(opts)
		_measure(row.body,row.kit,d,record[4],false)

func _city()->void:
	city_frame=client.last_crowd
	_city_age=0.
	var data:=client.residents
	var nearby:=[]
	for i in range(0,data.size(),7):
		var id:=int(data[i])
		var pos:=Vector3(data[i+1],0,data[i+2])
		nearby.append([pos.distance_squared_to(app.location()),id,pos,i])
	nearby.sort_custom(func(a,b):return a[0]<b[0])
	var used:={}
	app.crowd.active=mini(nearby.size(),app.crowd.cap)
	for j in int(app.crowd.active):
		var line:Array=nearby[j]
		var id:int=line[1]
		used[id]=true
		var p=app.crowd.residents[id]
		var i:int=line[3]
		p.pos=line[2]
		p.heading=data[i+3]
		p.speed=data[i+4]
		p.visible=true
		app.crowd._allocate(p)
		if p.avatar:
			var flag:=int(data[i+5])
			p.avatar.carrying=bool(flag&1)
			p.avatar.seated=bool(flag&2)
			p.avatar.chatting=bool(flag&4)
			p.avatar.receiving_help=bool(flag&16)
			p.avatar.gesture=.78 if flag&8 else 0.
			p.avatar.stagger=data[i+6]
			var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.pos+Vector3.UP*.48,p.pos-Vector3.UP*.18,1))
			if hit:p.pos.y=hit.position.y
	for id in guests:
		if not used.has(id):app.crowd._release(app.crowd.residents[id])
	guests=used
	var old:=cabs
	cabs={}
	data=client.cabs
	for i in range(0,data.size(),8):
		var id:=int(data[i])
		var pos:=Vector3(data[i+1],0,data[i+2])
		var cab=app.transit.fleet[id]
		if not cab.visible or cab.position.distance_to(pos)>5:
			cab.position=pos
			cab.rotation.y=data[i+3]
			cab.reset_physics_interpolation()
		cab.visible=true
		cab.speed=data[i+4]
		cab.signal_dir=int(data[i+5])
		cab.brake=bool(data[i+6])
		cab.progress=data[i+7]
		cab.pose(app.clock.seconds,not app.clock.open)
		cabs[id]=[pos,data[i+3]]
	for id in old:
		if not cabs.has(id):app.transit.fleet[id].visible=false

func update(dt:float)->void:
	timer+=dt
	_car_age+=dt
	_city_age+=dt
	if client.last_tick>applied:_avatars()
	if client.last_cars>vehicle_frame:_cars()
	if client.last_crowd>city_frame:_city()
	var smooth:=1.-exp(-dt*17.)
	if app.driver.walking and not app._passenger and not _correction.is_zero_approx():
		var shift:=_correction*smooth
		app.walker.position+=shift
		_correction-=shift
	for row in peers.values():
		var body:Avatar=row.avatar
		body.position=body.position.lerp(row.point,smooth)
		body.rotation.y=lerp_angle(body.rotation.y,row.heading,smooth)
		body.pose(dt,row.speed)
	var overlap:=false
	for uid in vehicles.keys():
		var row:Dictionary=vehicles[uid]
		if timer-row.last>.73:
			row.body.queue_free()
			vehicles.erase(uid)
			continue
		var expected:Transform3D=row.target
		expected.origin+=row.velocity*minf(_car_age,.14)
		row.body.transform=row.body.transform.interpolate_with(expected,smooth)
		if row.body.position.distance_to(app.car.position)<3.7:overlap=true
	if app.driver.walking and app.loan:
		app.car.visible=not overlap
		app.car.collision_layer=2 if not overlap else 0
	for id in guests.keys():
		var p=app.crowd.residents[id]
		if not p.avatar:continue
		p.avatar.position=p.avatar.position.lerp(p.pos,smooth)
		p.avatar.rotation.y=lerp_angle(p.avatar.rotation.y,p.heading,smooth)
		p.avatar.pose(dt,p.speed)
	for id in cabs.keys():
		var cab=app.transit.fleet[id]
		var pos:Vector3=cabs[id][0]
		pos+=Vector3.FORWARD.rotated(Vector3.UP,cabs[id][1])*cab.speed*minf(_city_age,.21)
		cab.position=cab.position.lerp(pos,smooth)
		cab.rotation.y=lerp_angle(cab.rotation.y,cabs[id][1],smooth)
