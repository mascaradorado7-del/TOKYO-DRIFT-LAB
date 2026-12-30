## All currency is stored as integer centavos. Fuel is measured in centilitres.
## The caller supplies authoritative world observations, never client prices.
extends RefCounted
const Plan=preload("res://maps/tokyo/plan.gd")
const Fleet=preload("res://vehicles/fleet.gd")
const START:=100000
const TANK:=6300
const PER_CL:=5
const CAR_PRICE:=900000
const RESALE:=640000
const SERVICES:={
	"paint":["Azul • metálico",21000,"Pintura perolada azul. Sem ganho mecânico."],
	"matte":["Grafite • fosco",19500,"Menor brilho. Substitui o acabamento anterior."],
	"red":["Carmim • verniz",25000,"Vermelho com verniz. Substitui a cor anterior."],
	"white":["Branco • perolado",12000,"Pintura branca de brilho perolado."],
	"rain":["Pneu de chuva",36500,"+12% de aderência na chuva, −5% no seco."],
	"sport":["Pneu esportivo",44000,"+7% de aderência no seco, −16% no molhado."],
	"road":["Pneu de rua",18000,"Volta ao composto original."],
	"ecu":["Mapa de motor",74000,"+6% de torque em carga. Maior consumo."],
	"spring":["Suspensão firme",39000,"+14% de rigidez. Menor absorção em piso irregular."],
	"brakes":["Freios reforçados",42000,"+10% de torque de freio. Maior risco de bloqueio."],
	"aero":["Defletor frontal",33000,"Apoio em alta velocidade. Mais arrasto."],
	"rims":["Rodas • bronze",17500,"Acabamento das rodas de 16 polegadas."],
	"light":["Faróis • gelo",14000,"Luz azulada. Mesma potência."],
	"seat":["Bancos • bordô",24000,"Revestimento interno, sem ganho mecânico."] }
const CLOTHES:={
	"gala":["Conjunto • Gala",79000,"16171d"],
	"metro":["Conjunto • Metrô",87000,"272933"],
	"oni":["Máscara • Oni",52000,"943821"],
	"cobalt":["Jaqueta • Cobalto",18000,"355bea"],
	"sakura":["Moletom • Sakura",22000,"ce4473"],
	"lime":["Jaqueta • Wasabi",25000,"a1c336"],
	"ember":["Tênis • Fogo",10000,"ff5632"],
	"mask":["Máscara • Sorriso",46000,"f4eee7"],
	"night":["Luvas • Noite",10000,"172134"],
	"trousers":["Calça • Índigo",16500,"303e74"],
	"hair":["Cabelo • Cobre",12000,"9e4b2e"],
	"helmet":["Capacete • Kai",38000,"136778"],
	"cap":["Boné • Gelo",11000,"a6f2ea"]}
const SLOT:={"gala":"outfit","metro":"outfit","oni":"mask","cobalt":"coat","sakura":"coat","lime":"coat","mask":"mask","ember":"shoes","night":"gloves","trousers":"legs","hair":"hair","helmet":"hat","cap":"hat"}
const JOBS:={
	"fashion":["Atendente de moda","clothes",["Organize a arara","Atenda o cliente","Embale a peça"]],
	"sales":["Consultor de veículos","dealer",["Confira o estoque","Apresente o carro","Registre a visita"]],
	"waste":["Coleta seletiva","park",["waste","plaza","yard"]],
	"service":["Serviço comunitário","depot",["depot","garage","depot"]],
	"officer":["Agente de trânsito","police",["k1","k2","k4","k3"]]}
const DAMAGE:={"body":55000,"engine":97000,"glass":12500,"radiator":19500,"suspension":39000,"brakes":19000,"gearbox":48000,"rubber":24000}
var uid:=0
var balance:=START
var base:=-1
var inventory:=[]
var equipped:={}
var homes:=["home"]
var furniture:={}
var cars:={}
var active:=""
var serial:=0
var fines:=0
var restrictions:=false
var history:=[]
var incidents:=[]
var work:=""
var task:=0
var work_time:=0.
var unpaid:=0.
var stamps:=0
var record:=0
var licensed:=false
var elapsed:=0.
var last_seq:=0
var position:=Vector3.ZERO
var contacts:=[]
var blocked:=[]
var muted:=[]
var privacy:=true
var controls:={}
var _file:=""
var _temp:=0.
var _rate_limit:=0.
var _last_action:=""
var _last_point:=Vector3.ZERO
var _pending_reward:=0
var _fare:=0
const FIELDS:=["uid","balance","base","inventory","equipped","homes","furniture","cars","active","serial","fines","restrictions","history","incidents","work","task","work_time","unpaid","stamps","record","licensed","elapsed","last_seq","position","contacts","blocked","muted","privacy","controls"]

