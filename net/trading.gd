## In-world trading desk. Item identifiers and prices are rechecked before
## settlement by the authoritative server. The display copy has no contacts.
extends RefCounted
const Market=preload("res://economy/market.gd")
const Account=Market.Account
const Client=preload("res://net/client.gd")
const Vehicle=preload("res://physics/vehicle.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
const Parts=preload("res://vehicles/silvia_s15/equipment.gd")
const TITLES:={"board":"Anúncios locais","lot":"Inspeção","price":"Definir preço","review_sale":"Revisar negociação","offers":"Propostas","lot_parts":"Equipamentos"}
const TITLES_OP:={"purchase_lot":"Comprar","publish":"Anunciar","propose":"Enviar proposta","approve":"Aceitar proposta","reject_bid":"Recusar proposta","revoke_bid":"Retirar proposta","withdraw":"Retirar anúncio"}
var app
var c:Client
var lot:={}
var item:=""
var price:=0
var op:=""
var preview:Vehicle
var _saved_yaw:=0.
var _origin:=""
var _listing:=""

func _init(game,client:Client)->void:
	app=game
	c=client

func _kind()->String:
	return app.place.get("kind","")

func _is_car()->bool:
	return _kind()=="dealer"

func _limits()->Vector2i:
	var bounds:=Market.limits(_kind())
	if op=="propose":bounds.y=lot.price-Market.step(_kind())
	return bounds

func _title()->String:
	return "S15 Spec-R" if _is_car() else app.place.label

func description(page:String)->String:
	var d:=c.catalog
	match page:
		"board":
			return "%s   /   %d anúncio(s)   /   %d de %d\n%s"%[app.place.label,d.count,d.page+1,d.pages,"Selecione um veículo para inspecionar." if _is_car() else "Negocie a casa neste endereço."]
		"lot":
			var info:String=lot.title+"    /    "+Account.money(lot.price)
			if _is_car():
				var specs:Dictionary=lot.details
				info+="\nCondição mínima  %d%%   /   %.2f L"%[int(specs.health*100),specs.fuel*.01]
				var options:=[]
				for part in specs.mods.values():options.append(Account.SERVICES[part][0])
				info+="\n"+("Acabamento original" if options.is_empty() else "   •   ".join(options.slice(0,2)))
				if options.size()>2:info+="\nMais %d peça(s) • consulte os detalhes"%(options.size()-2)
			else:info+="\nCom mobília" if lot.details.furnished else "\nSem mobília"
			return info+"\n"+("Seu anúncio" if lot.mine else "Vendedor no local" if lot.present else "Venda direta disponível")
		"offers":return "Propostas válidas por até 90 s.\nAs duas partes devem ficar no local."
		"price":
			var bounds:=_limits()
			return _title()+"    /    "+TITLES_OP[op]+"\n"+Account.money(bounds.x)+"  a  "+Account.money(bounds.y)+"\nPreço escolhido    "+Account.money(price)
		"review_sale":
			var text:String=TITLES_OP[op]+"    /    "+_title()+"\n"+Account.money(price)
			if op=="publish":text+="\nO bem ficará reservado para venda."
			elif op=="propose":text+="\nSe aceita, a proposta conclui a compra.\nSair do local cancela a oferta."
			elif op in ["approve","purchase_lot"]:text+="\nA confirmação transfere o bem e o valor."
			return text
		"lot_parts":return "Peças e acabamentos registrados"
	return ""

func options(page:String)->Array:
	var rows:=[]
	var data:=c.catalog
	match page:
		"board":
			var owned:bool=app.place.id in app.account.homes
			if _is_car() and not app.loan:rows.append(["price_car","Anunciar o S15 ativo","Vender"])
			elif not _is_car() and owned and data.count==0:rows.append(["price_car","Anunciar imóvel","Vender"])
			elif not _is_car() and not data.taken:rows.append(["property","Comprar residência",Account.money(app.place.price*100)])
			for row in data.lots:
				rows.append(["lot:"+row.id,("Meu • " if row.mine else "")+row.id+"  /  "+row.title,Account.money(row.price)])
			if data.pages>1:
				rows.append(["page_lots:"+str(posmod(data.page-1,data.pages)),"Lotes anteriores","‹"])
				rows.append(["page_lots:"+str(posmod(data.page+1,data.pages)),"Próximos lotes","›"])
			rows.append(["page_lots:"+str(data.page),"Atualizar anúncios",str(data.count)])
			rows.append(["close","Voltar",""])
		"lot":
			if lot.mine:
				rows.append(["offers","Ver propostas",str(lot.bids.size())])
				rows.append(["review:withdraw","Retirar anúncio",""])
			else:
				rows.append(["review:purchase_lot","Comprar",Account.money(lot.price),true])
				if lot.bids.size():rows.append(["offers","Minha proposta",Account.money(lot.bids[0].price)])
				elif lot.present and lot.price>Market.limits(_kind()).x:rows.append(["make_bid","Propor outro valor","90 s"])
			if _is_car() and lot.details.mods.size():rows.append(["lot_parts","Peças instaladas",str(lot.details.mods.size())])
			rows.append(["page_lots:"+str(data.page),"Atualizar",""])
			rows.append(["close","Voltar",""])
		"lot_parts":
			for value in lot.details.mods.values():rows.append(["history",Account.SERVICES[value][0],"Instalada"])
			rows.append(["close","Voltar",""])
		"offers":
			for bid in lot.bids:
				var suffix:String=":"+bid.token
				if lot.mine:
					rows.append(["approve"+suffix,"Aceitar • "+bid.token,Account.money(bid.price)])
					rows.append(["reject_bid"+suffix,"Recusar • "+bid.token,""])
				else:rows.append(["revoke_bid"+suffix,"Retirar proposta",Account.money(bid.price)])
			rows.append(["page_lots:"+str(data.page),"Atualizar",""])
			rows.append(["close","Voltar",""])
		"price":
			var unit:=Market.step(_kind())
			rows=[["adjust:1","Aumentar","+ "+Account.money(unit)],["adjust:-1","Reduzir","− "+Account.money(unit)],["adjust:10","Aumentar mais","+ "+Account.money(unit*10)],["adjust:-10","Reduzir mais","− "+Account.money(unit*10)],["price_review","Revisar",Account.money(price),true],["close","Cancelar",""]]
		"review_sale":return [["settle","Confirmar","",true],["close","Cancelar",""]]
	return rows

func _display()->void:
	if not _is_car() or preview:return
	# A separate exhibition stand. No collider, input, forces or ownership.
	preview=Vehicle.new()
	preview.position=app.place.pos+Vector3(-7.7,.51,-1.4)
	preview.rotation.y=PI*.88
	preview.freeze=true
	app.add_child(preview)
	preview.collision_mask=0
	preview.collision_layer=0
	preview.power.running=false
	preview.power.rpm=0
	for w in preview.wheels:
		w.compression=Vehicle.S.FREE_DROP+Vehicle.S.RADIUS-Vehicle.S.CG
		w.touching=true
		w.contact_point=Vector3.ZERO
	var skin:=Rig.new()
	skin.quality=app.hud.budget
	preview.add_child(skin)
	var parts:=Parts.new()
	preview.add_child(parts)
	parts.attach(preview,skin)
	parts.cosmetic(lot.details.mods)
	var key:=OmniLight3D.new()
	key.position=Vector3(-1.6,3.7,-1.5)
	key.omni_range=8.5
	key.light_energy=6.
	key.shadow_enabled=false
	key.visible=app.hud.quality!=app.hud.SMOOTH
	key.light_color=Color("e3f5ff")
	preview.add_child(key)
	_saved_yaw=app.camera.yaw
	app.camera.follow(preview,false)
	app.camera.showcase="lot"

func discard()->void:
	if not is_instance_valid(preview):return
	if app.camera.subject==preview:
		app.camera.follow(app.walker,true)
		app.camera.yaw=_saved_yaw
	preview.queue_free()
	preview=null

func _review(verb:String,key:String,amount:int)->void:
	_origin=app.hud.page
	op=verb
	item=key
	price=amount
	app._page("review_sale")

func _back()->void:
	match app.hud.page:
		"review_sale":app._page(_origin)
		"price":app._page("lot" if op=="propose" else "board")
		"offers","lot_parts":app._page("lot")
		"lot":app._page("board")
		_:app._page(_kind())

func handle(verb:String,arg:String)->bool:
	var page:String=app.hud.page
	if verb in ["close","menu","phone","cancel"] and page in TITLES:
		_back()
		return true
	match verb:
		"listings","page_lots":
			_listing=lot.get("id","") if verb=="page_lots" and page not in ["board","dealer","house","mansion"] else ""
			app.online.request("listings","",int(arg) if arg!="" else 0)
		"lot":
			for row in c.catalog.lots:
				if row.id==arg:
					lot=row
					app._page("lot")
					_display()
					break
		"lot_parts","offers":app._page(verb)
		"price_car","make_bid":
			op="publish" if verb=="price_car" else "propose"
			item=lot.id if op=="propose" else app.account.active if _is_car() else app.place.id
			var bounds:=_limits()
			price=bounds.y if op=="propose" else 800000 if _is_car() else int(app.place.price)*100
			price=clampi(price,bounds.x,bounds.y)
			app._page("price")
		"adjust":
			var bounds:=_limits()
			price=clampi(price+int(arg)*Market.step(_kind()),bounds.x,bounds.y)
			app.hud.queue_redraw()
		"price_review":_review(op,item,price)
		"review":_review(arg,lot.id,lot.price)
		"approve","reject_bid","revoke_bid":
			for b in lot.bids:
				if b.token==arg:_review(verb,arg,b.price)
		"settle":
			if page=="review_sale":app.online.request(op,item,price)
		_:return false
	return true

func result(verb:String,error:String)->bool:
	if verb!="listings":return false
	if error!="":app.hud.notice(error)
	elif app.place.get("id","")==c.catalog.venue:
		app._page("board")
		if _listing!="":handle("lot",_listing)
	return true
