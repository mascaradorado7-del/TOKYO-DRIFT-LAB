## Run with godot --headless --fixed-fps 120 --script tests/physics_suite.gd
extends SceneTree
const Car = preload("res://physics/vehicle.gd")
const City = preload("res://maps/tokyo/city.gd")
const S = Car.S
var city: City
var car: Car
var checks := 0
var failures := 0
var metrics := {}
var ticks := 0
var max_cost := 0
var total_us := 0

func _initialize() -> void:
	run.call_deferred()

func _physics_process(_delta: float) -> bool:
	if is_instance_valid(car):
		ticks += 1
		total_us += car.tick_us
		max_cost = maxi(car.tick_us, max_cost)
	return false

func check(test: bool, caption: String, measure: Variant = null) -> void:
	checks += 1
	if not test:
		failures += 1
	if measure != null:
		metrics[caption] = measure
	print("OK " if test else "FAIL ", caption, "  ", measure if measure != null else "")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func reset(p := Vector3(0,0.54,198), speed := 0.0) -> void:
	if is_instance_valid(car):
		car.queue_free()
		await physics_frame
	car = Car.new()
	car.position = p
	car.linear_velocity = Vector3.FORWARD * speed
	root.add_child(car)
	for w in car.wheels:
		w.spin = speed/S.RADIUS
	await physics_frame

func run() -> void:
	city = City.new()
	city.render = false
	root.add_child(city)
	await physics_frame
	await static_checks()
	await engine_checks()
	await accelerate()
	await braking()
	await cornering()
	await power_oversteer()
	await terrain()
	await impacts()
	print("%d checks / %d failures / %d ticks / average %.2f us vehicle / max %d us" % [checks, failures,ticks,float(total_us)/maxi(1,ticks),max_cost])
	quit(1 if failures else 0)

func static_checks() -> void:
	await reset()
	await frames(300)
	var load := 0.0
	for w in car.wheels:
		load += w.vertical
	check(absf(load - S.MASS * S.G) < 5, "Equilíbrio N", load)
	check(absf(car.wheels[0].vertical * 2 / load - S.FRONT_SHARE) < 0.001, "Carga dianteira estática %", 200*car.wheels[0].vertical/load)
	check(absf(car.position.y-S.CG) < 0.002, "Altura do CG m", car.position.y)
	check(car.speed < 0.002, "Repouso m/s", car.speed)
	check(absf(car.power.rpm - 850)<1.0, "Lenta rpm", car.power.rpm)
	var points := [Vector3(0,.54,199),Vector3(0,.54,90),Vector3(175,.54,280),Vector3(200,.54,270),Vector3(229,.54,290),Vector3(146,.54,283),Vector3(294,.54,237),Vector3(0,.54,197),Vector3(311,.54,297)]
	for i in points.size():
		await reset(points[i])
		await frames(105)
		check(car.wheels.all(func(w):return w.touching and w.vertical > 2000) and car.speed < 0.1 and not car.damage.events, "Partida %d livre" % (i+1))

func engine_checks() -> void:
	var power := car.power
	var peak := 0.0
	var max_t := 0.0
	for rpm in range(0,7550,10):
		var t := Car.Drivetrain.full_torque(rpm)
		peak = maxf(peak, t * rpm / S.RPM / 735.49875)
		max_t = maxf(t,max_t)
	check(absf(peak - 250)<0.1 and is_equal_approx(max_t,275), "Pico estacionário cv", peak)
	check(not car.shift(1), "Engate exige embreagem")
	car.clutch = 1
	for i in range(1,7):
		check(car.shift(1) and power.gear == i and power.drive_ratio>0, "Marcha %d" % i)
		await frames(14)
	car.pedal = 1.0
	await frames(315)
	# Isolate turbo response at constant dynamometer speed; fuel cut vents pressure.
	var dyno := Car.Drivetrain.new()
	dyno.omega = 4800 / S.RPM
	for i in 24:
		dyno.prepare(1.0/120.0, 1, 0)
	var low := dyno.boost
	var initial_torque := dyno.torque
	for i in 240:
		dyno.prepare(1.0/120.0, 1, 0)
	check(dyno.boost > 0.98 and low < 0.4 and dyno.torque > initial_torque + 50, "Enchimento do turbo a 4800 rpm", [low,dyno.boost])
	check(power.rpm >= 7100 and power.rpm <= 7600, "Limitador rpm",power.rpm)
	check(car.speed < 0.02, "Embreagem aberta desacopla")
	await reset()
	car.clutch = 1
	car.shift(1)
	await frames(15)
	car.clutch = 0
	car.brake = 1
	await frames(60)
	check(not car.power.running and car.power.stall_count==1, "Estol")
	car.clutch = 1
	car.power.ignition()
	await frames(125)
	check(car.power.running and car.power.rpm>800, "Partida com motor de arranque")
	car.power.ignition()
	await frames(200)
	check(not car.power.running and car.power.rpm<10, "Ignição desligada")
	await reset()
	car.clutch = 1
	car.shift(-1)
	car.pedal = 0.55
	await frames(42)
	for i in 160:
		car.clutch = maxf(0,car.clutch-0.009)
		await physics_frame
	check(car.linear_velocity.z>2.0, "Ré m/s",car.linear_velocity.z)

