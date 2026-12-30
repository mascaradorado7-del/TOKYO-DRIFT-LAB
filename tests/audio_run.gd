## Deterministic audio capture on the actual port course, high graphics.
## godot --fixed-fps 30 -s tests/audio_run.gd -- /absolute/output/path
extends SceneTree
const Tokyo=preload("res://main.gd")
const FPS:=30
const SECONDS:=16
const FRAMES:=FPS*SECONDS
var app:Tokyo
var tick:=-1
var turn_at:=725
var change_at:=0
var over:=0
var decel:=false
var top:=0.

func _initialize()->void:run.call_deferred()

func run()->void:
	var dir:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.walker.warp(app.city.plan.addresses.dealer.pos+Vector3(3,.05,4.5))
	app.action("use")
	app.action("test")
	app.driver.set_physics_process(false)
	app.hud.quality=2
	app._quality()
	app.clock.seconds=21.2*150
	app.clock.override=1
	app.clock.wet=.37
	app.destination=""
	app.route.clear()
	app.hud.message_time=0.
	var car:=app.car
	car.reposition(Vector3(179,.5,280))
	app.camera.follow(car,false,true)
	app.sounds.stop()
	app.sounds.set_process(false)
	app.sounds.rng.seed=1599
	if "--no-skid" in OS.get_cmdline_user_args():app.sounds.skid_volume=0.
	app.effects.rng.seed=1999
	var pcm:=PackedByteArray()
	var csv:=FileAccess.open(dir+"/trace.csv",FileAccess.WRITE)
	csv.store_line("frame,tick,x,z,kph,rpm,gear,beta,load,throttle,boost,slip_W,body")
	var meter:=preload("res://tests/camera_meter.gd").new()
	meter.begin(app,dir,FRAMES)
	tick=0
	for frame in FRAMES:
		await process_frame
		app.sounds.update_targets()
		var audio:=app.sounds.render_buffer(Tokyo.Sfx.RATE/FPS)
		var base:=pcm.size()
		pcm.resize(base+audio.size()*4)
		for i in audio.size():
			pcm.encode_s16(base+4*i,roundi(audio[i].x*32767))
			pcm.encode_s16(base+4*i+2,roundi(audio[i].y*32767))
		var work:=0.
		for wheel in car.wheels:work+=wheel.slip_work
		var line:="%d,%d,%.3f,%.3f,%.2f,%.1f,%d,%.2f,%.3f,%.3f,%.3f,%.1f,%.5f"%[frame,tick,car.position.x,car.position.z,car.speed*3.6,car.power.rpm,car.power.gear,rad_to_deg(car.drift_angle),car.power.load_ratio,car.power.throttle,car.power.boost,work,car.damage.body]
		csv.store_line(line)
		if frame%30==0:print(line)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(dir.path_join("%04d.png"%frame))!=OK:
				quit(1)
				return
	csv.close()
	var wav:=AudioStreamWAV.new()
	wav.data=pcm
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=Tokyo.Sfx.RATE
	wav.stereo=true
	var err:=wav.save_to_wav(dir+"/sr20.wav")
	print("S15 HIGH ",FRAMES," frames. Drift >10° ",over/120.," s, gear shift ",change_at," ticks, overrun ",decel," max ",top*3.6," km/h. WAV ",err)
	quit(0 if err==OK and over>180 and change_at>0 and decel and top>14. and car.damage.body>.98 else 1)

func _physics_process(_dt:float)->bool:
	if tick<0:return false
	var car:=app.car
	if tick==184:
		car.clutch=1
		car.shift(1)
	if tick>=202 and tick<turn_at:
		car.pedal=.69 if tick<315 else 1.
		if tick>235:car.clutch=maxf(0.,car.clutch-.011)
		if tick>310 and car.wheels[2].slip>.23:car.pedal=.73
		if car.power.rpm>6700 and car.power.gear==1 and tick>485:
			car.clutch=1.
			car.shift(1)
			change_at=tick
		if change_at>0:
			if tick-change_at<22:car.pedal=0.
			else:car.clutch=maxf(0.,car.clutch-.033)
		if tick>turn_at-99:car.pedal=0.
	if tick>=turn_at:
		car.steering=.365
		car.pedal=.38
		if tick>turn_at+93:
			car.pedal=1. if tick<turn_at+290 else .81
			car.steering=clampf(.61+car.drift_angle*2.3+car.angular_velocity.y*.23,-1.,1.)
		if tick>turn_at+960:car.pedal=0.
		if tick>turn_at+1040:car.brake=.3
		if tick==turn_at+320:
			app.camera.cycle()
			app.camera.cycle()
		if tick>=turn_at+320 and tick<turn_at+890:
			app.camera.yaw=car.rotation.y+.32+2.2*smoothstep(330.,860.,float(tick-turn_at))
			app.camera.distance=7.4
			app.camera.elevation=.16+.17*sin((tick-turn_at-320)*.005)
		if tick==turn_at+890:app.camera.cycle()
	if absf(rad_to_deg(car.drift_angle))>10. and car.speed>4.:over+=1
	if car.power.throttle<.1 and car.speed>8. and car.power.torque<0.:decel=true
	top=maxf(top,car.speed)
	tick+=1
	return false
