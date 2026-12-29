## Closed communications for the local city. Identifiers are virtual UIDs.
## Only phrase IDs cross the text channel. Invitations require proximity.
extends RefCounted
const Actor=preload("res://net/actor.gd")
const Channel=preload("res://net/channel.gd")
const WORDS:=[
	"Olá!","Vamos ao porto?","Me encontre na oficina.","Estou na concessionária.",
	"Vou chamar um táxi.","Aguarde na calçada.","Vamos treinar no circuito?",
	"Preciso de assistência.","Cheguei ao destino.","A caminho.","Combinado.","Obrigado!"]
const OPS:=["invite","accept","decline","forget","block","unblock","silence","report","say","ring","answer_call","end_call","group","join_group","leave_group","team_say","voice","privacy"]
const CALL_LIMIT:=25.
const REQUEST_LIMIT:=45.
var accounts:Dictionary
var wire:Channel
var directory:=""
var requests:={}
var cooldown:={}
var pending_calls:={}
var dialing:={}
var calls:={}
var groups:={}
var team_invites:={}
var reports:=[]
var opted_in:={}
var elapsed:=0.
var radio_budget:={}
var spoken:=0
var _tick:=0.

func _init(actors:Dictionary,link:Channel,path:String)->void:
	accounts=actors
	wire=link
	directory=path

func _live(id:int)->bool:
	return accounts.has(id) and accounts[id].client>0 and accounts[id].account.base>=0

func _pair(x:int,y:int)->bool:
	return _live(x) and _live(y) and x!=y and not y in accounts[x].account.blocked and not x in accounts[y].account.blocked

func _friends(x:int,y:int)->bool:
	return _pair(x,y) and x in accounts[y].account.contacts and y in accounts[x].account.contacts

func _may_talk(x:int,y:int)->bool:
	return _friends(x,y) and x not in accounts[y].account.muted and y not in accounts[x].account.muted

func _tell(id:int,kind:String,data:Variant)->void:
	if _live(id):wire.send(accounts[id].client,[Channel.SOCIAL,kind,data])

func _has_request(table:Dictionary,source:int,dest:int)->bool:
	return table.get(Vector2i(source,dest),0.)>elapsed

func _add(table:Dictionary,source:int,dest:int)->bool:
	var edge:=Vector2i(source,dest)
	var timer:=Vector3i(source,dest,2 if is_same(table,team_invites) else 3)
	if cooldown.get(timer,-1.)>elapsed or _has_request(table,source,dest):return false
	table[edge]=elapsed+REQUEST_LIMIT
	cooldown[timer]=elapsed+30.
	return true

func sync(id:int)->void:
	if not _live(id):return
	var acct:Actor=accounts[id]
	var incoming:=[]
	var teams:=[]
	for pair in requests:
		if pair.y==id and _pair(pair.x,id):incoming.append(pair.x)
	for pair in team_invites:
		if pair.y==id and _friends(pair.x,id):teams.append(pair.x)
	var group:=0
	var members:=[]
	for lead in groups:
		if id in groups[lead]:
			group=lead
			for peer in groups[lead]:
				if peer==id or _pair(peer,id):members.append(peer)
	var online:=[]
	for peer in acct.account.contacts:
		if _friends(peer,id):online.append(peer)
	var list:={"incoming":incoming,"online":online,"contacts":acct.account.contacts,"blocked":acct.account.blocked,
		"muted":acct.account.muted,"teams":teams,"group":group,"members":members,"voice":opted_in.get(id,false),
		"privacy":acct.account.privacy,"dialing":dialing.get(id,0),
		"caller":pending_calls.get(id,[0,0])[0],"call":calls.get(id,0)}
	_tell(id,"social",list)

func _cut(id:int)->void:
	var other:int=calls.get(id,0)
	if other:
		calls.erase(other)
		calls.erase(id)
		sync(other)
		_tell(other,"notice","Ligação encerrada")
	var receiver:int=dialing.get(id,id)
	if pending_calls.has(receiver):
		var source:int=pending_calls[receiver][0]
		pending_calls.erase(receiver)
		dialing.erase(source)
		var peer:=source if receiver==id else receiver
		sync(peer)
		_tell(peer,"notice","Chamada encerrada")

