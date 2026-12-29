## Shared layout of the four rails, coordinates local to a Yokaze.
extends RefCounted
const KEYS=["cobalt","sakura","lime"]
const PITCH:=.6

static func key_at(side:float,z:float,index:int)->String:
	return KEYS[(index/3+int(z>0.)+int(side<0.))%3]

static func displayed(place:Dictionary,point:Vector3)->String:
	if place.get("kind")!="clothes":return ""
	var p:Vector3=point-place.pos
	var side:=signf(p.x)
	var col:=roundi((p.x-7.*side+2.4)/PITCH)
	if col<0 or col>=9 or absf(absf(p.z)-3.)>1.82:return ""
	return key_at(side,p.z,col)
