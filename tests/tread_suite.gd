## Compare imported tread geometry with the actual Jolt curb and terminal
## landing. Read the active shader parameters and evaluate its vertex rule on
## the CPU as an independent check alongside the real GL images.
extends "res://tests/city_suite.gd"
const Fleet=Rig.Fleet
const S=Car.S
var car:Car
var rig:Rig
var reference:=PackedFloat32Array()
var traces:FileAccess

func spawn(skin:String,p:Vector3,velocity:Vector3,yaw:float)->void:
	car=Car.new()
	car.position=p
	car.rotation.y=yaw
	car.linear_velocity=velocity
	root.add_child(car)
	rig=Rig.new()
	rig.skin_id=skin
	car.add_child(rig)
	for w in car.wheels:w.spin=velocity.length()/S.RADIUS

func rolling(i:int)->MeshInstance3D:
	var hub:=rig.hubs[i]
	var m:=hub.get_node("Tyre/TyreMesh") as MeshInstance3D
	return m if m.visible else hub.get_node("Rim/RimMesh")

func points(i:int)->PackedVector3Array:
	var obj:=rolling(i)
	var data:=PackedVector3Array()
	for j in obj.mesh.get_surface_count():
		data.append_array(obj.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
	return data

func circular(skin:String)->void:
	var data:=points(0)
	var local:=rig.hubs[0].global_transform.affine_inverse()*rolling(0).global_transform
	var contour:=PackedVector2Array()
	for p in data:
		var q:=local*p
		contour.append(Vector2(q.y,q.z))
	var outline:=Geometry2D.convex_hull(contour)
	var best:=1.
	var worst:=0.
	for deg in 720:
		var d:=Vector2.from_angle(deg*TAU/720)
		var radius:=0.
		for p in outline:radius=maxf(radius,d.dot(p))
		best=minf(best,radius)
		worst=maxf(worst,radius)
	check(best>S.RADIUS-.0022 and worst<S.RADIUS+.002,skin+" • raio em 720 ângulos",[best,worst,data.size()])

func penetration(mesh:MeshInstance3D,vertices:PackedVector3Array,curb:bool)->float:
	var pose:=mesh.global_transform
	var mat:=mesh.get_active_material(0) as ShaderMaterial
	var plane:=Vector4(0.,1.,0.,1.)
	var bead:=0.
	if mat:
		plane=mat.get_shader_parameter("contact_plane")
		bead=mat.get_shader_parameter("bead")
	var world:=Vector3(plane.x,plane.y,plane.z)
	var n:=pose.basis.transposed()*world
	var corner:=mat and bool(mat.get_shader_parameter("corner"))
	var side:=maxf(.001,Vector2(world.x,world.z).length())
	var tangent:=pose.basis.transposed()*Vector3(-world.x*world.y/side,side,-world.z*world.y/side)
	var low:=0.
	for original in vertices:
		var p:=original
		if mat:
			var rubber:=smoothstep(bead,bead+.006,Vector2(p.y,p.z).length())
			var relief:=0.
			var u:=tangent.dot(p) if corner else 0.
			if corner:
				var slope:=side/plane.y if u>0. else plane.y/side
				relief=.87*minf(1.8,slope)*(sqrt(u*u+.001024)-.032)
			var limit:=maxf(plane.w+relief,sqrt(maxf(0.,pow(bead+.002,2)-u*u)))
			var height:=n.dot(p)+limit
			var flex:=rubber*(1.-smoothstep(.0,.052,height))
			p.x+=clampf(p.x*10.,-1.,1.)*flex*minf(.006,maxf(.316-plane.w,0.)*.095)
			p+=n*(rubber*maxf(0.,-n.dot(p)-limit))
		var v:=pose*p
		var surface:=.126 if curb and v.x<= -9. else 0.
		low=minf(low,v.y-surface)
	return -low

func curb(skin:String)->void:
	spawn(skin,Vector3(-3,.5,-21),Vector3.LEFT*4.,PI/2.)
	var trace:=PackedFloat32Array()
	var front:=rolling(0)
	var vertices:=points(0)
	var original:=front.get_active_material(0)
	var hub_error:=0.
	var maximum:=0.
	var deformed:=0
	var rim:=rig.hubs[0].get_node("Rim/RimMesh") as MeshInstance3D
	var metal:=0.
	var spokes:=PackedVector3Array()
	var rim_radius:=.246
	if rim!=front:
		for j in rim.mesh.get_surface_count():spokes.append_array(rim.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
		rim_radius=maxf(rim.get_aabb().size.y,rim.get_aabb().size.z)*.5
	var inner_limit:=0.
	var spin_error:=0.
	for t in 239:
		await process_frame
		if t==30:circular(skin)
		var w:=car.wheels[0]
		var expected:=w.mount+Vector3.DOWN*(S.FREE_DROP-w.compression)
		hub_error=maxf(hub_error,rig.hubs[0].position.distance_to(expected))
		spin_error=maxf(spin_error,absf(angle_difference(rig.hubs[0].get_node("Rim").rotation.x,w.angle)))
		trace.append_array(PackedFloat32Array([car.position.x,car.position.y,car.rotation.x,car.rotation.z,car.linear_velocity.x,car.angular_velocity.z,w.vertical,w.spin,w.compression,w.slip]))
		if t<150 or t>207:continue
		if front.get_active_material(0) is ShaderMaterial:deformed+=1
		maximum=maxf(maximum,penetration(front,vertices,true))
		if not spokes.is_empty():metal=maxf(metal,penetration(rim,spokes,true))
		var approach:=maxf(0.,rim.global_position.x+9.)
		if approach<rim_radius:
			# Vertical intersection for an intact circular rim at this
			# position. Do not disguise a rim collision by shrinking it.
			var radius_y:=sqrt(rim_radius*rim_radius-approach*approach)
			inner_limit=maxf(inner_limit,.126+radius_y-rim.global_position.y)
	print("CONTACT ",skin," rubber_mm=",snappedf(maximum*1000.,.01)," metal_mm=",snappedf(metal*1000.,.01) if not spokes.is_empty() else "combined"," rigid_envelope_mm=",snappedf(inner_limit*1000.,.01)," frames=",deformed)
	check(maximum<inner_limit+.007 and deformed>0,skin+" • penetração adicional sob a roda inferior a 7 mm")
	check(front.get_active_material(0)==original,skin+" • restaura material em superfície plana")
	check(hub_error<.0002 and spin_error<.0001,skin+" • centro e rotação seguem a física",[hub_error,spin_error])
	if traces:traces.store_buffer(trace.to_byte_array())
	if skin==Fleet.STOCK:reference=trace
	check(trace==reference,skin+" • trajetória e cargas iguais ao S15 na guia",trace.size())
	car.queue_free()
	await process_frame

func landing()->void:
	spawn(Fleet.STOCK,Vector3(146,.50,257),Vector3.FORWARD*19.,0.)
	var maximum:=0.
	var free:=0
	var bad:=0
	var peak:=0.
	var shadow_gap:=0.
	var shadow_air:=0
	var front:=0.
	var rear:=0.
	var pose_error:=0.
	var samps:=0
	var vertices:=points(0)
	for t in 490:
		await process_frame
		var loaded:=0
		for i in 4:
			var w:=car.wheels[i]
			var band:=rolling(i)
			var hub:=w.mount+Vector3.DOWN*(S.FREE_DROP-w.compression)
			var lower:=hub-Vector3(signf(hub.x)*.156,.047,0.)
			var damper:=rig.dampers[i]
			pose_error=maxf(pose_error,lower.distance_to(damper.position))
			pose_error=maxf(pose_error,absf(rig.springs[i].scale.y+.092-damper.position.distance_to(rig.pistons[i].position)))
			if i==0:front=maxf(front,w.compression)
			if i==3:rear=maxf(rear,w.compression)
			if w.touching:
				loaded+=1
				if t>=72 and t<171:
					samps+=1
					shadow_gap=maxf(shadow_gap,absf(rig.shadow.to_local(w.contact_point).y+.009))
			if not w.touching:
				free+=1
				if band.get_active_material(0) is ShaderMaterial:bad+=1
			elif t>300 and t<394:
				peak=maxf(peak,w.compression)
				maximum=maxf(maximum,penetration(band,vertices,false))
		if loaded==0 and rig.shadow.visible and rig.shadow.material_override.get_shader_parameter("strength")>.0:shadow_air+=1
	check(samps>380 and shadow_gap<.001,"Sombra acompanha os quatro contatos na rampa",[samps,shadow_gap])
	check(shadow_air==0 and free>500,"Sem sombra de contato no salto",shadow_air)
	check(front>.14 and rear>.14 and pose_error<.0001,"Amortecedores, molas e curso por eixo",[front,rear,pose_error])
	check(free>500 and bad==0,"Sem deformação durante o voo",[free,bad])
	check(peak==S.TRAVEL and maximum<.007,"Curso máximo e penetração no pouso",[peak,maximum])
	car.queue_free()
	await process_frame

func run()->void:
	city.render=false
	root.add_child(city)
	await physics_frame
	check(absf(floor_y(-9.02,-21.,2.)-.126)<.0001 and absf(floor_y(-8.98,-21.,2.))<.001,"Borda real do passeio em x = −9 m")
	var args:=OS.get_cmdline_user_args()
	if args:traces=FileAccess.open(args[0],FileAccess.WRITE)
	for id in Fleet.NAMES:await curb(id)
	if traces:traces.close()
	await landing()
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
