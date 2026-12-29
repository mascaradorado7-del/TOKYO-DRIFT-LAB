## Observe an entire visit on the same sidewalk and floor used in play.
extends "res://tests/city_suite.gd"
const Crowd=preload("res://world/crowd.gd")
const FAR:=Vector3(9000.,0.,9000.)
var crowd:=Crowd.new()
var probe:=PhysicsShapeQueryParameters3D.new()

func start(p:Crowd.Resident,key:String)->void:
	p.bag=false
	p.visible=true
	p.last_segment=Vector3.ZERO
	p.shift=0.
	p.pos=crowd._sidewalk(city.plan.addresses[key])
	crowd._assign(p,key)
	# Only the final sidewalk approach is needed for this observation.
	p.pos=p.path[-2]
	p.next=p.path.size()-1

func blocked(at:Vector3)->bool:
	probe.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.97)
	return not city.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func visit(key:String,id:int)->void:
	var p:Crowd.Resident=crowd.residents[id]
	var place:Vector3=city.plan.addresses[key].pos
	start(p,key)
	var states:=[]
	var exit:=false
	var got_bag:=Vector3.INF
	var old:=p.pos
	var stop:=0.
	var longest:=0.
	var visited:=0
	var distance:=0.
	var overlaps:=0
	var events:=crowd.purchases
	for t in 1300:
		crowd._travel(p,.05,t*.05,FAR,FAR,[],true)
		if not states.has(p.state):states.append(p.state)
		if p.state=="browse" and old.distance_to(p.pos)>.001:visited+=1
		var delta:=p.pos.distance_to(old)
		var local:=p.pos-place
		if p.bag and not got_bag.is_finite():got_bag=local
		if local.z<7.9:
			distance+=delta
			stop=stop+.05 if delta<.001 else 0.
			longest=maxf(stop,longest)
		if blocked(p.pos):overlaps+=1
		if p.bag and local.z>11. and p.goal!=key:
			exit=true
			break
		old=p.pos
	check("browse" in states and "checkout" in states and "leaving" in states and distance>20.,"Visita com deslocamento entre peças e caixa "+key,[states,snappedf(distance,.01)])
	check(got_bag.is_finite() and got_bag.z< -2.7 and absf(got_bag.x)<3.4 and crowd.purchases==events+1,"Sacola apenas no caixa "+key,got_bag)
	check(exit and longest<4. and overlaps==0,"Retomada na calçada, sem bloqueio ou travessia de móveis "+key,[exit,snappedf(longest,.01),overlaps])

func group()->void:
	var place:Vector3=city.plan.addresses.clothes.pos
	var shop:Crowd.Visit=crowd.shops.clothes
	var group:=[]
	var paid:=[]
	var joined:=[]
	var peak:=0
	var simultaneous:=0
	var overlap:=0
	var nearest:=INF
	var at_min:=[]
	var hit:=0
	var staff:Crowd.Resident=crowd.residents[shop.staff_id]
	var helped:=false
	var cleared:=0
	for t in 1400:
		var time:=t*.05
		if t%24==0 and group.size()<6:
			var p:Crowd.Resident=crowd.residents[19+group.size()]
			start(p,"clothes")
			p.pace=[1.18,1.53,1.32,1.6,1.48,1.29][group.size()]
			p.pos=place+Crowd.Visit.ENTRY
			p.next=p.path.size()
			group.append(p)
		var counters:=0
		crowd._travel(staff,.05,time,FAR,FAR,[],true)
		for p:Crowd.Resident in group:
			if p.goal!="clothes":continue
			crowd._travel(p,.05,time,FAR,FAR,[],true)
			if p.goal!="clothes":cleared+=1
			if p.state=="queue" and not p.id in joined:joined.append(p.id)
			if p.state=="checkout":
				counters+=1
				if staff.gesture>.2 and staff.pos.distance_to(place)<6.75:helped=true
			if p.bag and not p.id in paid:paid.append(p.id)
			if blocked(p.pos):hit+=1
			for other:Crowd.Resident in group:
				if other.id>=p.id or other.goal!="clothes":continue
				var gap:=p.pos.distance_to(other.pos)
				if gap<nearest:
					nearest=gap
					at_min=[p.state,other.state,p.pos-place,other.pos-place]
				if gap<.49:overlap+=1
		peak=maxi(peak,shop.line.size())
		simultaneous=maxi(simultaneous,counters)
		if cleared==6:break
	check(peak>1 and simultaneous==1 and paid==joined and paid.size()==6,"Ordem de chegada e um atendimento por vez",[peak,joined,paid])
	check(helped and staff.visible and staff.workplace==shop,"Atendente responde no caixa")
	check(cleared==6 and shop.line.is_empty() and shop.active.is_empty() and hit==0,"Liberação dos seis lugares sem atravessar prateleiras",[cleared,hit])
	check(overlap==0,"Separação no corredor e na fila",[nearest,overlap,at_min])

func closing()->void:
	var shop:Crowd.Visit=crowd.shops.w1
	var place:Vector3=shop.shop.pos
	var p:Crowd.Resident=crowd.residents[28]
	var errors:=[]
	for when in [3,26,68,115,155,210,260,301,335,380,409,453,480]:
		crowd._open=true
		start(p,"w1")
		p.pos=place+Crowd.Visit.ENTRY
		p.next=p.path.size()
		var hits:=0
		var before:=0
		for t in 1150:
			if t==when:
				before=shop.purchases
				crowd._open=false
			crowd._travel(p,.05,t*.05,FAR,FAR,[],true)
			if blocked(p.pos):hits+=1
			if p.goal!="w1":break
		if hits or p.shop or p.goal=="w1" or shop.purchases!=before:errors.append([when,hits,p.state])
	check(errors.is_empty() and shop.active.is_empty() and shop.line.is_empty(),"Fechamento em 13 instantes do percurso",errors)
	var clerk:Crowd.Resident=crowd.residents[shop.staff_id]
	crowd._hour=22.
	crowd._travel(clerk,.1,0.,FAR,FAR,[],true)
	check(not clerk.visible,"Atendente da loja de roupas encerra o expediente")
	crowd._hour=5.95
	crowd._travel(clerk,.1,0.,FAR,FAR,[],true)
	check(clerk.visible and clerk.state=="staff","Atendente prepara a abertura antes das 6h")
	crowd._hour=12.
	crowd._open=true

func run()->void:
	city.render=false
	root.add_child(city)
	root.add_child(crowd)
	crowd.configure(city.plan,false)
	var shape:=CapsuleShape3D.new()
	shape.height=1.68
	shape.radius=.28
	probe.shape=shape
	probe.collision_mask=1
	city.climate(12.,0.,0.,0.,1800.)
	city.entrances(.05,true,crowd.shops)
	await physics_frame
	await physics_frame
	var i:=0
	for key in ["clothes","w1","market","cafe","industry","print"]:
		visit(key,i)
		i+=1
	group()
	closing()
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