func _unjoin(id:int)->void:
	for lead in groups.keys():
		if not id in groups[lead]:continue
		var members:Array=groups[lead].duplicate()
		if lead==id:
			groups.erase(lead)
			for pair in team_invites.keys():
				if pair.x==lead:team_invites.erase(pair)
		else:groups[lead].erase(id)
		for peer in members:sync(peer)

func _remove(id:int,other:int)->void:
	var a:Actor=accounts[id]
	a.account.contacts.erase(other)
	a.account.muted.erase(other)
	if accounts.has(other):
		var b:Actor=accounts[other]
		b.account.contacts.erase(id)
		b.account.muted.erase(id)
		b.account.save()
		sync(other)
	for table in [requests,team_invites]:
		table.erase(Vector2i(id,other))
		table.erase(Vector2i(other,id))
	if calls.get(id)==other or pending_calls.get(id,[0])[0]==other or pending_calls.get(other,[0])[0]==id:_cut(id)
	for lead in groups.keys():
		if id in groups[lead] and other in groups[lead]:
			_unjoin(other if id==lead else id)
			break

func on_leave(id:int)->void:
	_cut(id)
	_unjoin(id)
	for table in [requests,team_invites]:
		for pair in table.keys():
			if id in [pair.x,pair.y]:
				table.erase(pair)
				if pair.x==id:sync(pair.y)
	radio_budget.erase(id)
	opted_in.erase(id)
	if accounts.has(id):
		for other in accounts[id].account.contacts:sync(other)

func _report(id:int,other:int)->bool:
	var event:={"from":id,"subject":other,"at":int(Time.get_unix_time_from_system()),"state":"review"}
	if not directory.is_empty():
		var path:=directory.path_join("review.log")
		var f:=FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		if not f:return false
		f.seek_end()
		f.store_line(JSON.stringify(event))
		f.flush()
		if f.get_error()!=OK:return false
		f.close()
	reports.append(event)
	return true

