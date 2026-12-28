extends Node3D
const Lab = preload("res://maps/test_lab/lab.gd")
const Car = preload("res://physics/vehicle.gd")
const Rig = preload("res://vehicles/silvia_s15/rig.gd")
const Crash = preload("res://damage/crumple.gd")
const Driver = preload("res://controls/driver.gd")
const View = preload("res://controls/camera.gd")
const Hud = preload("res://telemetry/hud.gd")
const Fx = preload("res://vfx/effects.gd")
const Sfx = preload("res://audio/soundscape.gd")
var lab := Lab.new()
var camera := View.new()
var driver := Driver.new()
var hud := Hud.new()
var sounds := Sfx.new()
var effects := Fx.new()
var car: Car
var rig: Rig
var crash: Crash

func _ready() -> void:
	add_child(lab)
	add_child(effects)
	add_child(sounds)
	add_child(driver)
	add_child(camera)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud.driver = driver
	hud.camera = camera
	canvas.add_child(hud)
	driver.action.connect(action)
	driver.notice.connect(hud.notice)
	driver.orbit.connect(camera.orbit)
	driver.zoom.connect(camera.zoom)
	if OS.has_feature("mobile"):
		hud.quality = 0
		hud.destruction = 1
	_spawn()
	_quality()
	get_window().focus_exited.connect(_focus_lost)
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	print("TOKYO_READY 01 | ",Car.S.MASS," kg | ",Engine.physics_ticks_per_second," Hz | ",OS.get_name())

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		action("menu")

func _focus_lost() -> void:
	if is_instance_valid(car) and car.speed>0.8:
		_menu(true)

func _spawn() -> void:
	var abs_setting := true
	if is_instance_valid(car):
		abs_setting = car.abs_enabled
		car.queue_free()
	car = Car.new()
	car.abs_enabled = abs_setting
	car.position = Lab.spawn_point(hud.station)
	add_child(car)
	rig = Rig.new()
	rig.quality = hud.quality
	car.add_child(rig)
	crash = Crash.new()
	car.add_child(crash)
	crash.bind(car,rig)
	crash.level = hud.destruction
	effects.bind(car,crash)
	sounds.bind(car)
	crash.break_glass.connect(sounds.breaking)
	camera.car = car
	driver.car = car
	hud.car = car
	hud.cutaway = false
	hud.opened = false
	camera.reset()
	driver.reset()
	car.impact.connect(_impact)
	car.reset_physics_interpolation()

func _impact(_p: Vector3, _direction: Vector3, energy: float, _zone: String) -> void:
	hud.flash = minf(.4,energy/180000)
	hud.notice("Impacto   •   %.1f kJ"%(energy/1000.0))

func _quality() -> void:
	var q := hud.quality
	rig.quality = q
	var viewport := get_viewport()
	viewport.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]
	viewport.scaling_3d_scale = [.77,.90,1.0][q]
	viewport.mesh_lod_threshold = [4.0,2.0,1.0][q]
	lab.sun.shadow_enabled = q!=0
	effects.limit = [48,96,160][q]

func _menu(value: bool) -> void:
	driver.clear_inputs()
	driver.in_menu = value
	hud.full_help = false
	hud.selection = hud.station
	get_tree().paused = value
	hud.queue_redraw()

func _reset_position() -> void:
	car.reposition(Lab.spawn_point(hud.station))
	camera.reset()
	driver.reset()
	effects.clear_trails()
	rig.open_panels = false
	hud.opened = false
	_menu(false)

func action(id: String) -> void:
	if id.begins_with("station"):
		hud.station = clampi(int(id.trim_prefix("station")),0,8)
		_reset_position()
		hud.notice(Lab.STATIONS[hud.station][3])
		return
	match id:
		"menu","resume":
			if hud.full_help:
				hud.full_help = false
				hud.selection = 18
			else:
				_menu(not driver.in_menu)
		"prev","next":
			hud.selection = posmod(hud.selection+(1 if id=="next" else -1),hud.menu_options().size())
		"select":
			action(hud.menu_options()[hud.selection])
		"help":
			_menu(true)
			hud.full_help = true
			hud.selection = 0
		"back":
			hud.full_help = false
			hud.selection = 18
		"camera":
			camera.cycle()
			hud.notice(View.NAMES[camera.mode])
		"reset":
			_reset_position()
			hud.notice("Reposicionado   •   danos mantidos")
		"repair":
			_spawn()
			_menu(false)
			hud.notice("Veículo reparado")
		"telemetry":
			hud.telemetry = not hud.telemetry
		"detail":
			hud.telemetry = true
			hud.detail = not hud.detail
		"abs":
			car.abs_enabled = not car.abs_enabled
			hud.notice("ABS ligado" if car.abs_enabled else "ABS desligado")
		"assist":
			driver.assist = not driver.assist
		"panels":
			if car.speed<.45:
				rig.open_panels = not rig.open_panels
				hud.opened = rig.open_panels
			else:
				hud.notice("Pare para abrir os painéis")
		"cutaway":
			rig.show_cutaway(not rig.cutaway)
			hud.cutaway = rig.cutaway
		"quality":
			hud.quality = (hud.quality+1)%3
			_quality()
		"damage":
			hud.destruction = (hud.destruction+1)%3
			crash.level = hud.destruction
		"mute":
			sounds.enabled = not sounds.enabled
			hud.sound = sounds.enabled
			hud.notice("Efeitos sonoros" if hud.sound else "Sem som")
		"touch":
			driver.touch = not driver.touch
			camera.mobile = driver.touch
			hud.telemetry = not driver.touch
		"layout":
			camera.mobile = driver.touch
			hud.telemetry = false
	hud.queue_redraw()

func _physics_process(_dt: float) -> void:
	hud.opened = rig.open_panels
	rig.cockpit = camera.mode in [2,4]
	if car.position.y < -8:
		_reset_position()
