## Authentic gameplay requests. Only the test fixture moves accounts to Tōto.
extends "res://tests/network_suite.gd"

func run()->void:
	path="user://qa-body-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(3)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	if not (a.ready and b.ready):
		check(false,"Dois clientes conectados")
		await done()
		return
	await order(a,"base")
	await order(b,"base")
	var owner:Actor=server.accounts[a.uid]
	var other:Actor=server.accounts[b.uid]
	var point:Vector3=server.city.plan.addresses.dealer.pos
	owner.walker.warp(point+Vector3(2,.14,.8))
	other.walker.warp(point+Vector3(-2,.14,.8))
	await frames(45)
	for model in ["interceptor","../cars","tipo155"]:
		check((await order(a,"test",model))!="" and not owner.car,"Sem ensaio de modelo indevido",model)
	check((await order(a,"test","stingray"))=="" and owner.model_id=="stingray" and a.state.model=="stingray","Teste registrado pelo servidor")
	await frames(35)
	check(b.styles.get(a.uid,[]).size()==3 and b.styles[a.uid][2]=="stingray","Estilo remoto da carroceria")
	await order(a,"leave")
	owner.account.balance=1800000
	other.account.balance=1800000
	owner.walker.warp(point+Vector3(2,.14,.8))
	await frames(32)
	check((await order(a,"buy","interceptor"))!="" and owner.account.cars.is_empty(),"Sem compra de viatura")
	check((await order(a,"buy","e30"))=="" and owner.account.vehicle().get("model")=="e30" and owner.model_id=="e30","Compra muda o registro e o modelo")
	await frames(82)
	check(b.styles.get(a.uid,[]).size()==3 and b.styles[a.uid][2]=="e30","Estilo atualizado sem troca de conta")
	var key:=owner.account.active
	check((await order(a,"publish",key,790000))=="","Anúncio do modelo importado")
	await order(b,"listings")
	if b.catalog.get("lots",[]).is_empty():
		check(false,"Anúncio visível no segundo cliente")
		await done()
		return
	var lot:Dictionary=b.catalog.lots[0]
	check(lot.title.contains("E30") and lot.details.get("model")=="e30","Metadados do mostruário")
	check((await order(b,"purchase_lot",lot.id,790000))=="" and other.account.cars[key].model=="e30","Transferência entre jogadores conserva a carroceria")
	await done()
