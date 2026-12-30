## Collision-aware third-person boom. The car never depends on the camera.
## Sweep a progressively narrower corridor as the boom folds upwards.
## This anticipates lateral occlusion by slim poles before the lens hits one.
extends RefCounted
const LENS:=.214
const HIGH:=1.48
var probe:=PhysicsShapeQueryParameters3D.new()
var corridor:=BoxShape3D.new()
var eye:=SphereShape3D.new()
var angle:=0.
var centering:=0.
var active:=false
var _start:=Vector3.ZERO
var _arm:=Vector3.ZERO
var _width:=0.
var _pitch:=0.
var _cos_pitch:=1.

func _init()->void:
	eye.radius=LENS
	probe.collision_mask=1

func reset()->void:
	angle=0.
	_width=0.
	centering=0.
	active=false

# These boxes are nested. Search the largest clear fraction with a fixed
# upper bound on queries. An open road needs just the first test.
func _blocked(space:PhysicsDirectSpaceState3D,fraction:float)->bool:
	var width:=lerpf(LENS,_width,fraction)
	var reach:=cos(lerpf(HIGH,_pitch,fraction))/_cos_pitch
	var part:=_arm*minf(1.,reach)
	corridor.size=Vector3(width*2.,LENS*1.7,part.length()+2.*LENS)
	probe.transform.origin=_start+part*.5
	return not space.intersect_shape(probe,1).is_empty()

func solve(space:PhysicsDirectSpaceState3D,focus:Vector3,goal:Vector3,dt:float,orbit:bool)->Vector3:
	_start=focus
	_arm=goal-focus
	var flat:=Vector3(_arm.x,0,_arm.z)
	var depth:=flat.length()
	if depth<.01:
		reset()
		return goal
	var low_roof:=false
	if _arm.y>2.1:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(focus,goal+Vector3.UP*.36,1))
		if hit and hit.normal.y<-.75:
			goal.y=hit.position.y-.34
			_arm=goal-focus
			low_roof=true
	_pitch=minf(HIGH,atan2(_arm.y,depth))
	_cos_pitch=cos(_pitch)
	# A manual pan can cross a narrow support far faster than following
	# the road. Keep a smaller corridor when driving parallel to a wall.
	var desired:=2.23 if orbit else 1.42
	_width=desired if _width==0. else move_toward(_width,desired,dt*2.2)
	var axis:=flat/depth
	probe.shape=corridor
	probe.transform=Transform3D(Basis.looking_at(_arm),focus)
	probe.motion=Vector3.ZERO
	var wanted:=0.
	active=_blocked(space,1.)
	if active:
		var lo:=0.
		var hi:=1.
		for i in 7:
			var t:=(hi+lo)*.5
			if _blocked(space,t):hi=t
			else:lo=t
		wanted=(1.-lo)*(HIGH-_pitch)
	active=active or low_roof
	angle=maxf(wanted,move_toward(angle,0.,dt*1.42))
	angle=clampf(angle,0.,maxf(0.,HIGH-_pitch))
	centering=0.
	if angle<=0.:return goal
	var rise:=_pitch+angle
	var next:=(axis*cos(rise)+Vector3.UP*sin(rise))*_arm.length()
	if low_roof:next.y=minf(next.y,_arm.y)
	# The new arc can run under a ceiling, for example inside the tunnel.
	# Cast a sphere, not just a central ray, to protect the near plane too.
	probe.shape=eye
	probe.transform=Transform3D(Basis.IDENTITY,focus)
	probe.motion=next
	var cast:=space.cast_motion(probe)
	var safe:=cast[0] if not cast.is_empty() else 0.
	if safe<1.:
		next*=maxf(0.,safe-.004)
		active=true
	centering=smoothstep(0.,.54,angle)
	return focus+next

## Vertical FOV needed to keep the existing body envelope in view when
## overhead clearance forces a shorter arm. KEEP_HEIGHT adjusts horizontal FOV.
const ENVELOPE:=AABB(Vector3(-.972,-.5,-2.125),Vector3(1.944,1.315,4.45))
func fit(pose:Transform3D,at:Vector3,target:Vector3,aspect:float)->float:
	var dir:=at.direction_to(target)
	if dir.is_zero_approx() or absf(dir.y)>=.999:return 0.
	var view:=Transform3D(Basis.looking_at(dir),at).inverse()*pose
	var tangent:=0.
	for i in 8:
		var p:=view*ENVELOPE.get_endpoint(i)
		tangent=maxf(tangent,maxf(absf(p.y),absf(p.x)/aspect)/maxf(.1,-p.z))
	return minf(76.,rad_to_deg(2.*atan(tangent/.89)))
