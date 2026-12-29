## Match the actual MultiMesh transforms to Jolt contacts. All probes are
## inside the definitive Tokyo map. No duplicated copy of the generated list.
extends "res://tests/city_suite.gd"
var locations:={"lamp":[],"utility":[],"signal":[]}
var impulse:=0.
func _hit(_at:Vector3,_n:Vector3,energy:float,_zone:String)->void:
	impulse=maxf(impulse,energy)

func _fixtures()->void:
	var blocks:=FileAccess.open(City.BLOCKS,FileAccess.READ)
	for cell in city.plan.blocks:
		blocks.seek(cell[3])
		var stream:=blocks.get_buffer(cell[4]*80).to_float32_array()
		for j in range(0,stream.size(),20):
			var w:=stream[j]
			var h:=stream[j+5]
			var d:=stream[j+10]
			if h<5 or absf(w-d)>.001:continue
			var profile:=""
			if absf(w-.17)<.001 and (absf(h-6.8)<.001 or absf(h-11.)<.001):profile="lamp"
			if absf(w-.21)<.001 and absf(h-10)<.001:profile="utility"
			if absf(w-.18)<.001 and absf(h-5.2)<.001:profile="signal"
			if profile!="":locations[profile].append(Vector3(stream[j+3],.86,stream[j+11]))
	blocks.close()

func ram(at:Vector3,dir:Vector3,vel:float,side:=0.)->Array:
	var car:=Car.new()
	car.position=at-dir*8.35+dir.cross(Vector3.UP)*side
	car.position.y=.507
	car.rotation.y=atan2(-dir.x,-dir.z)
	car.linear_velocity=dir*vel
	car.impact.connect(_hit)
	impulse=0.
	root.add_child(car)
	for wheel in car.wheels:wheel.spin=vel/Car.S.RADIUS
	var penetration:=-100.
	var turned:=0.
	for tick in ceili(12.5/vel*120.):
		await physics_frame
		penetration=maxf((car.position-at).dot(dir),penetration)
		turned=maxf(turned,absf(car.angular_velocity.y))
	var result:=[snappedf(penetration,.001),roundi(impulse),snappedf(car.damage.body,.001),snappedf(turned,.001)]
	car.queue_free()
	await physics_frame
	return result

func nearest(type:String,near:Vector3)->Vector3:
	var found:=Vector3.INF
	for at:Vector3 in locations[type]:
		if near.distance_squared_to(at)<near.distance_squared_to(found):found=at
	return found

func run()->void:
	city.render=false
	root.add_child(city)
	await physics_frame
	await physics_frame
	_fixtures()
	for key in locations:
		var missed:=[]
		for at:Vector3 in locations[key]:
			var offset:=Vector3.RIGHT*.33
			var hit:=cast(at-offset,at+offset)
			if not hit or absf(hit.position.x-at.x)>.158:missed.append(at)
		check(locations[key].size()>200 and missed.is_empty(),"Geometria Jolt • "+key,[locations[key].size(),missed.size(),missed.slice(0,2)])
	var lamp:=nearest("lamp",Vector3(9.6,.86,-142.))
	var pole:=nearest("utility",Vector3(-10.1,.86,-135.))
	var light:=nearest("signal",Vector3(-9.9,.86,-105.12))
	for sample in [[lamp,Vector3.RIGHT,13.,0.],[pole,Vector3.LEFT,15.,0.],[light,Vector3.LEFT,20.,.55]]:
		var report:=await ram(sample[0],sample[1],sample[2],sample[3])
		check(report[0]< -1.25 and report[1]>400 and report[2]<.999,"Impacto real no suporte "+str(sample[0]),report)
	var clear:=await ram(lamp,Vector3.RIGHT,13.,2.4)
	check(clear[0]>1.,"Passagem ao lado do poste permanece livre",clear)
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
