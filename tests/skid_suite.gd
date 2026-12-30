## A/B two spatial mixers reading the same car at the port. Only the tire
## return differs. Identical front and tail buffers guard the approved motor.
extends "res://tests/audio_parts_suite.gd"

func energy(frames:PackedVector2Array)->float:
	var e:=0.
	for v in frames:e+=v.x*v.x
	return sqrt(e/frames.size())

func run()->void:
	var app:=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	var car:=app.car
	car.reposition(Vector3(179,.5,280))
	var mix:=app.sounds.mixer
	var reference:=Mixer.new(app.sounds.library)
	app.sounds.set_process(false)
	for m in [mix,reference]:
		m.rng.seed=1599
		check(m.rack.refresh({},true),"PCM aceito pelo carregador",m.rack.failure)
		m.capture(car)
		m.render(4600,3)
	if not mix.rack.tires.current:
		quit(1)
		return
	var slide:=mix.rack.tires.current.skid
	check(slide.frames==135975 and slide.rate==22050,"Loop V7 mono a 22,05 kHz",slide.frames)
	var last:=slide.loop(float(slide.frames)-1.)
	check(absf(last-slide.loop(float(slide.frames)))<.1,"Emenda do loop",absf(last-slide.loop(float(slide.frames))))
	var broken:=mix.rack.tires.current.profile.duplicate()
	broken.skid_loop=null
	check(broken.validate("tires")!="","Perfil incompleto recusado")
	car.power.running=true
	car.power.rpm=5500
	car.power.load_ratio=.83
	car.power.throttle=.79
	car.speed=21.
	reference.skid_volume=0.
	for m in [mix,reference]:
		m.capture(car)
		m.render(8500,3)
	check(mix.ground==reference.ground,"Rolagem sem derrapagem permanece idêntica")
	car.wheels[3].slip_work=34000.
	for m in [mix,reference]:
		m.capture(car)
		m.render(14500,3)
	check(mix.front==reference.front and mix.rear==reference.rear,"Mesmos PCM do motor e escapamento sob carga")
	check(mix.ground!=reference.ground and energy(mix.ground)>energy(reference.ground),"Atrito dirigido pelo trabalho de deslizamento")
	var opts:={"tire":"sport"}
	for m in [mix,reference]:
		m.rack.refresh(opts,true)
		m.render(600,3)
	check(mix.rack.tires.previous and mix.rack.tires.current.skid==slide and mix.rack.tires.blend<1.,"Troca sem recarregar o loop V7")
	for m in [mix,reference]:
		m.render(6200,3)
		m.rack.refresh({"tire":"rain"},true)
		m.render(6400,3)
	check(mix.rack.tires.current.skid==slide and not mix.rack.tires.previous,"Compartilhamento entre os três compostos")
	check(mix.front==reference.front and mix.rear==reference.rear,"Sem acoplamento do timbre dos pneus ao motor")
	var general:=app.volume
	for i in 4:app.action("skid_level")
	app.sounds.update_targets()
	check(mix.skid_volume==0. and general==app.volume,"Controle independente do volume geral")
	for m in [mix,reference]:
		m.capture(car)
		m.render(10240,3)
		m.render(4000,3)
	check(absf(energy(mix.ground)-energy(reference.ground))<.000005,"Redução gradual até só restar o piso")
	app._checkpoint()
	app.sounds.skid_volume=1.
	app._preferences()
	check(app.sounds.skid_volume==0.,"Preferência local persiste")
	app.action("skid_level")
	check(app.sounds.skid_volume==1.,"Volta ao ganho de perfil")
	print("%d checks / %d failures"%[checks,failed])
	quit(1 if failed else 0)