func accelerate() -> void:
	await reset(Vector3(0,0.5,150),12)
	car.clutch = 1
	check(not car.shift(-1) and car.power.gear==0, "Bloqueio de ré em avanço")
	await reset()
	await frames(150)
	car.clutch = 1
	car.shift(1)
	car.pedal = 0.72
	await frames(40)
	var shift := 0
	var rear := 0.0
	var t := 0.0
	var max_slip := 0.0
	for i in 1600:
		if car.power.rpm > 6870 and car.power.gear<5 and shift==0 and car.clutch<0.1 and absf(car.wheels[2].slip)<0.18:
			car.clutch = 1.0
			car.shift(1)
			shift = 27
		if shift > 0:
			car.pedal = 0.0
			shift -= 1
		else:
			car.clutch = maxf(0,car.clutch - (0.010 if i<120 else 0.058))
			car.pedal = 0.68 if i < 130 else (0.65 if car.wheels[2].slip>0.16 else 1.0)
		await physics_frame
		max_slip = maxf(max_slip,car.wheels[2].slip)
		rear = maxf(rear,car.wheels[3].vertical)
		if car.speed * 3.6 >= 100:
			t = (i+1)/120.0
			break
	check(t>0 and t<13.2, "0–100 km/h s (piloto de teste)",t)
	check(rear>3300, "Transferência em aceleração N por roda traseira",rear)
	check(max_slip>0.2, "Patinagem na saída",max_slip)
	var v0 := car.speed
	car.pedal = 0
	await frames(240)
	var loss := v0-car.speed
	await reset(Vector3(0,0.5,190),v0)
	await frames(240)
	check(loss > v0-car.speed+0.4, "Freio motor vs neutro em 2 s Δm/s",[loss,v0-car.speed])

func stop_distance(x: float, abs_on: bool, height:=.5) -> float:
	await reset(Vector3(x,height,285 if x==311 else 180),100/3.6)
	car.brake = 1
	car.abs_enabled = abs_on
	var locked := 0
	var modulated := false
	var front := 0.0
	for i in 1200:
		await physics_frame
		front = maxf(front,car.wheels[0].vertical)
		if car.wheels[0].locked:
			locked += 1
		if car.wheels[0].abs_active:
			modulated = true
		if car.speed < 0.1:
			break
	var d := (285 if x==311 else 180) - car.position.z
	if x==0:
		check(modulated == abs_on and (locked<50 if abs_on else locked>100), "ABS %s ciclos travados" % abs_on,locked)
		check(front>4100,"Mergulho dianteiro N",front)
	check(car.speed<0.12,"Parada %s ABS %s m" % [car.wheels[0].surface,abs_on],d)
	return d

func braking() -> void:
	var dry := await stop_distance(0,true)
	var blocked := await stop_distance(0,false)
	city.climate(12.,1.,1.,1.,0.)
	var wet := await stop_distance(-112,true)
	var same := await stop_distance(-112,true,.49)
	check(absf(same-66.193336)<.01,"Molhado com folga inicial idêntica m",same)
	city.climate(12.,0.,0.,0.,0.)
	var gravel := await stop_distance(311,true)
	check(dry>30 and dry<55 and dry<blocked, "Distância ABS vs travado m",[dry,blocked])
	check(wet>dry*1.2 and gravel>wet, "Superfícies afetam aderência",[dry,wet,gravel])

