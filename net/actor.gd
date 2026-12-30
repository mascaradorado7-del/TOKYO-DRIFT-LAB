## Authoritative state of an occupant in the shared city.
extends RefCounted
const VehicleCodec=preload("res://net/vehicle_codec.gd")
const Codec=preload("res://net/codec.gd")
const Account=preload("res://economy/account.gd")
const Plan=preload("res://maps/tokyo/plan.gd")
const Walker=preload("res://characters/walker.gd")
const Car=preload("res://physics/vehicle.gd")
const Parts=preload("res://vehicles/silvia_s15/equipment.gd")
const Clinic=preload("res://world/dispatch.gd")
const Clock=preload("res://world/clock.gd")
const GRACE:=20.
const INACTIVE:=.55
const SAFETY:=Rect2(128,128,192,192)

var client:=0
var account:Account
var uid:=0
var plan:Plan
var clock:Clock
var host:Node3D
var dispatch:Clinic
var walker:=Walker.new()
var car:Car
var parts:Parts
var driving:=false
var seated:=false
var trial:=false
var model_id:=Account.Fleet.STOCK
var disconnected:=0.
var input_age:=0.
var _jump_pressed:=false
var sequence:=0
var last_input:=0
var request_allowance:=10.
var last_hit:=-10.
var last_save:=0.
var moves:=0
var stationary:=0.
var lap:=0.
var _lap_angle:=0.
var race:=false
var combo:=0.
var score:=0.
var inventory_version:=0
var neighborhood:={}
var message:=""
var secret_ready:=false
var applied:=false
var trip_id:=-1
var passenger:=false
var taxi_pos:=Vector3.ZERO
var net_state:=PackedByteArray()
var veh_state:=PackedFloat32Array()
var remote_state:=PackedByteArray()
var sent_cars:=false
var status:=""
signal notify(who:int,reason:String)
signal collision(who:int,point:Vector3,normal:Vector3,energy:float)

func begin(parent:Node3D,data:Account,world:Plan,weather:Clock,services:Clinic)->void:
	host=parent
	plan=world
	account=data
	uid=data.uid
	clock=weather
	dispatch=services
	host.add_child(walker)
	var home:Vector3=plan.addresses.home.pos
	var spawn:=data.position
	if spawn==Vector3.ZERO or not spawn.is_finite() or absf(spawn.x)>502 or absf(spawn.z)>502 or spawn.y<-.1:
		spawn=home+Vector3((uid%5-2)*.83,0,(uid%3-1)*.7)
	walker.warp(spawn+Vector3.UP*.04)
	walker.rotation.y=PI
	if not data.vehicle().is_empty() and not data.vehicle().held and not data.vehicle().listing:
		spawn_car(false)

func join(peer:int)->void:
	client=peer
	disconnected=0.
	last_input=0
	sequence=0
	input_age=INACTIVE
	_jump_pressed=false
	neighborhood.clear()
	secret_ready=true

func point()->Vector3:
	if passenger:return taxi_pos
	return car.position if driving else walker.position

func on_course()->bool:
	var p:=point()
	return driving and SAFETY.has_point(Vector2(p.x,p.z))

func available()->Dictionary:
	if passenger:return {}
	var p:=plan.nearest(point(),[],20)
	if p.is_empty():return {}
	if (p.kind in ["garage","fuel","track"])!=driving:return {}
	if p.kind=="clothes" and not clock.open:return {}
	if not Plan.within_service(p,point()):return {}
	return p

func clear_car()->void:
	if is_instance_valid(car):car.queue_free()
	car=null
	parts=null
	driving=false
	trial=false

func _place(at:Vector3,yaw:float)->bool:
	var check:=PhysicsShapeQueryParameters3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.85,1.24,4.53)
	check.shape=shape
	check.transform=Transform3D(Basis(Vector3.UP,yaw),at+Vector3.UP*.21)
	check.collision_mask=3
	if car:check.exclude=[car.get_rid()]
	return host.get_world_3d().direct_space_state.intersect_shape(check,1).is_empty()

