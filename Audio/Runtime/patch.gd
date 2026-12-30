## Compiled, read-only sample bank. Phase is in complete four-stroke cycles,
## not elapsed seconds. Changing tracks or RPM never restarts the waveform.
extends RefCounted
const Component=preload("res://Audio/Runtime/component.gd")
const Sample=preload("res://Audio/Runtime/sample.gd")
var profile:Component
var loops:Array[Sample]=[]
var loaded:Array[Sample]=[]
var lengths:=PackedFloat64Array()
var load_lengths:=PackedFloat64Array()
var events:Dictionary={}
var skid:Sample
var skid_gain:=0.
var gain:float
var color:float

func _init(asset:Component,library)->void:
	profile=asset
	gain=db_to_linear(profile.gain_db)
	color=profile.color_ratio
	if asset.skid_loop:
		skid=library.intern(asset.skid_loop)
		skid_gain=db_to_linear(asset.skid_db)
	for i in asset.loops.size():
		var clip:Sample=library.intern(asset.loops[i])
		loops.append(clip)
		if not asset.anchors_rpm.is_empty():
			lengths.append(_period(clip,asset.anchors_rpm[i]))
		if not asset.on_load.is_empty():
			var alt:Sample=library.intern(asset.on_load[i])
			loaded.append(alt)
			load_lengths.append(_period(alt,asset.anchors_rpm[i]))
	for key in asset.events:events[key]=library.intern(asset.events[key])

func _period(clip:Sample,rpm:float)->float:
	var turns:=roundf(clip.frames*rpm/(120.*clip.rate))
	return clip.frames/turns

func tone(cycle:float,rpm:float,load_mix:float)->float:
	var anchors:=profile.anchors_rpm
	var hi:=clampi(anchors.bsearch(rpm),1,anchors.size()-1)
	var lo:=hi-1
	# Correlated, phase-aligned signals need complementary amplitude gains.
	var w:=smoothstep(anchors[lo],anchors[hi],rpm)
	var out:=lerpf(loops[lo].loop(cycle*lengths[lo]),loops[hi].loop(cycle*lengths[hi]),w)
	if not loaded.is_empty():
		var hot:=lerpf(loaded[lo].loop(cycle*load_lengths[lo]),loaded[hi].loop(cycle*load_lengths[hi]),w)
		out=lerpf(out,hot,clampf(color*load_mix,0.,1.))
	return out*gain

func surface(seconds:float)->float:
	var clip:=loops[0]
	return clip.loop(seconds*clip.rate*color)*gain

func slide(seconds:float)->float:
	return skid.loop(seconds*skid.rate*profile.skid_pitch)*skid_gain
