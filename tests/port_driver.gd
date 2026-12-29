## Synthetic ENet driver. It sees only the same car stream as a player.
## Steering follows a target on the painted circles and operates the wheel.
extends RefCounted
const Client=preload("res://net/client.gd")
var controls:=Client.INITIAL.duplicate()
var radius:=0.
var entered:=-1
var awaiting_start:=true
var moved:=false
var samples:=0
var moving:=0
var packets:=0
var stamp:=-1
var highest_error:=0.
var damaged:=false
var index:=-1

func sample(c:Client)->void:
	if c.last_cars<=stamp:return
	stamp=c.last_cars
	var data:=c.vehicles
	if index<0 or index>=data.size() or int(data[index])!=c.uid:
		index=-1
		for i in range(0,data.size(),64):
			if int(data[i])==c.uid:
				index=i
				break
	if index<0:return
	var k:=index
	var r:=Vector2(data[k+1]-235.,data[k+3]-229.)
	if radius==0.:
		if r.length()>57. or r.length()<21.:return
		radius=23.+3.5*roundf((r.length()-23.)/3.5)
		entered=stamp
	if awaiting_start:return
	packets+=1
	var basis:=Basis(Quaternion(data[k+4],data[k+5],data[k+6],data[k+7]).normalized())
	var fwd:=Vector2(-basis.z.x,-basis.z.z).normalized()
	var speed:=Vector2(data[k+8],data[k+10]).dot(fwd)
	var ahead:=6.+maxf(0.,speed)*.34
	var target:=r.normalized().rotated(-ahead/radius)*radius-r
	var steer:=atan(2.*2.525*fwd.cross(target)/maxf(1.,target.length_squared()))
	var aim:=6.5
	controls[4]=clampf(steer/.556,-.75,.75)
	controls[5]=clampf(.145+.16*(aim-speed),0.,.47)
	controls[6]=clampf(.15*(speed-aim-.3),0.,.5)
	controls[8]=clampf(1.35-(stamp-entered)/130.,0.,1.)
	controls[9]=1.
	if stamp-entered>420:
		samples+=1
		if speed>1.:
			moving+=1
			moved=true
		highest_error=maxf(highest_error,absf(r.length()-radius))
	damaged=damaged or data[k+25]<.999
