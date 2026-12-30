## All probes use the playable city, its two boutiques and its test-drive route.
extends "res://tests/gameplay_suite.gd"
const Human=preload("res://characters/avatar.gd")

func _clearance(who:Human)->float:
	var near:=INF
	for k in 2:
		var ix:int=who.joints["Foot"+str(k)]
		var foot:=who.skeleton.get_bone_global_pose(ix)
		for z in [-.207,.09]:
			near=minf(near,(foot*Vector3(0.,-.087,z)).y)
	return near

func _poses(who:Human)->void:
	var ref:=who.skeleton
	check(ref and ref.get_bone_count()==15 and who.joints.has("Hand1"),"Esqueleto HUMAN compartilhado")
	var gap:=0.
	var arc:=0.
	for step in 300:
		who.pose(1./60.,1.82 if step<150 else 4.74)
		ref.force_update_all_bone_transforms()
		gap=maxf(gap,absf(_clearance(who)))
		arc=maxf(arc,absf(ref.get_bone_pose_rotation(who.joints.Shin1).x))
	check(gap<.006 and arc>.5,"Sola de apoio em caminhada e corrida, desvio máximo em metros",gap)
	for item in ["gala","metro","sakura","oni","mask","helmet","night","cap"]:
		who.dress(who.build,Account.fitting(who.style,item))
		who.pose(.12,1.7)
		var ok:=ref==who.skeleton
		if item in ["gala","metro"]:
			var cloth:=ref.get_node_or_null(item.capitalize()) as MeshInstance3D
			ok=ok and cloth and not ref.get_node("Basics").visible and cloth.skin.get_bind_count()==15 and cloth.get_node(cloth.skeleton)==ref
		elif item in ["mask","oni"]:
			ok=ok and who.style.mask==item and who._head.has_node("Mask") and who._head.bone_name=="Head"
		elif item in ["helmet","cap"]:
			ok=ok and not who._head.has_node("Mask") and not who.style.has("mask")
		elif item=="sakura":
			ok=ok and ref.get_node("Basics").visible and not ref.has_node("Metro")
		check(ok,"Peça articulada na mesma base "+str(who.build)+" • "+item)
	who.carrying=true
	who.pose(.08,.98)
	check(who.bag.visible and who.bag.get_parent().bone_name=="Hand1","Sacola segue a mão")
	who.carrying=false
	who.seated=true
	who.pose(.2,0.)
	check(not who.bag.visible and ref.get_bone_pose_position(who.joints.Hips).y<.6,"Postura no banco")
	who.seated=false

func run()->void:
	app=Tokyo.new()
	app.temporary=true
	root.add_child(app)
	player=app.account
	await frames(3)
	app.action("female")
	app.action("start")
	app.clock.seconds=12.*150.
	var actor:=app.walker.avatar
	check(player.base==1 and actor.build==1,"Escolha inicial")
	for base in 2:
		actor.dress(base,{})
		_poses(actor)
	actor.dress(player.base,{})
	for id in ["clothes","w1"]:
		var shop:Dictionary=app.city.plan.addresses[id]
		for item in Tokyo.Boutique.COUNTER:
			app.walker.warp(shop.pos+Vector3(Tokyo.Boutique.COUNTER[item],.08,-3.72))
			await frames(18)
			app.action("use")
			check(app.hud.page=="outfit" and app.hud.chosen==item and actor.style.get(Account.SLOT[item])==item,"Balcão de "+id+" • "+item,app.hud.page)
			app.action("cancel")
			check(actor.style.is_empty() and player.inventory.is_empty() and player.balance==100000,"Cancelar não cobra e restaura o modelo")
			app.action("close")
	await visit("clothes")
	app.action("fit:metro")
	app.action("purchase")
	check(player.equipped=={"outfit":"metro"} and player.balance==13000 and actor.skeleton.has_node("Metro"),"Conjunto visto e comprado")
	await visit("dealer")
	app.action("test")
	await frames(80)
	var driver:=app.rig.occupant
	check(driver and driver.visible and driver.driving and driver.build==player.base and driver.style==player.equipped and not app.walker.visible,"Condutora no banco com o conjunto da loja")
	if driver:
		var head:=driver.transform*driver.skeleton.get_bone_global_pose(driver.joints.Head).origin
		check(head.x>.28 and head.y<1.14 and head.y>.81 and absf(head.z)<.4,"Cabeça dentro do habitáculo",head)
		check(driver.find_children("*","CollisionObject3D",true,false).is_empty(),"Sem massa ou colisores extras")
		var hand:=driver.skeleton.get_bone_pose_rotation(driver.joints.Arm1)
		driver.steering=.6
		driver.pose(.05,0.)
		check(not hand.is_equal_approx(driver.skeleton.get_bone_pose_rotation(driver.joints.Arm1)),"Braços acompanham o esterço")
		app.rig.show_cutaway(true)
		check(not driver.visible,"Inspeção sem condutor")
		app.rig.show_cutaway(false)
	app.action("vehicle")
	await frames(22)
	check(app.walker.visible and driver and not driver.visible and actor.style==player.equipped,"Saída devolve a única representação a pé")
	var crowd:=app.crowd
	crowd.graphics=true
	var p:Tokyo.Crowd.Resident=crowd.residents[3]
	crowd._allocate(p)
	var shared:=p.avatar
	check(shared and shared.style.get("outfit")=="gala" and shared.skeleton!=actor.skeleton,"Morador com traje e pose independente")
	crowd._release(p)
	p=crowd.residents[2]
	crowd._allocate(p)
	check(shared==p.avatar and p.avatar.build==0 and p.avatar.style.is_empty() and p.avatar.skeleton.get_node("Basics").visible,"Reuso sem roupa ou máscara residual")
	app.free()
	await process_frame
	print("%d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)
