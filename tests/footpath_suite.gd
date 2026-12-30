## Sweep the actual street supports and stopped cars in the destination map.
extends "res://tests/fixtures_suite.gd"
const Crowd=preload("res://world/crowd.gd")
const FAR:=Vector3(3000.,0.,3000.)
var crowd:=Crowd.new()

func passage(at:Vector3,dir:Vector3,id:int)->Array:
	var start:=at-dir*4.8
	var end:=at+dir*4.8
	var side:=dir.cross(Vector3.UP)
	var p:Crowd.Resident=crowd.residents[id]
	p.path=PackedVector3Array([start,end])
	p.pos=start
	p.next=1
	p.journey=0.
	p.timer=0.
	p.lock_time=0.
	p.visible=true
	var minimum:=INF
	var width:=0.
	var clear:=true
	var space:=city.get_world_3d().direct_space_state
	var ticks:=0
	for t in 360:
		crowd._travel(p,.05,14.,FAR,FAR,[],true)
		if not crowd.paths.vacant(space,p.pos):clear=false
		minimum=minf(minimum,p.pos.distance_to(at))
		width=maxf(width,absf((p.pos-at).dot(side)))
		ticks+=1
		if p.next>=2:break
	return [p.next>=2,clear,minimum,width,ticks,p.pos]

func run()->void:
	city.render=false
	root.add_child(city)
	root.add_child(crowd)
	crowd.configure(city.plan,false)
	await physics_frame
	await physics_frame
	_fixtures()
	for profile in ["lamp","utility","signal"]:
		var at:=nearest(profile,Vector3(9.6,.86,-142.) if profile=="lamp" else Vector3(-10.1,.86,-118.))
		at.y=0.
		for k in 2:
			var passby:=passage(at,Vector3.FORWARD if k==0 else Vector3.BACK,k)
			check(passby[0] and passby[1] and passby[2]>.39 and passby[3]<2.2,"Desvio de "+profile+" "+str(k),passby)
	var car:=Car.new()
	car.freeze=true
	var stop:=Vector3(-1.8,0,-85.)
	car.position=stop+Vector3.UP*.5
	root.add_child(car)
	await physics_frame
	await physics_frame
	for k in 2:
		var passed:=passage(stop,Vector3.FORWARD if k==0 else Vector3.BACK,k)
		check(passed[0] and passed[1] and passed[2]>1. and passed[3]<2.2,"Desvio de carro parado "+str(k),passed)
	var p:Crowd.Resident=crowd.residents[2]
	p.pos=stop+Vector3.BACK*3.74
	p.next=1
	p.timer=0.
	p.path=PackedVector3Array([stop+Vector3.BACK*11.49,stop+Vector3.FORWARD*11.49,stop+Vector3.FORWARD*15.])
	var space:=city.get_world_3d().direct_space_state
	for i in 80:
		p.pos+=crowd.paths.step(space,p,Vector3.FORWARD*.08,p.path[1],.05,true)
	check(p.pos.z>stop.z+2.36 and p.pos.x==stop.x and crowd.paths.stopped>0,"Na faixa aguarda em vez de sair para a pista",p.pos)
	car.free()
	await physics_frame
	var z:=p.pos.z
	for i in 40:p.pos+=crowd.paths.step(space,p,Vector3.FORWARD*.08,p.path[1],.05,true)
	check(p.pos.z<z-3.1 and p.pos.x==stop.x,"Retomada quando a faixa fica livre")
	print("Sondagens ",crowd.paths.attempts," desvios ",crowd.paths.detours," esperas ",crowd.paths.stopped)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
