## Single exterior camera for pedestrians, passengers, driving and inspection.
extends Camera3D
const Car=preload("res://physics/vehicle.gd")
const NAMES:=["Órbita","Perseguição","Elevada"]
var car:Car
var subject:Node3D
var walking:=true
var mode:=1
var yaw:=PI
var elevation:=.24
var distance:=5.75
var sensitivity:=1.
var heading:=Vector3.FORWARD
var mobile:=OS.has_feature("mobile")
var _initialized:=false
var _target:=Vector3.ZERO
var _boom:=6.
var _blend:=0.
var _previous:=Vector3.ZERO
var showcase:=""
var offset:=0.
var _fitting_axis:=Vector3.BACK

func _ready()->void:
	near=.085
	far=920
	current=true
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func follow(node:Node3D,on_foot:bool,warp:=false)->void:
	subject=node
	walking=on_foot
	if on_foot:yaw=node.rotation.y
	mode=1
	elevation=.24
	_initialized=false
	_previous=global_position
	_blend=0. if warp else 1.
	showcase=""

func start_fit(walker,local:Vector3)->void:
	# Look down the free aisle. Rotate only the preview, leaving movement and
	# the replicated heading untouched. Keep the right side free for the panel.
	_fitting_axis=Vector3.RIGHT*-signf(local.x) if absf(local.x)>3.25 else (Vector3.BACK if local.z<3. else Vector3.FORWARD)
	walker.avatar.rotation.y=atan2(-_fitting_axis.x,-_fitting_axis.z)-walker.rotation.y
	showcase="outfit"

func end_fit()->void:
	showcase=""
	_previous=global_position
	_blend=1.

func cycle()->void:
	mode=(mode+1)%NAMES.size()
	_previous=global_position
	_blend=1.

func reset()->void:
	if car:
		follow(car,false,true)
		mode=0
		yaw=-2.54
		elevation=.19
		distance=6.84

func orbit(delta:Vector2)->void:
	if not walking and mode!=0:
		yaw=subject.rotation.y
		mode=0
	yaw-=.005*delta.x*sensitivity
	elevation=clampf(elevation+delta.y*.004*sensitivity,.035,1.29)

func zoom(amount:float)->void:
	distance=clampf(distance+amount,3.75,10.5)

func _process(dt:float)->void:
	if not is_instance_valid(subject):return
	var pose:=subject.get_global_transform_interpolated()
	var at:=pose.origin
	var forward:=-pose.basis.z
	var flat:=Vector3(forward.x,0,forward.z).normalized()
	var next:Vector3
	var aim:Vector3
	var focus:=at+Vector3.UP*(1.36 if walking else .48)
	var goal_fov:=60.
	var driving:=subject==car and not walking
	var speed:=car.speed if driving else 0.
	if flat.length_squared()>.8:
		heading=flat if not _initialized or heading.dot(flat)<-.88 else heading.slerp(flat,1.-exp(-6.7*dt)).normalized()
	if walking and showcase=="outfit":
		var right:=Vector3.UP.cross(_fitting_axis)
		aim=at+Vector3.UP*.95+right*.83
		next=at+Vector3.UP*1.16+_fitting_axis*2.96+right*.32
		goal_fov=43.
	elif walking:
		var backward:=Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))
		aim=at+Vector3.UP*1.14
		next=aim+backward*(3.55+offset)
		goal_fov=58
	elif showcase!="":
		var rear:=showcase in ["seat","aero","glass","radiator"]
		var close:=showcase in ["sport","road","rain","rims","brakes","spring","rubber","suspension"]
		aim=at+pose.basis*(Vector3(-.57,-.10,-1.1) if close else Vector3(0,.09,0))
		next=at+pose.basis*(Vector3(-3.15,.39,-1.93) if close else Vector3(-3.68,1.13,4.96 if rear else -4.96))
		goal_fov=37
		if showcase=="lot":
			# Keep the vehicle inside the clear area to the left of the desk.
			var right:=(aim-next).normalized().cross(Vector3.UP)
			next+=right*1.40+Vector3.UP*.26
			aim+=right*1.40
			goal_fov=40.
	elif mode==0:
		aim=at+Vector3.UP*.07
		next=at+Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))*distance
		goal_fov=36
	elif mode==2:
		next=at-heading*6.7+Vector3.UP*5.18
		aim=at+heading*1.88
	else:
		var brake:=car.brake if driving else 0.
		var slide:=clampf(car.drift_angle,-.83,.83) if driving else 0.
		var q:=smoothstep(0,49,speed)
		_boom=lerpf(_boom,5.58+1.97*q-.57*brake+offset,1.-exp(-4.8*dt))
		var right:=heading.cross(Vector3.UP)
		var lead:=heading*(2.62+1.12*q)+right*slide*1.22
		aim=at+lead+Vector3.UP*.31
		next=at-heading*_boom+Vector3.UP*(1.82+.41*q)-right*slide*2.64
		goal_fov=51.+10.*q-1.37*brake
	if not _initialized:
		fov=goal_fov
		_target=aim
		_initialized=true
	fov=lerpf(fov,goal_fov,1.-exp(-4.2*dt))
	_target=_target.lerp(aim,1.-exp(-24*dt))
	_target.x=aim.x
	_target.z=aim.z
	if showcase!="":
		next=global_position.lerp(next,1.-exp(-4.55*dt))
	if _blend>0:
		_blend=maxf(0.,_blend-dt*2.35)
		next=next.lerp(_previous,smoothstep(0.,1.,_blend))
	next.y=maxf(.29,next.y)
	var ray:=PhysicsRayQueryParameters3D.create(focus,next,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		next=hit.position+hit.normal*.24
	global_position=next
	if next.distance_squared_to(_target)>.005 and absf(next.direction_to(_target).y)<.999:
		look_at(_target)
