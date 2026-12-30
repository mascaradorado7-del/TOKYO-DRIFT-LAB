## Presentation only. Prices and access checks live in the domain service.
extends RefCounted
const Fleet=preload("res://vehicles/fleet.gd")
const A=preload("res://economy/account.gd")
var app
var h
var p:A

func _init(game)->void:
	app=game
	h=app.hud
	p=app.account

func title()->String:
	if app.online and h.page in app.online.Trading.TITLES:return app.online.Trading.TITLES[h.page]
	if app.online and h.page in app.online.Phone.TITLES:return app.online.Phone.TITLES[h.page]
	var titles={"joining":"Entrando em Tóquio","disconnected":"Conexão interrompida","create":"Quem chega a Aoba?","phone":"Celular","balance":"Extrato Fury","assets":"Meus bens","jobs":"Trabalhos","gps":"GPS  /  Tóquio","help":"Controles","settings":"Configurações","wardrobe":"Guarda-roupa","repairs":"Inspeção técnica","parts":"Peças • "+Fleet.title(p.vehicle()),"confirm":"Confirmar operação","outfit":"Provador","fuel":"Kaihara • "+Fleet.title(p.vehicle()),"vehicle":"Veículos registrados","exam":"Candidatura • trânsito","hud":"Controles de toque"}
	return titles.get(h.page,app.place.get("label","Cidade"))

func settings(category:int)->Array:
	var d=app.driver
	match category:
		0:
			var rows:=[["quality","Qualidade",h.QUALITY_NAMES[h.quality]],["damage","Destruição visual",["Mecânica","Deformação","Completa"][h.destruction]]]
			if h.quality!=h.SMOOTH:
				rows.append(["shadow","Sombras",on(app.city.sun and app.city.sun.shadow_enabled)])
				rows.append(["glow","Brilho neon",on(app.city.environment.glow_enabled)])
			return rows
		1:return [["mute","Som",on(h.sound)],["louder","Volume +","%d%%"%roundi(app.volume*100)],["quieter","Volume −",""],["maxvol","Restaurar","100%"],["skid_level","Derrapagem","%d%%"%roundi(app.sounds.skid_volume*100)]]
		2:return [["auto","Troca automática",on(d.automatic)],["assist","Embreagem assistida",on(d.assist)],["abs","ABS",on(app.car.abs_enabled)],["tc","Controle de tração",on(d.tc)],["touch","Botões de toque",on(d.touch)],["layout_edit","Editar botões","Toque"],["help","Comandos","Teclado e gamepad"]]
		3:return [["telemetry","Telemetria veicular",on(h.telemetry)],["detail","Página", "Tração" if h.detail else "Suspensão"],["minimal","HUD mínimo",on(h.minimal)]]
		4:return [["sens","Sensibilidade","%.2f"%app.camera.sensitivity],["zoomdist","Distância adicional","%.1f m"%app.camera.offset],["camera","Visão externa",app.camera.NAMES[app.camera.mode]]]
		5:return [["status","Sessão",app.network_label()]]
		6:return [["minimal","Menos informações",on(h.minimal)],["assist","Embreagem assistida",on(d.assist)],["tc","Controle de tração",on(d.tc)]]
		7:
			if app.online:return [["privacy","Convites próximos",on(not p.privacy)],["social","Contatos e bloqueios","UID"],["voice_info","Voz local","Permissões"]]
			return [["status","Perfil local","Offline"],["status","Voz e mensagens","Desativadas"]]
	return []

func on(b:bool)->String:
	return "Sim" if b else "Não"

