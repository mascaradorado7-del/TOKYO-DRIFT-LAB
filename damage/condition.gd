## Accumulated damage, independent from mesh detail. Energy arguments are joules.
extends RefCounted
const S = preload("res://vehicles/silvia_s15/spec.gd")
var gearbox:=1.0
var rubber:=1.0
var brakes:=1.0
var engine := 1.0
var body := 1.0
var glass := 1.0
var radiator := 1.0
var events := 0
var dissipated := 0.0
var last_impact := 0.0
var zones := {"nose":0.0, "tail":0.0, "left":0.0, "right":0.0, "roof":0.0}
var suspension := [1.0, 1.0, 1.0, 1.0]
var alignment := [0.0, 0.0, 0.0, 0.0]
var lost: Array[String] = []

func zone(p: Vector3) -> String:
	if p.y > 0.51:
		return "roof"
	if p.z < -1.58:
		return "nose"
	if p.z > 1.78:
		return "tail"
	return "right" if p.x > 0 else "left"

func bend(i: int, loss: float, direction: float) -> void:
	suspension[i] = maxf(0.05, suspension[i] - loss)
	alignment[i] = clampf(alignment[i] + direction * 0.23 * loss, -0.26, 0.26)

func land(i: int, speed: float) -> void:
	if speed < 5.2:
		return
	var energy := 0.5 * S.MASS * 0.25 * (speed * speed - 5.2 * 5.2)
	bend(i, minf(0.88, energy / 19000), -1 if i % 2 else 1)
	body = maxf(0, body - energy / 350000)
	events += 1
	dissipated += energy

func strike(p: Vector3, energy: float) -> String:
	var area := zone(p)
	events += 1
	last_impact = energy
	dissipated += energy
	var crush := maxf(0, energy - 1400)
	var end := area == "nose" or area == "tail"
	gearbox=maxf(.14,gearbox-maxf(0.,crush-66000.)/350000.)
	brakes=maxf(.35,brakes-maxf(0.,crush-72000.)/420000.)
	rubber=maxf(.29,rubber-maxf(0.,crush-61000.)/380000.)
	var previous: float = zones[area]
	zones[area] = previous + crush
	body = maxf(0, body - crush / (230000 if end else 148000))
	if area == "nose":
		radiator = maxf(0, radiator - crush / 65000)
		engine = maxf(0, engine - maxf(0, crush - maxf(0, 25000 - previous)) / 153000)
	if area == "roof" or p.y > 0.22:
		glass = maxf(0, glass - energy / 18500)
	else:
		glass = maxf(0, glass - maxf(0, energy - 23000) / 88500)
	for i in 4:
		var dist := p.distance_to(S.mount(i) + Vector3.DOWN * 0.18)
		var influence := clampf(1.0 - dist / 1.55, 0, 1)
		bend(i, influence * crush / 47000, -1 if p.x > 0 else 1)
	return area

func record()->Dictionary:
	return {"engine":engine,"radiator":radiator,"body":body,"glass":glass,"suspension":suspension.min(),"brakes":brakes,"gearbox":gearbox,"rubber":rubber}
