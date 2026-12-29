extends SceneTree
const City=preload("res://maps/tokyo/city.gd")
const Car=preload("res://physics/vehicle.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
var city:=City.new()
var failures:=0
var checks:=0
func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String,evidence:Variant="")->void:
	print("OK " if ok else "FAIL ",label," ",evidence)
	checks+=1
	if not ok:failures+=1

func cast(a:Vector3,b:Vector3)->Dictionary:
	return city.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func floor_y(x:float,z:float,start:=13.)->float:
	var hit:=cast(Vector3(x,start,z),Vector3(x,-1,z))
	return hit.position.y if hit else -999.

func run()->void:
	city.render=false
	root.add_child(city)
	city.entrances(1./120.,true,{})
	await physics_frame
	await physics_frame
	var plan:=city.plan
	check(plan.nodes.size()==80 and plan.edges.size()==140,"Grafo de ruas")
	var blocked:=[]
	for ab in plan.edges:
		var a:Vector3=plan.nodes[int(ab[0])]
		var b:Vector3=plan.nodes[int(ab[1])]
		for side:float in [-3.8,-1.2,1.2,3.8]:
			var margin:=Vector3.UP*.62+(b-a).normalized().cross(Vector3.UP)*side
			if cast(a+margin,b+margin):blocked.append([a,b,side])
	check(blocked.is_empty(),"560 trajetórias livres a 0,62 m",blocked)
	var good:=0
	for a in plan.addresses.values():
		for b in plan.addresses.values():
			var route:=plan.route(a.curb,b.curb)
			var ok:bool=not route.is_empty() and route[0].distance_to(a.curb)<.01 and route[-1].distance_to(b.curb)<.01
			for k in range(1,route.size()):
				var v:=route[k]-route[k-1]
				if absf(v.x*v.z)>.001 or v.length()>112.01:ok=false
			if ok:good+=1
	check(good==plan.addresses.size()**2,"Rotas entre endereços",good)
	var bad:=[]
	var sectors:=[]
	for p in plan.addresses.values():
		if p.kind=="fuel":sectors.append(City.Plan.sector(p.pos))
		if cast(p.curb+Vector3.UP,p.pos+Vector3.UP):bad.append(p.id)
	check(bad.is_empty(),"Entradas livres",bad)
	sectors.sort()
	check(sectors==[0,1,2,3],"Um posto em cada setor",sectors)
	var samples:=0
	for i in range(-490,491,2):
		for k in [Vector2(i,0),Vector2(0,i)]:
			if absf(floor_y(k.x,k.y,2.))<.001:samples+=1
	check(samples==982,"Seções contínuas nas divisas",samples)
	check(absf(floor_y(0,56)-7)<.01 and absf(floor_y(0,56,4))<.01,"Viaduto em dois níveis")
	check(absf(floor_y(-396,56)-3.7)<.1,"Inclinação de acesso à via elevada",floor_y(-396,56))
	check(absf(floor_y(-280,-280)-6.29)<.01 and absf(floor_y(-280,-280,3))<.01,"Túnel")
	check(cast(Vector3(-281,1,-280),Vector3(-281,1,-271)).size()>0,"Parede do túnel")
	check(absf(floor_y(-9.7,-21)-.126)<.001,"Meio-fio físico")
	check(floor_y(224,-183.3)>.08,"Lombada")
	check(floor_y(146,231)>2,"Rampa do terminal")
	check(floor_y(510,0,2.)>-.01 and floor_y(511.4,0,2.)>1.2 and floor_y(513,0,2.)<0,"Cais e fim do solo")
	var a:=await drive(false)
	var b:=await drive(true)
	check(a==b,"Corpo com e sem malha idêntico em 600 passos",a.size())
	var car:=Car.new()
	car.position=Vector3(224,.50,-149)
	car.linear_velocity=Vector3.FORWARD*8
	root.add_child(car)
	for w in car.wheels:w.spin=8/Car.S.RADIUS
	var high:=0.
	var pitch:=0.
	var low:=100.
	for tick in 220:
		await physics_frame
		high=maxf(high,car.wheels[0].compression)
		pitch=maxf(pitch,absf(car.rotation.x))
		low=minf(low,car.position.y)
	check(high>.14 and pitch>.006 and low>.37,"Lombada comprime e inclina sem atravessar",[high,pitch,low])
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)

func drive(visual:bool)->PackedFloat64Array:
	var car:=Car.new()
	car.position=Vector3(209,.51,278)
	car.linear_velocity=Vector3.FORWARD*17
	root.add_child(car)
	if visual:car.add_child(Rig.new())
	for w in car.wheels:w.spin=17/Car.S.RADIUS
	var data:=PackedFloat64Array()
	for i in 600:
		car.steering=.21 if i<155 else -.1
		car.brake=.86 if i>231 else 0.
		await physics_frame
		data.append_array([car.position.x,car.position.y,car.position.z,car.rotation.x,car.rotation.y,car.rotation.z,car.speed,car.drift_angle,car.angular_velocity.y,car.angular_velocity.x,car.angular_velocity.z])
		for w in car.wheels:
			data.append_array([w.vertical,w.compression,w.spin,w.fx,w.fy,w.alpha,w.slip,w.friction])
	car.queue_free()
	await physics_frame
	return data
