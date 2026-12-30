## Sample-clock mixer. The game and headless audio tests call the same DSP.
## All ongoing oscillators retain phase through throttle, RPM and gear changes.
extends RefCounted
const Telemetry=preload("res://Audio/Runtime/telemetry.gd")
const Rack=preload("res://Audio/Runtime/rack.gd")
const Events=preload("res://Audio/Runtime/events.gd")
const RATE:=22050
const H:=1./RATE
var rng:=RandomNumberGenerator.new()
var input:=Telemetry.new()
var events:=Events.new()
var rack:Rack
var enabled:=true
var front:=PackedVector2Array()
var rear:=PackedVector2Array()
var ground:=PackedVector2Array()
var master:=0.
var gear:=0.
var release:=0.
var rpm:=0.
var slip:=0.
var torque:=0.
var throttle:=0.
var boost:=0.
var speed:=0.
var brakes:=0.
var run:=0.
var starter:=0.
var scrape:=0.
var wear:=0.
var _road:=0.
var _road_wet:=0.
var _gravel:=0.
var _abs_pulse:=0.
var _clank:=0.
var _shaft:=0.
var _gear_mesh:=0.
var _gear_phase:=0.
var _slide_clock:=0.
var skid_volume:=1.
var _skid_trim:=1.
var _turbo_phase:=0.
var _grind_phase:=0.
var _wheel_clock:=0.
var _cycle:=0.
var _noise:=0.
var _air:=0.
var _irregular:=0.
var _pipe:=0.
var _open:=false
var _previous_gear:=0
var _last_fire:=-1
var _dc_front:=0.
var _dc_rear:=0.
var _dc_road:=0.

func _init(library:Rack.Library)->void:
	rack=Rack.new(library)

func shift(number:int)->void:
	_previous_gear=number
	gear=rng.randf_range(.78,1.)
	events.trigger("shift",gear*.69)

func impact(energy:float)->void:
	events.trigger("steel",clampf(sqrt(maxf(0.,energy))/320.,.08,1.)*.85)

func land(v:float)->void:
	events.trigger("bump",clampf(v*.155,0.,1.)*.76)

func capture(car:Telemetry.Car)->void:
	input.read(car)
	if input.gear!=_previous_gear:shift(input.gear)
	if input.suspension>1.5 and _clank<.02:
		_clank=clampf(input.suspension*.04,0.,.49)
		events.trigger("bump",_clank*.54)
	if input.throttle>.66:_open=true
	if _open and input.throttle<.48:
		release=input.boost
		events.trigger("release",release*.47)
		_open=false

func _smooth()->void:
	master+=(float(enabled)-master)*.002
	rpm+=(input.rpm-rpm)*.0033
	torque+=(input.load_ratio-torque)*.0024
	throttle+=(input.throttle-throttle)*.0028
	boost+=(input.boost-boost)*.00145
	run+=(input.firing-run)*.004
	starter+=(input.starting-starter)*.003
	speed+=(input.speed-speed)*.002
	slip+=(input.slipping-slip)*.00165
	brakes+=(input.brake-brakes)*.0026
	scrape+=(input.scrape-scrape)*.002
	wear+=(input.wear-wear)*.001
	_road+=(input.road-_road)*.002
	_road_wet+=(input.wet-_road_wet)*.001
	_gravel+=(input.gravel-_gravel)*.0016
	_abs_pulse+=(input.abs_pulse-_abs_pulse)*.004
	gear*=.9981
	release*=.99964
	_clank*=.998

func _motor(hiss:float)->float:
	# Shared crank index for intake, combustion and exhaust. Only acoustic
	# jitter is applied. The physical RPM and chassis are never written.
	_cycle+=rpm*H/120.*(1.+.004*_irregular)
	var fire:=int(_cycle*4.)
	if fire!=_last_fire:
		_last_fire=fire
		_irregular=rng.randf_range(-1.,1.)
	var phase:=_cycle*TAU
	var weakness:=maxf(0.,sin(phase*2.))
	var strength:=run*(1.-wear*weakness)*(1.+.055*_irregular)
	var demand:=clampf(.64*torque+.36*throttle,0.,1.)
	var induction:=rack.engine.tone(_cycle,rpm,demand)
	var exhaust:=rack.exhaust.tone(_cycle,rpm,demand)
	var body:=induction*(.36+.56*torque+.165*throttle)*strength
	body+=rack.engine.gain*(starter*(sin(phase*44.)*.065+_noise*.11)+
		(sin(phase*2.)*.026+_noise*.023)*minf(1.,rpm/750.)+
		run*(.021+.047*throttle)*_air)
	if wear>.001:
		body+=rack.engine.gain*wear*run*(.18*_noise+.21*sin(24.*phase))*pow(maxf(0.,sin(phase)),10)
	# Low-pass models heat and loss in the pipe. Off-throttle flow continues
	# under engine braking and follows the crank through the cut-off.
	var overrun:=(1.-throttle)*smoothstep(2000.,5300.,rpm)
	var tail:=exhaust*strength*(.21+.29*torque+.27*throttle+.17*overrun)
	tail+=overrun*strength*(hiss*.012+_noise*.078)*rack.exhaust.gain
	_pipe+=(tail-_pipe)*(.34*rack.exhaust.color)
	return body