## Apply the same compatibility rules for the fitting mirror, account and server.
static func fitting(current:Dictionary,item:String)->Dictionary:
	var result:=current.duplicate()
	if not SLOT.has(item):return result
	var slot:String=SLOT[item]
	if slot=="outfit":
		for covered in ["coat","legs","shoes"]:result.erase(covered)
	elif slot in ["coat","legs","shoes"]:result.erase("outfit")
	if slot=="mask":result.erase("hat")
	elif slot=="hat":result.erase("mask")
	result[slot]=item
	return result

static func money(value:int)->String:
	return "F$ %d,%02d"%[value/100,absi(value)%100]

static func new_car(model:=Fleet.STOCK)->Dictionary:
	return {"model":Fleet.civilian(model),"fuel":3150,"mods":{},"health":{},"held":false,"listing":false,"parked":Vector3.ZERO,"yaw":0.0,"debt":0}

func vehicle()->Dictionary:
	return cars.get(active,{})

func _init(id:=0,path:="")->void:
	uid=id
	_file=path

func snapshot()->Dictionary:
	var data:={"version":1}
	for field in FIELDS:data[field]=get(field)
	return data.duplicate(true)

func restore(data:Dictionary)->bool:
	if data.get("version")!=1 or data.get("uid")!=uid or data.get("balance",-1)<0:return false
	for field in FIELDS:
		if data.has(field):set(field,data[field])
	return true

func load_save()->bool:
	if _file.is_empty():return false
	for path in [_file,_file+".old"]:
		if not FileAccess.file_exists(path):continue
		var file:=FileAccess.open(path,FileAccess.READ)
		if not file:continue
		var data=file.get_var(false)
		file.close()
		if data is Dictionary and restore(data):return true
	return false

func save()->bool:
	if _file.is_empty():return true
	var writer:=FileAccess.open(_file+".new",FileAccess.WRITE)
	if not writer:return false
	writer.store_var(snapshot(),false)
	writer.flush()
	var good:=writer.get_error()==OK
	writer.close()
	if not good:return false
	if FileAccess.file_exists(_file) and DirAccess.rename_absolute(_file,_file+".old")!=OK:return false
	return DirAccess.rename_absolute(_file+".new",_file)==OK

func _entry(delta:int,reason:String)->void:
	assert(balance+delta>=0)
	balance+=delta
	history.append({"at":int(elapsed),"seq":last_seq,"value":delta,"reason":reason,"balance":balance})

func fine(cost:int,reason:String,serious:=false)->void:
	if cost<=0:return
	incidents.append({"reason":reason,"at":int(elapsed),"cost":cost,"review":serious})
	fines+=cost
	restrictions=restrictions or serious
	save()

func repair_price(part:String)->int:
	if not DAMAGE.has(part) or not cars.has(active):return 0
	var damage:Dictionary=cars[active].health
	var value:float=damage.get(part,1.)
	return ceili(clampf(1.-value,0,1)*DAMAGE[part])

func quote(part:String)->int:
	if part=="all":
		var amount:=0
		for code in DAMAGE:amount+=repair_price(code)
		return amount
	return repair_price(part)

func reserve_fare(from:Vector3,to:Vector3)->bool:
	if _fare>0:return false
	var fare:=1000 if Plan.sector(from)==Plan.sector(to) else 2000
	if fare>balance:return false
	_fare=fare
	return true

func end_ride(arrived:bool)->bool:
	if _fare==0:return false
	if arrived:_entry(-_fare,"Táxi")
	_fare=0
	return save()

func _can_pay(cost:int)->bool:
	return cost>=0 and balance-_fare>=cost

func earn_drift(points:int)->bool:
	if points<=record:return false
	var old:=record
	record=points
	if old<500 and points>=500:
		_entry(15000,"Primeiro circuito • 500 pontos")
		save()
		return true
	save()
	return false

func tick(dt:float,working:bool)->void:
	elapsed+=dt
	if not work.is_empty() and working and _rate_limit>0:
		var used:=minf(dt,_rate_limit)
		work_time+=used
		unpaid+=used
	_rate_limit=maxf(0,_rate_limit-dt)
	# At most one task interval can accrue between physical interactions.

func job_target()->String:
	if not JOBS.has(work):return ""
	var steps:Array=JOBS[work][2]
	return steps[task%steps.size()]

func perform(place:Dictionary,at:Vector3)->String:
	if not JOBS.has(work):return "Escolha um trabalho"
	if work in ["fashion","sales"]:
		if place.get("kind")!=JOBS[work][1]:return "Vá até o estabelecimento"
		if at.distance_to(_last_point)<2.:return "Vá à próxima estação"
	elif place.get("id")!=job_target():return "Siga o GPS do trabalho"
	var income:=floori(unpaid*300000./3600.)
	if income>0:
		_entry(income,JOBS[work][0])
		unpaid-=income*3600./300000.
	_last_point=at
	_rate_limit=120. if work in ["waste","service","officer"] else 35.
	task+=1
	stamps+=1
	save()
	return "Etapa %d  •  %s"%[task,money(income)]

