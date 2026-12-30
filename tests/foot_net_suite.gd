## Two clients issue the same compact, redundant jump input used by mobile.
extends "res://tests/network_suite.gd"

func run()->void:
	path="user://qa-foot-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	root.add_child(server)
	await frames(3)
	var a:=await connect_to_city()
	var b:=await connect_to_city()
	check(a.ready and b.ready,"Conexões")
	if not a.ready or not b.ready:
		await done()
		return
	await order(a,"base","",1)
	await order(b,"base")
	var actor:Actor=server.accounts[a.uid]
	var other:Actor=server.accounts[b.uid]
	actor.walker.warp(Vector3(209,.04,264))
	other.walker.warp(Vector3(212,.04,264))
	await frames(50)
	var seen:=0.
	var apex:=0.
	var count:=0
	var prev:=0.
	for i in 85:
		a.move(PackedFloat32Array([0.,-.78,0.,3. if i<56 else 1.,0,0,0,0,1,0,0,1]))
		await frames(4)
		var h:=actor.walker.global_position.y
		apex=maxf(apex,h)
		if h>.3 and prev<=.3:count+=1
		prev=h
		for k in range(0,b.avatars.size(),9):
			if b.avatars[k]==a.uid:seen=maxf(seen,b.avatars[k+2])
	check(count==1 and apex>.85 and apex<1. and seen>.78,"Um único salto mesmo mantendo o bit, visível no outro cliente",[count,apex,seen])
	check(actor.walker.is_on_floor() and actor.walker.stride>3.5 and actor.walker.position.z<256.,"Pouso com a corrida mantida")
	for i in 14:
		a.move(PackedFloat32Array([0.,0.,0.,2. if i<4 else 0.,0,0,0,0,1,0,0,1]))
		await frames(4)
	check(actor.walker.position.y>.68 and not actor.walker.running,"Segundo impulso permitido após soltar")
	await done()
