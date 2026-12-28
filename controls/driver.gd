## Input devices share a pedal/rack interface. No transform or velocity changes here.
extends Node
const Car = preload("res://physics/vehicle.gd")
const AXIS_KEYS := {
	KEY_W:"gas", KEY_UP:"gas", KEY_S:"brake", KEY_DOWN:"brake",
	KEY_A:"left", KEY_LEFT:"left", KEY_D:"right", KEY_RIGHT:"right",
	KEY_SHIFT:"clutch", KEY_SPACE:"hand"
}
const KEYS := {
	KEY_Q:"down", KEY_E:"up", KEY_I:"ignition", KEY_R:"reset", KEY_F:"repair",
	KEY_C:"camera", KEY_T:"telemetry", KEY_Y:"detail", KEY_H:"panels", KEY_V:"cutaway",
	KEY_TAB:"menu", KEY_ESCAPE:"menu", KEY_B:"abs", KEY_M:"assist",
	KEY_P:"mute", KEY_K:"touch", KEY_F1:"help"
}
const PAD := {
	JOY_BUTTON_RIGHT_STICK:"detail", JOY_BUTTON_A:"up", JOY_BUTTON_X:"down", JOY_BUTTON_Y:"ignition",
	JOY_BUTTON_RIGHT_SHOULDER:"camera", JOY_BUTTON_BACK:"reset", JOY_BUTTON_START:"menu",
	JOY_BUTTON_DPAD_UP:"telemetry", JOY_BUTTON_DPAD_DOWN:"assist",
	JOY_BUTTON_DPAD_LEFT:"cutaway", JOY_BUTTON_DPAD_RIGHT:"panels"
}
const MENU_PAD := {
	JOY_BUTTON_A:"select",JOY_BUTTON_B:"menu",JOY_BUTTON_START:"menu",
	JOY_BUTTON_DPAD_UP:"prev",JOY_BUTTON_DPAD_DOWN:"next",JOY_BUTTON_DPAD_RIGHT:"next",JOY_BUTTON_DPAD_LEFT:"prev"
}
const HOLD := ["gas","brake","clutch","left","right","hand"]
signal action(id: String)
signal notice(text: String)
signal orbit(offset: Vector2)
signal zoom(amount: float)
var car: Car
var keys := {}
var fingers := {}
var regions := {}
var analog := {}
var assist := OS.has_feature("mobile")
var touch := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var pad := false
var in_menu := false
var _shift_hold := 0.0
var _analog_steer := 0.0
var _pad_hold := {}
var _pad_steer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pad = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_pad_connected)

func _pad_connected(_device: int, connected: bool) -> void:
	pad = connected
	clear_inputs()

func clear_inputs() -> void:
	fingers.clear()
	keys.clear()
	analog.clear()
	_pad_hold.clear()
	_pad_steer = 0.0
	_analog_steer = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_inputs()

func _button_at(p: Vector2) -> String:
	for key: String in regions:
		if regions[key].has_point(p):
			return key
	return ""

func _press(id: String) -> void:
	if id in ["up","down"]:
		if in_menu:
			return
		if assist:
			car.clutch = 1
			_shift_hold = .16
		if not car.shift(1 if id=="up" else -1):
			if car.clutch < 0.68:
				notice.emit("Pise na embreagem para trocar")
			elif id=="down" and car.power.gear==0 and car.speed>1.25:
				notice.emit("Pare antes de engatar a ré")
	elif id == "ignition":
		car.power.ignition()
	elif id == "assist":
		assist = not assist
		notice.emit("Embreagem assistida" if assist else "Embreagem manual")
	else:
		action.emit(id)

func _touch(id: int, pos: Vector2, pressed: bool) -> void:
	if not pressed:
		fingers.erase(id)
		analog.erase(id)
		return
	var button := _button_at(pos)
	fingers[id] = button
	if button in HOLD:
		analog[id] = 1.0
	elif button != "":
		_press(button)