func _induction(hiss:float)->float:
	_turbo_phase=fposmod(_turbo_phase+TAU*H*(960.+boost*2080.)*rack.turbo.color,TAU)
	return (sin(_turbo_phase)*.027+hiss*.054)*boost*rack.turbo.gain

func _transmission(gear_hz:float,engagement:float)->float:
	_shaft+=(gear_hz-_shaft)*.0022
	_gear_mesh+=(engagement-_gear_mesh)*.002
	_gear_phase=fposmod(_gear_phase+TAU*H*_shaft*rack.transmission.color,TAU)
	return _gear_mesh*(.009+.017*torque)*rack.transmission.gain*(sin(_gear_phase)+.35*sin(2.*_gear_phase))

func _contact(hiss:float)->float:
	_wheel_clock+=H*(.56+clampf(speed*.026,0.,1.42))
	# Slip work controls the envelope. Run an independent clock, even between
	# slides, so neither a lift nor a new corner restarts the clip.
	_slide_clock+=H*(.888+.081*slip+.083*clampf(speed/38.,0.,1.))
	_skid_trim+=(skid_volume-_skid_trim)*.0014
	var rubber:=0.
	if slip>.0001:
		rubber=rack.tires.slide(_slide_clock)*slip*_skid_trim*(1.-.32*_road_wet-.56*_gravel)
	if speed>.01 or slip>.001:
		rubber+=rack.tires.surface(_wheel_clock)*(.108*_road*minf(speed/28.,1.)+.162*_gravel+.121*_road_wet)
	if brakes>.0001:
		rubber+=rack.brakes.surface(_wheel_clock)*brakes*(.16+.06*_abs_pulse)
	var wind:=(_air*.32+_noise*.051)*clampf(speed/48.,0.,1.34)
	_grind_phase=fposmod(_grind_phase+TAU*H*(1360.+speed*4.+_noise*393.),TAU)
	var grind:=scrape*(.21*_noise+.087*sin(_grind_phase)+.051*hiss)*rack.impacts.gain
	return rubber+wind+grind

func render(count:int,channels:=0)->PackedVector2Array:
	var out:=PackedVector2Array()
	if channels==0:out.resize(count)
	else:
		front.resize(count)
		rear.resize(count)
		if channels==3:ground.resize(count)
	if rack.active.is_empty():return out
	events.prepare(rack,rng,RATE)
	var mesh_hz:=78.+input.speed*(26.+absf(input.gear)*3.7)+.032*input.rpm
	var engaged:=(2.32 if input.gear==-1 else float(input.gear!=0))*smoothstep(.42,5.,input.speed)
	for i in count:
		if not rack._fading.is_empty():rack.fade(H)
		_smooth()
		var white:=rng.randf_range(-1.,1.)
		_air+=(white-_air)*.061
		_noise+=(white-_noise)*.256
		var hiss:=white-_noise
		var nose:=_motor(hiss)+_induction(hiss)+_transmission(mesh_hz,engaged)
		var tail:=_pipe
		var road:=_contact(hiss)
		if not events.live.is_empty():road+=events.mix()
		_dc_front+=(nose-_dc_front)*.0036
		_dc_rear+=(tail-_dc_rear)*.0036
		_dc_road+=(road-_dc_road)*.0036
		nose-=_dc_front
		tail-=_dc_rear
		road-=_dc_road
		# The mono mix is used by the older replay exporter. In play the
		# listener, distance and stereo image are handled by Godot in 3D.
		var level:=master*.88
		if channels==0:
			var v:=tanh(nose+tail+road)*level
			out[i]=Vector2(v,v)
		else:
			var f:=tanh(nose)*level
			var b:=tanh(tail+(road if channels==2 else 0.))*level
			front[i]=Vector2(f,f)
			rear[i]=Vector2(b,b)
			if channels==3:
				var r:=tanh(road)*level
				ground[i]=Vector2(r,r)
	return out
