## Simulation time in seconds, shared by street signals, sky, shops and routines.
extends RefCounted
const NAMES := ["Limpo","Poucas nuvens","Nublado","Chuva leve","Chuva forte"]
const CLOUDS := [0.,.26,.72,.88,1.]
const RAIN := [0.,0.,0.,.34,.96]
const FORECAST := [1,0,2,3,4,3,1,0,1,2,3,1,2,0,4,2]
const PERIOD := 225.
var seconds := 17.35*150.0
var hour := 17.35
var rain := 0.
var clouds := 0.
var wet := 0.
var state := 0
var open := true
var activity := 1.0
var traffic := 1.0
var override := -1

func advance(dt: float) -> void:
	seconds+=dt
	hour=fposmod(seconds/150.,24.)
	open=hour>=6 and hour<18
	activity=.11+.89*smoothstep(5.,9.,hour)*(1.-smoothstep(17.,23.,hour))
	traffic=.22+.78*smoothstep(4.,10.,hour)*(1.-smoothstep(17.,24.,hour))
	var slot:=floori(seconds/PERIOD)
	var t:=smoothstep(0.,55.,fposmod(seconds,PERIOD))
	state=FORECAST[posmod(slot,FORECAST.size())]
	var before:int=FORECAST[posmod(slot-1,FORECAST.size())]
	rain=lerpf(RAIN[before],RAIN[state],t)
	clouds=lerpf(CLOUDS[before],CLOUDS[state],t)
	if override>=0:
		state=override
		rain=RAIN[state]
		clouds=CLOUDS[state]
	# Short rain spells leave water on the road well after the clouds move on.
	wet=move_toward(wet,clampf(rain*2.1,0,1),dt*(.015 if rain>.1 else .003))
	activity*=1.-rain*.53

func time_label() -> String:
	return "%02d:%02d"%[int(hour),int(hour*60)%60]
