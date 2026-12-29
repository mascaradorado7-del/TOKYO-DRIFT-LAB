## Fixed-price listings and private counteroffers. Home/title exclusivity and
## every transfer live on the server. No client-provided balance, UID or fee.
extends RefCounted
const Store=preload("res://economy/exchange_store.gd")
const Actor=preload("res://net/actor.gd")
const Account=Actor.Account
const OPS:=["property","publish","withdraw","purchase_lot","propose","approve","reject_bid","revoke_bid"]
const PAGE:=10
const BID_LIFE:=90.
const VENUES:=["dealer","house","mansion"]
var storage:Store
var accounts:Dictionary
var bids:={}
var serial:=0
var time:=0.
var _next_check:=0.
signal inform(uid:int,message:String,refresh:bool)

func _init(registry:Store.Registry,actors:Dictionary)->void:
	storage=Store.new(registry)
	accounts=actors

static func limits(kind:String)->Vector2i:
	match kind:
		"dealer":return Vector2i(Account.RESALE,1000000)
		"house":return Vector2i(500000,2500000)
		"mansion":return Vector2i(10000000,20000000)
	return Vector2i.ZERO

static func step(kind:String)->int:
	return 10000 if kind=="dealer" else 50000 if kind=="house" else 100000

static func good(vehicle:Dictionary)->bool:
	if vehicle.is_empty() or vehicle.held or vehicle.get("transit",false) or vehicle.debt>0:return false
	for value in vehicle.health.values():
		if not is_finite(float(value)) or value<.95:return false
	for value in vehicle.get("corners",[]):
		if value<.95:return false
	return true

func _account(uid:int)->Account:
	if accounts.has(uid):return accounts[uid].account
	return storage.registry.profile(uid,false)

func _copy(original:Account)->Account:
	var result:=Account.new(original.uid)
	result.restore(original.snapshot())
	result._fare=original._fare
	result.last_seq+=1
	return result

func _commit(state:Dictionary,owners:Array,copies:Array)->String:
	if not storage.commit(state,copies):
		return "Servidor requer recuperação" if storage.locked else "Falha de gravação • operação cancelada"
	for i in copies.size():
		owners[i].restore(copies[i].snapshot())
		if accounts.has(owners[i].uid):accounts[owners[i].uid].inventory_version+=1
	return ""

func _eligible(a:Actor)->bool:
	return a.client>0 and a.account.base>=0 and not a.driving and not a.passenger and not a.seated and a.trip_id<0

func _at(a:Actor,venue:String)->bool:
	return _eligible(a) and a.available().get("id","")==venue

func _allowed(a:Account,b:Account)->bool:
	return a.uid!=b.uid and not a.restrictions and not b.restrictions and not a.uid in b.blocked and not b.uid in a.blocked

func _home_listed(place:String)->bool:
	for lot in storage.book.stock.values():
		if lot.venue==place:return true
	return false

func furnishing_locked(place:String)->bool:
	return place!="home" and _home_listed(place)

func _initial(a:Actor,place:Dictionary,key:String)->String:
	if place.kind=="dealer" or place.id!=key or storage.book.owners.has(key):return "Imóvel indisponível"
	if a.account.restrictions:return "Regularize a conta"
	var owner:=_copy(a.account)
	var error:=owner._order("property",key,0,place,true)
	if error!="":return error
	var state:=storage.book.duplicate(true)
	state.owners[key]=a.uid
	return _commit(state,[a.account],[owner])

