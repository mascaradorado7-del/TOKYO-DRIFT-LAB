## Offline evidence capture, excluded from game builds.
## godot --fixed-fps 30 --resolution 1280x720 --script tests/replay.gd -- /path/to/frames
## With --headless, only the telemetry CSV and the corresponding synthesized WAV are saved.
extends SceneTree
const Tokyo = preload("res://main.gd")
const Pilot = preload("res://tests/oversteer.gd")
const S = Tokyo.Car.S
const NAMES := ["Silvia S15   /   Spec-R","Saída manual","Suspensão independente","Sobresterço em potência","Rampa e aterrissagem","Impacto excêntrico"]
const DURATIONS := [90,138,100,171,122,111]
const RATE := 30
var app: Tokyo
var stage := -1
var local := 0
var frame := 0
var directory := ""
var record := false
var out := PackedByteArray()
var csv: FileAccess
var hud: Control
var demo_time := 0.0
var stagger := 0.0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	directory = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "/tmp/tokyo"
	DirAccess.make_dir_recursive_absolute(directory)
	record = DisplayServer.get_name()!="headless"
	csv = FileAccess.open(directory+"/trace.csv", FileAccess.WRITE)
	var labels := "frame;scenario;tick;speed_kmh;rpm;gear;beta_deg;steer_deg;cg_y_m;condition;impact_kJ"
	for w in ["FL","FR","RL","RR"]:
		labels += ";load_N_"+w+";compression_mm_"+w+";slip_"+w
	csv.store_line(labels)
	app = Tokyo.new()
	app.temporary=true
	root.add_child(app)
	app.action("start")
	app.walker.sit(true)
	app.driver.walking=false
	app.clock.override=1
	app.clock.seconds=21*150.
	app.clock.wet=.34
	app.clock.advance(0)
	app.camera.set_process(false)
	app.driver.set_physics_process(false)
	app.hud.visible = false
	app.sounds.set_process(false)
	app.sounds.stop()
	app.sounds.rng.seed=1599
	app.effects.rng.seed=1999
	root.msaa_3d = Viewport.MSAA_2X
	hud = Control.new()
	app.hud.get_parent().add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.draw.connect(overlay)
	for i in NAMES.size():
		begin(i)
		for j in DURATIONS[i]:
			await process_frame
			demo_time = j/float(RATE)
			direct_camera()
			hud.queue_redraw()
			measure()
			if record:
				await RenderingServer.frame_post_draw
				var path := directory.path_join("%04d.png"%frame)
				if root.get_texture().get_image().save_png(path)!=OK:
					quit(1)
					return
			frame+=1
	csv.close()
	var wav := AudioStreamWAV.new()
	wav.data = out
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = Tokyo.Sfx.RATE
	wav.stereo = true
	wav.save_to_wav(directory+"/replay.wav")
	print("REPLAY ",frame," frames, ",out.size()/4," samples")
	quit()

func begin(id: int) -> void:
	stage = id
	local = 0
	stagger = 0
	app.clock.wet=.34
	if stage>0:
		app._spawn()
		app.effects.stripes.visible_instance_count=0
		app.effects.marks=0
		app.effects.particles.clear()
	var c := app.car
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.reposition(Vector3(-114,.5,-50) if id<2 else Vector3(214,.5,283))
	c.position.y=.5
	if id==1:
		c.clutch=1
		c.shift(1)
	elif id==2:
		rolling(Vector3(175,.5,267),8.35)
		app.rig.show_cutaway(true)
	elif id==3:
		Pilot.start(c)
	elif id==4:
		rolling(Vector3(146,.50,257),19)
	elif id==5:
		rolling(Vector3(302.91,.50,177),17.8)
	c.reset_physics_interpolation()
	print("BEGIN ",stage," ",frame)

func rolling(p: Vector3,speed: float) -> void:
	var c := app.car
	c.position=p
	c.linear_velocity=Vector3.FORWARD*speed
	for w in c.wheels:
		w.spin=speed/S.RADIUS

func _physics_process(_delta: float) -> bool:
	if stage<0:
		return false
	var c := app.car
	if stage==1:
		c.pedal=.73 if local<120 else 1.0
		if local>42:
			c.clutch = maxf(0,c.clutch-.011)
		if local>120 and c.wheels[2].slip>.23:
			c.pedal=.72
		if c.power.rpm>6800 and c.power.gear==1 and local>310:
			c.clutch=1
			c.shift(1)
			stagger=.17
		if stagger>0:
			c.pedal=0
			stagger-=1./120
	elif stage==3:
		Pilot.step(c,local,1)
	local+=1
	return false

