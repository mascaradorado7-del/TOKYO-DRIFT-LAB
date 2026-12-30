## Feed real touch events through the HUD's logical pixels on the city streets.
extends "res://tests/gameplay_suite.gd"
const Stick=Tokyo.Driver.FootStick
var center:Vector2
var radius:float

func touch(id:int,p:Vector2,pressed:=true)->void:
	var t:=InputEventScreenTouch.new()
	t.index=id
	t.pressed=pressed
	t.position=p
	app.driver._input(t)

func drag(id:int,p:Vector2,delta:=Vector2.ZERO)->void:
	var t:=InputEventScreenDrag.new()
	t.index=id
	t.position=p
	t.relative=delta
	app.driver._input(t)

func jump_case(amount:float)->void:
	var w:=app.walker
	drag(3,center+Vector2.UP*radius*amount)
	await frames(82)
	var y:=w.position.y
	var top:=0.
	var states:=[]
	var t:=0
	var button:Vector2=app.driver.regions.jump.get_center()
	touch(4,button)
	touch(4,button,false)
	var land:=0.
	for i in 201:
		await physics_frame
		if i==39:
			touch(5,button)
			touch(5,button,false)
		if not states.has(w.air):states.append(w.air)
		if w.air==w.Air.LAND:land=w.land_time
		if w.air==w.Air.FLIGHT:t+=1
		top=maxf(top,w.position.y-y)
	check(states==[w.Air.PUSH,w.Air.FLIGHT,w.Air.LAND,w.Air.GROUND] and t in range(98,110) and top>.86 and top<.98 and w.is_on_floor(),"Impulso único e pouso %.2f"%amount,[states,top,t,land])
	check(absf(w.stride-Stick.speed(amount))<.03,"Comando preservado ao pousar",w.stride)
	return

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	var d:=app.driver
	var w:=app.walker
	var angle:=0.
	var start:=Vector3(211,.05,260)
	w.warp(start)
	w.rotation.y=0.
	app.camera.follow(w,true,true)
	d.touch=true
	app.hud.queue_redraw()
	await frames(40)
	check(d.regions.has("stick") and d.regions.has("jump") and not d.regions.has("left") and not d.regions.has("gas") and not d.regions.has("clutch"),"Joystick, salto e ausência de setas ou sprint a pé",d.regions.keys())
	if not d.regions.has("stick"):
		quit(1)
		return
	center=d.stick.center
	radius=d.stick.radius
	touch(3,center)
	drag(3,center+Vector2.RIGHT*radius*.095)
	await frames(28)
	check(w.stride<.001 and d.foot_axis()==Vector2.ZERO,"Zona morta",w.stride)
	touch(4,center+Vector2.RIGHT*radius*.8)
	drag(4,center-Vector2.RIGHT*radius)
	touch(4,center,false)
	check(d.stick.owner==3 and d.foot_axis()==Vector2.ZERO,"Segundo dedo não rouba o joystick")
	var max_error:=0.
	var max_delta:=0.
	var last:=0.
	for i in range(1,121):
		drag(3,center+Vector2.UP*radius*i/120.)
		await physics_frame
		var velocity:=d.foot_axis().length()*(Stick.RUN if d.sprint() else Stick.WALK)
		max_error=maxf(max_error,absf(velocity-Stick.speed(i/120.)))
		max_delta=maxf(max_delta,absf(last-velocity))
		last=velocity
	check(max_error<.0001 and max_delta<.12,"Rampa analógica contínua",[max_error,max_delta])
	await frames(50)
	check(w.running and absf(w.stride-Stick.RUN)<.02,"Corrida só no limite do analógico",w.stride)
	touch(3,center,false)
	var stop:=[]
	for i in 62:
		await physics_frame
		if i%10==5:stop.append(w.stride)
	check(d.stick.owner==Stick.FREE and d.stick.thumb==Vector2.ZERO and stop[0]>2. and stop[3]>0.1 and stop[-1]<.01,"Soltar desacelera até repouso",stop)
	touch(3,center)
	var worst:=0.
	var max_turn:=0.
	touch(7,app.hud.size*.56)
	drag(7,app.hud.size*.55,Vector2(175,25))
	touch(7,app.hud.size*.55,false)
	check(app.camera.yaw<-.85 and d.stick.owner==3,"Órbita em outro toque",app.camera.yaw)
	for i in 16:
		var raw:=Vector2.UP.rotated(i*TAU/16.)*.55
		drag(3,center+raw*radius)
		for j in 75:
			angle=w.rotation.y
			await physics_frame
			max_turn=maxf(max_turn,absf(angle_difference(angle,w.rotation.y)))
		var expected:=Vector3(raw.x,0.,raw.y).normalized().rotated(Vector3.UP,app.camera.yaw)
		worst=maxf(worst,expected.distance_to(Vector3(w.velocity.x,0.,w.velocity.z).normalized()))
		worst=maxf(worst,expected.distance_to(-w.global_basis.z))
	check(worst<.006 and max_turn<.09,"Dezesseis rumos relativos à câmera",[worst,max_turn])
	for base in 2:
		w.avatar.dress(base,{})
		w.warp(start)
		app.camera.yaw=0.
		w.rotation.y=0.
		await frames(40)
		for f in [0.,.56,1.]:await jump_case(f)
	touch(3,center,false)
	touch(8,center+Vector2.DOWN*radius*.72)
	app.action("menu")
	check(d.stick.owner==Stick.FREE and d.foot_axis()==Vector2.ZERO,"Menu cancela ponteiro e movimento")
	app.action("close")
	d.clear_inputs()
	touch(9,center+Vector2.RIGHT*radius*.32)
	d._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(d.stick.owner==Stick.FREE and d.fingers.is_empty(),"Perder foco libera os toques")
	app.free()
	await process_frame
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
