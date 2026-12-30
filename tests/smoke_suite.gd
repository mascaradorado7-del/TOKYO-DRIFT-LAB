## Same driver and camera sequence as the original 16 s audio comparison.
## Check gaps at the source, separation from marks and retirement of the pool.
extends "res://tests/audio_run.gd"
var fails:=0
var total:=0
var hot:=0
var gaps:=0
var delays:=[0,0,0,0]
var max_gap:=0.
var peak:=0
var first:=0

func check(ok:bool,label:String,v:Variant="")->void:
	total+=1
	if not ok:fails+=1
	print("OK " if ok else "FAIL ",label," ",v)

func sample()->void:
	var fx:=app.effects
	peak=maxi(peak,fx.live)
	if tick<160 and fx.live>0:first+=1
	for w in app.car.wheels:
		if w.id<2 or not w.touching or w.slip_work<12000. or app.car.speed<10.:
			delays[w.id]=0
			continue
		delays[w.id]+=1
		if delays[w.id]<12:continue
		var d2:=INF
		for p in fx.particles:
			if p.solid or p.age>=p.life or p.age>.225:continue
			var a:=w.contact_point-p.point
			d2=minf(d2,a.x*a.x+a.z*a.z)
		var gap:=sqrt(d2)
		max_gap=maxf(max_gap,gap)
		if gap>(.49 if fx.limit>72 else .91):gaps+=1
		hot+=1

func _physics_process(dt:float)->bool:
	if tick>0 and tick<1920:sample()
	return super._physics_process(dt)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var draw:=DisplayServer.get_name()!="headless" and not args.is_empty()
	if draw:
		RenderingServer.render_loop_enabled=false
		DirAccess.make_dir_recursive_absolute(args[0])
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.walker.warp(app.city.plan.addresses.dealer.pos+Vector3(3,.05,4.5))
	app.action("use")
	app.action("test")
	app.driver.set_physics_process(false)
	var budget:=int(args[1]) if args.size()>1 else 2
	app.hud.quality=budget
	app._quality()
	app.clock.seconds=21.2*150
	app.clock.override=1
	app.clock.wet=.37
	app.destination=""
	app.route.clear()
	app.hud.message_time=0.
	app.car.reposition(Vector3(179,.5,280))
	app.camera.follow(app.car,false,true)
	app.sounds.stop()
	app.sounds.set_process(false)
	app.effects.rng.seed=1999
	var fx:=app.effects
	tick=0
	var taken:=0
	while tick<1920:
		await process_frame
		if draw:
			var index:=tick/4
			RenderingServer.render_loop_enabled=(index>=282 and index<=286) or (index>=403 and index<=407)
			if index in [286,407] and taken!=index:
				taken=index
				await RenderingServer.frame_post_draw
				var status:=root.get_texture().get_image().save_png(args[0].path_join("%04d.png"%index))
				print("CAPTURE ",index," ",status," ",tick," ",app.car.position," ",app.car.speed*3.6," ",fx.live)
	tick=-1
	app.car.freeze=true
	for w in app.car.wheels:
		w.slip_work=0.
		w.touching=false
	check(first==0,"Sem fumaça em marcha lenta",first)
	check(top>22. and over>=900 and hot>1100,"Percurso real de alta derrapagem",[top*3.6,over,hot])
	check(gaps<=hot*.055,"Cobertura da origem nos pneus traseiros",[gaps,hot,max_gap])
	check(fx.cloud.visible_instance_count>0 and fx.marks>0,"Asfalto seco, fumaça e marcas",[fx.live,fx.marks])
	check(peak<=fx.limit and fx.particles.size()<=fx.limit,"População limitada",[peak,fx.particles.size()])
	var floor_layer:=fx.get_child(2) as MultiMeshInstance3D
	var gas:=fx.get_child(0) as MultiMeshInstance3D
	check(floor_layer.material_override.render_priority<gas.material_override.render_priority,"Borracha sob a fumaça")
	# Verify fragments survive even when the gas pool is completely occupied.
	for i in fx.limit:fx._emit(app.car.position,Vector3.UP,.7,Color.WHITE,.5)
	fx._scatter(app.car.position,8,Color.ORANGE,.015)
	for i in fx.limit:fx._emit(app.car.position,Vector3.UP,.7,Color.WHITE,.5)
	fx._process(0.)
	check(fx.solids.visible_instance_count>=8,"Fragmentos preservados em deriva prolongada",fx.solids.visible_instance_count)
	# Advance the effects alone while stationary in the port.
	fx.set_physics_process(false)
	fx.set_process(false)
	var slot:=(fx.marks-1)%fx.stripes.instance_count
	var full:=fx.stripes.get_instance_color(slot).a if draw else 0.
	for f in 30*26:
		for step in 4:fx._physics_process(1./120.)
		fx._process(1./30.)
		if f==100:
			check(fx.live==0,"Dissipação")
			check(fx.stripes.visible_instance_count>0,"Rastro permanece ao dissipar")
		if draw and f==404:
			var mid:=fx.stripes.get_instance_color(slot).a
			check(full>.08 and mid>.1*full and mid<.9*full,"Desaparecimento gradual",[full,mid])
	check(fx.stripes.visible_instance_count==0,"Limpeza de marcas antigas",fx.stripes.visible_instance_count)
	check(fx.cloud.instance_count==160 and fx.stripes.instance_count==768,"Limites originais")
	# Exercise material transitions separately with fixed contact samples.
	var wheel:=app.car.wheels[2]
	var old:=fx.marks
	wheel.slip_work=20000.
	for surface in ["air","wet","gravel"]:
		wheel.touching=surface!="air"
		wheel.surface=surface if wheel.touching else "dry"
		for i in 36:
			wheel.contact_point+=Vector3.FORWARD*.15
			fx._physics_process(1./120.)
			fx._process(1./120.)
		check(fx.marks==old and ((fx.live==0) if not wheel.touching else (fx.live>0)), "Contato "+surface,fx.live)
		wheel.touching=false
		for i in 240:
			fx._physics_process(1./120.)
			fx._process(1./120.)
	if draw:RenderingServer.render_loop_enabled=true
	print("%d checks / %d failures"%[total,fails])
	quit(1 if fails else 0)