func _publish(a:Actor,place:Dictionary,key:String,price:int)->String:
	if a.account.restrictions:return "Regularize a conta"
	var bounds:=limits(place.kind)
	if price<bounds.x or price>bounds.y or price%step(place.kind)!=0:return "Preço fora da faixa autorizada"
	var owner:=_copy(a.account)
	var state:=storage.book.duplicate(true)
	var car:bool=place.kind=="dealer"
	var details:={}
	if car:
		if key!=owner.active or not a.car or a.trial or a.car.speed>.5 or a.car.position.distance_to(a.point())>8.:return "Leve o veículo ativo à exposição"
		var v:=owner.vehicle()
		if not good(v) or v.listing:return "Repare o veículo e regularize a situação"
		details={"model":Account.Fleet.civilian(v.get("model",Account.Fleet.STOCK)),"fuel":floori(v.fuel),"mods":v.mods.duplicate(true),"health":v.health.values().min() if not v.health.is_empty() else 1.}
		v.listing=true
		v.parked=Vector3.ZERO
		owner.active=""
	else:
		if place.id!=key or not key in owner.homes or state.owners.get(key)!=a.uid or _home_listed(key):return "Título indisponível"
		details={"furnished":owner.furniture.has(key)}
	state.serial+=1
	var id:="L%06d"%state.serial
	state.stock[id]={"id":id,"uid":a.uid,"key":key,"venue":place.id,"kind":place.kind,"price":price,"details":details,"title":Account.Fleet.title(details) if car else place.label}
	var result:=_commit(state,[a.account],[owner])
	if result.is_empty():
		if car:a.clear_car()
		a.message="Anúncio "+id+" publicado"
	return result

func _withdraw(a:Actor,lot:Dictionary)->String:
	if lot.uid!=a.uid:return "Anúncio indisponível"
	var state:=storage.book.duplicate(true)
	var seller:=_copy(a.account)
	if lot.kind=="dealer":
		if not seller.cars.has(lot.key) or not seller.cars[lot.key].listing:return "Verifique a propriedade"
		seller.cars[lot.key].listing=false
	state.stock.erase(lot.id)
	var result:=_commit(state,[a.account],[seller])
	if result.is_empty():
		_drop_bids(lot.id)
		a.message="Anúncio retirado • selecione o carro para retirar" if lot.kind=="dealer" else "Anúncio retirado"
	return result

func _drop_bids(id:String)->void:
	for token in bids.keys():
		if bids[token].lot==id:bids.erase(token)

func _sell(buyer:Actor,lot:Dictionary,price:int)->String:
	if not _at(buyer,lot.venue):return "Comprador fora do estabelecimento"
	var seller:=_account(lot.uid)
	if not seller or not _allowed(buyer.account,seller):return "Negociação indisponível"
	if price<limits(lot.kind).x or price>lot.price or not buyer.account._can_pay(price):return "Saldo ou preço inválido"
	if accounts.has(seller.uid):accounts[seller.uid].sync()
	buyer.sync()
	var state:=storage.book.duplicate(true)
	var src:=_copy(seller)
	var dst:=_copy(buyer.account)
	var key:String=lot.key
	var car:bool=lot.kind=="dealer"
	if car:
		if dst.cars.has(key) or not src.cars.has(key):return "Registro de veículo inválido"
		var vehicle:Dictionary=src.cars[key]
		if not good(vehicle) or not vehicle.listing or src.active==key:return "Exposição inválida"
		src.cars.erase(key)
		vehicle.listing=false
		vehicle.parked=Vector3.ZERO
		dst.cars[key]=vehicle
	else:
		if state.owners.get(key)!=seller.uid or key not in src.homes or key in dst.homes:return "Título indisponível"
		state.owners[key]=dst.uid
		src.homes.erase(key)
		if src.furniture.has(key):
			src.furniture.erase(key)
			dst.furniture[key]=true
		dst.homes.append(key)
	state.stock.erase(lot.id)
	src._entry(price,"Venda • "+lot.id+" • "+lot.title)
	dst._entry(-price,"Compra • "+lot.id+" • "+lot.title)
	var result:=_commit(state,[seller,buyer.account],[src,dst])
	if not result.is_empty():return result
	_drop_bids(lot.id)
	inform.emit(seller.uid,"Venda "+lot.id+" • "+Account.money(price),true)
	inform.emit(buyer.uid,"Compra "+lot.id+" • "+("Retire na loja" if car else lot.title),true)
	return ""

