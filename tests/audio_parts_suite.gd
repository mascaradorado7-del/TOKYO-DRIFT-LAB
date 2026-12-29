extends SceneTree
const Tokyo=preload("res://main.gd")
const Sfx=Tokyo.Sfx
const Mixer=Sfx.Mixer
var checks:=0
var failed:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String,value:Variant="")->void:
	checks+=1
	if not ok:failed+=1
	print("OK " if ok else "FAIL ",label," ",value)

func run()->void:
	var app:=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	var sound:=app.sounds
	sound.set_process(false)
	var rack:=sound.mixer.rack
	var lib:=sound.library
	check(lib.reads==0 and sound.sources.is_empty(),"Concessionária sem amostras antecipadas")
	app.car.reposition(Vector3(179,.5,280))
	sound.update_targets()
	check(not sound._refresh(false) and lib.pending.size()==7,"Sete perfis assíncronos")
	for i in 1200:
		await process_frame
		if sound._refresh(false):break
	check(rack.active==rack.preset.defaults and lib.pending.is_empty(),"Bancos instalados juntos",rack.failure)
	if rack.active.is_empty():
		quit(1)
		return
	var reads:=lib.reads
	var other:=Mixer.Rack.new(lib)
	check(other.refresh({},true) and other.engine.current==rack.engine.current and reads==lib.reads,"Reuso entre veículos")
	var stock:=rack.engine.current
	var invalid:=stock.profile.duplicate()
	invalid.anchors_rpm=PackedFloat32Array([0.,930.])
	check(invalid.validate("engine")!="" and stock.profile.validate("brakes")!="","Rejeita rotação e categoria incompatíveis")
	var zero:=app.car.global_transform
	sound.render_buffer(6500)
	app.parts.install({"ecu":"ecu","brakes":"brakes","tire":"rain"})
	sound.render_buffer(90)
	check(rack.active.engine=="sr20det_ecu" and rack.active.tires=="rain" and rack.active.brakes=="reinforced","Oficina atualiza motor, composto e freios")
	check(rack.engine.previous==stock and rack.engine.blend>0. and rack.engine.blend<1.,"Fusão em curso",rack.engine.blend)
	check(stock.loops[0]==rack.engine.current.loops[0],"PCM compartilhado entre calibrações")
	check(not rack.select("engine","rain") and not rack.select("tyres","road"),"Recusa combinação inválida")
	for slot in {"turbo":"recirculating","exhaust":"resonant","transmission":"mechanical"}:
		check(rack.select(slot,{"turbo":"recirculating","exhaust":"resonant","transmission":"mechanical"}[slot]),"Troca "+slot)
	sound.render_buffer(6500)
	sound.render_buffer(6400)
	check(rack.active.turbo=="recirculating" and rack.active.exhaust=="resonant" and rack.active.transmission=="mechanical" and rack._fading.is_empty(),"Trocas durante transição")
	check(app.car.global_transform==zero,"Leitura sem alterar a carroceria")
	var copy:=rack.preset.duplicate(true)
	copy.catalog.engine.sr20det="res://Audio/Vehicles/Engines/I4/SR20DET/missing.tres"
	var last:=rack.active.duplicate()
	rack.configure(copy)
	check(rack.refresh({},true) and rack.active==last and not rack.failure.is_empty(),"Falha de leitura preserva o último conjunto")
	copy.catalog.engine.sr20det=rack.STOCK.catalog.engine.sr20det_ecu
	rack.configure(copy)
	rack.refresh({},false)
	sound.mixer.render(6000)
	check(rack.engine.current.profile==lib.cache[copy.catalog.engine.sr20det].profile,"Outro veículo pode usar o mesmo identificador")
	rack.configure(rack.STOCK)
	app.parts.install({"tire":"sport"})
	sound.render_buffer(5800)
	check(lib.cache.size()<=lib.MAX_BANKS and rack.active.tires=="sport","Limite de bancos",lib.cache.size())
	for i in 20:
		sound.mixer.impact(24000.)
		sound.mixer.shift(2)
		sound.mixer.land(4.)
		sound.breaking(Vector3.ZERO)
		sound.render_buffer(186)
	check(sound.mixer.events.peak<=6 and sound.mixer.events.dropped>0,"Eventos simultâneos limitados",sound.mixer.events.peak)
	sound.mixer.render(380,3)
	check(sound.mixer.front.size()==380 and sound.mixer.front!=sound.mixer.rear and sound.mixer.ground!=sound.mixer.front,"Sinais distintos na frente, traseira e piso")
	for mobile in [false,true]:
		var spatial:=Sfx.new()
		spatial._mobile=mobile
		app.add_child(spatial)
		spatial.bind(app.car,app.parts)
		spatial._start_spatial()
		check(spatial.playback.size()==(2 if mobile else 3) and spatial.sources[0].position.z<0. and spatial.sources[1].position.z>0.,"Fontes 3D • "+("mobile" if mobile else "PC"),spatial.sources.size())
		spatial.free()
	var old:=app.car
	app._spawn()
	check(not old.impact.is_connected(sound._impact) and sound.car==app.car,"Remove conexões ao trocar de carro")
	app.queue_free()
	await process_frame
	await process_frame
	print("%d checks / %d failures"%[checks,failed])
	quit(1 if failed else 0)