func _drag_finger(id: int, pos: Vector2, delta: Vector2) -> void:
	if not fingers.has(id):
		return
	var button: String = fingers[id]
	if button=="" and not in_menu:
		orbit.emit(delta)
	elif button in ["gas","brake","clutch"] and regions.has(button):
		var r: Rect2 = regions[button]
		analog[id] = clampf((r.end.y - pos.y) / r.size.y * 1.3,0.0,1.0)
	elif button in ["left","right"]:
		var next := _button_at(pos)
		if next in ["left","right"]:
			fingers[id] = next

func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: Key = event.physical_keycode
		if key==KEY_NONE:
			key=event.keycode
		pad = false
		if event.pressed:
			if in_menu:
				if key in [KEY_TAB,KEY_ESCAPE]:
					action.emit("menu")
				elif key in [KEY_UP,KEY_LEFT]:
					action.emit("prev")
				elif key in [KEY_DOWN,KEY_RIGHT]:
					action.emit("next")
				elif key in [KEY_ENTER,KEY_SPACE]:
					action.emit("select")
			elif key in KEYS:
				_press(KEYS[key])
			elif key in AXIS_KEYS:
				keys[key] = AXIS_KEYS[key]
				if key==KEY_SHIFT:
					car.clutch = 1
			if key>=KEY_1 and key<=KEY_9:
				action.emit("station"+str(key-KEY_1))
		else:
			keys.erase(key)
	elif event is InputEventJoypadButton:
		pad = true
		var id: int = event.button_index
		if in_menu:
			if event.pressed and MENU_PAD.has(id):
				action.emit(MENU_PAD[id])
		elif id in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_B]:
			var axis := "hand" if id==JOY_BUTTON_B else "clutch"
			_pad_hold[axis] = float(event.pressed)
			if axis=="clutch" and event.pressed:
				car.clutch = 1
		elif event.pressed and PAD.has(id):
			_press(PAD[id])
	elif event is InputEventJoypadMotion and not in_menu:
		var value: float = event.axis_value
		if absf(value)>.2:
			pad = true
		match event.axis:
			JOY_AXIS_LEFT_X:
				_pad_steer = signf(value) * pow(clampf((absf(value)-.08)/.92,0,1),1.48)
			JOY_AXIS_TRIGGER_LEFT: _pad_hold.brake = clampf(value,0,1)
			JOY_AXIS_TRIGGER_RIGHT: _pad_hold.gas = clampf(value,0,1)
	elif event is InputEventScreenTouch:
		if not touch:
			touch = true
			action.emit("layout")
		_touch(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		_drag_finger(event.index,event.position,event.relative)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_touch(-1,event.position,event.pressed)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom.emit(-0.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.5)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_drag_finger(-1,event.position,event.relative)

func pressure(id: String) -> float:
	var value: float = _pad_hold.get(id,0.0)
	if id in keys.values():
		value = 1
	for finger in fingers:
		if fingers[finger]==id:
			value = maxf(value,analog.get(finger,1.0))
	return value

func reset() -> void:
	clear_inputs()
	_shift_hold = 0

func _physics_process(dt: float) -> void:
	if not is_instance_valid(car) or in_menu:
		return
	var direction := pressure("right") - pressure("left")
	if absf(_pad_steer)>absf(direction):
		direction = _pad_steer
	_analog_steer = move_toward(_analog_steer,direction,dt*(4.2 if absf(direction)<.1 else 2.85))
	car.steering = _analog_steer
	car.brake = move_toward(car.brake,pressure("brake"),dt*6)
	car.hand = move_toward(car.hand,pressure("hand"),dt*9)
	car.pedal = pressure("gas")
	var requested := pressure("clutch")
	_shift_hold = maxf(0.0,_shift_hold - dt)
	if assist:
		if _shift_hold>0:
			requested = 1
			car.pedal = 0
		elif car.power.gear!=0 and car.speed < 2.8:
			var target := clampf((1550.0-car.power.rpm)/680.0,0.0,1.0)
			requested = maxf(requested, target if car.pedal>.03 else 1.0)
	car.clutch = move_toward(car.clutch,requested,dt*(10.0 if requested>car.clutch else (1.36 if car.speed<4.0 else 5.4)))
