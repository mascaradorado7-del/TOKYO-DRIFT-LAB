extends SceneTree
const Tokyo=preload("res://main.gd")
const Account=Tokyo.Account
var app:Tokyo
var failures:=0
var checks:=0
var player:Account
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String,value:Variant="")->void:
	print("OK " if ok else "FAIL ",label," ",value)
	checks+=1
	if not ok:failures+=1
func frames(n:int)->void:
	for i in n:await physics_frame
func visit(key:String,driving:=false)->void:
	app.action("close")
	var p:Vector3=app.city.plan.addresses[key].pos
	if driving:
		app.car.reposition(p+Vector3.UP*.54)
		app.car.hand=1.
	else:
		app.walker.warp(p+Vector3(2.,.05,.94))
	await frames(70)
	if app.hud.page=="":app.action("use")
	await frames(5)
func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	player=app.account
	await frames(3)
	app.action("start")
	var con:=app.city.plan.addresses
	var c:=app.clock
	c.seconds=5.5*150
	c.advance(0)
	check(not c.open,"Loja fechada de madrugada")
	c.advance(150)
	check(c.open and c.hour==6.5,"Hora virtual em 150 s")
	c.advance(3600)
	check(c.hour==6.5,"Dia em 3600 s")
	c.override=4
	c.advance(70.)
	await frames(15)
	check(app.city.terrain.get_meta("surface")=="wet","Chuva afeta contato")
	c.override=0
	c.wet=0
	await visit("clothes")
	check(app.hud.page=="clothes","Visita à Yokaze",app.hud.page)
	app.action("fit:cobalt")
	app.action("cancel")
	check(player.inventory.is_empty() and player.balance==100000 and app.walker.avatar.style.is_empty(),"Cancelar provador")
	app.action("fit:mask")
	app.action("purchase")
	check(player.balance==54000 and player.equipped.get("mask")=="mask","Compra de máscara")
	var seq:=player.last_seq
	check(player.order(seq,"clothes","cap",0,con.clothes,true)!="" and player.balance==54000,"Recusa repetição")
	check(player.order(seq+1,"clothes","mask",0,con.clothes,true)!="" and player.inventory.size()==1,"Sem compra duplicada")
	await visit("home")
	app.action("furnish")
	app.action("commit")
	check(player.balance==40000 and app._furniture.has("home"),"Mobília persistente")
	app.action("job:sales")
	await visit("dealer")
	app.action("buy")
	app.action("commit")
	check(player.cars.is_empty() and player.balance==40000,"Recusa saldo insuficiente")
	app.action("cancel")
	app.action("task")
	player.tick(25,true)
	app.walker.warp(con.dealer.pos+Vector3(-3,.04,-2))
	await frames(5)
	app.action("use")
	app.action("task")
	check(player.balance>41800 and player.work_time>24,"Trabalho realizado e pago",player.balance)
	player.tick(400,false)
	check(player.work_time<36,"Sem remuneração ociosa")
	# Deterministic fixture funds only for testing purchases blocked above.
	player._entry(2000000,"Fixture")
	await visit("dealer")
	app.action("buy")
	app.action("commit")
	await frames(55)
	check(player.cars.size()==1 and not app.loan,"Compra transfere S15")
	app.action("vehicle")
	await frames(200)
	check(not app.driver.walking and app.car.power.running,"Entrada e partida")
	var fuel:=app.parts.fuel
	app.driver.automatic=true
	app.driver.keys[KEY_W]="gas"
	await frames(160)
	check(app.parts.fuel<fuel and app.car.speed>1,"Consumo e primeira automática",[app.parts.fuel,app.car.speed])
	app.driver.reset()
	await visit("nw",true)
	check(app.hud.page=="fuel","Interface do posto",app.hud.page)
	var before:=player.balance
	check(player.order(player.last_seq+1,"fuel","",7000,con.nw,true)!="" and player.balance==before,"Sem transbordamento")
	app.action("plus")
	app.action("payfuel")
	check(player.balance==before-5500 and app.parts.fuel>fuel+1098,"11 L a F$ 5/L",[before-player.balance,app.parts.fuel])
	await visit("garage",true)
	check(app.hud.page=="garage","Oficina acessível")
	app.action("parts")
	app.action("mod:paint")
	app.action("cancel")
	check(not app.parts.options.has("paint"),"Cancelar pintura")
	app.action("mod:paint")
	app.action("commit")
	check(app.parts.options.get("paint")=="paint" and app.parts.finish.has("body"),"Pintura instalada")
	await visit("garage",true)
	app.action("parts")
	app.action("mod:spring")
	app.action("commit")
	check(app.car.wheels[0].spring_factor==1.14,"Ajuste mecânico de mola")
	app.car.damage.engine=.62
	app._sync()
	await visit("garage",true)
	app.action("repairs")
	app.action("repair:engine")
	var price:=app.account.quote("engine")
	before=player.balance
	app.action("commit")
	check(price>0 and app.car.damage.engine==1. and player.balance==before-price,"Reparo altera saúde e saldo",price)
	await frames(120)
	app.action("vehicle")
	await frames(25)
	check(app.driver.walking and app.walker.visible,"Saída do carro")
	app.action("tow")
	check(player.vehicle().held and app.loan,"Retenção sem remover registro")
	app.action("recover")
	check(player.vehicle().get("transit",false),"Remoção em curso")
	for k in 220:app.services.advance(1.)
	check(not player.vehicle().transit,"Entrega ao depósito")
	player.fine(800,"Teste")
	await visit("depot")
	app.action("recover")
	check(player.vehicle().held,"Retirada impedida com débito")
	await visit("k2")
	app.action("pay")
	check(player.fines==0,"Regularização")
	await visit("depot")
	app.action("recover")
	check(not player.vehicle().held and not app.loan,"Recuperação no depósito")
	var store:="user://test-%d.save"%Time.get_ticks_usec()
	var backup:=Account.new(player.uid,store)
	check(backup.restore(player.snapshot()) and backup.save() and backup.save(),"Gravação atômica com cópia")
	var loaded:=Account.new(player.uid,store)
	check(loaded.load_save() and loaded.snapshot()==player.snapshot(),"Restauração sem perda")
	DirAccess.remove_absolute(store)
	DirAccess.remove_absolute(store+".old")
	await visit("dealer")
	before=player.balance
	app.action("sell")
	app.action("commit")
	check(player.cars.is_empty() and player.balance==before+Account.RESALE,"Revenda autorizada")
	check(player.order(player.last_seq+1,"sell","",0,con.dealer,true)!="" and player.balance==before+Account.RESALE,"Sem revenda duplicada")
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
