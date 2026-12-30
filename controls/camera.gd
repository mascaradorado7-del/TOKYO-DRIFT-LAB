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
var _boom:=5.75
var _motion:=0.
var _slide:=0.
var _arm:=Vector3.ZERO
var _aim_offset:=Vector3.ZERO
var _start_arm:=Vector3.ZERO
var _start_aim:=Vector3.ZERO
var _lens_start:=51.
var _swap:=0.
var _clearance:=preload("res://controls/view_clearance.gd").new()
var obstructed:=false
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
	var transition:=not warp and _initialized and not on_foot and node==car
	_initialized=false
	_swap=0.
	_slide=0.
	_clearance.reset()
	_previous=global_position
	_blend=0. if warp else 1.
	if transition:
		_blend=0.
		var relative:=global_position-node.global_position
		if relative.length_squared()>.1 and relative.length_squared()<144.:
			_start_arm=relative.normalized()*clampf(relative.length(),5.7,9.)
			_start_aim=Vector3.UP*.28
			_lens_start=fov
			_swap=1.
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

func _transition()->void:
	if not walking and not _initialized:return
	if not walking and _arm.length_squared()>.01:
		_start_arm=_arm
		_start_aim=_aim_offset
		_lens_start=fov
		_swap=1.
		_blend=0.
	else:
		_previous=global_position
		_blend=1.

func cycle()->void:
	_transition()
	mode=(mode+1)%NAMES.size()
	if mode==0 and _arm.length_squared()>.01:
		yaw=atan2(_arm.x,_arm.z)
		elevation=.26

# Interpolate angle, pitch and radius around the *current* subject. A straight
# world-space chord can cross the car when switching views in a fast corner.
static func blend_arm(a:Vector3,b:Vector3,t:float)->Vector3:
	var azimuth:=lerp_angle(atan2(a.x,a.z),atan2(b.x,b.z),t)
	var pitch:=lerpf(asin(clampf(a.normalized().y,-1.,1.)),asin(clampf(b.normalized().y,-1.,1.)),t)
	var r:=lerpf(a.length(),b.length(),t)
	return Vector3(sin(azimuth)*cos(pitch),sin(pitch),cos(azimuth)*cos(pitch))*r

func reset()->void:
	if car:
		follow(car,false,true)
		mode=0
		yaw=-2.54
		elevation=.19
		distance=6.84

func orbit(delta:Vector2)->void:
	if not walking and mode!=0:
		_transition()
		yaw=atan2(_arm.x,_arm.z) if _arm.length_squared()>.01 else subject.rotation.y
		mode=0
	yaw-=.005*delta.x*sensitivity
	elevation=clampf(elevation+delta.y*.004*sensitivity,.035,1.29)

func zoom(amount:float)->void:
	distance=clampf(distance+amount,5.65,10.5)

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
	var following:=not walking and showcase==""
	if flat.length_squared()>.8:
		if not _initialized:heading=flat
		else:
			var turn:=heading.signed_angle_to(flat,Vector3.UP)*(1.-exp(-6.7*dt))
			heading=heading.rotated(Vector3.UP,clampf(turn,-4.7*dt,4.7*dt)).normalized()
	if following:
		# All three modes use a single speed signal. Braking is reflected in
		# actual speed, so simultaneous throttle and brake cannot flip the zoom.
		var q:=smoothstep(0.,43.,speed)
		var gain:=1. if not _initialized else 1.-exp(-4.6*dt)
		_motion=lerpf(_motion,q,gain)
		_slide=lerpf(_slide,clampf(car.drift_angle,-.83,.83) if driving else 0.,1.-exp(-7.4*dt))
		_boom=5.77+2.84*_motion+offset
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
		# Preserve manual zoom with enough room for a full broadside.
		var orbit_range:=maxf(5.65+1.81*_motion,distance)+.19*_motion+offset
		next=at+Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))*orbit_range
		goal_fov=48.+7.*_motion
	elif mode==2:
		next=at-heading*(6.7+1.72*_motion+offset)+Vector3.UP*(5.18+.77*_motion)
		goal_fov=55.+4.*_motion
		aim=at+heading*1.88
	else:
		var right:=heading.cross(Vector3.UP)
		var chase:=(-heading-right*_slide*.44).normalized()
		aim=at+heading*(1.46+1.10*_motion)+right*_slide*.57+Vector3.UP*.28
		next=at+chase*_boom+Vector3.UP*(1.78+.45*_motion)
		goal_fov=51.+8.*_motion
	if following and _swap>0.:
		_swap=maxf(0.,_swap-dt/0.78)
		var turn:=smoothstep(0.,1.,1.-_swap)
		next=at+blend_arm(_start_arm,next-at,turn)
		aim=at+_start_aim.lerp(aim-at,turn)
		aim=aim.lerp(at+Vector3.UP*.16,.89*sin(PI*turn))
		goal_fov=lerpf(_lens_start,goal_fov,turn)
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
	# Blend from the requested boom, before obstruction correction. Starting
	# from the corrected arm would apply the same lift twice on a view change.
	_arm=next-at
	_aim_offset=_target-at
	var space:=get_world_3d().direct_space_state
	var look:=_target
	if following:
		next=_clearance.solve(space,focus,next,dt,mode==0)
		obstructed=_clearance.active
		look=look.lerp(at+Vector3.UP*.21,_clearance.centering)
		if _clearance.centering>0.:
			var wide:=lerpf(goal_fov,61.,_clearance.centering)
			var aspect:=get_viewport().get_visible_rect().size.aspect()
			fov=maxf(fov,maxf(wide,_clearance.fit(pose,next,look,aspect)))
	else:
		var ray:=PhysicsRayQueryParameters3D.create(focus,next,1)
		var hit:=space.intersect_ray(ray)
		obstructed=not hit.is_empty()
		if obstructed:next=hit.position+hit.normal*.24
	global_position=next
	if next.distance_squared_to(look)>.005 and absf(next.direction_to(look).y)<.999:
		look_at(look)