func description()->String:
	if app.online and h.page in app.online.Trading.TITLES:return app.online.desk.description(h.page)
	if app.online and h.page in app.online.Phone.TITLES:return app.online.phone.description(h.page)
	var v:=p.vehicle()
	match h.page:
		"joining":return "Verificando sua sessão local…"
		"disconnected":return "Verifique o servidor local e retome a sessão."
		"create":return "Escolha um personagem para explorar a cidade.\nSua residência inicial é a Casa Aoba."
		"phone":return "UID %06d   •   %s"%[p.uid,app.network_label()]
		"balance":return "Registro de movimentações   /   multas %s"%A.money(p.fines)
		"dealer":return Fleet.label(app.showroom)+"\nFísica e som de referência • S15 Spec-R\n2,0 turbo   /   6 MT   /   tração traseira"
		"jobs":return "Atividade acumulada   %02d:%02d   /   F$ 3.000 por hora\nInteraja nos pontos indicados para receber."%[int(p.work_time/60),int(p.work_time)%60]
		"garage":return Fleet.title(v)+"    /    Inspeção e peças\nO valor depende do desgaste de cada componente."
		"track":return "Circuito fechado  •  20h até 5h\nDerive no anel pintado sem perder a sequência.\nPrimeiros 500 pts   /   F$ 150   •   Recorde %d"%p.record
		"police":return "Infrações registradas   %d\nMultas pendentes   %s"%[p.incidents.size(),A.money(p.fines)]
		"exam":return "Ao encontrar uma ocorrência, o que fazer?\nA habilitação também exige uma volta no porto."
		"clothes":return "Atendimento das 06h às 18h.\nSelecione para experimentar antes da compra."
		"fuel":
			var n:=int(app.parts.fuel)
			var cap:=A.TANK
			return "Capacidade  %.2f L    /    Atual  %.2f L\nDisponível  %.2f L    /    F$ 5,00 por litro\nSelecionado  %.2f L    /    Após  %.2f L\nTotal    %s"%[.01*cap,.01*n,.01*(cap-n),.01*h.amount,.01*(n+h.amount),A.money(h.amount*A.PER_CL)]
		"confirm":
			var op:String=app.pending.op
			var item:String=app.pending.item
			var label:String=app.pending.label
			var cost:int=app.pending.cost
			return label+"    /    "+A.money(cost)+("\n"+A.SERVICES[item][2] if op=="mod" else "")
		"outfit":return A.CLOTHES[h.chosen][0]+"    /    "+A.money(A.CLOTHES[h.chosen][1])
		"assets":return "%d veículo(s)    /    %d residência(s)    /    %d peça(s)"%[p.cars.size(),p.homes.size(),p.inventory.size()]
		"depot":return "Veículos retidos aguardam regularização."
		"repairs":return "Itens sem avarias não geram cobrança."
		"house","mansion","home":return "Imóvel próprio" if app.place.id in p.homes else "Consulte a disponibilidade" if app.online else "Residência disponível"
		"store":return "Loja de conveniência  •  24 horas"
	return ""

