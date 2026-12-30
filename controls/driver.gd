## Input devices share a pedal/rack interface. No transform or velocity changes here.
extends Node
const FootStick=preload("res://controls/foot_stick.gd")
const Car = preload("res://physics/vehicle.gd")
const AXIS_KEYS := {
	KEY_W:"gas", KEY_UP:"gas", KEY_S:"brake", KEY_DOWN:"brake",
	KEY_A:"left", KEY_LEFT:"left", KEY_D:"right", KEY_RIGHT:"right",
	KEY_SHIFT:"clutch", KEY_SPACE:"hand"
}
const KEYS := {
	KEY_Q:"down", KEY_E:"up", KEY_I:"ignition", KEY_R:"reset", KEY_F:"use", KEY_G:"vehicle", KEY_N:"phone", KEY_Z:"left_signal", KEY_X:"right_signal", KEY_J:"auto",
	KEY_C:"camera", KEY_T:"telemetry", KEY_Y:"detail", KEY_H:"panels", KEY_V:"cutaway",
	KEY_TAB:"menu", KEY_ESCAPE:"menu", KEY_B:"abs", KEY_M:"assist",
	KEY_P:"mute", KEY_K:"touch", KEY_F1:"help"
}
const PAD := {
	JOY_BUTTON_LEFT_STICK:"phone", JOY_BUTTON_RIGHT_STICK:"detail", JOY_BUTTON_A:"up", JOY_BUTTON_X:"down", JOY_BUTTON_Y:"ignition",
	JOY_BUTTON_RIGHT_SHOULDER:"camera", JOY_BUTTON_BACK:"reset", JOY_BUTTON_START:"menu",
	JOY_BUTTON_DPAD_UP:"telemetry", JOY_BUTTON_DPAD_DOWN:"assist",
	JOY_BUTTON_DPAD_LEFT:"cutaway", JOY_BUTTON_DPAD_RIGHT:"panels"
}
const MENU_PAD := {
	JOY_BUTTON_A:"select",JOY_BUTTON_B:"menu",JOY_BUTTON_START:"menu",
	JOY_BUTTON_DPAD_UP:"prev",JOY_BUTTON_DPAD_DOWN:"next",JOY_BUTTON_DPAD_RIGHT:"next",JOY_BUTTON_DPAD_LEFT:"prev"
}
const HOLD := ["voice_hold","gas","brake","clutch","left","right","hand"]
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
var ui:Control
var stick:=FootStick.new()
var pad_axis:=Vector2.ZERO
var walking:=true:
	set(value):
		if walking==value:return
		walking=value
		clear_inputs()
		regions.clear()
		if ui:ui.queue_redraw()
var automatic:=false
var tc:=false
var joy_look:=Vector2.ZERO
var _auto_delay:=0.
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
	stick.clear()
	pad_axis=Vector2.ZERO
	joy_look=Vector2.ZERO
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
		if key=="stick" and not stick.contains(p):continue
		if regions[key].has_point(p):
			return key
	return ""

func _press(id: String) -> void:
	if not in_menu and walking and id in ["up","down","ignition","panels","assist","cutaway","abs","telemetry","detail","camera","reset","auto","left_signal","right_signal"]:
		return
	if id in ["up","down"]:
		if in_menu:
			return
		if assist or automatic:
			car.clutch = 1
			_shift_hold = .16
		if not car.shift(1 if id=="up" else -1):
			if car.clutch < 0.68:
				notice.emit("Pise na embreagem para trocar")
			elif id=="down" and car.power.gear==0 and car.speed>1.25:
				notice.emit("Pare antes de engatar a ré")
	elif id == "ignition":
		action.emit("ignition")
	elif id == "assist":
		assist = not assist
		notice.emit("Embreagem assistida" if assist else "Embreagem manual")
	else:
		action.emit(id)

func _touch(id: int, pos: Vector2, pressed: bool) -> void:
	if not pressed:
		if stick.owner==id:
			stick.clear()
			if ui:ui.queue_redraw()
		if ui and ui.drag_id==id:ui.drag_id=-2
		fingers.erase(id)
		analog.erase(id)
		return
	var button := _button_at(pos)
	fingers[id] = button
	if in_menu:
		if ui and ui.edit_press(button,id,pos):return
		if button!="":action.emit(button)
	elif walking and button=="stick":
		if stick.press(id,pos):
			if ui:ui.queue_redraw()
		else:fingers[id]="reserved"
	elif button in HOLD:
		analog[id] = 1.0
	elif button != "":
		_press(button)

