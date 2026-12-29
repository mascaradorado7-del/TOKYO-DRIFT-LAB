## Continuous four-cylinder combustion/exhaust synthesis and stochastic mechanical SFX.
## No music, recorded clips, file IO, or loops of audio samples.
extends AudioStreamPlayer
const Car = preload("res://physics/vehicle.gd")
const RATE := 22050
const H := 1.0/RATE
var car: Car
var playback: AudioStreamGeneratorPlayback
var enabled := true
var rng := RandomNumberGenerator.new()
var phase := 0.0
var turbo_phase := 0.0
var whine_phase := 0.0
var body_phase := 0.0
var crank_phase := 0.0
var chime := 0.0
var gear := 0.0
var crunch := 0.0
var glass := 0.0
var knock := 0.0
var release := 0.0
var road := 0.0
var air := 0.0
var slip := 0.0
var scrape := 0.0
var speed := 0.0
var spin := 0.0
var torque := 0.0
var boost := 0.0
var running := 0.0
var target_spin := 0.0
var target_torque := 0.0
var target_speed := 0.0
var target_slip := 0.0
var target_boost := 0.0
var target_run := 0.0
var target_scrape := 0.0
var faults := 0.0
var starter := 0.0
var master := 0.0
var _previous := 0.0
var _irregular := 0.0
var _previous_output := 0.0
var _exhaust := 0.0
var _comb := PackedFloat32Array()
var _tap := 0
var _throttle_was_high := false

func _init() -> void:
	_comb.resize(101)

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		return
	rng.randomize()
	var source := AudioStreamGenerator.new()
	source.mix_rate = RATE
	source.buffer_length = 0.16
	stream = source
	play()
	playback = get_stream_playback()

func bind(vehicle: Car, _equipment: Node = null) -> void:
	car = vehicle
	car.impact.connect(_impact)
	car.changed_gear.connect(_shift)
	car.touchdown.connect(_land)
	_throttle_was_high = false

func _shift() -> void:
	gear = rng.randf_range(.78,1.0)

func _impact(_point: Vector3, _dir: Vector3, energy: float, _zone: String) -> void:
	crunch = maxf(crunch,clampf(sqrt(energy)/320.0,0.08,1.0))

func breaking(_point: Vector3) -> void:
	glass = 1.0

func _land(_wheel: int, v: float) -> void:
	knock = maxf(knock,minf(1,v*.155))

func update_targets() -> void:
	var engine := car.power
	target_spin = engine.rpm/30.0
	target_torque = engine.load_ratio
	target_speed = car.speed
	target_boost = engine.boost
	target_run = float(engine.running and not engine.cut)
	starter = float(engine.cranking)
	faults = 1.0-car.damage.engine
	target_scrape = clampf(car.scrape*.055,0,1)
	var heat := 0.0
	var damping := 0.0
	for w in car.wheels:
		heat += w.slip_work
		if w.touching:
			damping += absf(w.bump_speed)
	target_slip = smoothstep(600,28000,heat)
	if damping>1.5:
		knock = maxf(knock,clampf(damping*.042,0,.52))
	if engine.throttle>.66:
		_throttle_was_high = true
	if _throttle_was_high and engine.throttle<.48:
		release = engine.boost
		_throttle_was_high = false

func render_buffer(count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(count)
	var active := float(enabled)
	for i in count:
		master += (active-master)*.002
		spin += (target_spin-spin)*.004
		torque += (target_torque-torque)*.0024
		boost += (target_boost-boost)*.0014
		running += (target_run-running)*.004
		speed += (target_speed-speed)*.002
		slip += (target_slip-slip)*.00165
		scrape += (target_scrape-scrape)*.002
		var noise := rng.randf_range(-1.0,1.0)
		air += (noise-air)*.061
		road += (noise-road)*.256
		var hiss := noise-road
		phase += TAU*H*spin*(1.0+.006*_irregular)
		if phase>TAU:
			phase-=TAU
			_irregular = rng.randf_range(-1,1)
		crank_phase = fposmod(crank_phase+TAU*H*spin*.25,TAU)
		var fire := phase+air*.105
		var pulses := sin(fire)*.54+sin(fire*2.0+.41)*.32+sin(fire*3.0+.73)*.19
		pulses += (sin(fire*5.0)+.6*sin(fire*7.0)+.44*sin(fire*9.0))*torque*.17
		pulses *= (1.0+.091*_irregular+.067*sin(crank_phase))*(1.0-faults*maxf(0,sin(crank_phase*2)))
		var motor := running*(pulses*(.155+.24*torque)+air*(.052+.09*torque))
		motor += (sin(crank_phase*2.)*.042+road*.022)*minf(1.0,spin*.04)
		motor += starter*(sin(11.*fire)*.065+road*.11)
		# Tailpipe: delay line with loss in the return path.
		_exhaust += (_comb[_tap]-_exhaust)*.21
		_comb[_tap] = motor+.59*_exhaust
		_tap = (_tap+1)%_comb.size()
		turbo_phase = fposmod(turbo_phase+TAU*H*(960+boost*2080),TAU)
		var turbo := (sin(turbo_phase)*.027+hiss*.054)*boost+release*(hiss*.14+road*.21)
		whine_phase = fposmod(whine_phase+TAU*H*(615+slip*292+air*210),TAU)
		var rubber := slip*(.106*sin(whine_phase+.85*sin(whine_phase*2.0))+.28*(road-air)+.05*hiss)
		var wind := (air*.32+road*.051)*clampf(speed/48.0,0,1.34)
		body_phase = fposmod(body_phase+TAU*H*(67+knock*32),TAU)
		var body := knock*(.19*sin(body_phase)+.16*air)+gear*(.16*road+.19*sin(body_phase*3))
		body += crunch*(.46*road+.56*air+.14*noise+.15*sin(body_phase*1.92))
		chime = fposmod(chime+TAU*H*(3320+620*noise),TAU)
		body += glass*(hiss*.31+sin(chime)*.12+sin(chime*1.73)*.07)
		body += scrape*(.18*road+.09*sin(whine_phase*2.7)+.04*noise)
		body += faults*running*(.18*road+.21*sin(6*fire))*pow(maxf(0,sin(crank_phase)),10)
		gear *= .9981
		crunch *= .99964
		knock *= .99907
		glass *= .99976
		release *= .99964
		var raw := motor+_exhaust*.57+body+wind+rubber
		var ac := raw-_previous+.995*_previous_output
		_previous = raw
		_previous_output = ac
		out[i] = Vector2(tanh(ac+turbo*.87),tanh(ac+turbo*1.07))*master*.87
	return out

func _process(_dt: float) -> void:
	if is_instance_valid(car) and playback:
		update_targets()
		var available := playback.get_frames_available()
		if available>0:
			playback.push_buffer(render_buffer(available))

func shutdown() -> void:
	set_process(false)
	stop()
	playback = null
	stream = null

func _exit_tree() -> void:
	shutdown()
