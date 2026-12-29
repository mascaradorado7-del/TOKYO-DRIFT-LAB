## Immutable PCM, shared by all voices using this asset. An extra guard sample
## provides linear interpolation across the loop without reading past the end.
extends RefCounted
var pcm:PackedByteArray
var frames:int
var rate:int

func _init(stream:AudioStreamWAV)->void:
	pcm=stream.data
	frames=pcm.size()>>1
	rate=stream.mix_rate
	pcm.append(pcm[0])
	pcm.append(pcm[1])

func loop(position:float)->float:
	var frame:=int(position)
	var i:=(frame%frames)<<1
	return lerpf(pcm.decode_s16(i),pcm.decode_s16(i+2),position-frame)/32768.

func at(position:float)->float:
	var frame:=int(position)
	var i:=frame<<1
	return lerpf(pcm.decode_s16(i),pcm.decode_s16(i+2),position-frame)/32768.
