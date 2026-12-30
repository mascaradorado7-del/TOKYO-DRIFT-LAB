## Ensure temporary unavailability follows the dispatched unit, including
## a delayed call, a duplicate and two simultaneous observers in Tokyo.
extends "res://tests/network_suite.gd"

func _status(c:Client,id:int)->int:
	var packet:=c.residents
	for i in range(0,packet.size(),7):
		if int(packet[i])==id:return int(packet[i+5])
	return -1

func run()->void:
	path="user://qa-aid-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(3)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	if not a.ready or not b.ready:
		check(false,"Dois clientes na cidade")
		await done()
		return
	await order(a,"base")
	await order(b,"base","",1)
	var owner:Actor=server.accounts[a.uid]
	var other:Actor=server.accounts[b.uid]
	owner.walker.warp(server.city.plan.addresses.dealer.pos+Vector3(2,.14,.8))
	await frames(32)
	if (await order(a,"test"))!="":
		check(false,"Veículo de ensaio")
		await done()
		return
	var person:Server.Crowd.Resident=server.crowd.residents[5]
	var witness:Server.Crowd.Resident=server.crowd.residents[6]
	var at:=Vector3(65.,0.,-112.)
	other.walker.warp(at+Vector3(5.,.15,8.4))
	owner.car.reposition(at+Vector3(0,.51,4.))
	await frames(10)
	for p:Server.Crowd.Resident in [person,witness]:
		if p.shop:p.shop.cancel(p)
		p.visible=true
		p.pos=at if p==person else at+Vector3.RIGHT*4.75
		p.state="waiting"
		p.timer=12.
		p.speed=0.
	owner.car.hand=0.
	owner.car.brake=0.
	owner.car.clutch=1.
	owner.input_age=0.
	owner.car.linear_velocity=Vector3.FORWARD*4.5
	for wheel in owner.car.wheels:wheel.spin=4.5/owner.car.S.RADIUS
	for tick in 100:
		await frames(1)
		if person.sick>0.:break
	var aid=server.crowd.aid
	check(aid.incidents.has(person.id) and not person.visible and witness.state=="assist","Servidor registrou e chamou uma testemunha")
	if not aid.incidents.has(person.id):
		await done()
		return
	var ticket:int=aid.incidents[person.id].ticket
	var event:Dictionary=server.dispatch.records[ticket]
	check(event.owner==a.uid and event.kind=="rescue" and int(event.subject)==person.id,"Chamado associado ao condutor e morador corretos")
	check(server.dispatch.request("rescue",at,a.uid,3,str(person.id))<0 and not aid.begin(person,ticket),"Sem segundo chamado")
	aid.service("done",ticket+1,event)
	check(person.sick>0.,"Um encerramento alheio não libera o morador")
	await frames(200)
	var turnout:=person.pos.distance_to(at)
	check(person.visible and person.state=="aid" and turnout>6. and turnout<17.,"Espera em área fora da faixa de circulação",turnout)
	check(_status(a,person.id)&16!=0 and _status(b,person.id)&16!=0 and _status(a,person.id)>=0 and _status(b,person.id)>=0,"Dois clientes observam atendimento")
	check(owner.account.fines>=2800 and owner.account.incidents.size()==1 and other.account.fines==0,"Uma única cobrança ao condutor")
	# Hold the real dispatched responder 35 extra simulation seconds, exceeding
	# the old independent 30 s disappearance timer.
	var crew:Dictionary={}
	for u in server.dispatch.units:
		if u.ticket==ticket:crew=u
	check(not crew.is_empty() and event.state=="travel","Equipe da cidade em deslocamento")
	if crew.is_empty():
		await done()
		return
	var reached:=false
	for turn in 200:
		await frames(24)
		if event.state=="treat":
			reached=true
			break
	check(reached and witness.state=="assist","Testemunha aguarda até a chegada",server.dispatch.elapsed)
	crew.until+=35.
	await frames(3750)
	check(person.sick>0 and person.visible and person.state=="care" and witness.state=="assist","Atraso não antecipa a recuperação")
	await frames(1150)
	check(event.state=="done" and person.sick==0. and not person.visible and person.state=="home","Retorno à residência somente após conclusão")
	check(witness.state!="assist" and not aid.helpers.has(witness.id) and not aid.incidents.has(person.id),"Testemunha retoma a rotina")
	check(_status(a,person.id)==-1 and _status(b,person.id)==-1,"Retirada nas duas réplicas")
	await done()