func cornering() -> void:
	await reset(Vector3(195,0.5,245),15)
	car.steering = 0.27
	await frames(105)
	check(car.wheels[1].steer>car.wheels[0].steer and car.wheels[0].steer>0.01, "Ackermann graus",[rad_to_deg(car.wheels[0].steer),rad_to_deg(car.wheels[1].steer)])
	check(car.wheels[0].vertical>car.wheels[1].vertical and car.rotation.z>0.02,"Rolagem e transferência lateral graus",rad_to_deg(car.rotation.z))
	check(car.aligning < -5, "Torque autoalinhante Nm",car.aligning)
	check(absf(car.wheels[2].spin-car.wheels[3].spin)>0.5,"Rotação independente")
	car.hand = 1
	await frames(55)
	check(car.wheels[2].locked and not car.wheels[0].locked, "Freio de mão traseiro")
	check(absf(car.drift_angle)>0.13,"Derrapagem induzida por freio de mão graus",rad_to_deg(car.drift_angle))
	car.hand = 0
	car.steering = -0.5
	await frames(35)
	check(car.rack < -0.05 and not car.wheels[2].locked,"Contraesterço e destravamento")
	car.steering = 0
	await frames(370)
	check(car.position.is_finite() and car.linear_velocity.is_finite(), "Integração finita após escorregamento")

func terrain() -> void:
	await reset(Vector3(175,0.50,270),7)
	var delta := 0.0
	for i in 700:
		await physics_frame
		delta = maxf(delta,absf(car.wheels[0].compression-car.wheels[1].compression))
	check(delta>0.035, "Ondulações Δcurso m",delta)
	await reset(Vector3(146,0.50,257),19)
	var air := 0
	var y := 0.0
	var min_drop := 1.0
	var spin := 0.0
	var rebound := 0.0
	var front_first := false
	for i in 590:
		await physics_frame
		y = maxf(y,car.position.y)
		if car.wheels.all(func(w):return not w.touching):
			air += 1
			min_drop = minf(min_drop,car.wheels[0].compression)
			spin = maxf(spin,car.wheels[0].spin)
		elif air>10:
			if car.wheels[0].touching != car.wheels[2].touching:
				front_first = true
			rebound = maxf(rebound,car.wheels[0].compression)
	check(air>40 and y>3.0,"Rampa tempo aéreo s e altura CG m",[air/120.0,y])
	check(min_drop<0.001 and spin>5.0, "Extensão e giro livre",[min_drop,spin])
	check(front_first and rebound>0.16,"Pouso por eixo, curso m",rebound)
	check(car.damage.suspension.min()<0.95,"Dano de aterrissagem",car.damage.suspension)
	check(absf(car.position.y-0.5)<0.12 and absf(car.linear_velocity.y)<0.3, "Acomodação m",car.position.y)

func impacts() -> void:
	await reset(Vector3(294,0.50,177),16)
	await frames(210)
	check(car.position.z > 158 and car.speed < 3,"Colisão frontal detém carro m/s",car.speed)
	check(car.damage.zones.nose>10000 and car.damage.radiator<1 and car.damage.engine<1,"Dano frontal J",car.damage.zones.nose)
	var body := car.damage.body
	await frames(100)
	check(body<1 and car.damage.body<=body,"Persistência de dano")
	await reset(Vector3(302.95,0.50,170),13)
	await frames(140)
	check(absf(car.rotation.y)>0.12, "Impulso excêntrico, guinada rad",car.rotation.y)
	check(car.damage.suspension[0]<car.damage.suspension[1] and absf(car.wheels[0].toe)>0.002,"Desalinhamento localizado rad", [car.wheels[0].toe,car.wheels[1].toe])

func power_oversteer() -> void:
	const Pilot=preload("res://tests/oversteer.gd")
	var angles := []
	for pedal: float in [.52,1.0]:
		await reset()
		Pilot.start(car)
		var peak := 0.0
		var duration := 0
		var braking := false
		var recovery := 0.0
		for i in 695:
			Pilot.step(car,i,pedal)
			await physics_frame
			var beta := absf(rad_to_deg(car.drift_angle))
			peak = maxf(beta,peak)
			if beta > 9 and car.rack<0 and car.angular_velocity.y<0 and car.wheels[2].slip>.09:
				duration += 1
			braking = braking or car.hand>0 or car.brake>0
			if i>650:
				recovery=maxf(recovery,beta)
		angles.append(peak)
		if pedal>.98:
			check(duration>80 and not braking,"Sobresterço em potência, contraesterço sem freio s",duration/120.0)
			check(recovery<6,"Recuperação de aderência graus",recovery)
	check(angles[0]<5 and angles[1]>12,"Picos de deriva, pedal 52% e 100% graus",angles)
