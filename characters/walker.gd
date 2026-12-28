extends CharacterBody3D
const Avatar=preload("res://characters/avatar.gd")
var avatar:=Avatar.new()
var input:=Vector2.ZERO
var pace:=1.89
var yaw:=PI
var running:=false
var shape:=CollisionShape3D.new()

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

func warp(at:Vector3)->void:
	global_position=at
	velocity=Vector3.ZERO
	reset_physics_interpolation()

func sit(value:bool)->void:
	visible=not value
	set_physics_process(not value)
	shape.set_deferred("disabled",value)
	input=Vector2.ZERO
	velocity=Vector3.ZERO

func _physics_process(dt:float)->void:
	var dir:=Vector3(input.x,0,input.y).limit_length(1.).rotated(Vector3.UP,yaw)
	var speed:=4.74 if running else pace
	if avatar.seated:dir=Vector3.ZERO
	velocity.x=move_toward(velocity.x,dir.x*speed,dt*18)
	velocity.z=move_toward(velocity.z,dir.z*speed,dt*18)
	if is_on_floor():
		velocity.y=-.08
		# Only lift the character capsule over a real step under 18 cm.
		var travel:=dir*.16
		if travel.length_squared()>.0001 and test_move(global_transform,travel):
			var up:=Vector3.UP*.175
			if not test_move(global_transform,up) and not test_move(global_transform.translated(up),travel):
				global_position+=up
	else:velocity.y-=9.80665*dt
	move_and_slide()
	if dir.length_squared()>.01:
		rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),1.-exp(-14*dt))
	avatar.pose(dt,Vector2(velocity.x,velocity.z).length())
