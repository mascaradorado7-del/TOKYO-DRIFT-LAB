## Server + one network player using the actual HUD + another bidding client.
extends "res://tests/community_suite.gd"

func run()->void:
	destination=Channel.option("shots","")
	path="user://qa-trade-ui-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	var world:=SubViewport.new()
	world.own_world_3d=true
	world.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(world)
	world.add_child(server)
	if not server._open:
		check(false,"Porta local indisponível no ensaio")
		await done()
		return
	server.clock.seconds=20.25*150.
	server.clock.wet=.67
	server.clock.override=2
	await frames(3)
	app.join_city=true
	app.alias=""
	app.mp_port=suite_port
	root.add_child(app)
	var c:=app.online.client
	var b:=await connect_to_city()
	for i in 600:
		if c.ready:break
		await frames(1)
	if not c.ready or not b.ready:
		check(false,"Dois clientes conectados")
		await done()
		return
	await choose("start")
	await order(b,"base")
	var actor:Actor=server.accounts[c.uid]
	var other:Actor=server.accounts[b.uid]
	var dealer:Vector3=server.city.plan.addresses.dealer.pos
	actor.account.balance=2200000
	other.account.balance=2200000
	actor.walker.warp(dealer+Vector3(3.6,.16,1.))
	other.walker.warp(dealer+Vector3(-2.9,.16,-1.))
	server._notification_for(c.uid,"")
	await frames(80)
	app.action("use")
	check(app.hud.page=="dealer","Acesso físico à concessionária")
	await choose("buy")
	await choose("commit")
	await frames(125)
	check(not app.loan and app.account.balance==1300000 and actor.car!=null,"Compra inicial no painel")
	var registration:=app.account.active
	app.action("use")
	await choose("listings")
	check(app.hud.page=="board" and app.guide.title()=="Anúncios locais","Balcão integrado ao estabelecimento")
	await choose("price_car")
	await choose("adjust:1")
	await choose("price_review")
	check(app.hud.page=="review_sale" and app.online.desk.price==810000,"Valor local da prévia")
	await choose("close")
	check(app.hud.page=="price" and server.market.storage.book.stock.is_empty() and actor.car!=null,"Cancelar preserva propriedade")
	await choose("price_review")
	await choose("settle")
	check(app.hud.page=="" and app.loan and not actor.car and app.account.cars[registration].listing,"Confirmação retira veículo de circulação")
	await frames(100)
	await order(b,"listings")
	if b.catalog.get("lots",[]).is_empty():
		check(false,"Exposição acessível")
		await done()
		return
	var id:String=b.catalog.lots[0].id
	check((await order(b,"propose",id,750000))=="","Outro cliente propõe novo valor")
	app.action("use")
	await choose("listings")
	await choose("lot:"+id)
	await frames(128)
	var show:=app.online.desk.preview
	check(app.hud.page=="lot" and show and show.freeze and show.collision_layer==0 and show.collision_mask==0 and app.camera.subject==show,"Inspeção sem criação de veículo utilizável")
	await shot("inspecao")
	await choose("offers")
	var token:String=app.online.desk.lot.bids[0].token
	await choose("approve:"+token)
	check(app.hud.page=="review_sale" and app.online.desk.price==750000,"Valor da proposta vinculado à confirmação")
	await shot("proposta")
	await choose("settle")
	await frames(95)
	check(not is_instance_valid(show) and app.camera.subject==app.walker and app.account.balance==2050000 and b.snapshot.cars.has(registration),"Transferência e retorno da câmera")
	if not b.ready or not b.snapshot.cars.has(registration):
		await done()
		return
	await order(b,"select",registration)
	await frames(95)
	other.account.vehicle().mods={"paint":"paint","rims":"rims"}
	check((await order(b,"publish",registration,890000))=="","Comprador pode anunciar o bem adquirido")
	app.action("use")
	await choose("listings")
	if c.catalog.lots.is_empty():
		check(false,"Lote de revenda não encontrado")
		await done()
		return
	await choose("lot:"+c.catalog.lots[0].id)
	await frames(139)
	await shot("revenda")
	await choose("lot_parts")
	check(app.guide.options().size()==3,"Inspeção das duas modificações")
	await choose("close")
	await choose("review:purchase_lot")
	await choose("settle")
	await frames(50)
	check(app.account.balance==1160000 and app.account.cars.has(registration) and other.account.cars.is_empty() and not server.market.storage.book.stock.size(),"Recompra por preço fixo")
	app.action("use")
	await choose("phonecars")
	await choose("selectcar:"+registration)
	await frames(65)
	check(not app.loan and app.parts.options.get("paint")=="paint" and actor.car!=null,"Retirada no balcão com a pintura negociada")
	app.sounds.shutdown()
	await process_frame
	await process_frame
	c.leave()
	app.queue_free()
	await done()
