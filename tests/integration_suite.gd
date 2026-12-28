extends SceneTree
const Tokyo = preload("res://main.gd")
var app: Tokyo
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String, metric: Variant="") -> void:
	print("OK " if ok else "FAIL ",what," ",metric)
	checks += 1
	if not ok:
		failures += 1

func ticks(number: int) -> void:
	for i in number:
		await physics_frame

func press(key: Key,state:=true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = state
	app.driver._input(e)

func pad(button: JoyButton, state:=true) -> void:
	var e := InputEventJoypadButton.new()
	e.pressed = state
	e.button_index = button
	app.driver._input(e)

func axis(which: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis=which
	e.axis_value=value
	app.driver._input(e)

func finger(id: int, control: String, pressed := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index=id
	e.position=app.driver.regions[control].get_center()
	e.pressed=pressed
	app.driver._input(e)

func run() -> void:
	app = Tokyo.new()
	app.temporary=true
	root.add_child(app)
	await ticks(12)
	check(app.hud.page=="create" and app.account.balance==100000 and app.account.cars.is_empty(),"Residência e conta inicial")
	app.action("female")
	app.action("start")
	check(app.account.base==1 and app.destination=="dealer","Escolha e rota")
	press(KEY_W)
	await ticks(830)
	press(KEY_W,false)
	check(app.walker.position.z>-122.,"Saída a pé pela porta",app.walker.position)
	press(KEY_N)
	check(app.hud.page=="phone","Celular por tecla N")
	app.action("gps")
	app.action("pin:nw")
	check(app.route.size()>4 and app.destination=="nw","Rota entre distritos")
	app.walker.warp(app.city.plan.addresses.dealer.pos+Vector3(2.3,.04,.3))
	await ticks(24)
	press(KEY_F)
	check(app.hud.page=="dealer","Interação na concessionária")
	app.action("test")
	check(not app.driver.walking and app.loan and app.account.cars.is_empty(),"Teste sem transferência de posse")
	app.car.reposition(Vector3(229,.54,265))
	app.camera.follow(app.car,false,true)
	app.hud.telemetry=true
	await ticks(180)
	var car := app.car
	var d := app.driver
	check(car.speed<0.01 and app.camera.mode==1 and app.hud.telemetry,"Inicialização")
	press(KEY_SHIFT)
	press(KEY_E)
	press(KEY_W)
	await ticks(45)
	press(KEY_SHIFT,false)
	await ticks(330)
	check(car.power.gear==1 and car.speed>6 and car.power.running,"Saída manual W/Shift/E km/h",car.speed*3.6)
	check(app.camera.mode==1,"Câmera automática")
	check(app.effects.marks>0,"Rastro de patinagem",app.effects.marks)
	check(app.effects.particles.size()>0 and app.effects.particles.size()<=app.effects.limit,"Fumaça limitada",app.effects.particles.size())
	press(KEY_W,false)
	press(KEY_A)
	await ticks(25)
	check(car.rack<0 and car.steering<0,"Esterço esquerdo")
	press(KEY_A,false)
	press(KEY_SPACE)
	await ticks(25)
	check(car.hand>.9,"Freio de mão")
	press(KEY_S)
	await ticks(25)
	check(car.brake>.9,"Pedal de freio")
	press(KEY_W,false)
	press(KEY_SPACE,false)
	press(KEY_SHIFT)
	await ticks(410)
	press(KEY_S,false)
	press(KEY_SHIFT,false)
	press(KEY_R)
	await ticks(120)
	check(car.speed < .02 and car.power.gear==0,"Reposição por R")
	for c in 3:
		press(KEY_C)
		await ticks(4)
		check(app.camera.mode==(c+2)%3 and app.camera.global_transform.is_finite(),"Câmera "+Tokyo.View.NAMES[app.camera.mode])
	press(KEY_T)
	check(not app.hud.telemetry,"Ocultar T")
	press(KEY_Y)
	check(app.hud.detail and app.hud.telemetry,"Página de patinagem")
	pad(JOY_BUTTON_RIGHT_STICK)
	check(not app.hud.detail,"Página de suspensão")
	press(KEY_I)
	await ticks(240)
	check(not car.power.running,"Ignição I")
	press(KEY_I)
	await ticks(80)
	check(car.power.running,"Religar I")
	press(KEY_TAB)
	check(not paused and d.in_menu,"Ajustes mantêm o mundo ativo")
	var before := car.position
	await ticks(36)
	check(car.position.distance_to(before)<.1,"Veículo parado no menu")
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	check(app.hud.category==1,"Seleção gamepad")
	pad(JOY_BUTTON_START)
	await ticks(80)
	check(not d.in_menu and not paused,"Volta ao mundo")
	car.reposition(Vector3(211,.54,274))
	await ticks(120)
	pad(JOY_BUTTON_LEFT_SHOULDER)
	pad(JOY_BUTTON_A)
	axis(JOY_AXIS_TRIGGER_RIGHT,.74)
	await ticks(54)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	await ticks(200)
	check(d.pad and car.speed>3 and absf(car.pedal-.74)<.01,"Partida gamepad km/h",car.speed*3.6)
	axis(JOY_AXIS_LEFT_X,.55)
	axis(JOY_AXIS_TRIGGER_LEFT,.43)
	await ticks(24)
	check(car.steering>0 and car.steering<.55 and absf(car.brake-.43)<.02,"Analógicos progressivos")
	pad(JOY_BUTTON_BACK)
	pad(JOY_BUTTON_Y)
	await ticks(20)
	check(not car.power.running,"Back e Y")
	pad(JOY_BUTTON_Y)
	await ticks(140)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(app.camera.mode==2,"Câmera RB")
	car.reposition(Vector3(211,.54,274))
	d.reset()
	press(KEY_K)
	await ticks(120)
	check(d.touch and d.regions.has("clutch") and d.regions.has("gas"),"Regiões de toque")
	if d.regions.has("gas"):
		finger(0,"clutch")
		await ticks(18)
		finger(1,"up")
		finger(1,"up",false)
		finger(2,"gas")
		await ticks(40)
		finger(0,"clutch",false)
		await ticks(240)
		check(car.speed>3.5 and car.power.running,"Multitoque manual km/h",car.speed*3.6)
		finger(3,"right")
		await ticks(16)
		check(car.steering>0 and car.pedal>.9,"Direção e aceleração simultâneas")
		finger(2,"gas",false)
		finger(3,"right",false)
		car.reposition(Vector3(211,.54,274))
		d.reset()
		press(KEY_M)
		await ticks(40)
		finger(1,"up")
		finger(1,"up",false)
		await ticks(120)
		check(car.power.gear==1 and car.power.running and car.speed<.1,"Assistência aguarda acelerador")
		finger(2,"gas")
		await ticks(270)
		check(car.speed>4 and car.power.running,"Embreagem assistida km/h",car.speed*3.6)
		finger(2,"gas",false)
	d.reset()
	car.reposition(Vector3(294,.54,241))
	await ticks(10)
	car.linear_velocity=Vector3.FORWARD*21
	for w in car.wheels:
		w.spin=21/Tokyo.Car.S.RADIUS
	await ticks(545)
	check(car.damage.body<.90 and app.crash.debris.size()>=1,"Colisão em cena",car.damage.body)
	check(app.effects.particles.size()>=30 and app.effects.solids.visible_instance_count>0,"Fragmentos e faíscas",app.effects.solids.visible_instance_count)
	check(app.effects.cloud.visible_instance_count>0,"Fumaça por avaria",app.effects.cloud.visible_instance_count)
	var prior := car.damage.body
	car.reposition(Vector3(211,.54,274))
	await ticks(130)
	check(prior==car.damage.body and car.damage.body<1,"Danos persistem na mudança de área")
	app._spawn(Vector3(311,.54,295))
	await ticks(90)
	check(app.car.damage.body==1 and app.car.damage.lost.is_empty(),"Nova unidade do veículo")
	app.car.reposition(Vector3(311,.54,295))
	await ticks(60)
	app.car.linear_velocity=Vector3.FORWARD*11
	for w in app.car.wheels:
		w.spin=11/Tokyo.Car.S.RADIUS
	await ticks(240)
	check(app.car.wheels[0].surface=="gravel" and app.effects.cloud.visible_instance_count>0,"Poeira no cascalho")
	app.action("quality")
	app.action("damage")
	check(app.effects.limit==48 and app.crash.level==0,"Ajustes de custo gráfico")
	for i in 150:
		app.effects._scatter(Vector3.ZERO,3,Color.WHITE,.01)
	await process_frame
	await process_frame
	check(app.effects.particles.size()<=48,"Memória do conjunto de partículas",app.effects.particles.size())
	check(app.effects.live<=48,"Teto de partículas após mudança de qualidade",app.effects.live)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
