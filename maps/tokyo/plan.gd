## Authoritative positions for the client, route planner and headless server.
extends RefCounted
const DATA := "res://maps/tokyo/plan.json"
const SIZE := 1024
const DISTRICTS := ["Nishi • Centro","Aoba • Colinas","Minami • Indústria","Kai • Porto"]
var addresses := {}
var nodes := PackedVector3Array()
var edges := []
var blocks := []
var boxes := []
var graph := AStar3D.new()

func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	assert(data.get("size")==SIZE)
	for p in data.poi:
		p.pos = Vector3(p.x,0,p.z)
		p.curb = Vector3(p.x,0,p.street)
		addresses[p.id] = p
	for point in data.nodes:
		var v := Vector3(point[0],0,point[1])
		graph.add_point(nodes.size(),v)
		nodes.append(v)
	for ab in data.edges:
		graph.connect_points(int(ab[0]),int(ab[1]))
	edges = data.edges
	blocks = data.blocks
	boxes = data.boxes

static func sector(p: Vector3) -> int:
	return int(p.x>=0)+2*int(p.z>=0)

static func half_width(a: float) -> float:
	return 9 if absf(a)<.1 or absf(absf(a)-336)<.1 else 6

static func flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0,p.z)

static func within_service(place:Dictionary,point:Vector3)->bool:
	if place.kind in ["clothes","store"]:
		# The outside window, roof and sidewalk are not sales areas.
		var p:Vector3=point-place.pos
		return absf(p.x)<12.65 and absf(p.z)<7.67 and p.y>-.35 and p.y<1.65
	return flat(point).distance_to(place.pos)<=(19. if place.kind=="track" else place.radius)

static func green(time: float, horizontal: bool) -> bool:
	var t := fposmod(time+(12.0 if horizontal else 0.0),24.0)
	return t<10.0

func nearest(p: Vector3, kinds: Array=[],limit:=INF) -> Dictionary:
	var choice := {}
	for a in addresses.values():
		if not kinds.is_empty() and a.kind not in kinds:
			continue
		var d: float = flat(p).distance_to(a.pos)
		if d<limit:
			limit=d
			choice=a
	return choice

func project(pos: Vector3) -> Dictionary:
	var here := flat(pos)
	var best := INF
	var result := {}
	for edge in edges:
		var a := int(edge[0])
		var b := int(edge[1])
		var v := Geometry3D.get_closest_point_to_segment(here,nodes[a],nodes[b])
		var cost := here.distance_squared_to(v)
		if cost<best:
			best=cost
			result={"v":v,"a":a,"b":b}
	return result

## Try all four pairs of edge endpoints to avoid routing via a distant
## intersection when the origin and destination lie near opposite corners.
func route(start: Vector3, finish: Vector3) -> PackedVector3Array:
	var src := project(start)
	var dst := project(finish)
	if src.a==dst.a and src.b==dst.b:
		return PackedVector3Array([src.v,dst.v])
	var shortest := INF
	var result := PackedVector3Array()
	for a in [src.a,src.b]:
		for b in [dst.a,dst.b]:
			var path := graph.get_point_path(a,b)
			if path.is_empty():
				continue
			var cost: float = src.v.distance_to(path[0])+dst.v.distance_to(path[-1])+(path.size()-1)*112.0
			if cost<shortest:
				shortest=cost
				result=PackedVector3Array([src.v])
				for p in path:
					if result[-1].distance_to(p)>.01:
						result.append(p)
				if result[-1].distance_to(dst.v)>.01:
					result.append(dst.v)
	return result
