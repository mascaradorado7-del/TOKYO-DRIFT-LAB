## Only this capsule moves the player. Animation samples never translate the
## collision shape, determine the time in flight or apply forces to vehicles.
extends CharacterBody3D
const Avatar=preload("res://characters/avatar.gd")
const Stick=preload("res://controls/foot_stick.gd")
const GRAVITY:=9.80665
const PUSH_TIME:=.091
const IMPULSE:=4.28
enum Air { GROUND, PUSH, FLIGHT, LAND }
var avatar:=Avatar.new()
var input:=Vector2.ZERO
var pace:=Stick.WALK
var yaw:=PI
var running:=false
var shape:=CollisionShape3D.new()
var air:=Air.GROUND
var elapsed:=0.
var land_time:=0.
var impact:=0.
var stride:=0.
var _fall:=0.
var _turn:=0.
var _request:=false
var _travel:=Vector2.ZERO

func _ready()->void:
	collision_layer=4
	collision_mask=1|2|8
	floor_snap_length=.26
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.315
	shape.shape.height=1.76
	shape.position.y=.872
	add_child(shape)
	add_child(avatar)

func _reset_motion()->void:
	air=Air.GROUND
	velocity=Vector3.ZERO
	_travel=Vector2.ZERO
	_turn=0.
	_request=false
	_fall=0.
	stride=0.
	elapsed=0.

func warp(at:Vector3)->void:
	global_position=at
	_reset_motion()
	reset_physics_interpolation()

func sit(value:bool)->void:
	visible=not value
	set_physics_process(not value)
	shape.set_deferred("disabled",value)
	input=Vector2.ZERO
	_reset_motion()

func jump()->bool:
	if not is_physics_processing() or avatar.seated or not is_on_floor():return false
	if air==Air.PUSH or air==Air.FLIGHT or (air==Air.LAND and elapsed<.105):return false
	_request=true
	return true

func _move(dt:float)->void:
	var dir:=Vector3(input.x,0,input.y).limit_length().rotated(Vector3.UP,yaw)
	if avatar.seated:dir=Vector3.ZERO
	var target:=Vector2(dir.x,dir.z)*(Stick.RUN if running else pace)
	var angle:=0.
	if target.length_squared()>.00001:
		angle=angle_difference(rotation.y,atan2(-target.x,-target.y))
		var rate:=clampf(angle*16.,-10.,10.)
		_turn=move_toward(_turn,rate,dt*96.)
		if signf(angle)==signf(_turn):
			rotation.y=wrapf(rotation.y+clampf(_turn*dt,-absf(angle),absf(angle)),-PI,PI)
		# Plant a foot before reversing, without forcing a sideways run.
		target*=lerpf(.08,1.,smoothstep(-.56,.87,cos(angle)))
	else:_turn=move_toward(_turn,0.,dt*96.)
	var accel:=10.4 if target.length_squared()>_travel.length_squared() else 13.
	if air==Air.FLIGHT:accel=3.95
	_travel=_travel.move_toward(target,dt*accel)
	velocity.x=_travel.x
	velocity.z=_travel.y
	if not is_on_floor() or avatar.seated or target.length_squared()<.00001:return
	var travel:=dir.normalized()*.16
	if test_move(global_transform,travel):
		var up:=Vector3.UP*.175
		if not test_move(global_transform,up) and not test_move(global_transform.translated(up),travel):
			global_position+=up

func _physics_process(dt:float)->void:
	elapsed+=dt
	_move(dt)
	if _request:
		_request=false
		if is_on_floor() and not avatar.seated:
			air=Air.PUSH
			elapsed=0.
	if air==Air.PUSH and elapsed>=PUSH_TIME and is_on_floor():
		velocity.y=IMPULSE
		air=Air.FLIGHT
		elapsed=0.
	elif is_on_floor():
		velocity.y=-.08
	else:velocity.y-=GRAVITY*dt
	var drop:=-velocity.y
	move_and_slide()
	var delta:=get_position_delta()
	stride=Vector2(delta.x,delta.z).length()/dt
	_travel=Vector2(velocity.x,velocity.z).limit_length(Stick.RUN)
	if not is_on_floor():
		_fall+=dt
		if air!=Air.FLIGHT and _fall>.075:
			air=Air.FLIGHT
			elapsed=0.
	else:
		_fall=0.
		if air==Air.FLIGHT:
			air=Air.LAND
			elapsed=0.
			impact=maxf(drop,0.)
			land_time=clampf(.122+.041*impact-.025*stride,.118,.395)
		elif air==Air.LAND and elapsed>=land_time:
			air=Air.GROUND
			elapsed=0.
	avatar.pose(dt,stride)
