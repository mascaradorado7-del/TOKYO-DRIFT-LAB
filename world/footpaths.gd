## Short-range collision queries for the sidewalk graph. Residents use just
## one reusable swept shape, independent of the visible character pool.
extends RefCounted
const Plan=preload("res://maps/tokyo/plan.gd")
const RADIUS:=.314
const BODY_OFFSET:=Vector3(0,.813,0)
var probe:=PhysicsShapeQueryParameters3D.new()
var attempts:=0
var detours:=0
var stopped:=0

func _init()->void:
	var shape:=CapsuleShape3D.new()
	shape.radius=RADIUS
	shape.height=1.12
	probe.shape=shape
	probe.collision_mask=1|2|8
	probe.margin=.013

func vacant(space:PhysicsDirectSpaceState3D,at:Vector3)->bool:
	probe.motion=Vector3.ZERO
	probe.transform.origin=at+BODY_OFFSET
	return space.intersect_shape(probe,1).is_empty()

func _distance(space:PhysicsDirectSpaceState3D,at:Vector3,dir:Vector3,m:float)->float:
	probe.transform.origin=at+BODY_OFFSET
	probe.motion=dir*m
	var result:=space.cast_motion(probe)
	return result[0]*m if result.size()==2 else 0.

func step(space:PhysicsDirectSpaceState3D,p,delta:Vector3,goal:Vector3,h:float,crossing:bool)->Vector3:
	var span:=delta.length()
	if span<.00001:return Vector3.ZERO
	var dir:=delta/span
	var look:=maxf(span,minf(1.24,goal.distance_to(p.pos)))
	attempts+=1
	var free:=_distance(space,p.pos,dir,look)
	p.lock_time=maxf(0.,p.lock_time-h)
	if free>=look-.001:return delta
	# Do not leave a crosswalk to pass a vehicle. Wait for the lane to clear.
	if crossing:
		stopped+=1
		return dir*minf(span,maxf(0.,free-.25))
	var preferred:float=p.side if p.lock_time>0. else (1. if p.id%2==0 else -1.)
	var best:=Vector3.ZERO
	var score:=-INF
	var chosen:=0.
	for sign_side:float in [preferred,-preferred]:
		for degrees:float in [33.,58.,83.]:
			var turn:=dir.rotated(Vector3.UP,sign_side*deg_to_rad(degrees))
			var room:=_distance(space,p.pos,turn,look)
			if room<maxf(span+.05,look*.75):continue
			var candidate:Vector3=p.pos+turn*minf(look,.77)
			var onward:=_distance(space,candidate,candidate.direction_to(goal),look)
			var value:float=room+.78*onward+.61*dir.dot(turn)+(.4 if p.lock_time>0. and preferred==sign_side else 0.)
			if value>score:
				best=turn*span
				score=value
				chosen=sign_side
			break
	if best==Vector3.ZERO:
		stopped+=1
		return dir*minf(span,maxf(0.,free-.15))
	p.side=chosen
	p.lock_time=.84
	detours+=1
	return best

## Choose the nearer sidewalk on the projected street. Stay outside the
## intersection and check the same fixtures and vehicles as a walking NPC.
func refuge(space:PhysicsDirectSpaceState3D,plan:Plan,where:Vector3)->Vector3:
	var edge:=plan.project(where)
	var a:=plan.nodes[edge.a]
	var b:=plan.nodes[edge.b]
	var d:=a.direction_to(b)
	var cross_axis:=Vector3.UP.cross(d)
	var across:=a.x if absf(d.x)<.5 else a.z
	var first:=a.z if absf(d.x)<.5 else a.x
	var last:=b.z if absf(d.x)<.5 else b.x
	var low:=Plan.half_width(first)+2.49
	var high:=a.distance_to(b)-Plan.half_width(last)-2.49
	var along:float=(where-a).dot(d)
	var side:=1. if (where-a).dot(cross_axis)>=0. else -1.
	var reach:=Plan.half_width(across)+2.49
	for s:float in [side,-side]:
		for extra:float in [0.,1.1,-1.1,2.25,-2.25,3.6,-3.6]:
			var site:=a+d*clampf(along+extra,low,high)+cross_axis*s*reach
			if vacant(space,site):return site
	return Vector3.INF
