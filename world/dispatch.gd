## Logical response units. No external or placeholder emergency vehicle meshes.
extends RefCounted
const Plan=preload("res://maps/tokyo/plan.gd")
const SPEED:={"rescue":18.,"tow":12.,"police":15.,"fire":17.}
var plan:Plan
var units:=[]
var queue:=[]
var records:=[]
var elapsed:=0.
signal service(stage:String,case_id:int,event:Dictionary)

func _init(road:Plan)->void:
	plan=road
	for kind in ["police","tow","rescue","fire"]:
		var origins:=["k1","k2","k3","k4"] if kind=="police" else (["tow","depot"] if kind=="tow" else ["k1","k4"])
		for key in origins:
			var at:Vector3=plan.addresses[key].curb
			units.append({"kind":kind,"base":at,"pos":at,"state":"free","ticket":-1,"path":PackedVector3Array(),"i":0,"until":0.})

func request(kind:String,where:Vector3,owner:int,priority:int,subject:String)->int:
	if not SPEED.has(kind):return -1
	for item in records:
		if item.kind==kind and item.subject==subject and item.owner==owner and item.state not in ["done","cancelled"]:return -1
	var ev:={"id":records.size(),"kind":kind,"pos":plan.project(where).v,"owner":owner,"subject":subject,"priority":priority,"state":"queued","at":elapsed}
	records.append(ev)
	queue.append(ev)
	queue.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.at<b.at)
	return ev.id

func _route(u:Dictionary,target:Vector3,mode:String)->void:
	u.path=plan.route(u.pos,target)
	u.i=0
	u.state=mode

func advance(dt:float)->void:
	elapsed+=dt
	for e in queue.duplicate():
		var best:=INF
		var unit:={}
		for u in units:
			if u.kind!=e.kind or u.state!="free":continue
			var d:float=u.pos.distance_to(e.pos)
			if d<best:
				unit=u
				best=d
		if unit.is_empty():continue
		queue.erase(e)
		unit.ticket=e.id
		_route(unit,e.pos,"travel")
		e.state="travel"
		service.emit("travel",e.id,e)
	for unit in units:
		if unit.state=="free":continue
		var ticket:Dictionary=records[unit.ticket]
		if unit.state=="treat":
			if unit.until>elapsed:continue
			if unit.kind=="tow":
				_route(unit,plan.addresses.depot.curb,"carry")
				ticket.state="carry"
				service.emit("carry",ticket.id,ticket)
			else:
				ticket.state="done"
				_route(unit,unit.base,"return")
				service.emit("done",ticket.id,ticket)
			continue
		var left:float=SPEED[unit.kind]*dt
		while left>0 and unit.i<unit.path.size():
			var target:Vector3=unit.path[unit.i]
			var d:float=unit.pos.distance_to(target)
			unit.pos=unit.pos.move_toward(target,left)
			left-=d
			if target.distance_to(unit.pos)<.01:unit.i+=1
		if unit.i>=unit.path.size():
			if unit.state=="return":
				unit.state="free"
				unit.ticket=-1
			elif unit.state=="carry":
				ticket.state="done"
				_route(unit,unit.base,"return")
				service.emit("done",ticket.id,ticket)
			else:
				unit.until=elapsed+5.
				unit.state="treat"
				ticket.state="treat"
				service.emit("treat",ticket.id,ticket)