func spawn_car(loan:bool,trial_id:=Account.Fleet.STOCK)->bool:
	if loan and trial_id not in Account.Fleet.CIVIL:return false
	var item:=account.vehicle()
	if not loan and (item.is_empty() or item.held or item.listing):return false
	var start:Vector3=plan.addresses.dealer.pos+Vector3.UP*.54
	var yaw:=PI
	if not loan and item.parked!=Vector3.ZERO:
		start=item.parked+Vector3.UP*.07
		yaw=item.yaw
	var found:=false
	for shift:float in [0.,-3.1,3.1,-6.2,6.2]:
		var pos:=start+Vector3.RIGHT*shift
		if _place(pos,yaw):
			start=pos
			found=true
			break
	if not found:return false
	clear_car()
	trial=loan
	model_id=trial_id if loan else Account.Fleet.civilian(item.get("model",Account.Fleet.STOCK))
	inventory_version+=1
	car=Car.new()
	car.name="%s_%d"%[model_id,uid]
	car.position=start
	car.rotation.y=yaw
	host.add_child(car)
	car.collision_mask=3
	parts=Parts.new()
	car.add_child(parts)
	parts.attach(car,null)
	car.hand=1.
	car.power.running=false
	car.power.omega=0.
	car.power.rpm=0.
	if not loan:
		parts.fuel=item.fuel
		parts.install(item.mods)
		restore_health()
	car.impact.connect(_strike)
	return true

func restore_health()->void:
	if not car or trial:return
	var entry:=account.vehicle()
	var damage:=car.damage
	for k in Account.DAMAGE:
		if k=="suspension":
			damage.suspension=entry.get("corners",[1.,1.,1.,1.]).duplicate() if entry.health.has(k) else [1.,1.,1.,1.]
			damage.alignment=entry.get("toe",[0.,0.,0.,0.]).duplicate() if entry.health.has(k) else [0.,0.,0.,0.]
		else:damage.set(k,entry.health.get(k,1.))

func _strike(local:Vector3,inward:Vector3,energy:float,_zone:String)->void:
	if not driving:return
	combo=0.
	score=maxf(0.,score-105)
	collision.emit(uid,local,inward,energy)
	if energy>7000 and not on_course() and account.elapsed-last_hit>=4 and client:
		last_hit=account.elapsed
		var repeated:bool=account.incidents.size()>=3 and account.elapsed-account.incidents[-3].at<55.
		account.fine(clampi(int(energy*.12),650,48000),"Impacto urbano",repeated)
		dispatch.request("police",point(),uid,1,"collision")
		if car.damage.engine<.08:dispatch.request("fire",point(),uid,2,"engine")
		notify.emit(uid,"Impacto registrado • consulte a delegacia")

func sync()->void:
	if not passenger and not driving and walker.position.y>=-.02:account.position=walker.position
	if trial or not car:return
	var v:=account.vehicle()
	if v.is_empty() or v.held or v.listing:return
	v.fuel=parts.fuel
	v.health=car.damage.record()
	v.corners=car.damage.suspension.duplicate()
	v.toe=car.damage.alignment.duplicate()
	v.parked=car.position
	v.yaw=car.rotation.y

func drop()->void:
	client=0
	input_age=INACTIVE
	_jump_pressed=false
	walker.input=Vector2.ZERO
	walker.velocity=Vector3.ZERO
	if car:
		car.pedal=0.
		car.steering=0.
		car.clutch=1.
	disconnected=0.
	sync()
	account.save()

func retire()->void:
	sync()
	account.save()
	clear_car()
	walker.queue_free()

func try_board(loan:bool,trial_id:=Account.Fleet.STOCK)->String:
	if driving or passenger or seated or trip_id>=0:return "Já em deslocamento"
	if loan:
		if available().get("kind")!="dealer" or not account.vehicle().is_empty():return "Teste disponível na loja"
		if trial_id not in Account.Fleet.CIVIL:return "Modelo indisponível"
		if not spawn_car(true,trial_id):return "Vagas de teste ocupadas"
	if not car or car.position.distance_to(walker.position)>5.2 and not loan:return "Aproxime-se do veículo"
	if car.speed>1.:return "Aguarde a parada"
	walker.sit(true)
	driving=true
	car.clutch=1.
	car.hand=0.
	if not car.power.running and not car.power.cranking:car.power.ignition()
	input_age=0.
	return ""