## A monotonically increasing request number prevents re-executing an operation
## after a timeout. Place and time come only from the simulated player and sky.
func order(seq:int,op:String,item:String,amount:int,place:Dictionary,is_open:bool)->String:
	if seq!=last_seq+1:return "Operação fora de ordem"
	var old:=snapshot()
	last_seq=seq
	var reason:=_order(op,item,amount,place,is_open)
	if reason!="":
		restore(old)
		return reason
	if not save():
		restore(old)
		return "Erro ao salvar"
	return ""

func _order(op:String,item:String,amount:int,place:Dictionary,is_open:bool)->String:
	var kind:String=place.get("kind","")
	var id:String=place.get("id","")
	var v:=vehicle()
	var usable:bool=not v.is_empty() and not v.held and not v.listing
	var cost:=0
	var reason:=op+" "+item
	match op:
		"base":
			if base!=-1 or amount not in [0,1]:return "Personagem já escolhido"
			base=amount
		"buy":
			if kind!="dealer" or restrictions:return "Compra indisponível"
			if item not in Fleet.CIVIL:return "Veículo não cadastrado"
			cost=CAR_PRICE
			serial+=1
			active="%d-%d"%[uid,serial]
			cars[active]=new_car(item)
		"sell":
			if kind!="dealer" or not usable or item!=active:return "Venda inválida"
			for h in v.health.values():
				if h<.95:return "Repare o veículo"
			cars.erase(active)
			active=""
			for key in cars:
				if not cars[key].get("listing",false):
					active=key
					break
			_entry(RESALE,reason)
			return ""
		"select":
			if kind!="dealer" or not cars.has(item) or cars[item].held or cars[item].listing:return "Veículo indisponível"
			active=item
		"fuel":
			if kind!="fuel" or not usable:return "Leve seu veículo ao posto"
			if amount<=0 or amount>TANK-int(v.fuel):return "Volume inválido"
			cost=amount*PER_CL
			v.fuel+=amount
			reason="Abastecimento %.2f L"%(amount*.01)
		"mod":
			if kind!="garage" or not usable or not SERVICES.has(item):return "Peça incompatível"
			var slot:=item
			if item in ["rain","sport","road"]:slot="tire"
			if item in ["red","paint","white","matte"]:slot="paint"
			if v.mods.get(slot)==item:return "Peça já instalada"
			v.mods[slot]=item
			cost=SERVICES[item][1]
		"repair":
			if kind!="garage" or not usable:return "Visite uma oficina"
			cost=quote(item)
			if cost<=0:return "Sem dano a reparar"
			if item=="all":v.health.clear()
			else:v.health.erase(item)
		"clothes":
			if kind!="clothes" or not is_open or restrictions:return "Compra indisponível"
			if not CLOTHES.has(item) or item in inventory:return "Peça indisponível"
			cost=CLOTHES[item][1]
			inventory.append(item)
			equipped=fitting(equipped,item)
		"equip":
			if id not in homes and (kind!="clothes" or not is_open):return "Visite sua casa ou a loja"
			if item=="basic":equipped.clear()
			elif inventory.has(item) and SLOT.has(item):equipped=fitting(equipped,item)
			else:return "Peça não adquirida"
		"property":
			if kind not in ["house","mansion"] or id in homes or item!=id:return "Imóvel indisponível"
			cost=int(place.price)*100
			homes.append(id)
		"furnish":
			if id not in homes or furniture.has(id):return "Imóvel indisponível"
			furniture[id]=true
			cost=14000
		"job":
			if item!="" and not JOBS.has(item):return "Trabalho desconhecido"
			if item=="officer" and not licensed:return "Exame de habilitação necessário"
			if work!=item:
				work=item
				task=0
				_rate_limit=0
				_last_point=Vector3.ZERO
		"pay":
			if kind!="police" or fines==0:return "Nenhuma cobrança acessível"
			cost=fines
			fines=0
			restrictions=false
		"recover":
			if v.get("transit",false):return "Guincho em deslocamento"
			if kind!="depot" or not v.get("held",false) or fines>0:return "Verifique as pendências"
			cost=v.debt
			v.held=false
			v.debt=0
			v.parked=place.pos+Vector3.UP*.52
		_:return "Operação não permitida"
	if not _can_pay(cost):return "Saldo insuficiente"
	if cost>0:_entry(-cost,reason)
	return ""
