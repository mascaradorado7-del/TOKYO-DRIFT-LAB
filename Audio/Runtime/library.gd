## Owned by the listener. Cache entries, unlike the live voices, may be evicted.
## No ResourceLoader call runs inside the sample loop.
extends RefCounted
const Component=preload("res://Audio/Runtime/component.gd")
const Patch=preload("res://Audio/Runtime/patch.gd")
const Sample=preload("res://Audio/Runtime/sample.gd")
const MAX_BANKS:=12
var cache:Dictionary={}
var pending:Dictionary={}
var errors:Dictionary={}
var _recent:Array[String]=[]
var _shared:Dictionary={}
var reads:=0

func intern(wav:AudioStreamWAV)->Sample:
	var key:=wav.get_instance_id()
	if _shared.has(key):
		var prior:Sample=_shared[key].get_ref()
		if prior:return prior
	var clip:=Sample.new(wav)
	_shared[key]=weakref(clip)
	return clip

func _accept(path:String,slot:String,resource:Resource)->void:
	if not resource is Component:
		errors[path]="Perfil ausente ou inválido"
		return
	var preset:Component=resource
	var reason:=preset.validate(slot)
	if not reason.is_empty():
		errors[path]=reason
		return
	cache[path]=Patch.new(preset,self)
	_recent.append(path)
	while _recent.size()>MAX_BANKS:cache.erase(_recent.pop_front())
	for key in _shared.keys():
		if not _shared[key].get_ref():_shared.erase(key)

func prepare(path:String,slot:String,blocking:bool)->Patch:
	if path in errors:return null
	if not cache.has(path):
		if not pending.has(path):
			if not path.begins_with("res://Audio/Vehicles/") or path.simplify_path()!=path or not path.ends_with(".tres") or not ResourceLoader.exists(path):
				errors[path]="Perfil indisponível"
				return null
			reads+=1
			if blocking:_accept(path,slot,ResourceLoader.load(path))
			elif ResourceLoader.load_threaded_request(path)==OK:pending[path]=slot
			else:errors[path]="Falha ao iniciar leitura"
		if blocking and pending.has(path):
			_accept(path,pending[path],ResourceLoader.load_threaded_get(path))
			pending.erase(path)
		if not cache.has(path):return null
	var patch:Patch=cache[path]
	if patch.profile.slot!=slot:return null
	_recent.erase(path)
	_recent.append(path)
	return patch

func poll()->void:
	if pending.is_empty():return
	for path:String in pending.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			_accept(path,pending[path],ResourceLoader.load_threaded_get(path))
		else:errors[path]="Falha ao carregar perfil"
		pending.erase(path)

func clear()->void:
	# Balance requests that outlive a fast exit or a change of scene.
	for path:String in pending:ResourceLoader.load_threaded_get(path)
	pending.clear()
	cache.clear()
	_recent.clear()
	_shared.clear()
	errors.clear()
