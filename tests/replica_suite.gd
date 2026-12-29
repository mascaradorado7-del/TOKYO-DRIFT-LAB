## Packet size, prioritization and quantization on a full city server.
extends "res://tests/network_suite.gd"
const Wire=Actor.VehicleCodec

func run()->void:
	path="user://qa-replicas-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(5)
	var group:Array[Actor]=[]
	var dealer:Vector3=server.city.plan.addresses.dealer.pos
	for i in 14:
		var c:=await connect_to_city()
		if not c.ready or (await order(c,"base","",i%2))!="":break
		var a:Actor=server.accounts[c.uid]
		a.walker.warp(dealer+Vector3(2.,.16,0))
		await frames(3)
		if (await order(c,"test"))!="":break
		a.car.reposition(Vector3(185.+4.25*i,.507,220.))
		group.append(a)
		await frames(3)
	check(group.size()==14,"Quatorze condutores ativos no terminal",group.size())
	if group.size()!=14:
		await done()
		return
	await frames(96)
	var first:Client=clients[0]
	var end:Client=clients[-1]
	var ranked:=[]
	for i in range(0,first.vehicles.size(),64):ranked.append(int(first.vehicles[i]))
	check(ranked.size()==11 and ranked[0]==first.uid and ranked[1]==group[1].uid and ranked[-1]==group[10].uid and not ranked.has(end.uid),"Estado próprio e dez carros mais próximos",ranked.size())
	check(end.vehicles.size()==704 and end.vehicles[0]==end.uid and end.vehicles[64]==group[12].uid,"Seleção por distância também no extremo oposto")
	check(server.channel.largest_datagram<=1300 and server.channel.largest_datagram>=1200,"Pacote de veículos inteiro abaixo do limite",server.channel.largest_datagram)
	var owner:Actor=group[1]
	owner.car.power.gear=-1
	owner.car.power.rpm=3132.1
	owner.car.power.torque=-96.375
	owner.car.damage.body=.64197
	owner.car.damage.glass=.341
	owner.parts.indicator=-1
	owner.parts.fuel=5246.1
	owner.car.wheels[2].spin=123.234
	owner.car.damage.alignment[2]=-.13718
	owner.car.damage.suspension[2]=.83
	owner.car.wheels[2].slip=.6092
	owner.car.wheels[2].angle=5.12312
	owner.capture()
	var own:=owner.veh_state
	var data:=Wire.decode(own,owner.remote_state)
	check(data.size()==128 and data.slice(0,64)==own and owner.remote_state.size()==100,"Dados do condutor intactos e vizinho em 100 bytes")
	check(data[78]==-1 and data[85]==-1 and data[82]==own[18] and absf(data[79]-own[15])<.6 and absf(data[80]-own[16])<.15 and absf(data[84]-own[20])<.55,"Ré, seta, operação, giro, torque e tanque")
	check(absf(data[89]-own[25])<.00002 and absf(data[91]-own[27])<.002 and absf(data[118]-own[54])<.00002 and absf(data[119]-own[55])<.00002,"Lataria, vidro, suspensão e alinhamento")
	check(absf(data[113]-own[49])<.15 and absf(data[114]-own[50])<.00006 and absf(data[116]-own[52])<.032,"Rotação, posição e deslizamento do pneu")
	check(Wire.decode(own,owner.remote_state.slice(0,99)).is_empty() and Wire.decode(own.slice(0,63),owner.remote_state).is_empty(),"Recusa de vetor incompleto")
	var crowded:=PackedByteArray()
	for i in 11:crowded.append_array(owner.remote_state)
	check(Wire.decode(own,crowded).is_empty(),"Recusa de excesso de réplicas")
	var parked:=group[1]
	check((await order(clients[1],"leave"))=="","Desembarque para o ensaio de interesse espacial")
	parked.walker.warp(server.city.plan.addresses.home.pos+Vector3.UP*.15)
	await frames(72)
	check(first.vehicles.size()==704 and first.vehicles[64]==parked.uid,"Veículo estacionado permanece perto do observador")
	check((await order(first,"leave"))=="","Observador volta a pé")
	group[0].clear_car()
	group[0].walker.warp(server.city.plan.addresses.k1.pos+Vector3.UP*.15)
	await frames(72)
	check(first.vehicles.is_empty(),"Sem estados de carro residuais na outra ponta da cidade")
	await done()
