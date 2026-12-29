## Shared shop floor in metres. Residents own their current visit. A shop keeps
## numerical IDs only, so that a cancelled visit never retains a character.
extends RefCounted

enum Result { ACTIVE, PAID, OUTSIDE }
const MAX_GUESTS:=6
const ENTRY:=Vector3(1.25,0,9.3)
const EXIT:=Vector3(-1.25,0,12.51)
const TILL:=Vector3(.8,0,-3.44)
var shop:Dictionary
var entry_clear:=true
var active:={}
var positions:={}
var line:Array[int]=[]
var staff_id:=-1
var purchases:=0

func _init(place:Dictionary)->void:
	shop=place

func _node(x:float,z:float,seconds:=0.,yaw:=0.)->Vector4:
	return Vector4(x,z,seconds,yaw)

func enter(p,wet:bool)->bool:
	if active.size()>=MAX_GUESTS or active.has(p.id):return false
	var slot:int=p.id%MAX_GUESTS
	while slot in active.values():slot=(slot+1)%MAX_GUESTS
	active[p.id]=slot
	positions[p.id]=p.pos
	p.shop=self
	p.state="shelter" if wet else "browse"
	p.next=0
	p.timer=0.
	p.path.clear()
	p.steps.clear()
	var side:=1. if slot%2==0 else -1.
	var rack:=side*(4.92+float(slot/2)*1.94)
	p.steps.append(_node(ENTRY.x,5.56))
	if wet:p.steps.append(_node(rack,5.56,4.2+slot*.56,PI))
	# Circulate through the open cross aisle between the two fixtures.
	p.steps.append(_node(side*2.74,5.56))
	p.steps.append(_node(side*2.74,1.63))
	p.steps.append(_node(rack,1.63,1.35+.15*slot,PI))
	p.steps.append(_node(rack,-1.63,1.5+.11*slot))
	p.steps.append(_node(side*2.74,-1.63))
	return true

func cancel(p)->void:
	line.erase(p.id)
	active.erase(p.id)
	positions.erase(p.id)
	p.shop=null
	p.steps.clear()
	p.gesture=0.

func _leave(p)->void:
	line.erase(p.id)
	p.steps.clear()
	p.next=0
	p.timer=0.
	p.state="leaving"
	var local:Vector3=p.pos-shop.pos
	# A closing notice can arrive half way along an aisle. Return through
	# that aisle before heading for the exit instead of cutting through a rack.
	if local.z<4.55:
		if absf(local.x)>3.25:p.steps.append(_node(signf(local.x)*2.74,local.z))
		p.steps.append(_node(-1.39,local.z))
		p.steps.append(_node(-1.39,5.56))
	elif local.z<8.2:p.steps.append(_node(-1.39,local.z))
	if local.z<9.3:p.steps.append(_node(EXIT.x,9.3))
	p.steps.append(_node(EXIT.x,EXIT.z))

func _walk(p,at:Vector3,dt:float)->bool:
	var target:Vector3=shop.pos+at
	var dir:Vector3=p.pos.direction_to(target)
	if dir.length_squared()>.01:p.heading=lerp_angle(p.heading,atan2(-dir.x,-dir.z),minf(1.,dt*8.))
	var old:Vector3=p.pos
	var distance:=dt*minf(1.56,p.pace)
	var next:=old.move_toward(target,distance)
	if active.has(p.id):
		# Steer around a browsing neighbour before contact. The projected
		# step keeps the two racks, the checkout and the door jambs clear.
		for id in positions:
			if id==p.id:continue
			var other:Vector3=positions[id]
			var ahead:=other-old
			var gap:=ahead.length()
			if gap>1.05 or ahead.dot(dir)<=0.:continue
			var side:=dir.cross(Vector3.UP)
			if absf(ahead.dot(side))<.61:
				var sign_side:=-1. if ahead.dot(side)>.001 else 1.
				next=old+(dir*.53+side*sign_side*.84)*distance
			if next.distance_squared_to(other)<.37:
				next=other+other.direction_to(next)*.61
				p.bump=.26
		var local:Vector3=next-shop.pos
		if absf(local.x)>3.63 and absf(absf(local.z)-3.)<1.:
			if absf(old.x-shop.pos.x)<=3.63:local.x=signf(local.x)*3.63
			else:local.z=clampf(local.z,-2.,2.) if absf(old.z-shop.pos.z)<3. else maxf(local.z,4.)
		if local.z>7.2:local.x=clampf(local.x,-2.72,2.72)
		local.z=maxf(local.z,-4.)
		next=old.move_toward(shop.pos+local,distance)
		positions[p.id]=next
	p.pos=next
	p.speed=old.distance_to(p.pos)/maxf(dt,.0001)
	return p.pos.distance_squared_to(target)<.0001

func advance(p,dt:float,open:bool)->Result:
	if not open and p.state!="leaving":_leave(p)
	if not entry_clear and p.next==0 and p.state in ["browse","shelter"]:
		p.speed=0.
		return Result.ACTIVE
	if p.state=="checkout":
		p.timer-=dt
		p.speed=0.
		p.heading=lerp_angle(p.heading,0.,minf(1.,8.*dt))
		p.gesture=clampf(p.timer,0.,.86)
		if p.timer<=0.:
			purchases+=1
			p.bag=true
			_leave(p)
			return Result.PAID
		return Result.ACTIVE
	if p.state=="queue":
		var rank:=line.find(p.id)
		var stop:=TILL+Vector3.BACK*rank*1.19
		if _walk(p,stop,dt) and rank==0:
			p.state="checkout"
			p.timer=1.67
		return Result.ACTIVE
	if p.next>=p.steps.size():
		if p.state=="leaving":
			cancel(p)
			return Result.OUTSIDE
		line.append(p.id)
		p.state="queue"
		return Result.ACTIVE
	var step:Vector4=p.steps[p.next]
	if p.timer>0.:
		p.timer-=dt
		p.speed=0.
		p.heading=lerp_angle(p.heading,step.w,minf(1.,8.*dt))
		if p.state!="shelter":p.gesture=clampf(p.timer,0.,.81)
		if p.timer<=0.:
			p.next+=1
			p.state="browse"
	elif _walk(p,Vector3(step.x,0,step.y),dt):
		p.timer=step.z
		if step.z<=0.:p.next+=1
	return Result.ACTIVE

func work(p,dt:float,time:float,hour:float)->void:
	var all_day:bool=shop.kind=="store"
	var shift:=all_day or (hour>=5.85 and hour<18.2) or not active.is_empty()
	p.visible=shift
	p.speed=0.
	if not shift:
		p.state="home"
		p.pos=shop.pos+Vector3(-9.2,0,-6.55)
		return
	p.state="staff"
	var serving:=not line.is_empty()
	var restock:=not serving and fposmod(time+p.id*1.7,29.)<7.75
	if not all_day and hour>=18. and active.is_empty():restock=true
	var station:=Vector3(-4.22,0,-6.38) if restock else Vector3(-.18,0,-6.12)
	if _walk(p,station,dt):
		p.heading=lerp_angle(p.heading,0. if restock else PI,minf(1.,6.*dt))
		p.gesture=.65 if serving or restock else 0.
