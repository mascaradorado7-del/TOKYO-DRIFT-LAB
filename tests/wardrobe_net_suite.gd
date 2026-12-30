## Real ENet orders and replicated style. Seed positions only on server.
extends "res://tests/network_suite.gd"

func run()->void:
	path="user://qa-wardrobe-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(3)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	check(a.ready and b.ready,"Dois clientes na cidade")
	if not a.ready or not b.ready:
		await done()
		return
	await order(a,"base","",1)
	await order(b,"base")
	var owner:Actor=server.accounts[a.uid]
	var other:Actor=server.accounts[b.uid]
	server.clock.seconds=14.*150.
	var point:Vector3=server.city.plan.addresses.clothes.pos
	check((await order(a,"clothes","gala"))!="" and owner.account.balance==100000,"Sem venda remota em casa")
	owner.walker.warp(point+Vector3(1.6,.14,.8))
	other.walker.warp(point+Vector3(-1.7,.14,.8))
	await frames(40)
	check((await order(a,"clothes","../metro"))!="" and (await order(a,"equip","oni"))!="","Recusa caminho e acessório sem dono")
	check((await order(a,"clothes","metro"))=="" and owner.account.balance==13000,"Compra de Metrô em conta feminina")
	check((await order(a,"clothes","oni"))!="" and owner.account.inventory==["metro"] and owner.account.balance==13000,"Saldo insuficiente desfaz a segunda compra")
	check((await order(b,"clothes","oni"))=="" and (await order(b,"clothes","cap"))=="" and other.account.equipped=={"hat":"cap"},"Sem sobreposição de adereços")
	check((await order(b,"equip","oni"))=="" and other.account.equipped=={"mask":"oni"} and other.account.balance==37000,"Reutilização sem cobrança")
	await frames(46)
	check(a.styles.get(b.uid,[{}])[0]=={"mask":"oni"} and b.styles.get(a.uid,[{}])[0]=={"outfit":"metro"},"Atualização de visual nos dois clientes")
	point=server.city.plan.addresses.dealer.pos
	owner.walker.warp(point+Vector3(2.,.1,.8))
	other.walker.warp(point+Vector3(-2.,.1,.8))
	await frames(44)
	check((await order(a,"test","reto"))=="","Entrada no Reto")
	await frames(48)
	var row:Array=b.styles.get(a.uid,[])
	check(row.size()==3 and row[0]=={"outfit":"metro"} and row[2]=="reto" and b.vehicles.size()>=64,"Roupa e carro observados juntos")
	check((await order(a,"leave"))=="" and a.snapshot.equipped=={"outfit":"metro"},"Desembarque conserva a peça")
	await done()
