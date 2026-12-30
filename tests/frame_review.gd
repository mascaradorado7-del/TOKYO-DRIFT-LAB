## Live city, a stopped S15 looking down the avenue, HUD, rain and traffic.
## Use wall time. Never combine this test with --fixed-fps or --write-movie.
extends SceneTree
const App=preload("res://main.gd")
const WARMUP:=12
const MODES:=["Baixo","Médio","Alto","Suave"]
var app:App
var start:=Time.get_ticks_usec()

func _initialize()->void:run.call_deferred()

static func ram()->int:
	var f:=FileAccess.open("/proc/self/status",FileAccess.READ)
	if not f:return 0
	for i in 64:
		var line:=f.get_line()
		if line.begins_with("VmRSS:"):return int(line.split(":",true,1)[1])*1024
	return 0

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Use a real renderer and pass -- /output/folder [quality] [frames]")
		quit(1)
		return
	var target:=args[0]
	var mode:=clampi(int(args[1]),0,3) if args.size()>1 else 2
	var count:=maxi(3,int(args[2])) if args.size()>2 else 60
	DirAccess.make_dir_recursive_absolute(target)
	seed(791)
	app=App.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.action("test")
	app.driver.set_physics_process(false)
	app.car.reposition(Vector3(-2.7,.506,-81.))
	app.car.hand=1.
	app.camera.follow(app.car,false,true)
	app.clock.override=3
	app.clock.seconds=19.85*150.
	app.clock.wet=.73
	app.hud.quality=mode
	app._quality()
	app.city.stream(app.car.position,true)
	app.destination=""
	app.route.clear()
	app.hud.message_time=0.
	print("ENV ",OS.get_name()," ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",root.size," ",MODES[mode]," MSAA=",root.msaa_3d," scale=",snappedf(root.scaling_3d_scale,.01)," vsync=",DisplayServer.window_get_vsync_mode()," warmup=",WARMUP)
	var log:=FileAccess.open(target.path_join("q%d.csv"%mode),FileAccess.WRITE)
	log.store_line("frame,ms,physics_ms,draw_calls,primitives,rss_B,render_B,near_pedestrians,active_cabs")
	for f in WARMUP:
		await process_frame
		await RenderingServer.frame_post_draw
		if f==0:print("FIRST_POST_DRAW_MS ",(Time.get_ticks_usec()-start)/1000.)
	if app.driver.walking or app.camera.subject!=app.car:
		push_error("Vehicle camera missing")
		quit(1)
		return
	var samples:=PackedFloat64Array()
	var rss:=0
	var gpu:=0
	var peds:=0
	var cabs:=0
	var draws:=0
	var triangles:=0
	var total:=0.
	var sim:=app.clock.seconds
	var last:=Time.get_ticks_usec()
	for frame in count:
		await process_frame
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var ms:=(now-last)*.001
		last=now
		total+=ms
		samples.append(ms)
		var active:=0
		for cab in app.transit.fleet:
			if cab.active:active+=1
		var calls:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var primitives:=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var memory:=ram()
		var allocated:=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
		var physics:=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
		rss=maxi(rss,memory)
		gpu=maxi(gpu,allocated)
		peds=maxi(peds,app.crowd.active)
		cabs=maxi(cabs,active)
		draws+=calls
		triangles+=primitives
		log.store_line("%d,%.3f,%.3f,%d,%d,%d,%d,%d,%d"%[frame,ms,physics,calls,primitives,memory,allocated,app.crowd.active,active])
	log.close()
	samples.sort()
	print("FRAME ",mode," ",count," avg_fps=%.3f slowest_fps=%.3f mean_ms=%.3f p95_ms=%.3f max_ms=%.3f"%[1000.*count/total,1000./samples[-1],total/count,samples[ceili(.95*count)-1],samples[-1]])
	print("SCENE draws=%.1f primitives=%.0f rss_mib=%.1f render_mib=%.1f pedestrians=%d cabs=%d real_s=%.2f sim_s=%.2f"%[float(draws)/count,float(triangles)/count,rss/1048576.,gpu/1048576.,peds,cabs,total/1000.,app.clock.seconds-sim])
	print("POSE ",app.car.position," ",app.camera.position," ",app.clock.time_label()," ",app.clock.rain," ",app.city.active.size())
	root.get_texture().get_image().save_png(target.path_join("q%d.png"%mode))
	app.sounds.shutdown()
	quit()
