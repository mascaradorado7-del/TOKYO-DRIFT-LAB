## Per-car routing. Rapid edits are coalesced, never stacked into an unbounded
## chain of fading voices. A failed replacement leaves the live bank intact.
extends RefCounted
const Library=preload("res://Audio/Runtime/library.gd")
const Loadout=preload("res://Audio/Runtime/loadout.gd")
const Component=Library.Component
const Patch=Library.Patch
const STOCK=preload("res://Audio/Vehicles/silvia_s15.tres")

class Voice:
	var current:Patch
	var previous:Patch
	var gain:=1.
	var color:=1.
	var blend:=1.
	var _time:=0.

	func switch(bank:Patch)->void:
		if current==bank:return
		previous=current
		current=bank
		_time=0.
		advance(0.)

	func advance(dt:float)->void:
		if previous:
			_time+=dt
			blend=smoothstep(0.,current.profile.swap_seconds,_time)
			gain=lerpf(previous.gain,current.gain,blend)
			color=lerpf(previous.color,current.color,blend)
			if blend>=1.:previous=null
		else:
			gain=current.gain
			color=current.color
			blend=1.

	func tone(cycle:float,rpm:float,load_mix:float)->float:
		var y:=current.tone(cycle,rpm,load_mix)
		if previous:y=lerpf(previous.tone(cycle,rpm,load_mix),y,blend)
		return y

	func surface(seconds:float)->float:
		var y:=current.surface(seconds)
		if previous:y=lerpf(previous.surface(seconds),y,blend)
		return y

	func slide(seconds:float)->float:
		var y:=current.slide(seconds)
		if previous:y=lerpf(previous.slide(seconds),y,blend)
		return y

var library:Library
var preset:Loadout=STOCK
var engine:=Voice.new()
var exhaust:=Voice.new()
var transmission:=Voice.new()
var turbo:=Voice.new()
var tires:=Voice.new()
var brakes:=Voice.new()
var impacts:=Voice.new()
var voices:Dictionary
var overrides:={}
var active:={}
var desired:={}
var failure:=""
var _options:={}
var _dirty:=true
var _pending:=false
var _fading:Array[Voice]=[]

func _init(store:Library)->void:
	library=store
	voices={"engine":engine,"exhaust":exhaust,"transmission":transmission,"turbo":turbo,
		"tires":tires,"brakes":brakes,"impacts":impacts}

func configure(vehicle:Loadout)->bool:
	if not vehicle:return false
	for slot:String in Component.SLOTS:
		if not vehicle.has_part(slot,vehicle.defaults.get(slot,"")):return false
	preset=vehicle
	overrides.clear()
	_dirty=true
	return true

func select(slot:String,part:String)->bool:
	if slot not in Component.SLOTS:return false
	if part.is_empty():overrides.erase(slot)
	elif preset.has_part(slot,part):overrides[slot]=part
	else:return false
	_dirty=true
	return true

func refresh(options:Dictionary,blocking:bool)->bool:
	if options!=_options:
		_options=options.duplicate()
		_dirty=true
	if _dirty:
		desired=preset.resolve(_options,overrides)
		failure=""
		_dirty=false
		_pending=true
	elif not _pending:return not active.is_empty()
	if failure!="":return not active.is_empty()
	var ready:=true
	var banks:={}
	for slot:String in Component.SLOTS:
		var id:String=desired.get(slot,"")
		if not preset.has_part(slot,id):
			failure="Peça incompatível • "+slot
			return not active.is_empty()
		var path:String=preset.catalog[slot][id]
		var bank:=library.prepare(path,slot,blocking)
		if not bank:
			if path in library.errors or path in library.cache:
				failure="Perfil rejeitado • "+slot+" • "+str(library.errors.get(path,"tipo incorreto"))
				return not active.is_empty()
			ready=false
		else:banks[slot]=bank
	if ready and _fading.is_empty():
		for slot:String in Component.SLOTS:
			var voice:Voice=voices[slot]
			voice.switch(banks[slot])
			if voice.previous:_fading.append(voice)
		active=desired.duplicate()
		_pending=false
	return not active.is_empty()

func fade(seconds:float)->void:
	for i in range(_fading.size()-1,-1,-1):
		_fading[i].advance(seconds)
		if not _fading[i].previous:_fading.remove_at(i)
