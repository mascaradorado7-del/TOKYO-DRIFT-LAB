## One non-graphic response per resident, regardless of how many cars overlap.
## The dispatcher's exact ticket governs availability, even when crews are busy.
extends RefCounted
const Plan=preload("res://maps/tokyo/plan.gd")
const PAUSE:=.65
var street
var incidents:={}
var helpers:={}

func _init(crowd:Node3D)->void:
	street=crowd

func _witness(person)->int:
	var best:=7.*7.
	var index:=-1
	for other in street.residents:
		if other==person or not other.visible or other.shop or other.workplace:continue
		if incidents.has(other.id) or helpers.has(other.id):continue
		var dist:float=person.pos.distance_squared_to(other.pos)
		if dist<best:
			index=other.id
			best=dist
	return index

func begin(person,ticket:int)->bool:
	if ticket<0 or not person.visible or incidents.has(person.id):return false
	if person.shop:person.shop.cancel(person)
	# A helper can itself be involved in a later incident. Do not let the
	# earlier dispatcher take ownership of its new recovery.
	if helpers.has(person.id):
		incidents[helpers[person.id]].witness=-1
		helpers.erase(person.id)
	var place:Vector3=street.paths.refuge(street.get_world_3d().direct_space_state,street.plan,person.pos)
	var witness:=_witness(person)
	incidents[person.id]={"ticket":ticket,"witness":witness,"site":place,"state":"queued","age":0.}
	person.sick=1.
	person.speed=0.
	person.state="aid"
	person.visible=false
	person.gesture=0.
	person.timer=0.
	if witness>=0:
		var other=street.residents[witness]
		helpers[witness]=person.id
		other.state="assist"
		other.timer=0.
		other.speed=0.
		other.gesture=.9
	return true

func service(stage:String,ticket:int,event:Dictionary)->void:
	if event.kind!="rescue" or not str(event.subject).is_valid_int():return
	var id:=int(event.subject)
	if not incidents.has(id) or incidents[id].ticket!=ticket:return
	var entry:Dictionary=incidents[id]
	entry.state=stage
	if stage!="done":return
	var person=street.residents[id]
	person.sick=0.
	person.gesture=0.
	person.pos=street.plan.addresses[person.home].pos
	person.last_segment=street._sidewalk(street.plan.addresses[person.home])
	person.goal=person.home
	street._arrive(person)
	if person.avatar:street._release(person)
	if entry.witness>=0 and helpers.get(entry.witness,-1)==id:
		var other=street.residents[entry.witness]
		helpers.erase(entry.witness)
		other.last_segment=Vector3.ZERO
		other.gesture=0.
		street._assign(other,other.goal)
	incidents.erase(id)

func advance(p,h:float)->bool:
	if incidents.has(p.id):
		var entry:Dictionary=incidents[p.id]
		entry.age+=h
		# A brief transition takes the unavailable resident out of traffic.
		if entry.age>=PAUSE and entry.site.is_finite():
			p.pos=entry.site
			p.state="care" if entry.state=="treat" else "aid"
			p.visible=true
			p.speed=0.
			p.gesture=.0 if entry.state=="treat" else .45+.36*sin(3.1*entry.age)
			if entry.witness>=0:
				var to:Vector3=street.residents[entry.witness].pos-p.pos
				p.heading=atan2(-to.x,-to.z)
		return true
	if not helpers.has(p.id):return false
	var entry:Dictionary=incidents[helpers[p.id]]
	var site:Vector3=entry.site
	if not site.is_finite():return true
	var toward:Vector3=site-p.pos
	p.heading=atan2(-toward.x,-toward.z)
	p.gesture=.15 if entry.state=="treat" else .76
	var distance:=maxf(0.,toward.length()-1.23)
	var delta:Vector3=toward.normalized()*minf(distance,h*1.46)
	delta=street.paths.step(street.get_world_3d().direct_space_state,p,delta,site,h,false)
	p.pos+=delta
	p.speed=delta.length()/h
	return true

static func touches(p,position:Vector3,vehicle:RigidBody3D=null)->bool:
	if not p.visible or p.sick>0. or p.workplace or absf(position.y-p.pos.y)>1.92:return false
	if not vehicle:return p.pos.distance_squared_to(position)<2.15
	if p.pos.distance_squared_to(position)>11.:return false
	var local:=vehicle.to_local(p.pos+Vector3.UP*.62)
	return absf(local.x)<1.035 and local.z> -2.31 and local.z<2.53 and absf(local.y)<1.17
