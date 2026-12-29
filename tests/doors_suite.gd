## Open hours, safety sensor and replication on the actual shopping streets.
extends "res://tests/network_suite.gd"

func passage(place:Vector3,x:=0.)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(place+Vector3(x,1,6.84),place+Vector3(x,1,9.5),1)
	return server.city.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func run()->void:
	path="user://qa-glass-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(4)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	if not a.ready or not b.ready:
		check(false,"Conexões para comparar as portas")
		await done()
		return
	await order(a,"base")
	await order(b,"base","",1)
	var p:Actor=server.accounts[a.uid]
	var q:Actor=server.accounts[b.uid]
	var city:=server.city
	var west:Vector3=city.plan.addresses.w1.pos
	var shop:Vector3=city.plan.addresses.clothes.pos
	server.clock.seconds=12.*150.
	await frames(36)
	check(city.fronts.size()==2 and passage(shop) and passage(west),"Dois vãos abertos em horário comercial")
	check(not passage(shop,-5.) and not passage(west,7.5),"Vidros laterais continuam sólidos")
	check(a.doors==65535 and b.doors==a.doors,"Abertura integral nos dois clientes",a.doors)
	p.walker.warp(shop+Vector3(0,.14,8.46))
	await frames(8)
	check(await order(a,"clothes","ember")!="" and p.account.balance==100000,"Servidor recusa pedido de fora da vitrine")
	p.walker.warp(shop+Vector3(0,5.5,0))
	await frames(8)
	check(await order(a,"clothes","ember")!="" and p.account.balance==100000,"Servidor recusa pedido no teto")
	p.walker.warp(shop+Vector3(9.1,.18,4.52))
	await frames(12)
	check(await order(a,"clothes","cobalt")=="" and p.account.balance==82000,"Servidor valida compra na extremidade da arara")
	p.walker.warp(shop+Vector3(0,.14,3.))
	q.walker.warp(west+Vector3(0,.14,11.))
	await frames(9)
	var balance:=p.account.balance
	server.clock.seconds=18.*150.
	await frames(103)
	check(city.fronts.w1.level>.4 and city.fronts.w1.level<.61 and city.fronts.clothes.level==1.,"Curso intermediário apenas na loja vazia",city.fronts.w1.level)
	await frames(171)
	check(passage(shop) and not passage(west),"Cliente no interior mantém a saída aberta")
	check(a.doors==b.doors and b.doors==city.door_state and a.doors in [255,65280],"Painéis independentes nos dois clientes",a.doors)
	check(await order(a,"clothes","ember")!="" and p.account.balance==balance,"A saída livre não autoriza compra após as 18h")
	var move:=Client.INITIAL.duplicate()
	move[1]=1.
	move[3]=1.
	for i in 54:
		a.move(move)
		await frames(4)
		if p.point().z-shop.z>10.7:break
	a.move(Client.INITIAL)
	await frames(58)
	check(p.point().z-shop.z>10. and city.fronts.clothes.level<1.,"Saída a pé e início do fechamento",p.point()-shop)
	# Re-enter the sensor as the panels are moving.
	p.walker.warp(shop+Vector3(0,.15,8.31))
	await frames(126)
	check(city.fronts.clothes.level==1. and passage(shop),"Sensor reabre ao encontrar alguém no limiar")
	p.walker.warp(shop+Vector3(0,.14,11.8))
	await frames(280)
	check(not passage(shop) and a.doors==0 and b.doors==0,"Fechamento efetivo após a última saída",[a.doors,b.doors])
	move[1]=-1.
	for i in 32:
		b.move(move)
		await frames(4)
	b.move(Client.INITIAL)
	await frames(18)
	check(q.point().z-west.z>8.35 and q.point().z-west.z<8.75,"Colisão física com a porta fechada",q.point()-west)
	server.clock.seconds=6.*150.
	await frames(5)
	var guest:Server.Crowd.Resident=server.crowd.residents[19]
	var entry:=shop+Server.Crowd.Visit.ENTRY
	server.crowd._assign(guest,"clothes")
	guest.pos=entry
	guest.visible=true
	guest.next=guest.path.size()
	await frames(86)
	check(guest.shop and guest.pos.distance_to(entry)<.02 and not passage(shop,1.5),"O cliente da abertura aguarda na calçada")
	await frames(166)
	check(guest.pos.z-shop.z<8.1,"Entrada quando o vão está livre",guest.pos-shop)
	check(passage(shop) and passage(west) and a.doors==65535 and b.doors==65535,"Reabertura às 6h em ambos os setores")
	await done()
