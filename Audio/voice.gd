## Opt-in, push-to-talk only. PCM stays in short volatile buffers.
extends Node
const Client=preload("res://net/client.gd")
const Channel=Client.Channel
const RATE:=8000
const SAMPLES:=256
const LIMIT:=4
var client:Client
var app
var speaking:=false
var _blocked:=false
var _hold:=false
var _offset:=0.
var _source:=PackedVector2Array()
var _players:={}
var _since:=0.
var _tick:=0.
var _clean:=false
var _gain:=1.

func configure(game,c:Client)->void:
	app=game
	client=c
	c.voice_packet.connect(_receive)

static func compress(frames:PackedVector2Array)->PackedByteArray:
	var raw:=PackedByteArray()
	raw.resize(frames.size())
	for i in frames.size():
		var v:=frames[i]
		raw.encode_s8(i,clampi(roundi((v.x+v.y)*63.5),-127,127))
	return raw

static func expand(packet:PackedByteArray,pan:float,gain:float)->PackedVector2Array:
	var frames:=PackedVector2Array()
	frames.resize(packet.size())
	var position:=Vector2(1.-maxf(0.,pan),1.+minf(0.,pan))*gain
	for i in packet.size():frames[i]=position*(packet.decode_s8(i)/127.)
	return frames

func _near(id:int)->Vector3:
	var row:Dictionary=app.online.images.peers.get(id,{})
	if row.has("point"):return row.point
	var cars:Dictionary=app.online.images.vehicles
	if cars.has(id):return cars[id].body.position
	return Vector3.INF

func _receive(id:int,pcm:PackedByteArray,direct:bool)->void:
	if pcm.size()!=SAMPLES or not app.hud.sound or DisplayServer.get_name()=="headless" or not client.ready:return
	if direct and client.contacts.get("call",0)!=id:return
	var pan:=0.
	var gain:float=app.volume*.83
	if not direct:
		var source:=_near(id)
		if not source.is_finite():return
		var diff:Vector3=source-app.location()
		pan=clampf(diff.normalized().dot(app.camera.global_basis.x),-.85,.85)
		gain*=1.-smoothstep(2.,12.,diff.length())
	if not _players.has(id):
		if _players.size()>=LIMIT:return
		var stream:=AudioStreamGenerator.new()
		stream.mix_rate=RATE
		stream.buffer_length=.16
		var player:=AudioStreamPlayer.new()
		player.stream=stream
		add_child(player)
		player.play()
		_players[id]={"out":player,"clock":_tick}
	_players[id].clock=_tick
	var playback:AudioStreamGeneratorPlayback=_players[id].out.get_stream_playback()
	if playback and playback.can_push_buffer(SAMPLES):playback.push_buffer(expand(pcm,pan,gain))

func _discard(id:int)->void:
	var player:AudioStreamPlayer=_players[id].out
	player.stop()
	player.stream=null
	player.queue_free()
	_players.erase(id)

func release()->void:
	if speaking:
		speaking=false
		AudioServer.set_input_device_active(false)
	_source.clear()
	_offset=0.

func _process(dt:float)->void:
	if not client:return
	_tick+=dt
	var allow:bool=client.ready and client.contacts.get("voice",false) and app.hud.sound
	for id in _players.keys():
		if not allow or _tick-_players[id].clock>1.5 or id in client.contacts.get("muted",[]) or id in client.contacts.get("blocked",[]):_discard(id)
	if DisplayServer.get_name()=="headless":return
	var pressed:bool=Input.is_physical_key_pressed(KEY_U) or app.driver.pressure("voice_hold")>.5
	var request:bool=allow and pressed and app.hud.page=="" and get_window().has_focus()
	if not request:
		release()
		_blocked=false
		return
	if _blocked:return
	if not speaking:
		# This is the sole place where the host input device may be opened.
		var result:=AudioServer.set_input_device_active(true)
		if result!=OK:
			app.hud.notice("Microfone indisponível neste dispositivo")
			_blocked=true
			release()
			return
		speaking=true
		var stale:=AudioServer.get_input_frames_available()
		if stale>0:AudioServer.get_input_frames(stale)
	var n:=AudioServer.get_input_frames_available()
	if n<=0:return
	var rate:=maxf(8000.,float(AudioServer.get_input_mix_rate()))
	var frames:=AudioServer.get_input_frames(n)
	# Integrate down to 8 kHz. Discard stale data after slow frames.
	if n>int(rate*.2):
		_source.clear()
		_offset=0.
		return
	for frame in frames:
		_offset+=RATE
		if _offset<rate:continue
		_offset-=rate
		_source.append(frame)
		if _source.size()==SAMPLES:
			client.link.send(1,[Channel.AUDIO,compress(_source)],3)
			_source.clear()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:release()

func _exit_tree()->void:
	release()
	for id in _players.keys():_discard(id)