func _drag_finger(id: int, pos: Vector2, delta: Vector2) -> void:
	if not fingers.has(id):
		return
	var button: String = fingers[id]
	if in_menu and ui and ui.edit_move(button,id,pos,delta):return
	if button=="stick" and not in_menu:
		stick.drag(id,pos)
		if ui:ui.queue_redraw()
	elif button=="" and not in_menu:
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
			elif walking and key==KEY_SPACE:
				_press("jump")
			elif key in KEYS:
				_press(KEYS[key])
			elif key in AXIS_KEYS:
				keys[key] = AXIS_KEYS[key]
				if key==KEY_SHIFT and not walking:
					car.clutch = 1
		else:
			keys.erase(key)
	elif event is InputEventJoypadButton:
		pad = true
		var id: int = event.button_index
		if in_menu:
			if event.pressed and MENU_PAD.has(id):
				action.emit(MENU_PAD[id])
		elif walking and id in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_B]:
			if event.pressed:action.emit("use" if id==JOY_BUTTON_A else ("jump" if id==JOY_BUTTON_B else "vehicle"))
		elif not walking and id==JOY_BUTTON_DPAD_LEFT:
			if event.pressed:action.emit("vehicle")
		elif not walking and id==JOY_BUTTON_DPAD_RIGHT:
			if event.pressed:action.emit("use")
		elif id in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_B]:
			var axis := "hand" if id==JOY_BUTTON_B else "clutch"
			_pad_hold[axis] = float(event.pressed)
			if axis=="clutch" and event.pressed and not walking:
				car.clutch = 1
		elif event.pressed and PAD.has(id):
			_press(PAD[id])
	elif event is InputEventJoypadMotion and not in_menu:
		var value: float = event.axis_value
		if absf(value)>.2:
			pad = true
		match event.axis:
			JOY_AXIS_LEFT_Y: pad_axis.y=value
			JOY_AXIS_RIGHT_X:joy_look.x=value if absf(value)>.17 else 0.
			JOY_AXIS_RIGHT_Y:joy_look.y=value if absf(value)>.17 else 0.
			JOY_AXIS_LEFT_X:
				pad_axis.x=value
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
	if joy_look.length()>.05:orbit.emit(joy_look*dt*460)
	if walking:return
	var direction := pressure("right") - pressure("left")
	if absf(_pad_steer)>absf(direction):
		direction = _pad_steer
	_analog_steer = move_toward(_analog_steer,direction,dt*(4.2 if absf(direction)<.1 else 2.85))
	car.steering = _analog_steer
	car.brake = move_toward(car.brake,pressure("brake"),dt*6)
	car.hand = move_toward(car.hand,pressure("hand"),dt*9)
	car.pedal = pressure("gas")
	if tc and maxf(absf(car.wheels[2].slip),absf(car.wheels[3].slip))>.18:
		car.pedal*=.42
	if automatic:
		_auto_delay=maxf(_auto_delay-dt,0)
		var g:=car.power.gear
		if _auto_delay<=0 and ((g==0 and car.pedal>.08) or (g>=1 and g<6 and car.power.rpm>6300 and absf(car.wheels[2].slip)<.22)):
			_press("up")
			_auto_delay=.5
		elif _auto_delay<=0 and g>1 and car.power.rpm<1720:
			_press("down")
			_auto_delay=.46
		if pressure("gas")<.015 and pressure("brake")<.01:
			car.brake=maxf(car.brake,.16 if car.speed<1.2 else .032)
	var requested := pressure("clutch")
	_shift_hold = maxf(0.0,_shift_hold - dt)
	if assist or automatic:
		if _shift_hold>0:
			requested = 1
			car.pedal = 0
		elif car.power.gear!=0 and car.speed < 2.8:
			var target := clampf((1550.0-car.power.rpm)/680.0,0.0,1.0)
			requested = maxf(requested, target if car.pedal>.03 else 1.0)
	car.clutch = move_toward(car.clutch,requested,dt*(10.0 if requested>car.clutch else (1.36 if car.speed<4.0 else 5.4)))


# Keep the existing network contract (bounded vector and run flag).
# Use a radial dead zone for both sticks, not the steering response curve.
func _stick_input()->Vector2:
	return stick.thumb if stick.owner!=FootStick.FREE else pad_axis.limit_length()

func foot_axis()->Vector2:
	var raw:=_stick_input()
	var speed:=FootStick.speed(raw.length())
	if speed>0.:
		return raw.normalized()*speed/(FootStick.RUN if speed>FootStick.WALK else FootStick.WALK)
	var held:=keys.values()
	return Vector2(int("right" in held)-int("left" in held),int("brake" in held)-int("gas" in held)).limit_length()

func sprint()->bool:
	var speed:=FootStick.speed(_stick_input().length())
	return speed>FootStick.WALK if speed>0. else keys.has(KEY_SHIFT)
