## Fit and A/B regression. Each body runs the same inputs in the same avenue.
extends "res://tests/gameplay_suite.gd"
const Fleet=Tokyo.Fleet
const S=Tokyo.Car.S
var reference:=PackedFloat32Array()

func drive(id:String)->void:
	var body:=Tokyo.Car.new()
	body.position=Vector3(0,.54,198.)
	app.add_child(body)
	var rig:=Tokyo.Rig.new()
	rig.skin_id=id
	body.add_child(rig)
	var parts:=Tokyo.Equipment.new()
	body.add_child(parts)
	parts.attach(body,rig)
	var crash:=Tokyo.Crash.new()
	body.add_child(crash)
	crash.bind(body,rig)
	await frames(120)
	check(rig.skin_id==id and rig.hubs.size()==4 and body.mass==S.MASS and body.get_children().filter(func(c):return c is CollisionShape3D).size()==6,id+" • chassi, massa, cubos e colisores")
	var error:=0.
	for j in 4:
		var hub:=rig.hubs[j]
		var wheel:=body.wheels[j]
		var tyre:=hub.get_node("Tyre/TyreMesh") as MeshInstance3D
		if not tyre.visible:tyre=hub.get_node("Rim/RimMesh")
		var bounds:=tyre.get_aabb()
		error=maxf(error,absf(bounds.size.y*.5-S.RADIUS))
		error=maxf(error,absf(bounds.get_center().z))
		error=maxf(error,absf(bounds.get_center().y))
		error=maxf(error,absf((tyre.global_transform*bounds.get_center()).y-wheel.contact_point.y-S.RADIUS))
		error=maxf(error,absf(absf(hub.position.z-S.OFFSET)-S.BASE*.5))
	check(error<.002,id+" • erro máximo dos pivôs (m)",error)
	var trace:=PackedFloat32Array()
	var roll:=0.
	var pitch:=0.
	var spin:=0.
	var speeds:=0.
	body.clutch=1.
	body.shift(1)
	for tick in 650:
		body.pedal=.74 if tick<440 else 0.
		body.clutch=clampf(1.-(tick-42)*.011,0.,1.) if tick<438 else 1.
		body.brake=.96 if tick>449 else 0.
		body.steering=.19 if tick>323 and tick<424 else 0.
		await physics_frame
		speeds=maxf(speeds,body.speed)
		roll=maxf(roll,absf(body.rotation.z))
		pitch=maxf(pitch,absf(body.rotation.x))
		spin=maxf(spin,absf(rig.hubs[2].get_node("Rim").rotation.x))
		trace.append_array(PackedFloat32Array([body.speed,body.position.x,body.position.y,body.position.z,body.rotation.x,body.rotation.y,body.rotation.z,body.power.rpm,body.drift_angle,body.rack,body.angular_velocity.y]))
		for w in body.wheels:
			trace.append_array(PackedFloat32Array([w.compression,w.vertical,w.slip,w.alpha,w.spin,w.steer]))
	if id==Fleet.STOCK:reference=trace
	check(speeds>10 and roll>.002 and pitch>.002 and spin>2. and rig.brake_lit,id+" • velocidade, rolagem, mergulho, giro e freio",[speeds,roll,pitch])
	check(trace==reference,id+" • amostras iguais às do S15 (650 passos)",trace.size())
	var original:Mesh=rig.body.get_node("FrontBumper/FrontBumperMesh").mesh
	crash.apply_hit(Vector3(.15,-.04,-1.98),Vector3.BACK,39000.,"nose")
	check(crash.bent_vertices>5 and rig.body.get_node("FrontBumper/FrontBumperMesh").mesh!=original,id+" • deformação localizada, malha própria",crash.bent_vertices)
	if id==Fleet.PATROL:
		rig.pursuing=true
		rig.update_pose(.031)
		check(rig.beacons.size()==2 and rig.beacons[0]!=rig.beacons[1],"Giroflex com dois materiais independentes")
	else:
		parts.cosmetic({"paint":"matte"})
		check(parts.finish.has("body") and parts.finish.body[1].roughness>.7,id+" • prévia da pintura")
	body.queue_free()
	await frames(2)

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	player=app.account
	await frames(3)
	app.action("start")
	player._entry(3100000,"Fixture")
	var address:Dictionary=app.city.plan.addresses.dealer
	for blocked in ["../s15","interceptor","tipo155",""]:
		check(player.order(player.last_seq+1,"buy",blocked,0,address,true)!="" and player.cars.is_empty(),"Recusa de modelo civil inválido",blocked)
	await visit("dealer")
	check(app.hud.page=="dealer" and app.display_car.freeze and app.display_car.collision_layer==0,"Exposição sem colisão na loja")
	app.action("cycle_model")
	check(app.showroom=="e30" and app.guide.description().contains("E30"),"Seleção do E30")
	app.action("test")
	await frames(20)
	check(app.rig.skin_id=="e30" and not app.driver.walking and app.loan and player.cars.is_empty() and not is_instance_valid(app.display_car),"Teste sem transferência ou cópia no salão")
	app.action("vehicle")
	await visit("dealer")
	app.action("cycle_model")
	app.action("buy")
	app.action("cancel")
	check(player.cars.is_empty() and app.showroom=="stingray","Cancelar preserva o saldo e a escolha")
	app.action("buy")
	app.action("commit")
	await frames(18)
	check(app.rig.skin_id=="stingray" and not app.loan and player.vehicle().get("model")=="stingray","Modelo comprado aplicado à simulação")
	var other:=Account.new(player.uid)
	check(other.restore(player.snapshot()) and Fleet.title(other.vehicle())=="Corvette Stingray","Modelo persiste no inventário")
	player.vehicle().erase("model")
	app._spawn()
	check(app.rig.skin_id==Fleet.STOCK,"Garagem de versão anterior usa o S15 original")
	app.set_physics_process(false)
	app.driver.set_physics_process(false)
	app.city.stream(Vector3(0,0,198),true)
	for id in Fleet.CIVIL+[Fleet.PATROL]:await drive(id)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
