## A listener owns one set of spatial sources. No AudioStreamPlayer per cylinder,
## wheel or collision. The replay writer uses the same signal path before panning.
extends Node3D
const Mixer=preload("res://Audio/Runtime/mixer.gd")
const Library=Mixer.Rack.Library
const Car=preload("res://physics/vehicle.gd")
const Equipment=preload("res://vehicles/silvia_s15/equipment.gd")
const RATE=Mixer.RATE
const DISTANCE:=74.
const OFFSETS:=[Vector3(0,.06,-1.13),Vector3(-.46,-.32,2.01),Vector3(0,-.35,0)]

var library:=Library.new()
var mixer:=Mixer.new(library)
var skid_volume:=1.
var car:Car
var parts:Equipment
var sources:Array[AudioStreamPlayer3D]=[]
var playback:Array[AudioStreamGeneratorPlayback]=[]
var enabled:=true
var _stopped:=false
var _silent:=false
var _mobile:=OS.has_feature("mobile")
var rng:RandomNumberGenerator:
	get:return mixer.rng
var gear:float:
	get:return mixer.gear
var release:float:
	get:return mixer.release
var faults:float:
	get:return mixer.input.wear

func _ready()->void:
	rng.randomize()
	if DisplayServer.get_name()=="headless":set_process(false)

func _start_spatial()->void:
	if sources.is_empty():
		for i in 2 if _mobile else 3:
			var player:=AudioStreamPlayer3D.new()
			var stream:=AudioStreamGenerator.new()
			stream.mix_rate=RATE
			stream.buffer_length=.12
			player.stream=stream
			player.position=OFFSETS[i]
			player.unit_size=6.5
			player.max_distance=DISTANCE
			player.max_db=-2.
			player.volume_db=-2.
			player.attenuation_filter_cutoff_hz=9800
			player.max_polyphony=1
			add_child(player)
			sources.append(player)
	for source in sources:
		source.play()
		playback.append(source.get_stream_playback())
	_silent=false

func _unbind()->void:
	if is_instance_valid(car):
		car.impact.disconnect(_impact)
		car.changed_gear.disconnect(_shift)
		car.touchdown.disconnect(_land)
	car=null
	parts=null

func bind(vehicle:Car,equipment:Equipment=null)->void:
	_unbind()
	car=vehicle
	parts=equipment
	# A new chassis should not inherit a pending gear change or broken glass.
	mixer.events.clear()
	mixer=Mixer.new(library)
	car.impact.connect(_impact)
	car.changed_gear.connect(_shift)
	car.touchdown.connect(_land)
	if not _stopped and is_inside_tree() and DisplayServer.get_name()!="headless":
		set_process(true)

func _shift()->void:
	mixer.shift(car.power.gear)

func _impact(_point:Vector3,_dir:Vector3,energy:float,_zone:String)->void:
	mixer.impact(energy)

func breaking(_point:Vector3)->void:
	mixer.events.trigger("glass",.84)

func _land(_wheel:int,v:float)->void:
	mixer.land(v)

func update_targets()->void:
	if is_instance_valid(car):mixer.capture(car)
	mixer.enabled=enabled
	mixer.skid_volume=skid_volume

func _refresh(blocking:bool)->bool:
	library.poll()
	var options:=parts.options if is_instance_valid(parts) else {}
	return mixer.rack.refresh(options,blocking)

func render_buffer(count:int)->PackedVector2Array:
	_refresh(true)
	return mixer.render(count)

func _process(_dt:float)->void:
	if _stopped or not is_instance_valid(car):return
	var camera:=get_viewport().get_camera_3d()
	if (camera and camera.global_position.distance_squared_to(car.global_position)>DISTANCE*DISTANCE) or (not enabled and mixer.master<.0001):
		if not _silent:
			_suspend()
			mixer.master=0.
		mixer.events.clear()
		library.poll()
		return
	global_transform=car.global_transform
	update_targets()
	if not _refresh(false):return
	if playback.is_empty():_start_spatial()
	var available:=playback[0].get_frames_available()
	for track in playback:available=mini(available,track.get_frames_available())
	if available<=0:return
	mixer.render(available,playback.size())
	playback[0].push_buffer(mixer.front)
	playback[1].push_buffer(mixer.rear)
	if playback.size()==3:playback[2].push_buffer(mixer.ground)

func _suspend()->void:
	playback.clear()
	for source in sources:source.stop()
	_silent=true

func stop()->void:
	_stopped=true
	set_process(false)
	_suspend()

func shutdown()->void:
	stop()
	_unbind()
	mixer.events.clear()
	library.clear()
	for source in sources:source.stream=null

func _exit_tree()->void:
	shutdown()
