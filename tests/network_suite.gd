## Two real ENet endpoints and a server sharing Tokyo's physics space. Only
## this runner may seed fixtures or position an actor, never a network packet.
extends SceneTree
const Server=preload("res://net/server.gd")
const Client=preload("res://net/client.gd")
const Channel=Server.Channel
const Actor=Server.Actor
var suite_port:=_local_port()

# Ask the OS for an unused UDP port. PID-based choices sometimes conflict
# with outgoing connections on the same runner.
func _local_port()->int:
	var probe:=PacketPeerUDP.new()
	if probe.bind(0,"127.0.0.1")!=OK:return -1
	var selected:=probe.get_local_port()
	probe.close()
	return selected

var server:=Server.new()
var clients:=[]
var checks:=0
var failures:=0
var path:=""

func _initialize()->void:run.call_deferred()
func check(ok:bool,title:String,v:Variant="")->void:
	checks+=1
	if not ok:failures+=1
	print("OK " if ok else "FAIL ",title," ",v)
func frames(n:int)->void:
	for i in n:
		await physics_frame
		for c:Client in clients:c.advance()

func connect_to_city(old:Client=null)->Client:
	var c:=Client.new()
	if old:
		c.uid=old.uid
		c.key=old.key.duplicate()
	c.start(suite_port)
	clients.append(c)
	for t in 720:
		await frames(1)
		if c.ready or c.reason!="":break
	return c

func order(c:Client,op:String,item:="",amount:=0)->String:
	if not c.command(op,item,amount):return "link busy"
	for f in 720:
		await frames(1)
		if not c.waiting:return c.receipts[-1][2] if c.receipts.size() else "missing receipt"
	return "timeout"

func done()->void:
	for c in clients:c.leave()
	server.shutdown()
	await frames(3)
	var dir:=DirAccess.open(path)
	if dir:
		for file in dir.get_files():dir.remove(file)
		DirAccess.remove_absolute(path)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)