func exit_car()->String:
	if not driving or car.speed>1.1:return "Aguarde a parada"
	var safe:=Vector3.INF
	for x:float in [1.58,-1.58,2.,-2.]:
		var near:=car.position+car.global_basis.x*x
		var floor:=host.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(near+Vector3.UP*.51,near-Vector3.UP*1.4,1))
		if not floor or floor.normal.y<.82:continue
		var blocked:=PhysicsShapeQueryParameters3D.new()
		blocked.shape=walker.shape.shape
		blocked.transform=Transform3D(Basis.IDENTITY,floor.position+Vector3.UP*.979)
		blocked.collision_mask=3
		if host.get_world_3d().direct_space_state.intersect_shape(blocked,1).is_empty():
			safe=floor.position+Vector3.UP*.05
			break
	if not safe.is_finite():return "Sem espaço para sair"
	walker.sit(false)
	walker.warp(safe)
	car.brake=1.
	car.hand=1.
	car.pedal=0.
	car.clutch=1.
	driving=false
	finish()
	return ""

func impound(amount:int)->String:
	if not car or trial or driving or passenger:return "Saia do veículo próprio"
	sync()
	var entry:=account.vehicle()
	if entry.is_empty() or entry.held or entry.listing:return "Veículo indisponível"
	if dispatch.request("tow",car.position,uid,1,account.active)<0:return "Guincho a caminho"
	entry.held=true
	entry.transit=true
	entry.debt=amount
	clear_car()
	account.save()
	return ""

func command(op:String,item:String,amount:int)->String:
	if account.base<0 and op!="base":return "Escolha o personagem"
	if passenger:return "Aguarde o fim da viagem"
	var at:=available()
	var kind:String=at.get("kind","")
	match op:
		"test","enter":return try_board(op=="test",Account.Fleet.STOCK if item=="" else item)
		"leave":return exit_car()
		"sit":
			if not seated and kind!="park":return "Vá até o parque"
			seated=not seated
			if seated:walker.warp(at.pos+Vector3(4,.12,2.42))
			walker.avatar.seated=seated
			return ""
		"task":
			if driving or at.is_empty():return "Vá ao local de trabalho"
			var step:=account.task
			message=account.perform(at,point())
			if account.task==step:return message
			return ""
		"answer":
			if kind!="police" or lap<TAU or account.fines>0:return "Conclua o percurso do porto e quite suas multas"
			account.licensed=true
			account.save()
			return ""
		"compete":
			if not on_course() or race or (clock.hour>=5. and clock.hour<20.):return "Prova no terminal das 20h às 05h"
			race=true
			combo=0.
			score=0.
			return ""
		"reset":
			if not on_course() or car.speed>.75:return "Reposição somente parado no terminal"
			if not _place(Vector3(224,.56,304),0):return "Espaço ocupado"
			car.reposition(Vector3(224,.56,304))
			car.rotation.y=0
			finish()
			return ""
		"tow":return impound(5000)
		"ignition":
			if not driving:return "Entre no veículo"
			car.power.ignition()
			return ""
		"fuel","repair","mod":
			if not driving or not car or car.speed>.5 or trial:return "Pare seu carro no estabelecimento"
		"sell":
			if not car or car.speed>1. or car.position.distance_to(point())>8:return "Leve seu carro à loja"
		"select","buy","recover":
			if driving:return "Saia do veículo"
		"privacy":
			account.privacy=not account.privacy
			account.save()
			return ""
	sync()
	var error:=account.order(account.last_seq+1,op,item,amount,at,clock.open)
	if error!="":return error
	match op:
		"clothes","equip","base":inventory_version+=1
		"select","buy","recover","sell":
			clear_car()
			if not account.vehicle().is_empty() and not spawn_car(false):message="Veículo registrado. Aguarde uma vaga"
		"repair":restore_health()
		"mod":
			inventory_version+=1
			parts.install(account.vehicle().mods)
		"fuel":parts.fuel=account.vehicle().fuel
	return ""

## Input carries only axes, buttons and a requested gear. Position, cash,
## completed objectives and prices are never fields in a client request.
func accept_input(seq:int,input:PackedFloat32Array)->void:
	if seq<=last_input or input.size()!=12 or account.base<0:return
	for f in input:
		if not is_finite(f) or absf(f)>100.:return
	last_input=seq
	input_age=0.
	moves+=1
	if passenger:return
	if not driving:
		walker.input=Vector2(input[0],input[1]).limit_length()
		walker.yaw=wrapf(input[2],-PI,PI)
		var flags:=clampi(roundi(input[3]),0,3)
		walker.running=bool(flags&1)
		if flags&2 and not _jump_pressed:walker.jump()
		_jump_pressed=bool(flags&2)
		return
	car.steering=clampf(input[4],-1.,1.)
	car.pedal=clampf(input[5],0.,1.)
	car.brake=clampf(input[6],0.,1.)
	car.hand=clampf(input[7],0.,1.)
	car.clutch=clampf(input[8],0.,1.)
	var request:=clampi(roundi(input[9]),-1,6)
	if request!=car.power.gear:car.shift(signi(request-car.power.gear))
	parts.indicator=clampi(roundi(input[10]),-1,1)
	car.abs_enabled=input[11]>.5