func options()->Array:
	if app.online and h.page in app.online.Trading.TITLES:return app.online.desk.options(h.page)
	if app.online and h.page in app.online.Phone.TITLES:return app.online.phone.options(h.page)
	var rows:=[]
	match h.page:
		"disconnected":return [["retry","Reconectar","",true]]
		"create":return [["male","Homem","Escolher"],["female","Mulher","Escolher"],["start","Entrar na cidade","",true]]
		"phone":return [["gps","Mapa e rotas","GPS"],["jobs","Trabalhos",app.task_label()],["balance","Saldo Fury",A.money(p.balance)],["assets","Meus bens",""],["taxi","Táxi",app.fare_label()],["tow","Solicitar guincho","Depósito"],["social","Contatos e grupos","UID"] if app.online else ["menu","Configurações",""]]
		"jobs":
			for k in A.JOBS:
				rows.append(["job:"+k,A.JOBS[k][0],"Ativo" if p.work==k else "Iniciar"])
			rows.append(["job:","Encerrar jornada",""])
		"balance":
			for i in range(p.history.size()-1,-1,-1):
				var e:Dictionary=p.history[i]
				rows.append(["history",e.reason,("−" if e.value<0 else "+")+A.money(absi(e.value))])
			if rows.is_empty():rows.append(["close","Saldo inicial","F$ 1.000"])
		"assets":
			for key in p.cars:
				rows.append(["locate:"+key,Fleet.title(p.cars[key])+"  •  "+str(key),"Em exposição" if p.cars[key].listing else "Depósito" if p.cars[key].held else "Localizar"])
			for key in p.homes:rows.append(["pin:"+key,app.city.plan.addresses[key].label,"GPS"])
			for item in p.inventory:rows.append(["history",A.CLOTHES[item][0],"Vestuário"])
		"dealer":
			if app.driver.walking:
				if app.loan:rows.append(["test","Teste de condução","Grátis",true])
				else:rows.append(["test","Entrar no seu veículo","",true])
				rows.append(["cycle_model","Próximo modelo",Fleet.title({"model":Fleet.next(app.showroom)})])
				rows.append(["buy","Comprar veículo",A.money(A.CAR_PRICE)])
			else:rows.append(["vehicle","Sair para visitar o salão",""])
			if app.online:rows.append(["listings","Anúncios de jogadores","Negociar"])
			if p.cars.size():
				rows.append(["phonecars","Retirar veículo",""])
				if not app.loan:rows.append(["sell","Vender veículo ativo",A.money(A.RESALE)])
			if p.work=="sales":rows.append(["task",app.task_label(),"Trabalho"])
		"vehicle":
			for key in p.cars:
				if p.cars[key].listing:rows.append(["listings",Fleet.title(p.cars[key])+"  •  "+key,"Em exposição"])
				elif p.cars[key].held:rows.append(["pin:depot",Fleet.title(p.cars[key])+"  •  "+key,"Depósito"])
				else:rows.append(["selectcar:"+key,Fleet.title(p.cars[key])+"  •  "+key,"Retirar"])
		"fuel":return [["plus","Adicionar 1 litro","+"],["minus","Remover 1 litro","−"],["fill","Completar tanque",""],["payfuel","Confirmar",A.money(h.amount*A.PER_CL),true],["close","Cancelar"]]
		"garage":return [["parts","Personalizar","Catálogo"],["repairs","Reparos",A.money(p.quote("all"))],["panels","Abrir / fechar painéis"],["cutaway","Vista mecânica",on(h.cutaway)],["close","Voltar à rua"]]
		"parts":
			for k in A.SERVICES:rows.append(["mod:"+k,A.SERVICES[k][0],A.money(A.SERVICES[k][1])])
		"repairs":
			rows.append(["repair:all","Reparação completa",A.money(p.quote("all"))])
			for k in A.DAMAGE:
				rows.append(["repair:"+k,{"engine":"Motor","body":"Lataria","glass":"Vidros","radiator":"Radiador","suspension":"Suspensão","brakes":"Freios","rubber":"Pneus","gearbox":"Transmissão"}[k],A.money(p.quote(k))])
		"confirm":return [["commit","Confirmar","",true],["cancel","Cancelar"]]
		"clothes":
			if p.work=="fashion":rows.append(["task",app.task_label(),"Trabalho"])
			rows.append(["wardrobe","Minhas peças","Vestir"])
			for k in A.CLOTHES:rows.append(["fit:"+k,A.CLOTHES[k][0],"Adquirida" if k in p.inventory else A.money(A.CLOTHES[k][1])])
		"wardrobe":
			rows.append(["equip:basic","Roupa original"])
			for k in p.inventory:rows.append(["equip:"+k,A.CLOTHES[k][0],"Vestir"])
		"outfit":return [["equip:"+h.chosen if h.chosen in p.inventory else "purchase","Vestir" if h.chosen in p.inventory else "Comprar e vestir","",true],["cancel","Cancelar"]]
		"home","house","mansion":
			if app.place.id in p.homes:
				rows.append(["wardrobe","Guarda-roupa"])
				if not p.furniture.has(app.place.id):rows.append(["furnish","Mobiliar","F$ 140"])
				rows.append(["pin:dealer","Localizar concessionária","GPS"])
			elif not app.online:rows.append(["property","Comprar residência",A.money(app.place.price*100)])
			if app.online and h.page!="home":rows.append(["listings","Consultar titularidade","Negociar"])
		"police":
			rows.append(["pay","Regularizar",A.money(p.fines)])
			rows.append(["exam","Exame de trânsito",""])
			if p.work=="officer":rows.append(["task","Registrar patrulha"])
		"exam":return [["wrong","Punir imediatamente"],["answer","Registrar e solicitar revisão"]]
		"track":return [["compete","Iniciar prova","Sem taxas"],["close","Voltar"]]
		"park":return [["sit","Sentar / levantar"],["task","Coleta","Trabalho"]]
		"depot":
			rows.append(["recover","Recuperar veículo","F$ 50"])
			rows.append(["task","Serviço comunitário"])
		"tow":return [["tow","Guincho","Depósito"]]
		"store":return [["gps","Consultar destinos"],["close","Sair"]]
	if rows.is_empty():rows.append(["close","Voltar"])
	return rows