func _bid(a:Actor,lot:Dictionary,price:int)->String:
	if not accounts.has(lot.uid) or not _at(accounts[lot.uid],lot.venue):return "Vendedor fora do estabelecimento"
	if not _allowed(a.account,accounts[lot.uid].account):return "Negociação indisponível"
	if price<limits(lot.kind).x or price>=lot.price or price%step(lot.kind):return "Preço fora da faixa autorizada"
	if not a.account._can_pay(price):return "Saldo insuficiente"
	for item in bids.values():
		if item.lot==lot.id and item.buyer==a.uid:return "Já existe uma proposta"
	serial+=1
	var token:="P%06d"%serial
	bids[token]={"token":token,"lot":lot.id,"buyer":a.uid,"seller":lot.uid,"price":price,"expires":time+BID_LIFE}
	inform.emit(lot.uid,"Proposta em "+lot.id+" • consulte os anúncios",false)
	a.message="Proposta enviada • fique no local"
	return ""

func _resolve(a:Actor,op:String,token:String,price:int)->String:
	var bid:Dictionary=bids.get(token,{})
	if bid.is_empty() or bid.expires<=time or bid.price!=price:return "Proposta expirada"
	var lot:Dictionary=storage.book.stock.get(bid.lot,{})
	if lot.is_empty() or not _at(a,lot.venue):return "Anúncio indisponível"
	if op=="revoke_bid":
		if bid.buyer!=a.uid:return "Proposta indisponível"
		bids.erase(token)
		return ""
	if a.uid!=bid.seller:return "Proposta indisponível"
	if op=="reject_bid":
		bids.erase(token)
		inform.emit(bid.buyer,"Proposta recusada",false)
		return ""
	if not accounts.has(bid.buyer):return "Comprador ausente"
	return _sell(accounts[bid.buyer],lot,price)

func execute(a:Actor,op:String,item:String,amount:int)->String:
	if storage.locked:return "Operações bloqueadas"
	if not _eligible(a):return "Negocie a pé"
	var place:=a.available()
	if place.get("kind","") not in VENUES:return "Visite o estabelecimento"
	a.sync()
	match op:
		"property":return _initial(a,place,item)
		"publish":return _publish(a,place,item,amount)
		"approve","reject_bid","revoke_bid":return _resolve(a,op,item,amount)
	var lot:Dictionary=storage.book.stock.get(item,{})
	if lot.is_empty() or lot.venue!=place.id:return "Anúncio indisponível"
	match op:
		"withdraw":return _withdraw(a,lot)
		"purchase_lot":
			if amount!=lot.price:return "Preço divergente"
			return _sell(a,lot,amount)
		"propose":return _bid(a,lot,amount)
	return "Operação inválida"

func browse(a:Actor,page:int)->Dictionary:
	var venue:=a.available()
	if not _eligible(a) or venue.get("kind","") not in VENUES:return {}
	var all:=[]
	for lot in storage.book.stock.values():
		if lot.venue!=venue.id:continue
		var row:Dictionary=lot.duplicate(true)
		row.mine=row.uid==a.uid
		row.present=accounts.has(row.uid) and _at(accounts[row.uid],venue.id)
		row.erase("uid")
		row.erase("key")
		row.bids=[]
		for b in bids.values():
			if b.lot==lot.id and a.uid in [b.seller,b.buyer]:
				row.bids.append({"token":b.token,"price":b.price,"left":ceili(b.expires-time)})
		all.append(row)
	var total:=all.size()
	var number:=clampi(page,0,maxi(0,(total-1)/PAGE))
	return {"venue":venue.id,"taken":storage.book.owners.has(venue.id),"lots":all.slice(number*PAGE,(number+1)*PAGE),"page":number,"count":total,"pages":maxi(1,ceili(total/float(PAGE)))}

func on_leave(uid:int)->void:
	for token in bids.keys():
		var b:Dictionary=bids[token]
		if b.seller==uid or b.buyer==uid:bids.erase(token)

func advance(dt:float)->void:
	time+=dt
	if bids.is_empty() or time<_next_check:return
	_next_check=time+.25
	for token in bids.keys():
		var b:Dictionary=bids[token]
		var lot:Dictionary=storage.book.stock.get(b.lot,{})
		if b.expires<=time or lot.is_empty() or not accounts.has(b.buyer) or not accounts.has(b.seller) or not _at(accounts[b.buyer],lot.venue) or not _at(accounts[b.seller],lot.venue):
			bids.erase(token)
