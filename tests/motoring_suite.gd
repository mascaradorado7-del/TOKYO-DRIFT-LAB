## Two drivers, two ENet peers, one authoritative Jolt world. Only the test
## harness can put the cars on reciprocal trajectories in the port arena.
extends "res://tests/network_suite.gd"

func _find(c:Client,uid:int)->PackedFloat32Array:
	for i in range(0,c.vehicles.size(),64):
		if int(c.vehicles[i])==uid:return c.vehicles.slice(i,i+64)
	return PackedFloat32Array()

func _matches(c:Client,who:Actor)->bool:
	var data:=_find(c,who.uid)
	if data.size()!=64:return false
	var pos:=Vector3(data[1],data[2],data[3])
	if pos.distance_to(who.car.position)>.25 or absf(data[25]-who.car.damage.body)>.001:return false
	for w in 4:
		if absf(data[32+w*8+6]-who.car.damage.suspension[w])>.001:return false
		if absf(data[32+w*8+7]-who.car.damage.alignment[w])>.001:return false
	return true

func _impact(event:Array,events:Dictionary)->void:
	if event.size()==5 and event[2].is_finite() and event[3].is_finite():
		events[event[1]]=maxf(events.get(event[1],0.),event[4])

func run()->void:
	path="user://qa-motoring-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(5)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	check(a.ready and b.ready,"Dois clientes de condução")
	if not a.ready or not b.ready:
		await done()
		return
	var p:Actor=server.accounts[a.uid]
	var q:Actor=server.accounts[b.uid]
	a.command("base","",0)
	b.command("base","",1)
	await frames(36)
	var shop:Vector3=server.city.plan.addresses.dealer.pos
	p.walker.warp(shop+Vector3(2.,.16,0.))
	q.walker.warp(shop+Vector3(-2.,.16,0.))
	await frames(12)
	a.command("test")
	b.command("test")
	await frames(40)
	check(p.driving and q.driving and p.car!=q.car and a.state.driving and b.state.driving,"Dois test-drives simultâneos")
	if not p.car or not q.car:
		await done()
		return
	var gap:=q.car.position.distance_to(p.car.position)
	check(gap>2.8 and p.car.damage.body==1. and q.car.damage.body==1.,"Saída da loja em vagas separadas",gap)
	check(a.vehicles.size()==128 and b.vehicles.size()==128 and _matches(a,q) and _matches(b,p),"Cada condutor recebe ambos os carros na loja")
	var ea:={}
	var eb:={}
	a.event.connect(_impact.bind(ea))
	b.event.connect(_impact.bind(eb))
	for driver:Actor in [p,q]:
		var sign_z:=1. if driver==p else -1.
		driver.car.reposition(Vector3(235.+.23*sign_z,.507,229.+10.*sign_z))
		driver.car.rotation.y=0. if driver==p else PI
		driver.car.linear_velocity=Vector3.FORWARD*sign_z*12.
		for tire in driver.car.wheels:tire.spin=12./Actor.Car.S.RADIUS
		driver.car.clutch=1.
		driver.car.reset_physics_interpolation()
	var axes:=Client.INITIAL.duplicate()
	var spin:=0.
	var min_delta:=100.
	for j in 95:
		if j>=24:axes[6]=1.
		a.move(axes)
		b.move(axes)
		await frames(4)
		spin=maxf(spin,absf(p.car.angular_velocity.y)+absf(q.car.angular_velocity.y))
		min_delta=minf(min_delta,p.car.position.z-q.car.position.z)
	check(p.on_course() and q.on_course() and min_delta>3.4 and min_delta<4.8,"Os dois corpos permanecem separados no terminal",min_delta)
	check(spin>.2 and p.car.damage.body<.999 and q.car.damage.body<.999,"Impulso angular e avarias após contato deslocado",[spin,p.car.damage.body,q.car.damage.body])
	check(ea.get(p.uid,0)>400 and ea.get(q.uid,0)>400 and ea==eb,"Eventos físicos de ambos entregues aos dois clientes",[ea.values(),eb.values()])
	# Bound the estimated work by the available kinetic energy. At equal
	# approach velocities both bodies share the work of a single collision.
	var work:=float(ea.get(p.uid,0.))+float(ea.get(q.uid,0.))
	var budget:=.5*(p.car.mass+q.car.mass)*12.*12.
	check(work>budget*.35 and work<=budget and p.car.damage.body>.1 and q.car.damage.body>.1,"Energia distribuída dentro do orçamento cinético em joules",[work,budget])
	check(p.account.fines==0 and q.account.fines==0 and p.account.incidents.is_empty() and q.account.incidents.is_empty(),"Nenhuma infração urbana na pista")
	check(_matches(a,p) and _matches(a,q) and _matches(b,p) and _matches(b,q),"Lataria, suspensão e alinhamento sincronizados")
	check(p.car.speed<.55 and q.car.speed<.55,"Frenagem de ambos após contato",[p.car.speed,q.car.speed])
	check((await order(a,"reset"))=="","Primeiro condutor usa a vaga de reposição")
	var health:=p.car.damage.body
	await frames(18)
	check((await order(b,"reset"))!="" and q.car.position.distance_to(p.car.position)>8.,"Segundo condutor não pode sobrepor o veículo")
	check((await order(a,"leave"))=="" and not p.driving and p.car.hand==1. and p.car.damage.body==health,"Saída segura, freio de estacionamento e dano mantido")
	check((await order(a,"enter"))=="" and p.driving,"Reentrada no mesmo veículo")
	a.leave()
	await frames(160)
	var again:=await connect_to_city(a)
	await frames(50)
	check(again.ready and again.state.driving and p.car.damage.body==health and _matches(again,p) and _matches(again,q),"Reconexão recupera os dois carros e os danos")
	# A moving car against a free stationary one has only half of its
	# translational energy available for crushing, even with the same mass.
	ea.clear()
	eb.clear()
	again.event.connect(_impact.bind(ea))
	for driver:Actor in [p,q]:
		driver.car.reposition(Vector3(238.,.507,245. if driver==p else 235.))
		driver.car.clutch=1.
		driver.car.linear_velocity=Vector3.FORWARD*(12. if driver==p else 0.)
		for tire in driver.car.wheels:tire.spin=driver.car.linear_velocity.length()/Actor.Car.S.RADIUS
		driver.car.reset_physics_interpolation()
	axes[6]=0.
	var transfer:=0.
	for j in 36:
		again.move(axes)
		b.move(axes)
		await frames(4)
		transfer=maxf(transfer,-q.car.linear_velocity.z)
	work=float(ea.get(p.uid,0.))+float(ea.get(q.uid,0.))
	budget=.5*p.car.mass*q.car.mass/(p.car.mass+q.car.mass)*12.*12.
	check(transfer>3. and q.car.position.z<233.,"Veículo em repouso recebe impulso real",transfer)
	check(ea.size()==2 and ea==eb and work>budget*.3 and work<=budget,"Choque traseiro respeita a massa reduzida e replica os danos",[work,budget])
	await done()
