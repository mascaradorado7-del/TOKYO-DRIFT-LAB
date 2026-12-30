extends SceneTree
const App=preload("res://main.gd")
var app:=App.new()
var checks:=0
var failures:=0
var far:=Vector3(5000,0,5000)
var events:=[]

func _initialize()->void:run.call_deferred()
func check(ok:bool,title:String,v:Variant="")->void:
	checks+=1
	if not ok:failures+=1
	print("OK " if ok else "FAIL ",title," ",v)

func run()->void:
	app.temporary=true
	root.add_child(app)
	app.action("start")
	for i in 6:await physics_frame
	app.set_physics_process(false)
	var c:=app.crowd
	var plan:=app.city.plan
	check(c.nodes.size()==320 and c.residents.size()==132,"Esquinas e residentes",c.nodes.size())
	var routes_ok:=true
	var p:App.Crowd.Resident=c.residents[1]
	for human:App.Crowd.Resident in c.residents:
		routes_ok=routes_ok and human.home in plan.addresses and human.purpose in plan.addresses and human.path.size()>=2 and human.pace>1.
	check(routes_ok,"Origem, destino e passo por morador")
	p.pos=Vector3(-11.49,0,-11.49)
	p.path=PackedVector3Array([p.pos,Vector3(11.49,0,-11.49),Vector3(68,0,-11.49)])
	p.next=1
	var start:=p.pos
	c._travel(p,.1,4.,far,far,[],true)
	check(p.state=="waiting" and p.pos==start,"Pedestre aguarda no vermelho")
	for i in 200:c._travel(p,.1,14.,far,far,[],true)
	check(p.pos.x>11.49 and p.next==2 and c.crossings>0,"Travessia liberada")
	c._travel(p,.1,14.,p.pos+Vector3(.42,0,.01),far,[],true)
	check(p.bump>0. and p.pos.z!=start.z,"Reação ao contato com jogador")
	p.timer=0.
	p.next=p.path.size()
	p.goal="clothes"
	c._travel(p,.1,15.,far,far,[],false)
	check(not p.bag and p.state=="browse","Visita na loja aberta começa sem compra antecipada")
	var active_dawn:=0
	for i in 4600:
		c.advance(.2,150*12.+i*.2,12.,0.,far,far,0.,[],true)
	for human in c.residents:
		if human.visible:active_dawn+=1
	check(c.meetings>0 and c.purchases>1 and c.crossings>20 and c.waited>10,"Interação, compras e travessias", [c.meetings,c.purchases,c.crossings,c.waited])
	for i in 2400:c.advance(.2,150*14.+i*.2,14.,.88,far,far,0.,[],true)
	check(c.shelters>0,"Abrigo durante chuva",c.shelters)
	for i in 7600:c.advance(.2,i*.2,1.,0.,far,far,0.,[],true)
	var active_night:=0
	for human in c.residents:
		if human.visible:active_night+=1
	check(active_night<active_dawn*.5,"Retorno às casas", [active_dawn,active_night])
	var at:=Vector3(-36,0,-120.4)
	c.graphics=true
	c.cap=6
	for j in 16:
		var h:App.Crowd.Resident=c.residents[j]
		h.visible=true
		h.pos=at+Vector3(j*2.5,0,0)
		h.timer=3.
	c.advance(.1,5.,11.,0.,at,far,0.,[],true)
	check(c.bodies.size()==6 and c.active==6,"Limite de atores do bairro")
	c.advance(.1,5.,11.,0.,far,far,0.,[],true)
	check(c._pool.size()==6,"Devolução ao pool")
	app.driver.walking=false
	c.advance(.1,5.,11.,0.,at,at,6.,[],false)
	check(c.residents[0].sick>0 and not c.residents[0].visible and c.residents[1].state=="assist","Registro sem exposição e reação de testemunha")
	check(app.account.fines>0 and app.services.records.size()==1 and app.services.records[0].kind=="rescue","Ocorrência gera socorro e débito")
	for i in 1550:
		c.advance(.1,6.+i*.1,11.,0.,at,far,0.,[],true)
		app.services.advance(.1)
		if i==60:check(c.residents[0].visible and c.residents[0].sick>0. and c.residents[1].state=="assist","Atendimento e testemunha aguardam a equipe")
		if app.services.records[0].state=="done":break
	check(c.residents[0].sick<=0 and c.residents[0].state=="home","Recuperação em residência")
	var d:=app.services
	d.service.connect(func(stage:String,id:int,_data:Dictionary):events.append([stage,id]))
	var low:=d.request("fire",plan.addresses.north.pos,0,1,"a")
	var high:=d.request("fire",plan.addresses.park.pos,0,4,"b")
	var middle:=d.request("fire",plan.addresses.cafe.pos,0,2,"c")
	var tow:=d.request("tow",plan.addresses.k1.pos,1,2,"car")
	check(d.request("tow",plan.addresses.k2.pos,1,1,"car")==-1,"Sem duplicação de serviço")
	d.advance(.1)
	check(d.records[high].state=="travel" and d.records[middle].state=="travel" and d.records[low].state=="queued","Atendimento por prioridade")
	var jumps:=0
	for i in 2300:
		var prev:Array=d.units.map(func(u):return u.pos)
		d.advance(.2)
		for j in d.units.size():
			if d.units[j].pos.distance_to(prev[j])>3.61:jumps+=1
	check(jumps==0,"Deslocamento contínuo de equipes",jumps)
	check(events.has(["carry",tow]) and d.records[tow].state=="done","Guincho até o depósito")
	check(d.records.all(func(e):return e.state=="done") and d.units.all(func(u):return u.state=="free" and u.pos.distance_to(u.base)<.01),"Conclusão e retorno à base")
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
