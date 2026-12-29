## Small bounded pool of one-shot sounds. Samples finish on their original
## profile even if a modification is installed during the transient.
extends RefCounted
const Rack=preload("res://Audio/Runtime/rack.gd")
const Sample=Rack.Library.Sample
const LIMIT:=6
const KEYS:={"shift":"transmission","release":"turbo","steel":"impacts","bump":"impacts","glass":"impacts"}
class Hit:
	var clip:Sample
	var position:=0.
	var step:=0.
	var gain:=0.
	var tag:=""

var live:Array[Hit]=[]
var _free:Array[Hit]=[]
var _queued:={}
var peak:=0
var dropped:=0

func _init()->void:
	for i in LIMIT:_free.append(Hit.new())

func trigger(tag:String,gain:float)->void:
	if gain<=0. or tag not in KEYS:return
	_queued[tag]=maxf(gain,_queued.get(tag,0.))

func prepare(rack:Rack,rng:RandomNumberGenerator,rate:int)->void:
	if _queued.is_empty():return
	for tag:String in _queued:
		var voice:Rack.Voice=rack.voices[KEYS[tag]]
		var repeated:=false
		for old in live:
			if old.tag==tag and old.position<old.clip.rate*.024:repeated=true
		if repeated or _free.is_empty():
			dropped+=1
			continue
		var hit:Hit=_free.pop_back()
		hit.clip=voice.current.events[tag]
		hit.gain=voice.gain*_queued[tag]
		hit.step=float(hit.clip.rate)/rate*rng.randf_range(.94,1.06)*voice.color
		hit.position=0.
		hit.tag=tag
		live.append(hit)
		peak=maxi(peak,live.size())
	_queued.clear()

func mix()->float:
	var out:=0.
	for i in range(live.size()-1,-1,-1):
		var hit:=live[i]
		var n:=hit.clip.frames-hit.position
		var edge:=minf(1.,minf(hit.position,n)/(.001*hit.clip.rate))
		out+=hit.clip.at(hit.position)*hit.gain*edge
		hit.position+=hit.step
		if hit.position>=hit.clip.frames:
			hit.clip=null
			live.remove_at(i)
			_free.append(hit)
	return out

func clear()->void:
	for hit in live:
		hit.clip=null
		_free.append(hit)
	live.clear()
	_queued.clear()