func direct_camera() -> void:
	var c := app.car
	var cam := app.camera
	var p := c.position
	var t: float = demo_time*RATE/DURATIONS[stage]
	var eye := Vector3.ZERO
	var target := p
	cam.fov=32
	match stage:
		0:
			var a:= .34+.43*t
			eye = p+Vector3(-sin(a)*6.44,1.02+.44*t,-cos(a)*6.44)
			target += Vector3.UP*.10
			cam.fov=27
		1:
			eye=p+Vector3(3.6-t*1.7,.79+t*1.64,4.2+1.8*t)
			target += Vector3(0,-.12,-.05*t)
			cam.fov=37
		2:
			eye=p+Vector3(-4.78,1.0+1.23*t,-2.4+4.6*t)
			target+=Vector3.DOWN*.09
			cam.fov=36
		3:
			var v := c.linear_velocity
			var travel := Vector3(v.x,0,v.z).normalized()
			eye=p-travel*6.40+travel.cross(Vector3.UP)*4.37+Vector3.UP*(1.68+t*1.4)
			target+=Vector3.DOWN*.075+travel*.15
			cam.fov=36
		4:
			eye=p+Vector3(-8.72,1.56+1.08*t,-3.67+6*t)
			target+=Vector3.DOWN*.45
			cam.fov=37
		5:
			eye=Vector3(p.x+7.4,2.32,maxf(159.9,p.z-3.22))
			target=Vector3(p.x,.43,p.z-.12)
			cam.fov=33
	cam.global_position=eye
	cam.look_at(target)

func measure() -> void:
	var c:=app.car
	app.sounds.update_targets()
	var audio:=app.sounds.render_buffer(Tokyo.Sfx.RATE/RATE)
	var start:=out.size()
	out.resize(start+4*audio.size())
	for i in audio.size():
		out.encode_s16(start+i*4,roundi(32767*audio[i].x))
		out.encode_s16(start+i*4+2,roundi(32767*audio[i].y))
	var line:="%d;%d;%d;%.4f;%.3f;%d;%.4f;%.4f;%.5f;%.4f;%.3f"%[frame,stage,local,c.speed*3.6,c.power.rpm,c.power.gear,rad_to_deg(c.drift_angle),rad_to_deg(c.rack),c.position.y,c.damage.body,c.damage.last_impact/1000]
	for w in c.wheels:
		line+=";%.1f;%.3f;%.4f"%[w.vertical,w.compression*1000,w.slip]
	csv.store_line(line)

func overlay() -> void:
	var c:=app.car
	var h:=app.hud
	var W:=hud.size.x
	var H:=hud.size.y
	var ink:=Tokyo.Hud.PANEL
	var white:=Tokyo.Hud.PAPER
	var hot:=Tokyo.Hud.ACCENT
	hud.draw_rect(Rect2(0,0,W,74),ink)
	hud.draw_rect(Rect2(0,0,10,74),hot)
	hud.draw_string(h.italic,Vector2(33,50),"TOKYO",HORIZONTAL_ALIGNMENT_LEFT,-1,35,white)
	hud.draw_string(h.bold,Vector2(193,47),"DRIFT     /     TOKYO BAY",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Tokyo.Hud.GRAY)
	hud.draw_string(h.bold,Vector2(490,48),NAMES[stage],HORIZONTAL_ALIGNMENT_RIGHT,W-524,23,white)
	hud.draw_rect(Rect2(0,H-88,W,88),ink)
	var right: String = ["SR20DET    /    6 MT","T  %d Nm"%roundi(c.power.torque),
		"DE  %d    DD  %d mm"%[roundi(c.wheels[0].compression*1000),roundi(c.wheels[1].compression*1000)],
		"Deriva  %+.1f°"%rad_to_deg(c.drift_angle),"CG   %.2f m"%c.position.y,
		"Impacto   %.1f kJ"%(c.damage.last_impact/1000)][stage]
	var gear := h._gear()
	hud.draw_rect(Rect2(32,H-70,52,52),hot)
	hud.draw_string(h.heavy,Vector2(32,H-32),gear,HORIZONTAL_ALIGNMENT_CENTER,52,34,white)
	hud.draw_string(h.heavy,Vector2(106,H-31),"%03d"%roundi(c.speed*3.6),HORIZONTAL_ALIGNMENT_LEFT,-1,38,white)
	hud.draw_string(h.regular,Vector2(196,H-33),"km/h",HORIZONTAL_ALIGNMENT_LEFT,-1,18,white)
	for i in 48:
		var col := (hot if i>37 else white) if i/48.0<c.power.rpm/8000 else Tokyo.Hud.EDGE
		hud.draw_rect(Rect2(298+8*i,H-51,6,14),col)
	hud.draw_string(h.bold,Vector2(709,H-35),"%d RPM"%roundi(c.power.rpm),HORIZONTAL_ALIGNMENT_LEFT,-1,23,white)
	hud.draw_string(h.bold,Vector2(847,H-35),right,HORIZONTAL_ALIGNMENT_RIGHT,W-879,23,Tokyo.Hud.MINT)
