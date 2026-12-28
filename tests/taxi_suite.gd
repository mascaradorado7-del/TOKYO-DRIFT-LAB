extends SceneTree
const App=preload("res://main.gd")
var app:=App.new()
var checks:=0
var failures:=0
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
	var t:=app.transit
	var plan:=app.city.plan
	var test:=App.Mobility.Cab.new()
	test.graphics=false
	test.position=Vector3(-2.92,0,66)
	root.add_child(test)
	test.direct(plan,Vector3(0,0,-56),"cross","free")
	for i in 260:test.simulate(1./30.,13.,[],[],Vector3(63,0,0),.0)
	check(test.signal_stop and test.speed<.16 and test.position.z>15,"Sinal vermelho",test.position)
	for i in 150:test.simulate(1./30.,1.,[],[],Vector3(63,0,0),.0)
	check(test.position.z<0. and absf(test.position.x+2.92)<.01,"Verde e mão esquerda",test.position)
	test.position=Vector3(-2.92,0,66)
	test.direct(plan,Vector3(0,0,-56),"cross","free")
	test.speed=0.
	for i in 210:test.simulate(1./30.,1.,[],[Vector3(-2.92,0,48)],Vector3(63,0,0),.0)
	check(test.position.z>51. and test.speed<.1,"Respeita pedestre",test.position)
	test.queue_free()
	var clock:=10.
	for pair in [["home","dealer"],["dealer","w1"],["w1","garage"],["garage","port"]]:
		var a:Dictionary=plan.addresses[pair[0]]
		var b:Dictionary=plan.addresses[pair[1]]
		app.walker.warp(a.pos+Vector3.UP*.1)
		app.navigate(b.id)
		app.action("taxi")
		var c:=t.assigned
		if not c:
			check(false,"Despacho")
			break
		var closest:=INF
		for other in t.fleet:closest=minf(closest,other.position.distance_to(a.curb))
		check(absf(c.position.distance_to(a.curb)-closest)<.01,"Táxi mais próximo",c.serial)
		var initial:=app.account.balance
		var wait:=0.
		while c.status=="pickup" and wait<180.:
			clock+=1./30.
			wait+=1./30.
			t.dispatch_tick(1./30.,clock,0.,.8,app.location(),app.car.position)
		check(c.status=="waiting" and c.position.distance_to(t.pickup)<.2,"Chegada para embarque",wait)
		if c.status!="waiting":
			print(c.position," ",c.route," ",c.step," ",c.speed)
			break
		app.walker.warp(c.position+Vector3.RIGHT*1.84)
		app.action("use")
		check(app._passenger and app.account.balance==initial,"Embarque")
		var ride:=0.
		var jumps:=0
		var nearest_route:=0.
		while app._passenger and ride<220:
			var before:=c.position
			ride+=1./30.
			clock+=1./30.
			t.dispatch_tick(1./30.,clock,0.,.88,app.location(),app.car.position)
			if before.distance_to(c.position)>.46:jumps+=1
			if int(ride*30)%30==0:nearest_route=maxf(nearest_route,plan.project(c.position).v.distance_to(c.position))
		check(not app._passenger and not t.assigned and c.position.distance_to(b.curb)<3.3,"Chegada a "+b.label,[ride,c.position])
		check(jumps==0 and nearest_route<6.1,"Continuidade na malha viária",nearest_route)
		var fare:=1000 if App.Plan.sector(a.pos)==App.Plan.sector(b.pos) else 2000
		check(initial-app.account.balance==fare,"Tarifa na chegada",initial-app.account.balance)
		check(not app.account.end_ride(true),"Sem cobrança repetida")
		if app._passenger:
			print(c.position," ",c.route," ",c.step," ",c.speed)
			break
		for j in 55:
			clock+=1./30.
			t.dispatch_tick(1./30.,clock,0.,1.,app.location(),app.car.position)
		check(c.status=="free","Retorno ao serviço")
	var before:=app.account.balance
	app.action("taxi")
	app.action("taxi")
	check(not t.assigned and app.account.balance==before and app.account._fare==0,"Cancelamento sem débito")
	var target:=t.fleet[0].position+t.fleet[0].heading*14
	for cab in t.fleet:
		if cab.serial!=0:cab.active=false
	t.request(target,"clothes",app.account.uid)
	var at_marker:=t.pickup
	for j in 3000:
		t.dispatch_tick(1./30.,clock,0.,.8,at_marker,app.car.position)
		clock+=1./30.
		if t.assigned.status=="waiting":break
	check(t.board(at_marker),"Embarque quando o passageiro está sobre o marcador",t.assigned.position.distance_to(at_marker))
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