func run()->void:
	path="user://qa-city-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	check(a.ready and b.ready and a.uid!=b.uid and server.peak==2,"Contas distintas na mesma cidade")
	if not a.ready or not b.ready:
		await done()
		return
	var p:Actor=server.accounts[a.uid]
	var q:Actor=server.accounts[b.uid]
	var cells:=server.city.plan.addresses
	a.command("base","",0)
	b.command("base","",1)
	await frames(60)
	check(a.snapshot.base==0 and b.snapshot.base==1 and a.snapshot.balance==100000 and a.snapshot.cars.is_empty(),"Escolhas simultâneas e patrimônios iniciais")
	check(a.avatars.size()==18 and b.avatars.size()==18 and a.residents.size()>0 and b.cabs.size()>0,"Estado urbano compartilhado")
	check(absf(a.hour_seconds-b.hour_seconds)<.2 and absf(a.weather-server.clock.wet)<.02,"Relógio e umidade")
	server.clock.override=3
	await frames(24)
	check(a.sky_override==3 and b.sky_override==3 and absf(a.weather-server.clock.wet)<.03,"Mudança de clima do servidor propagada")
	server.clock.override=-1
	check(server.city.under_roof(cells.dealer.pos+Vector3.UP*1.5) and not server.city.under_roof(cells.dealer.curb+Vector3.UP*1.5),"Cobertura de chuva e rua descoberta")
	check(server.city.roof.get_pixel(480,379).r*32>6 and server.city.roof.get_pixel(480,400).r<.01,"Máscara de altura sob o teto e fora dele")
	var old:=p.point()
	var axes:=Client.INITIAL.duplicate()
	axes[0]=1.
	axes[3]=1.
	for i in 23:
		a.move(axes)
		await frames(4)
	check(p.point().x>old.x+1. and p.point().x<old.x+4.,"Movimento limitado pela simulação",p.point().x-old.x)
	a.move(Client.INITIAL)
	await frames(40)
	var j:=0 if b.avatars[0]==p.uid else 9
	check(absf(b.avatars[j+1]-p.point().x)<.12,"Replicação remota",b.avatars[j+1])
	check((await order(a,"clothes","ember"))!="","Recusa de compra fora da loja")
	var bogus:=Client.new()
	bogus.uid=a.uid
	bogus.key=Crypto.new().generate_random_bytes(32)
	var denied:=await connect_to_city(bogus)
	check(not denied.ready and denied.reason!="","Sem acesso com chave incorreta")
	denied.leave()
	var clone:=await connect_to_city(b)
	check(not clone.ready and clone.reason!="","Sem duas sessões para a mesma conta")
	clone.leave()
	p.walker.warp(cells.clothes.pos+Vector3.UP*.19)
	q.walker.warp(cells.clothes.pos+Vector3(1.,.19,0))
	await frames(8)
	a.command("clothes","ember")
	b.command("clothes","cobalt")
	await frames(60)
	check(p.account.balance==90000 and q.account.balance==82000 and not q.account.inventory.has("ember"),"Compras simultâneas com débitos isolados")
	var history:=p.account.history.size()
	a.link.send(1,[Channel.ACTION,a.sequence,"clothes","lime",0])
	await frames(32)
	check(p.account.history.size()==history and p.account.balance==90000 and a.receipts[-1][2]!="","Sequência já processada")
	check((await order(a,"balance","",90000000))!="" and p.account.balance==90000,"Saldo não é um comando")
	p.walker.warp(cells.k1.pos+Vector3.UP*.15)
	await frames(28)
	check(b.avatars.size()==9 and b.avatars[0]==q.uid,"Relevância espacial ao trocar de setor")
	p.walker.warp(cells.home.pos+Vector3.UP*.16)
	await frames(75)
	check((await order(a,"taxi","dealer"))=="" and (await order(b,"taxi","market"))=="" and p.trip_id!=q.trip_id,"Dois táxis reservados sem colisão de chamadas")
	await order(a,"taxi","dealer")
	await order(b,"taxi","market")
	check(p.trip_id==-1 and q.trip_id==-1 and p.account._fare==0 and q.account.balance==82000,"Liberação das reservas")
	p.walker.warp(cells.dealer.pos+Vector3(1.8,.15,0))
	await frames(28)
	var error:=await order(a,"test")
	check(error=="" and p.driving and p.car!=null and p.trial,"Teste autorizado junto à loja",error)
	if not p.car:
		await done()
		return
	axes=Client.INITIAL.duplicate()
	axes[5]=.4
	axes[9]=1
	for t in 94:
		if t>28:axes[8]=maxf(0.,1.-(t-28)*.034)
		a.move(axes)
		await frames(4)
	check(p.car.speed>1. and p.car.power.gear==1 and p.parts.fuel<3150,"Jolt e consumo sob comandos de rede",[p.car.speed,p.parts.fuel])
	check(a.vehicles.size()==64 and b.vehicles.size()==64 and a.vehicles[32]>0,"Rodas e carroceria replicadas")
	var before:=p.car.speed
	a.leave()
	await frames(200)
	check(not p.client and p.car.speed<before and p.car.pedal==0 and p.car.clutch>.95,"Freio de desconexão sem teleporte",[before,p.car.speed])
	var again:=await connect_to_city(a)
	check(again.ready and again.state.driving and again.uid==a.uid and again.snapshot.balance==90000 and server.reconnects>0,"Reconexão no período de tolerância")
	b.leave()
	await frames(2500)
	check(not server.accounts.has(b.uid) and not is_instance_valid(q.walker),"Expiração e retirada do personagem")
	var back:=await connect_to_city(b)
	check(back.ready and back.snapshot.inventory==["cobalt"] and back.snapshot.balance==82000 and back.state.position.distance_to(cells.clothes.pos)<4.,"Restauro do disco")
	await done()
