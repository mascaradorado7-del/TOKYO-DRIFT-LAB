extends SceneTree
const City = preload("res://maps/tokyo/city.gd")
const Car = preload("res://physics/vehicle.gd")
const Rig = preload("res://vehicles/silvia_s15/rig.gd")
const Crash = preload("res://damage/crumple.gd")
var errors := 0
var checks := 0
var car: Car
var rig: Rig
var crash: Crash

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String, v: Variant="") -> void:
	print("OK " if ok else "FAIL ",what," ",v)
	checks += 1
	if not ok:
		errors += 1

func spawn(pos: Vector3, speed: float) -> void:
	car = Car.new()
	car.position = pos
	car.linear_velocity = Vector3.FORWARD * speed
	root.add_child(car)
	rig = Rig.new()
	car.add_child(rig)
	crash = Crash.new()
	car.add_child(crash)
	crash.bind(car,rig)
	for w in car.wheels:
		w.spin = speed/Car.S.RADIUS

func run() -> void:
	var city := City.new()
	city.render = false
	root.add_child(city)
	spawn(Vector3(0,0.56,194),0)
	await process_frame
	var length_initial := rig.springs[0].scale.y
	for i in 160:
		await physics_frame
	check(rig.springs[0].scale.y<length_initial-.035,"Mola encurta em repouso",[length_initial,rig.springs[0].scale.y])
	check(absf(rig.hubs[0].global_position.y-Car.S.RADIUS)<.003,"Centro da roda sobre o piso")
	check(absf(rig.hubs[0].position.z-rig.hubs[2].position.z+Car.S.BASE)<.001,"Entre-eixos do modelo")
	check(rig.hubs[3].get_node("Disc")!=null and rig.hubs[1].get_node("Caliper")!=null,"Discos e pinças")
	car.brake = 0.38
	await physics_frame
	await physics_frame
	check(rig.brake_lit and rig.light_material.emission_energy_multiplier>1,"Luzes de freio")
	car.brake = 0
	rig.quality = 0
	await physics_frame
	await physics_frame
	check(not rig.brake_lit and not rig.springs[0].visible and not rig.under_hood[0].visible,"Ocultação de componentes internos no modo leve")
	rig.open_panels = true
	for i in 80:
		await physics_frame
	check(rig.body.get_node("Hood").rotation.x>.92 and rig.body.get_node("DoorL").rotation.y<-.8,"Abertura de inspeção")
	rig.open_panels = false
	for i in 80:
		await physics_frame
	rig.show_cutaway(true)
	await physics_frame
	await physics_frame
	check(not rig.body.get_node("Trunk").visible and rig.hubs[0].visible and rig.springs[0].visible,"Vista mecânica")
	rig.show_cutaway(false)
	var bumper := rig.body.get_node("FrontBumper")
	var base: Vector3 = bumper.position
	var mesh: Mesh = bumper.get_node("FrontBumperMesh").mesh
	crash.apply_hit(Vector3(.33,-.1,-2.08), Vector3.BACK, 950,"nose")
	crash._process(.015)
	check(bumper.position.distance_to(base)>.005,"Resposta elástica")
	crash._process(.65)
	check(bumper.position==base and crash.bent_vertices==0,"Recuperação elástica")
	var local := Vector3(.32,-.11,-2.09)
	car.damage.strike(local,43200)
	crash.apply_hit(local,Vector3.BACK,43200,"nose")
	check(crash.bent_vertices>10 and mesh!=bumper.get_node("FrontBumperMesh").mesh,"Deformação permanente",crash.bent_vertices)
	check(is_instance_valid(crash.cracks) and not crash.glass_broken,"Para-brisa trincado")
	check(car.damage.engine<1,"Desgaste mecânico")
	car.damage.glass=0
	crash.apply_hit(Vector3(0,.16,2.23),Vector3.FORWARD,25000,"tail")
	check(not rig.body.get_node("Backlight").visible and rig.body.get_node("Windshield").visible,"Quebra localizada traseira")
	crash.apply_hit(Vector3(.82,.33,0),Vector3.LEFT,21500,"right")
	check(not rig.body.get_node("DoorR/GlassR").visible and rig.body.get_node("DoorL/GlassL").visible,"Quebra localizada lateral")
	car.queue_free()
	await process_frame
	spawn(Vector3(294,.5,177),20)
	for i in 160:
		await physics_frame
	await process_frame
	check(crash.bent_vertices>10,"Impacto integrado altera vértices",crash.bent_vertices)
	check(crash.debris.size()>=1 and car.damage.lost.has("FrontBumper"),"Para-choque desprendido",car.damage.lost)
	check(crash.glass_broken and not rig.body.get_node("Windshield").visible,"Quebra de vidro")
	check(car.damage.engine<1 and car.wheels[0].condition<1,"Queda de desempenho e dano à suspensão")
	var debris := crash.debris.duplicate()
	car.queue_free()
	await process_frame
	await process_frame
	check(debris.all(func(part):return not is_instance_valid(part)),"Remoção de detritos ao reiniciar")
	spawn(Vector3(294,.5,177),20)
	crash.level = 0
	for i in 160:
		await physics_frame
	check(crash.bent_vertices==0 and car.damage.engine<1,"Modo leve preserva dano mecânico")
	print("%d checks / %d failures"%[checks,errors])
	quit(1 if errors else 0)
