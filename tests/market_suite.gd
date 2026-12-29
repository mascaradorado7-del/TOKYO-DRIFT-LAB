## Real network operations at each physical sales desk in Tokyo. Only the
## server fixture credits buyers, relocates actors and simulates a power cut.
extends "res://tests/network_suite.gd"
const Exchange=Server.Exchange

func run()->void:
	path="user://qa-lots-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	if not server._open:
		check(false,"Porta local indisponível no ensaio")
		await done()
		return
	await frames(3)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	var c:=await connect_to_city()
	if not (a.ready and b.ready and c.ready):
		check(false,"Três contas distintas")
		await done()
		return
	var p:Actor=server.accounts[a.uid]
	var q:Actor=server.accounts[b.uid]
	var r:Actor=server.accounts[c.uid]
	var dealer:Vector3=server.city.plan.addresses.dealer.pos+Vector3.UP*.14
	var home:Vector3=server.city.plan.addresses.apt1.pos+Vector3.UP*.1
	var market:=server.market
	var store:=market.storage
	await order(a,"base")
	await order(b,"base")
	await order(c,"base")
	check((await order(a,"listings"))!="" and (await order(a,"publish","fake",790000))!="","Sem anúncios longe do imóvel e da loja")
	var j:=0
	for user:Actor in [p,q,r]:
		user.account.balance=2200000
		user.walker.warp(dealer+Vector3(2.+j,0,1.))
		j+=1
	await frames(75)
	check((await order(a,"buy","s15"))=="" and p.car!=null,"Compra local do veículo pelo anunciante")
	if not p.car:
		await done()
		return
	var serial:=p.account.active
	await frames(150)
	p.car.damage.engine=.73
	check((await order(a,"publish",serial,790000))!="" and p.car!=null,"Motor avariado impede anúncio")
	p.car.damage.engine=1.
	p.parts.fuel=2477.
	p.account.vehicle().mods={"paint":"red","ecu":"ecu"}
	check((await order(a,"publish",serial,1000))!="","Faixa de preços aplicada no servidor")
	check((await order(b,"publish",serial,790000))!="","Terceiro não anuncia veículo alheio")
	check((await order(a,"publish",serial,790000))=="" and p.car==null and p.account.cars[serial].listing,"Depósito em exposição sem cópia no mundo")
	check((await order(a,"select",serial))!="" and (await order(a,"sell",serial))!="","Veículo anunciado indisponível para uso ou venda paralela")
	await order(b,"listings")
	if b.catalog.get("lots",[]).is_empty():
		check(false,"Concessionária recebeu anúncio",b.catalog)
		await done()
		return
	var lot:Dictionary=b.catalog.lots[0]
	check(lot.title=="S15 Spec-R" and lot.price==790000 and lot.details.mods.paint=="red" and lot.details.fuel==2477 and not lot.has("uid") and not lot.has("key"),"Inspeção de peças sem dados de conta")
	check((await order(b,"withdraw",lot.id))!="" and (await order(a,"purchase_lot",lot.id,790000))!="","Sem retirada por outro ou autocompra")
	check((await order(b,"purchase_lot",lot.id,709000))!="","Preço divergente")
	check((await order(a,"withdraw",lot.id))=="" and not p.account.cars[serial].listing and store.book.stock.is_empty(),"Cancelamento libera o registro")
	await frames(90)
	check((await order(a,"select",serial))=="" and p.car!=null,"Retirada do mesmo carro")
	await frames(130)
	check((await order(a,"publish",serial,820000))=="" and (await order(b,"listings"))=="","Novo anúncio")
	var id:String=b.catalog.lots[0].id
	check(id!=lot.id and (await order(b,"purchase_lot",lot.id,790000))!="","Número antigo não aceita nova compra")
	q.account.balance=830000
	q.account._fare=20000
	check((await order(b,"purchase_lot",id,820000))!="" and q.account.cars.is_empty(),"Saldo reservado não pode ser gasto")
	q.account._fare=0
	q.account.balance=2200000
	var combined:int=p.account.balance+q.account.balance+r.account.balance
	b.command("purchase_lot",id,820000)
	c.command("purchase_lot",id,820000)
	await frames(70)
	check((b.receipts[-1][2]=="")!=(c.receipts[-1][2]=="") and p.account.cars.is_empty() and q.account.cars.size()+r.account.cars.size()==1,"Duas compras simultâneas têm um único vencedor")
	check(store.book.stock.is_empty() and p.account.balance==2120000 and p.account.balance+q.account.balance+r.account.balance==combined,"Conservação de Fury e fim da exposição")
	var winner:=q if q.account.cars.has(serial) else r
	var client:=b if winner==q else c
	var car:Dictionary=winner.account.cars.get(serial,{})
	check(not car.is_empty() and car.mods.ecu=="ecu" and not car.listing and absf(car.fuel-2477)<1 and (await order(client,"select",serial))=="" and winner.car!=null,"Entrega do registro original com combustível e peças")
	check(a.snapshot.balance==2120000 and a.snapshot.cars.is_empty(),"Recibo ao vendedor sem ação adicional")
	await frames(125)
	p.walker.warp(home)
	q.walker.warp(home+Vector3.RIGHT)
	r.walker.warp(home-Vector3.RIGHT)
	await frames(85)
	a.command("property","apt1")
	b.command("property","apt1")
	await frames(75)
	check((a.receipts[-1][2]=="")!=(b.receipts[-1][2]=="") and store.book.owners.has("apt1"),"Primeira aquisição simultânea de um imóvel")
	var seller:=a if store.book.owners.get("apt1")==a.uid else b
	var owner:Actor=server.accounts[seller.uid]
	check((await order(seller,"furnish","apt1"))=="" and (await order(seller,"publish","apt1",700000))=="","Casa mobiliada em exposição")
	check((await order(c,"listings"))=="" and c.catalog.lots.size()==1 and c.catalog.lots[0].details.furnished,"Inspeção da casa")
	if c.catalog.lots.is_empty():
		await done()
		return
	id=c.catalog.lots[0].id
	check((await order(c,"propose",id,650000))=="" and (await order(seller,"listings"))=="","Proposta entre visitantes do imóvel")
	var token:String=seller.catalog.lots[0].bids[0].token
	check((await order(c,"approve",token,650000))!="" and (await order(seller,"approve",token,600000))!="","Apenas o titular aceita o valor exato")
	check((await order(c,"revoke_bid",token,650000))=="" and (await order(seller,"approve",token,650000))!="","Retirada da proposta impede aceite tardio")
	await frames(90)
	await order(c,"propose",id,600000)
	market.advance(91.)
	check(market.bids.is_empty(),"Expiração da proposta")
	await order(c,"propose",id,550000)
	r.walker.warp(dealer)
	await frames(40)
	check(market.bids.is_empty(),"Sair do local encerra negociação")
	r.walker.warp(home-Vector3.RIGHT)
	await frames(35)
	await order(c,"propose",id,600000)
	await order(seller,"listings")
	token=seller.catalog.lots[0].bids[0].token
	var was:=r.account.balance
	check((await order(seller,"approve",token,600000))=="" and store.book.owners.apt1==c.uid and r.account.balance==was-600000,"Aceite presencial transfere propriedade e preço acordado")
	check(not owner.account.homes.has("apt1") and not owner.account.furniture.has("apt1") and c.snapshot.furniture.has("apt1") and c.snapshot.homes.has("apt1"),"Transferência de mobília e atualização do segundo cliente")
	var reloaded:=Exchange.Store.new(server.registry)
	var disk_buyer:=server.registry.profile(c.uid,false)
	var disk_owner:=server.registry.profile(owner.uid,false)
	check(not reloaded.locked and reloaded.book==store.book and disk_buyer.homes.has("apt1") and disk_buyer.balance==was-600000 and not disk_owner.homes.has("apt1"),"Livro e perfis após reabrir arquivos")
	# Ordering of a process crash: intent durable, first account replaced,
	# second and book still on their previous revisions. No keys in journal.
	var new_state:=store.book.duplicate(true)
	new_state.owners.apt1=owner.uid
	disk_buyer.homes.erase("apt1")
	disk_buyer.furniture.erase("apt1")
	disk_owner.homes.append("apt1")
	disk_owner.furniture.apt1=true
	disk_buyer._entry(500000,"Venda • recuperação")
	disk_owner._entry(-500000,"Compra • recuperação")
	var intent:=reloaded.prepare(new_state,[disk_buyer,disk_owner])
	check(reloaded._write(Exchange.Store.PENDING,intent) and reloaded._write(str(disk_buyer.uid)+".save",disk_buyer.snapshot()),"Simulação de interrupção entre as gravações")
	var recovery:=Exchange.Store.new(server.registry)
	var second:=Exchange.Store.new(server.registry)
	var restored:=server.registry.profile(c.uid,false)
	var restored_owner:=server.registry.profile(owner.uid,false)
	check(not recovery.locked and recovery.book.owners.apt1==owner.uid and not FileAccess.file_exists(path.path_join(Exchange.Store.PENDING)),"Recuperação completa antes de novas vendas")
	check(second.book==recovery.book and restored.balance==disk_buyer.balance and restored_owner.balance==disk_owner.balance and not restored.homes.has("apt1") and restored_owner.homes.has("apt1"),"Reprocessamento sem duplicar créditos ou propriedade")
	await done()