func finish()->void:
	if race and not trial and account.earn_drift(int(score)):notify.emit(uid,"Prêmio • primeiro circuito")
	race=false
	score=0.
	combo=0.

func _course(dt:float)->void:
	if not on_course():
		finish()
		return
	var r:=Vector2(car.position.x-235,car.position.z-229)
	var angle:=absf(rad_to_deg(car.drift_angle))
	if r.length()>29 and r.length()<71 and car.speed>5:
		lap+=absf(r.normalized().cross(Vector2(car.linear_velocity.x,car.linear_velocity.z)))*dt/maxf(1.,r.length())
	if not race:return
	if r.length()>68 or r.length()<32:
		combo=0.
		score=maxf(0,score-dt*30.)
	elif angle>9 and angle<65 and car.speed>6.:
		combo=minf(4.,combo+dt)
		score+=angle*car.speed*dt*.089*(1.+combo*.33)*(1.-absf(50.-r.length())/32.)
	else:combo=maxf(0.,combo-dt*2.)

func advance(dt:float)->void:
	input_age+=dt
	request_allowance=minf(10.,request_allowance+dt*5.)
	if not client:disconnected+=dt
	if input_age>=INACTIVE:
		walker.input=Vector2.ZERO
		if driving:
			car.pedal=0.
			car.steering=move_toward(car.steering,0.,dt*2.)
			car.clutch=1.
			car.brake=move_toward(car.brake,.55,dt*1.5)
			car.hand=1. if car.speed<.4 else 0.
	if car and not driving:
		car.pedal=0.
		car.hand=1.
		car.clutch=1.
	if driving:_course(dt)
	if walker.position.y< -4:walker.warp(plan.addresses.home.pos+Vector3.UP)
	if car and car.position.y< -5:car.reposition(plan.addresses.dealer.pos+Vector3.UP*.54)
	var working:=walker.input.length()>.2 and walker.velocity.length()>.2 if not driving else car.speed>1.
	account.tick(dt,working and client>0 and not passenger and input_age<INACTIVE)
	if car and not trial and car.speed<.2 and (not driving or parts.fuel<=0.):
		stationary+=dt
		if stationary>=90. and stationary-dt<90.:
			if plan.project(car.position).v.distance_to(Plan.flat(car.position))<4.2:
				notify.emit(uid,"Via obstruída • remova o carro em 30 s")
			else:stationary=0.
		if stationary>120.:
			if not driving or exit_car()=="":
				account.fine(1250 if parts.fuel<=0 else 2500,"Obstrução")
				impound(5000)
				notify.emit(uid,"Encaminhado ao depósito")
	else:stationary=0.
	if account.elapsed-last_save>18.:
		sync()
		account.save()
		last_save=account.elapsed

func capture()->void:
	var p:=point()
	var speed:=car.speed if driving else walker.velocity.length()
	net_state=Codec.encode(uid,p,car.rotation.y if driving else walker.rotation.y,speed,account.base,int(driving)+2*int(seated)+4*int(passenger),inventory_version)
	veh_state.clear()
	remote_state.clear()
	if not car:return
	var t:=car.global_transform
	var q:=t.basis.get_rotation_quaternion()
	var v:=car.linear_velocity
	var w:=car.angular_velocity
	var e:=car.power
	var d:=car.damage
	veh_state=PackedFloat32Array([uid,t.origin.x,t.origin.y,t.origin.z,q.x,q.y,q.z,q.w,v.x,v.y,v.z,w.x,w.y,w.z,e.gear,e.rpm,e.torque,e.boost,int(e.running),car.rack,parts.fuel,parts.indicator,car.brake,car.hand,d.engine,d.body,d.radiator,d.glass,d.gearbox,d.brakes,d.rubber,car.drift_angle])
	for tire in car.wheels:
		veh_state.append_array(PackedFloat32Array([tire.compression,tire.spin,tire.angle,tire.steer,tire.slip,tire.alpha,d.suspension[tire.id],d.alignment[tire.id]]))
	remote_state=VehicleCodec.encode(veh_state)
