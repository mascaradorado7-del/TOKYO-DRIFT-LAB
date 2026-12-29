## Physical reach, preview, cancellation and ownership at both Yokaze outlets.
extends "res://tests/gameplay_suite.gd"

func at(display:Vector3)->void:
	app.walker.warp(display+Vector3.UP*.05)
	await frames(14)

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	player=app.account
	await frames(3)
	app.action("start")
	var balance:=player.balance
	app.clock.seconds=11.*150.
	var place:Vector3
	for key in ["w1","clothes"]:
		place=app.city.plan.addresses[key].pos
		var preview:=0
		var valid:=0
		var seen:={}
		for side in [-1.,1.]:
			for z in [-3.,3.]:
				for column in 3:
					# Exact centre of each group of three hangers.
					var here:=place+Vector3(7.*side+(column-1)*1.8,0,z+1.49)
					await at(here)
					var item:=Tokyo.Boutique.key_at(side,z,column*3+1)
					var angle:=app.walker.rotation.y
					seen[item]=true
					app.action("use")
					if app.hud.page=="outfit" and app.walker.avatar.style.get("coat")==item and app.hud.chosen==item:
						preview+=1
					await frames(68)
					var look:Vector3=-app.walker.avatar.global_basis.z.normalized()
					var front:Vector3=app.walker.position.direction_to(app.camera.position)
					if app.camera.showcase=="outfit" and front.dot(look)>.73 and app.walker.rotation.y==angle:
						valid+=1
					app.action("cancel")
					app.action("close")
		check(preview==12 and seen.size()==3,"Prova da peça em cada seção "+key,[preview,seen.keys()])
		check(valid==12 and app.camera.showcase.is_empty() and absf(app.walker.avatar.rotation.y)<.01,"Câmera de frente e saída do provador "+key,valid)
		check(player.balance==balance and player.inventory.is_empty() and app.walker.avatar.style.is_empty(),"Cancelar mantém roupa e saldo "+key)
		await at(place+Vector3(0,0,8.37))
		check(app._available().is_empty(),"Sem atendimento da calçada "+key)
		await at(place+Vector3(0,5.5,0))
		check(app._available().is_empty(),"Sem atendimento pela cobertura "+key)
	await at(place+Vector3(7.,0,1.51))
	check("Wasabi" in app.prompt(),"Nome no comando de proximidade",app.prompt())
	app.action("use")
	app.clock.seconds=18.01*150.
	await frames(18)
	check(app.hud.page=="" and app.walker.avatar.style.is_empty() and player.balance==balance,"Fechamento desfaz a prova pendente")
	app.clock.seconds=7.5*150.
	await frames(29)
	app.action("use")
	app.action("purchase")
	check(player.equipped.get("coat")=="lime" and player.balance==balance-25000 and player.inventory==["lime"],"Aquisição confirmada na arara")
	app.action("use")
	app.action("equip:lime")
	check(player.inventory==["lime"] and player.balance==balance-25000 and app.walker.avatar.style.get("coat")=="lime","Vestir novamente sem segunda cobrança")
	await visit("home")
	app.action("wardrobe")
	app.action("equip:basic")
	app.action("use")
	app.action("wardrobe")
	app.action("equip:lime")
	check(player.inventory==["lime"] and player.equipped.get("coat")=="lime" and player.balance==balance-25000,"Reutilização pelo guarda-roupa em casa")
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
