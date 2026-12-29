## The production server never accepts transforms or vehicles from peers.
## This isolated runner creates test drives inside Tokyo's port arena.
extends Node
const Server=preload("res://net/server.gd")
const Actor=Server.Actor
var server:=Server.new()
var assigned:={}
var count:=int(Server.Channel.option("peers","2"))
var peak_ms:=0.
var last:=0
var last_sample:=0
var total_cost:=0
var samples:=0

func _ready()->void:
	if not "--ephemeral" in OS.get_cmdline_user_args():
		push_error("Este ensaio exige um registro temporário")
		get_tree().quit(1)
		return
	add_child(server)

func _seat(p:Actor)->bool:
	# Keep the driving area clear of the curb lane and the ramp.
	var shop:Vector3=server.city.plan.addresses.dealer.pos
	p.walker.warp(shop+Vector3(2,.16,0))
	if p.try_board(true)!="":return false
	var i:=assigned.size()
	var ring:=i%10
	var radius:=23.+3.5*ring
	var angle:=TAU*floori(i/10.)/10.+.31*ring
	var center:=Vector3(235.,.507,229.)
	p.car.reposition(center+Vector3(cos(angle),0,sin(angle))*radius)
	p.car.rotation.y=-angle
	p.car.clutch=1.
	p.car.reset_physics_interpolation()
	assigned[p.uid]=radius
	server._receipt(p,-1,"event","")
	return true

func _physics_process(_dt:float)->void:
	if not server._open:return
	for p:Actor in server.by_peer.values():
		if p.account.base>=0 and not assigned.has(p.uid):_seat(p)
	if assigned.size()!=count:return
	var now:=Time.get_ticks_usec()
	if last:peak_ms=maxf(peak_ms,(now-last)*.001)
	last=now
	var mobile:=0
	var worst:=0.
	var collisions:=0
	for p:Actor in server.by_peer.values():
		var r:=Vector2(p.car.position.x-235.,p.car.position.z-229.).length()
		worst=maxf(worst,absf(r-assigned[p.uid]))
		if p.car.speed>1.:mobile+=1
		total_cost+=p.car.tick_us
		collisions+=p.car.damage.events
	samples+=1
	if now-last_sample>2000000:
		print("DRIVERS active=%d moving=%d max_error_m=%.2f damage_events=%d vehicle_us_per_tick=%.0f peak_interval_ms=%.2f"%[assigned.size(),mobile,worst,collisions,total_cost/float(samples),peak_ms])
		last_sample=now
		total_cost=0
		samples=0
		peak_ms=0.