func command(a:Actor,op:String,item:String,other:int)->String:
	var id:=a.uid
	if not _live(id):return "Entre na cidade"
	var local:=a.account
	var edge:=Vector2i(other,id)
	if op not in ["privacy","voice","end_call","leave_group","team_say"]:
		if other<100000 or other>999999 or other==id:return "UID inválido"
		if op not in ["unblock","forget","block","report"] and not _pair(id,other):return "Contato indisponível"
	match op:
		"privacy":
			local.privacy=not local.privacy
			if local.privacy:
				for pair in requests.keys():
					if pair.y==id:requests.erase(pair)
		"voice":
			opted_in[id]=not opted_in.get(id,false)
			if not opted_in[id]:_cut(id)
		"invite":
			if _friends(id,other):return "Já está nos contatos"
			if accounts[other].account.privacy:return "Convites desativados pelo destinatário"
			if a.point().distance_to(accounts[other].point())>24:return "Aproxime-se para convidar"
			if not _add(requests,id,other):return "Aguarde antes de repetir o convite"
			_tell(other,"notice","Convite de UID %06d"%id)
			a.message="Convite enviado"
		"accept","decline":
			if not _has_request(requests,other,id):return "Convite expirado"
			requests.erase(edge)
			if op=="accept":
				requests.erase(Vector2i(id,other))
				if other not in local.contacts:local.contacts.append(other)
				if id not in accounts[other].account.contacts:accounts[other].account.contacts.append(id)
				accounts[other].account.save()
		"forget","block","report":
			if (not accounts.has(other) or a.point().distance_to(accounts[other].point())>150.) and not other in local.contacts:return "Contato desconhecido"
			if op=="report":
				if not _report(id,other):return "Falha ao registrar"
				a.message="Denúncia registrada para revisão"
			if op!="forget" and not other in local.blocked:local.blocked.append(other)
			_remove(id,other)
		"unblock":local.blocked.erase(other)
		"silence":
			if not _friends(id,other):return "Contato indisponível"
			if other in local.muted:local.muted.erase(other)
			else:
				local.muted.append(other)
				if calls.get(id)==other or dialing.get(id)==other or dialing.get(other)==id:_cut(id)
				team_invites.erase(Vector2i(id,other))
				team_invites.erase(Vector2i(other,id))
		"say","team_say":
			if not item.is_valid_int() or int(item)<0 or int(item)>=WORDS.size():return "Mensagem inválida"
			var recipients:=[other]
			var team:=op=="team_say"
			if team:
				if not groups.has(other) or id not in groups[other]:return "Grupo indisponível"
				recipients=groups[other].duplicate()
				recipients.erase(id)
			elif not _may_talk(id,other):return "Contato indisponível"
			if cooldown.get(-id,-1.)>elapsed:return "Aguarde antes de enviar"
			cooldown[-id]=elapsed+.75
			for peer in recipients:
				if _may_talk(id,peer):_tell(peer,"text",[id,int(item),other if team else 0])
			_tell(id,"text",[id,int(item),other if team else 0])
			return ""
		"ring":
			if not _may_talk(id,other):return "Contato indisponível"
			if calls.has(id) or calls.has(other) or pending_calls.has(other) or pending_calls.has(id):return "Linha ocupada"
			if dialing.has(id) or dialing.has(other):return "Linha ocupada"
			if cooldown.get(Vector3i(id,other,1),0.)>elapsed:return "Aguarde antes de ligar"
			pending_calls[other]=[id,elapsed+CALL_LIMIT]
			dialing[id]=other
			cooldown[Vector3i(id,other,1)]=elapsed+20.
			_tell(other,"notice","Ligação • UID %06d"%id)
			a.message="Chamando… aguarde a aceitação"
		"answer_call":
			if not _may_talk(id,other) or pending_calls.get(id,[0])[0]!=other:return "Ligação indisponível"
			pending_calls.erase(id)
			dialing.erase(other)
			calls[id]=other
			calls[other]=id
		"end_call":_cut(id)
		"group":
			if not _may_talk(id,other):return "Contato indisponível"
			for lead in groups:
				if other in groups[lead] or (id in groups[lead] and lead!=id):return "Participante já em grupo"
			if not _add(team_invites,id,other):return "Aguarde antes de convidar"
			if not groups.has(id):groups[id]=[id]
			_tell(other,"notice","Convite de grupo")
		"join_group":
			if not _has_request(team_invites,other,id) or not groups.has(other):return "Grupo indisponível"
			for members in groups.values():
				if id in members:return "Saia do grupo atual"
			for member in groups[other]:
				if not _may_talk(member,id):return "Todos devem ser contatos aceitos"
			groups[other].append(id)
			team_invites.erase(edge)
			for member in groups[other]:sync(member)
		"leave_group":_unjoin(id)
		_:return "Operação inexistente"
	if op in ["privacy","accept","forget","block","report","unblock","silence"] and not local.save():return "Falha ao salvar preferências"
	sync(id)
	if other>0:sync(other)
	return ""

## 8 kHz signed, mono PCM in 32 ms packets. Opt-in is session-only. Never
## forward audio globally, store a recording or send to unknown recipients.
func relay(a:Actor,data:PackedByteArray)->void:
	var uid:=a.uid
	if not opted_in.get(uid,false) or data.size()!=256 or pending_calls.has(uid) or dialing.has(uid):return
	if radio_budget.get(uid,0.)>=elapsed+.16:return
	radio_budget[uid]=maxf(elapsed,radio_budget.get(uid,0.))+.032
	var direct:int=calls.get(uid,0)
	for dest in a.account.contacts:
		if not opted_in.get(dest,false) or not _may_talk(uid,dest):continue
		if direct and dest!=direct:continue
		if not direct and (calls.has(dest) or pending_calls.has(dest) or dialing.has(dest)):continue
		if not direct and accounts[dest].point().distance_to(a.point())>12.:continue
		wire.send(accounts[dest].client,[Channel.AUDIO,uid,data,bool(direct)],3)
		spoken+=1

func advance(dt:float)->void:
	elapsed+=dt
	_tick+=dt
	if _tick<.5:return
	_tick=0.
	for table in [requests,team_invites,cooldown]:
		for edge in table.keys():
			if table[edge]<elapsed:
				table.erase(edge)
				if edge is Vector2i:sync(edge.y)
	for id in pending_calls.keys():
		if pending_calls[id][1]<elapsed:
			_cut(id)
			sync(id)
