## Contact-only phone pages. Rows are generated from server notifications.
extends RefCounted
const Social=preload("res://net/social.gd")
const Client=preload("res://net/client.gd")
const TITLES:={"social":"Contatos","nearby":"Pessoas por perto","person":"Contato","phrases":"Mensagens","mail":"Conversas","team":"Grupo","invites":"Convites","call":"Ligações","moderate":"Revisão de conduta","voice_info":"Voz • sessão local"}
var app
var client:Client
var target:=0
var team:=false

func _init(game,connection:Client)->void:
	app=game
	client=connection
	client.social.connect(_event)

func _event(data:Array)->void:
	if data[1]=="notice":app.hud.notice(data[2])
	if data[1]=="text" and data[2][0]!=client.uid:
		app.hud.notice("UID %06d • %s"%[data[2][0],Social.WORDS[data[2][1]]])
	if data[1]=="social":
		app.account.contacts=data[2].contacts
		app.account.blocked=data[2].blocked
		app.account.muted=data[2].muted
		app.account.privacy=data[2].privacy
	app.hud.queue_redraw()

func description(page:String)->String:
	var contact:=client.contacts
	match page:
		"social":return "UID %06d   /   %d contato(s)   /   %d online\nConvites de pessoas por perto • %s"%[client.uid,contact.get("contacts",[]).size(),contact.get("online",[]).size(),"desativados" if app.account.privacy else "ativados"]
		"nearby":return "Somente UIDs no raio de 24 m.\nConvites precisam de autorização."
		"person":return "UID %06d  /  %s"%[target,"Online" if target in contact.get("online",[]) else "Sem contato ativo"]
		"phrases":return "Para o grupo" if team else "Para UID %06d"%target
		"mail":return "Mensagens rápidas • somente nesta sessão"
		"team":return "Para criar um grupo, convide um contato.\nTodos os participantes devem ser contatos."
		"invites":return "Convites expiram em 45 segundos."
		"moderate":return "Denunciar UID %06d e bloquear?\nA equipe receberá o registro para revisão."%target
		"voice_info":return "Só contatos com voz ativada nesta sessão.\nSegure U ou Falar para usar o microfone.\nProximidade até 12 m ou ligação aceita.\nNenhuma gravação é salva."
		"call":return "Em ligação com UID %06d"%contact["call"] if contact.get("call",0) else "Chamando UID %06d…"%contact.dialing if contact.get("dialing",0) else "A comunicação depende do aceite."
	return ""

func options(page:String)->Array:
	var items:=[]
	var s:=client.contacts
	var friends:Array=s.get("contacts",[])
	var muted:Array=s.get("muted",[])
	var blocked:Array=s.get("blocked",[])
	match page:
		"social":
			items=[["nearby","Pessoas por perto","24 m"],["invites","Convites",str(s.get("incoming",[]).size()+s.get("teams",[]).size())],["mail","Mensagens",str(client.messages.size())],["call","Ligações","Recebendo" if s.get("caller",0) else "Ativa" if s.get("call",0) else ""],["team","Grupo",str(s.get("members",[]).size())],["privacy","Receber convites","Não" if app.account.privacy else "Sim"],["voice_info","Voz local","Ativa" if s.get("voice",false) else "Desativada"]]
			for id in friends:items.append(["person:"+str(id),"UID %06d"%id,"Online" if id in s.get("online",[]) else "Offline"])
			for id in blocked:items.append(["person:"+str(id),"UID %06d"%id,"Bloqueado"])
		"nearby":
			for id in app.online.images.peers:
				var row=app.online.images.peers[id]
				if app.location().distance_to(row.point)<=24 and not id in blocked:
					items.append(["person:"+str(id),"UID %06d"%id,"Contato" if id in friends else "Ver opções"])
		"invites":
			for id in s.get("incoming",[]):
				items.append(["accept:"+str(id),"Aceitar UID %06d"%id,"Contato"])
				items.append(["decline:"+str(id),"Recusar UID %06d"%id,""])
			for id in s.get("teams",[]):items.append(["join_group:"+str(id),"Entrar no grupo %06d"%id,"Aceitar"])
		"person":
			if target in blocked:return [["unblock","Desbloquear","UID %06d"%target]]
			if not target in friends:items.append(["invite","Enviar convite","Contato"])
			else:
				if target in s.get("online",[]):
					items.append(["phrases","Mensagem rápida","Enviar"])
					items.append(["ring","Ligar","Solicitar"])
					items.append(["group","Convidar para o grupo",""])
					items.append(["silence","Reativar" if target in muted else "Silenciar",""])
				items.append(["forget","Remover contato",""])
			items.append(["block","Bloquear",""])
			items.append(["moderate","Denunciar","Revisão"])
		"moderate":return [["report","Denunciar e bloquear","Confirmar"],["close","Cancelar",""]]
		"mail":
			for i in range(client.messages.size()-1,-1,-1):
				var m:Array=client.messages[i]
				items.append(["person:"+str(m[0]) if m[0]!=client.uid else "social",Social.WORDS[m[1]],"Grupo" if m[2] else "%06d"%m[0]])
		"phrases":
			for i in Social.WORDS.size():items.append(["phrase:"+str(i),Social.WORDS[i],"Enviar"])
		"team":
			if s.get("group",0):
				items.append(["group_send","Mensagem ao grupo",""])
				for id in s.members:
					if id!=client.uid:items.append(["person:"+str(id),"UID %06d"%id,"Contato"])
				items.append(["leave_group","Sair do grupo",""])
		"voice_info":return [["voice","Desativar voz" if s.get("voice",false) else "Ativar nesta sessão",""],["close","Voltar",""]]
		"call":
			if s.get("caller",0):
				items.append(["answer_call:"+str(s.caller),"Atender UID %06d"%s.caller,"Aceitar"])
				items.append(["end_call","Recusar ligação",""])
			elif s.get("call",0) or s.get("dialing",0):items.append(["end_call","Encerrar ligação",""])
			else:
				for id in s.get("online",[]):items.append(["person:"+str(id),"UID %06d"%id,"Online"])
			items.append(["voice_info","Preferências de voz",""])
	if items.is_empty():items.append(["social","Voltar aos contatos",""])
	return items

func handle(verb:String,arg:String)->bool:
	if verb in TITLES:
		if verb=="person":target=int(arg)
		if verb=="phrases":team=false
		app._page(verb)
		return true
	match verb:
		"group_send":
			team=true
			app._page("phrases")
		"phrase":
			var to:=int(client.contacts.get("group",0)) if team else target
			app.online.request("team_say" if team else "say",arg,to)
		"accept","decline","join_group","answer_call":app.online.request(verb,"",int(arg))
		"invite","group","report","block","unblock","forget","ring","silence":
			app.online.request(verb,"",target)
		"end_call","leave_group","voice":
			app.online.request(verb)
		_:return false
	return true

func result(op:String,err:String)->bool:
	if not op in Social.OPS:return false
	if not err.is_empty():
		return true
	if op in ["say","team_say"]:app._page("mail")
	elif op in ["answer_call","ring","end_call"]:app._page("call")
	elif app.hud.page!="settings":app._page("social")
	return true
