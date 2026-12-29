## Execute with --headless for rules, or a display and -- /tmp/screens for evidence.
extends SceneTree
const Game=preload("res://main.gd")
var checks:=0
var failed:=0
var app:=Game.new()
var visual:=DisplayServer.get_name()!="headless"

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String,value:Variant="")->void:
	checks+=1
	if not ok:failed+=1
	print("OK " if ok else "FAIL ",what," ",value)

func capture(label:String)->void:
	if not visual:return
	var path:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(path)
	app.city.stream(app.camera.position,true)
	for i in 3:
		app.city.climate(22.,1.,.84,.94,4.)
		app.city.follow_camera(app.camera)
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png(path.path_join(label+".png"))==OK,label,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func run()->void:
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.set_physics_process(false)
	app.camera.set_process(false)
	app.driver.set_physics_process(false)
	app.sounds.stop()
	var city:=app.city
	var c:=app.car
	app.hud.visible=false
	app.hud.quality=2
	app._quality()
	c.reposition(Vector3(-2.6,.5,-81))
	c.rotation.y=PI+.34
	app.camera.global_position=Vector3(-5.77,1.49,-75.72)
	app.camera.look_at(c.position+Vector3.UP*.54)
	app.camera.fov=48
	city.climate(22.,1.,.84,.94,4.)
	await capture("alto")
	var collision:=app.crash.level
	var original:=c.inertia
	var rpm:=c.power.rpm
	app.effects._mark(0,Vector3.ONE,Vector3.UP,1.)
	app.effects._mark(0,Vector3.ONE+Vector3.FORWARD*.5,Vector3.UP,1.)
	app.effects._emit(c.position,Vector3.ZERO,1.,Color.WHITE,10.)
	app.action("quality")
	check(app.hud.quality==3 and app.guide.settings(0)[0][2]=="Suave" and app.guide.settings(0).size()==2,"Quarto perfil do menu")
	check(app.hud.budget==0 and app.effects.limit==48 and root.msaa_3d==Viewport.MSAA_DISABLED,"Custo gráfico")
	check(app.effects.collisions_only and app.effects.marks==0 and app.effects.particles.is_empty(),"Remove resíduos antigos")
	check(app.parts.basic and not app.camera.get_cull_mask_value(19),"Contato e feixe desligados")
	check(c.inertia==original and c.power.rpm==rpm and city.terrain.get_meta("surface")=="wet","Mesma inércia, motor e chuva física")
	check(app.crash.level==collision and app.hud.sound and app.sounds.enabled,"Preferências de destruição e som preservadas")
	app.action("shadow")
	app.action("glow")
	if visual:
		check(not city.sun.shadow_enabled and not city.environment.glow_enabled and not city.environment.fog_enabled,"Sem pós-processamento")
		check(not city.rain.emitting and not city.rain.visible and not city.ground.get_shader_parameter("reflect"),"Chuva e espelho desativados")
		check(city.environment.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED and city.sun.light_color==Color.WHITE,"Luz neutra")
		check(city.architecture.get_shader_parameter("basic") and city.ground.get_shader_parameter("basic"),"Superfícies simplificadas")
	await capture("suave")
	if visual:
		check(not city.rain.visible and not city.rain.emitting and not app.parts.front.visible,"Efeitos permanecem desativados")
		app.hud.visible=true
		app._page("settings")
		app.hud.category=0
		await capture("menu")
		app.hud.visible=false
		app._page("")
	for i in 30:await physics_frame
	check(c.wheels[0].surface=="wet","O pneu ainda registra piso molhado")
	var spring:=app.rig.springs[0]
	app.rig.open_panels=true
	for i in 52:await physics_frame
	check(spring.visible and app.rig.body.get_node("Hood").rotation.x>.38,"Suspensão e animação dos painéis")
	app.rig.open_panels=false
	c.impact.emit(Vector3(.28,-.1,-2.08),Vector3.BACK,52000.,"nose")
	await process_frame
	await process_frame
	check(app.effects.solids.visible_instance_count>0 and app.effects.cloud.visible_instance_count==0,"Fragmentos e faíscas sem poeira")
	check(app.crash.bent_vertices>0,"Lataria deformada",app.crash.bent_vertices)
	await capture("colisao")
	for q in 3:
		app.action("quality")
		check(app.hud.quality==q and not city.basic and not app.effects.collisions_only and app.camera.get_cull_mask_value(19),"Restaurar "+app.hud.QUALITY_NAMES[q])
	if visual:
		await capture("retorno")
		check(city.sun.shadow_enabled and city.environment.glow_enabled and city.environment.fog_enabled and city.rain.visible and city.ground.get_shader_parameter("reflect"),"Retorno ao Alto com chuva e reflexão")
	app.account.controls={"quality":3}
	app._preferences()
	check(app.hud.quality==3,"Lê preferência salva")
	print("%d checks / %d failures"%[checks,failed])
	quit(1 if failed else 0)
