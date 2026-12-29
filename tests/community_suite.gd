## Exercise the actual game phone through App.action and the displayed catalog.
## The server and client run identical Tokyo scenes in separate physics spaces.
extends "res://tests/network_suite.gd"
const App=preload("res://main.gd")
const Social=preload("res://net/social.gd")
var app:=App.new()
var destination:=""

func choose(id:String)->void:
	var found:=false
	for row in app.guide.options():
		if row[0]==id:found=true
	if not found:
		check(false,"Não disponível na página "+app.hud.page,id)
		return
	app.action(id)
	for i in 480:
		await frames(1)
		if not app.online.client.waiting:break
	await frames(4)

func shot(file:String)->void:
	if destination.is_empty() or DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(destination)
	app.hud.message_time=0.
	# The simulated bidder must still service ENet while rendering the HUD.
	for i in 7:
		await process_frame
		for peer:Client in clients:peer.advance()
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png(destination.path_join(file+".png"))==OK,"Captura "+file)

func run()->void:
	destination=Channel.option("shots","")
	path="user://qa-community-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	server._store_path=path
	server._port=suite_port
	var world:=SubViewport.new()
	world.own_world_3d=true
	world.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(world)
	world.add_child(server)
	if not server._open:
		check(false,"Porta local indisponível no ensaio")
		await done()
		return
	server.clock.seconds=21.6*150.
	server.clock.wet=.76
	server.clock.override=2
	await frames(3)
	app.join_city=true
	app.alias=""
	app.mp_port=suite_port
	root.add_child(app)
	var c:=app.online.client
	var b:=await connect_to_city()
	for i in 600:
		if c.ready:break
		await frames(1)
	check(c.ready and b.ready and app.hud.page=="create","Cliente visual conectado à cena do servidor")
	if not c.ready or not b.ready:
		await done()
		return
	await choose("female")
	await choose("start")
	await order(b,"base")
	await order(b,"privacy")
	var actor:Actor=server.accounts[c.uid]
	var other:Actor=server.accounts[b.uid]
	actor.walker.warp(Vector3(-34.15,.18,-129.9))
	other.walker.warp(Vector3(-32.50,.18,-129.5))
	app.camera.set_process(false)
	app.camera.position=Vector3(-31.9,1.58,-124.26)
	app.camera.look_at(Vector3(-31.4,1.15,-130.2))
	app.camera.fov=48
	if app.city.render:app.city.stream(actor.point(),true)
	await frames(65)
	app.action("phone")
	await choose("social")
	check(app.guide.title()=="Contatos" and app.account.privacy,"Celular e preferências iniciais")
	await choose("nearby")
	await choose("person:"+str(b.uid))
	await choose("invite")
	check(c.uid in b.contacts.incoming,"Convite pelo celular")
	await order(b,"accept","",c.uid)
	await frames(24)
	check(b.uid in app.account.contacts and b.uid in c.contacts.online,"Aceite atualizado no celular")
	await shot("contatos")
	await choose("person:"+str(b.uid))
	await choose("phrases")
	await choose("phrase:1")
	check(app.hud.page=="mail" and b.messages==[[c.uid,1,0]],"Mensagem entregue e visualizada")
	await order(b,"say","10",c.uid)
	await frames(22)
	check(app.guide.options()[0][1]==Social.WORDS[10],"Resposta aparece na conversa")
	await shot("mensagens")
	await choose("person:"+str(b.uid))
	await choose("ring")
	check(c.contacts.dialing==b.uid and b.contacts.caller==c.uid,"Chamada pelo celular")
	await order(b,"answer_call","",c.uid)
	await frames(22)
	check(app.guide.description().contains(str(b.uid)) and not app.online.voice.speaking,"Ligações preservam a escolha de áudio")
	await shot("ligacao")
	await choose("end_call")
	app.action("close")
	await choose("voice_info")
	await choose("voice")
	check(c.contacts.voice and not app.online.voice.speaking,"Voz ligada sem abrir a entrada de áudio")
	await choose("voice_info")
	await choose("voice")
	await choose("person:"+str(b.uid))
	await choose("moderate")
	await choose("report")
	check(b.uid in app.account.blocked and server.social.reports.size()==1,"Revisão confirmada na interface")
	app.sounds.shutdown()
	await process_frame
	await process_frame
	c.leave()
	app.queue_free()
	await done()
