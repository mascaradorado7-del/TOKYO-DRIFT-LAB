## The same drive and the same view changes as the user-visible V7 comparison.
## Under tools/test.sh both the physics loop and this observer run at 120 Hz.
extends "res://tests/audio_run.gd"
var checks:=0
var failed:=0

func check(ok:bool,label:String,value:Variant="")->void:
	checks+=1
	if not ok:failed+=1
	print("OK " if ok else "FAIL ",label," ",value)

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.walker.warp(app.city.plan.addresses.dealer.pos+Vector3(3,.05,4.5))
	app.action("use")
	app.action("test")
	app.driver.set_physics_process(false)
	app.clock.seconds=21.2*150
	app.clock.override=1
	app.clock.wet=.37
	app.sounds.set_process(false)
	var car:=app.car
	car.reposition(Vector3(179,.5,280))
	var cam:=app.camera
	cam.follow(car,false,true)
	var meter:=preload("res://tests/camera_meter.gd").new()
	var box:=meter.box
	meter.free()
	var last:=-1.
	var delta:=0.
	var smallest:=1.
	var ten:=0.
	var fast:=0.
	var shift_min:=INF
	var near_fov:=0.
	var ending:=0.
	var visible:=true
	tick=0
	while tick<1920:
		await process_frame
		if tick<8:continue
		var pose:=car.get_global_transform_interpolated()
		var r:=cam.global_position.distance_to(pose.origin)
		if last>0.:delta=maxf(delta,absf(r-last))
		last=r
		var size:=root.get_visible_rect().size
		for j in 8:
			var end:=pose*box.get_endpoint(j)
			if cam.is_position_behind(end):visible=false
			var p:=cam.unproject_position(end)/size
			smallest=minf(smallest,minf(minf(p.x,p.y),minf(1.-p.x,1.-p.y)))
		if absf(car.speed*3.6-10.)<.48:
			ten=r
			near_fov=cam.fov
		if tick>1616 and tick<1690:
			shift_min=minf(shift_min,r)
			fast=maxf(fast,r)
		if tick>1890:ending=r
	check(top>22 and over>860 and decel,"Drift e desaceleração reais",top*3.6)
	check(ten>5.7 and ten<6.3 and near_fov>50.,"Câmera próxima a 10 km/h",ten)
	check(fast>ten+1.2 and shift_min>7.2,"Troca de ângulo em alta sem mergulho",[fast,shift_min])
	check(ending<fast-.25 and ending>ten,"Retorno progressivo na frenagem",ending)
	check(delta<.12,"Maior salto entre quadros (m)",delta)
	check(visible and smallest>.03,"Carro inteiro durante a tomada",smallest)
	var a:=Vector3(0,1.65,7.)
	var b:=Vector3(0,1.65,-7.)
	check(absf(Tokyo.View.blend_arm(a,b,.5).length()-a.length())<.0001,"Arco de 180 graus conserva o raio")
	print("%d checks / %d failures"%[checks,failed])
	quit(1 if failed else 0)
