## Offline signal tests use the exact generator called by AudioStreamPlayer.
extends SceneTree
const Sfx = preload("res://audio/soundscape.gd")
const Car = preload("res://physics/vehicle.gd")
var checks := 0
var failed := 0
var sound := Sfx.new()
var car := Car.new()
var peak := 0.0
var pcm := PackedByteArray()
var elapsed := 0
var samples := 0

func check(ok: bool,label: String,value: Variant="") -> void:
	print("OK " if ok else "FAIL ",label," ",value)
	checks+=1
	if not ok:
		failed+=1

func take(count: int) -> PackedVector2Array:
	sound.update_targets()
	var begin := Time.get_ticks_usec()
	var buf := sound.render_buffer(count)
	elapsed += Time.get_ticks_usec()-begin
	samples += count
	var start := pcm.size()
	pcm.resize(start+buf.size()*4)
	for i in buf.size():
		var p := buf[i]
		peak = maxf(peak,maxf(absf(p.x),absf(p.y)))
		pcm.encode_s16(start+i*4,roundi(32767*p.x))
		pcm.encode_s16(start+i*4+2,roundi(32767*p.y))
	return buf

func rms(buf: PackedVector2Array) -> float:
	var total:=0.0
	for p in buf:
		total+=p.x*p.x
	return sqrt(total/buf.size())

func spectral(buf: PackedVector2Array, hz: float) -> float:
	var v:=Vector2.ZERO
	for i in buf.size():
		v+=Vector2.from_angle(TAU*i*hz/Sfx.RATE)*buf[i].x
	return v.length()/buf.size()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var city:=preload("res://maps/tokyo/city.gd").new()
	city.render=false
	root.add_child(city)
	car.position=Vector3(211,.5,278)
	root.add_child(car)
	sound.bind(car)
	sound.rng.seed = 1599
	take(3000)
	var idle := take(Sfx.RATE)
	check(rms(idle)>.03 and spectral(idle,850.0/30.0) > spectral(idle,60)*4,"Combustão 850 rpm RMS",rms(idle))
	car.power.load_ratio=.92
	for i in 60:
		car.power.rpm=lerpf(850,4800,i/59.0)
		car.power.throttle=i/59.0
		car.power.boost=pow(i/59.0,2)
		take(530)
	var load_buf := take(Sfx.RATE)
	check(spectral(load_buf,160)>spectral(load_buf,110)*10,"Combustão a 4800 rpm 160 Hz",spectral(load_buf,160))
	check(rms(load_buf)>1.5*rms(idle),"Carga e escapamento RMS",rms(load_buf))
	check(spectral(load_buf,3040)>.003,"Assobio do turbo",spectral(load_buf,3040))
	check(load_buf.slice(0,500)!=load_buf.slice(500,1000),"Variação entre ciclos")
	car.power.throttle=0
	car.power.load_ratio=.13
	car.power.rpm=3200
	car.changed_gear.emit()
	sound.update_targets()
	check(sound.gear>0 and sound.release>.8,"Engate e despressurização")
	take(Sfx.RATE/2)
	car.power.boost = 0
	car.power.running=false
	car.power.rpm=0
	take(6000)
	var silent:=rms(take(2048))
	check(silent<.0002,"Motor apagado RMS",silent)
	car.speed=35
	check(rms(take(6000))>.016,"Vento")
	car.wheels[2].slip_work=37000
	check(rms(take(12000))>.07,"Pneus")
	car.wheels[2].slip_work=0
	car.speed=0
	take(4800)
	car.touchdown.emit(1,5.1)
	check(rms(take(1700))>.035,"Batida da suspensão")
	car.impact.emit(Vector3.ZERO,Vector3.BACK,100000.0,"nose")
	check(rms(take(4500))>.05,"Impacto metálico")
	sound.breaking(Vector3.ZERO)
	check(rms(take(4200))>.06,"Estilhaços")
	car.scrape=20
	check(rms(take(7700))>.061,"Raspagem")
	car.scrape=0
	car.power.rpm=1700
	car.power.running=true
	car.damage.engine=.29
	take(12000)
	check(sound.faults>.7 and rms(take(4096))>.03,"Falhas de combustão")
	sound.enabled=false
	take(7000)
	check(rms(take(2000))<.001,"Silenciamento gradual")
	check(is_finite(peak) and peak<.99,"Pico absoluto",peak)
	print("Síntese CPU por segundo de sinal ms ",elapsed*.001*Sfx.RATE/samples)
	if OS.get_cmdline_user_args().size()>0:
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.stereo=true
		wav.mix_rate=Sfx.RATE
		wav.data=pcm
		check(wav.save_to_wav(OS.get_cmdline_user_args()[0])==OK,"Escrita WAV")
	sound.free()
	print("%d checks / %d failures"%[checks,failed])
	quit(1 if failed else 0)
