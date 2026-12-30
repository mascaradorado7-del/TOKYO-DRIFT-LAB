## Single-owner radial stick, in the same logical pixels as the HUD.
## Keep thumb displacement separate from the reversible speed mapping.
extends RefCounted
const FREE:=-2
const DEAD:=.10
const WALK_EDGE:=.65
const WALK:=1.89
const RUN:=4.74
var owner:=FREE
var center:=Vector2.ZERO
var radius:=0.
var thumb:=Vector2.ZERO

func layout(rect:Rect2)->void:
	center=rect.get_center()
	radius=rect.size.x*.5

func contains(pos:Vector2)->bool:
	return radius>0. and pos.distance_squared_to(center)<=radius*radius

func press(id:int,pos:Vector2)->bool:
	if owner!=FREE or not contains(pos):return false
	owner=id
	drag(id,pos)
	return true

func drag(id:int,pos:Vector2)->void:
	if id==owner and radius>0.:
		thumb=((pos-center)/radius).limit_length()

func clear()->void:
	owner=FREE
	thumb=Vector2.ZERO

static func speed(strength:float)->float:
	if strength<=DEAD:return 0.
	var slope:=WALK/(WALK_EDGE-DEAD)
	if strength<=WALK_EDGE:return slope*(strength-DEAD)
	# Match slope as well as speed on both sides of the walk/run boundary.
	var u:=clampf((strength-WALK_EDGE)/(1.-WALK_EDGE),0.,1.)
	var tangent:=slope*(1.-WALK_EDGE)
	return WALK+u*(tangent+(RUN-WALK-tangent)*u)
