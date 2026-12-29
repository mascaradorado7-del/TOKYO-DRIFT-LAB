## Generate local ENet clients, with gameplay rendering only on separate
## graphical tests. Measure the data plane independently of GPU constraints.
extends SceneTree
const Client=preload("res://net/client.gd")
const Channel=Client.Channel
var count:=clampi(int(Channel.option("peers","2")),2,100)
var duration:=clampi(int(Channel.option("seconds","10")),3,7200)
var port:=int(Channel.option("port",str(Channel.PORT)))
var delay:=clampi(int(Channel.option("lag","0")),0,200)
var loss:=clampf(float(Channel.option("loss","0")),0.,.5)
const Driver=preload("res://tests/port_driver.gd")
var drivers:={}
var drive:="--drivers" in OS.get_cmdline_user_args()
var everyone:Array[Client]=[]
var start:=0
var connected_at:=0
var next_input:=0
var start_frames:=[]
var start_tick:=0
var synchronized:=0
var failure:=false
var totals:=0
var spin:=0
var notified:=false
var city_users:=0
var max_ping:=0
var peak_seen:=0
var start_received:=0
var start_sent:=0
var axes:=Client.INITIAL.duplicate()

func _initialize()->void:
	start=Time.get_ticks_msec()
	for i in count:
		var client:=Client.new()
		client.link.latency=delay
		client.link.loss=loss
		if client.start(port)!=OK:failure=true
		everyone.append(client)
		if drive:drivers[client]=Driver.new()
	print("LOAD clients=",count," duration=",duration," one_way_ms=",delay," simulated_loss=",loss)

func _physics_process(_dt:float)->bool:
	var now:=Time.get_ticks_msec()
	var ready:=0
	var seen:=0
	var sent:=0
	var received:=0
	var lost:=0
	for c in everyone:
		c.advance()
		if c.ready:
			if c.sequence==0:c.command("base","",ready%2)
			if drive:drivers[c].sample(c)
			if c.receipts.size()>0 and (not drive or drivers[c].entered>=0):ready+=1
			if c.server_pop>=count:seen+=1
			max_ping=maxi(max_ping,c.ping)
			if now>=next_input:
				axes[0]=.5*sin(spin*.08+ready)
				axes[1]=.7*cos(spin*.05+ready)
				if drive:
					c.move(drivers[c].controls if connected_at else Client.INITIAL)
				else:c.move(axes)
		sent+=c.link.sent
		received+=c.link.received
		lost+=c.link.lost
	if now>=next_input:
		spin+=1
		next_input=now+30
	if connected_at==0 and ready==count and seen==count:
		connected_at=now
		start_received=received
		start_sent=sent
		start_tick=everyone[0].last_tick
		for c in everyone:
			start_frames.append(c.count)
			if drive:
				drivers[c].awaiting_start=false
				drivers[c].packets=0
				drivers[c].entered=drivers[c].stamp
				drivers[c].controls=Client.INITIAL.duplicate()
		print("LOAD ready_ms=",connected_at-start," server_players=",everyone[0].server_pop)
	elif connected_at==0 and now-start>18000:
		print("FAIL connect timeout ",ready," ",seen)
		failure=true
	if connected_at and now-connected_at>=duration*1000:
		var last:=now-connected_at
		var avg:=0.
		var least:=INF
		for i in count:
			var link:=everyone[i]
			var hz:float=(link.count-start_frames[i])*1000./last
			least=minf(least,hz)
			avg+=hz/count
			if not link.ready or not link.receipts.size() or link.receipts[0][2]!="":failure=true
		var hz:float=(everyone[0].last_tick-start_tick)*1000./last
		print("LOAD elapsed_ms=%d recv_avg_hz=%.2f recv_min_hz=%.2f tick_hz=%.2f down_kBps=%.1f up_kBps=%.1f max_rtt_ms=%d dropped=%d peers=%d"%[last,avg,least,hz,(received-start_received)/float(last),(sent-start_sent)/float(last),max_ping,lost,ready])
		if drive:
			var min_cars:=INF
			var moved:=0
			var worst:=0.
			var min_moving:=1.
			var damage:=0
			for d:Driver in drivers.values():
				min_cars=minf(min_cars,d.packets*1000./last)
				if d.moved:moved+=1
				if d.damaged:damage+=1
				worst=maxf(worst,d.highest_error)
				min_moving=minf(min_moving,float(d.moving)/maxi(d.samples,1))
			print("LOAD vehicles=%d min_vehicle_hz=%.2f drivers_moving=%d min_motion=%.3f max_lane_error_m=%.2f damaged=%d"%[count,min_cars,moved,min_moving,worst,damage])
			if min_cars<8. or moved<count or min_moving<.85 or damage or worst>1.4:failure=true
		if ready!=count or seen!=count or least<8. or hz<108.:failure=true
		_finish()
	elif failure:_finish()
	return false

func _finish()->void:
	for c in everyone:c.leave()
	print("LOAD END ", "FAIL" if failure else "OK")
	quit(1 if failure else 0)
