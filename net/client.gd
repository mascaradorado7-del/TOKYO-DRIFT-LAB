## Visual clients and load clients use precisely this link and protocol.
extends RefCounted
const VehicleCodec=preload("res://net/vehicle_codec.gd")
const Codec=preload("res://net/codec.gd")
const Channel=preload("res://net/channel.gd")
static var INITIAL:=PackedFloat32Array([0,0,0,0,0,0,0,0,1,0,0,1])
var link:=Channel.new()
var uid:=0
var key:=PackedByteArray()
var ready:=false
var waiting:=false
var reason:=""
var file:=""
var count:=0
var last_tick:=-1
var last_cars:=-1
var last_crowd:=-1
var last_ack:=0
var snapshot:={}
var state:={}
var input_tick:=0
var _last_buttons:=-1
var version:=0
var residents:=PackedFloat32Array()
var cabs:=PackedFloat32Array()
var avatars:=PackedFloat32Array()
var vehicles:=PackedFloat32Array()
var styles:={}
var doors:=-1
var sky_override:=-1
var weather:=0.
var hour_seconds:=0.
var score:=0.
var combo:=0.
var sequence:=0
var receipts:=[]
var server_pop:=0
var ping:=-1
var _ping_at:=0
var _created:=0
var _port:=0
var _open:=false
signal identified()
signal rejected(reason:String)
signal response(op:String,error:String,notice:String)
signal event(body:Array)
signal social(body:Array)
signal voice_packet(source:int,data:PackedByteArray,direct:bool)
var contacts:={}
var catalog:={}
var messages:=[]
var sound_packets:=0
signal dropped()

func start(port:=Channel.PORT,profile:="")->Error:
	_port=port
	if not profile.is_empty():
		if not profile.is_valid_identifier() or profile.length()>24:return ERR_INVALID_PARAMETER
		file="user://mp-"+profile+".key"
		if FileAccess.file_exists(file):
			var f:=FileAccess.open(file,FileAccess.READ)
			if not f or f.get_length()!=36:return ERR_FILE_CORRUPT
			uid=f.get_32()
			key=f.get_buffer(32)
			f.close()
	link.connected.connect(_hello)
	link.delivered.connect(_receive)
	link.departed.connect(_disconnect)
	_created=Time.get_ticks_msec()
	_open=true
	return link.open(false,port)

func _hello(_id:int)->void:
	link.send(1,[Channel.HELLO,Channel.VERSION,uid,key])

func _disconnect(_id:int)->void:
	ready=false
	waiting=false
	_open=false
	dropped.emit()

func _receive(id:int,p:Array)->void:
	if id!=1:return
	match p[0]:
		Channel.ERROR:
			reason=p[1]
			waiting=false
			rejected.emit(reason)
		Channel.WELCOME:
			uid=p[1]
			key=p[2]
			if file!="":
				var f:=FileAccess.open(file,FileAccess.WRITE)
				if not f:
					rejected.emit("Não foi possível gravar a identificação")
					leave()
					return
				f.store_32(uid)
				f.store_buffer(key)
				f.close()
			snapshot=p[3]
			state={"model":p[11],"position":p[4],"driving":p[5],"trial":p[6],"seated":p[9],"trip":{},"passenger":false,"race":false}
			hour_seconds=p[7]
			weather=p[8]
			sky_override=p[10]
			ready=true
			identified.emit()
		Channel.RECEIPT,Channel.RESULT:
			if p[1]==sequence:waiting=false
			receipts.append([p[1],p[2],p[3]])
			if receipts.size()>48:receipts.pop_front()
			if p[0]==Channel.RECEIPT:
				snapshot=p[4]
				state=p[5]
				response.emit(p[2],p[3],p[6])
			else:response.emit(p[2],p[3],p[4])
		Channel.FRAME:
			if last_tick>=p[1]:return
			last_tick=p[1]
			last_ack=p[2]
			hour_seconds=p[3]
			weather=p[4]
			sky_override=p[9]
			if p.size()>10:doors=p[10]
			avatars=Codec.decode(p[5])
			server_pop=p[6]
			score=p[7]
			combo=p[8]
			count+=1
		Channel.VEHICLES:
			if last_cars>=p[1]:return
			last_cars=p[1]
			vehicles=VehicleCodec.decode(p[2],p[3])
		Channel.CROWD:
			if last_crowd>=p[1]:return
			last_crowd=p[1]
			residents=p[2]
			cabs=p[3]
		Channel.STYLE:styles[p[1]]=[p[2],p[3],p[4]]
		Channel.EVENT:event.emit(p)
		Channel.CATALOG:catalog=p[1]
		Channel.SOCIAL:
			if p[1]=="social":
				contacts=p[2]
				for field in ["contacts","blocked","muted","privacy"]:snapshot[field]=contacts[field]
			elif p[1]=="text":
				messages.append(p[2])
				if messages.size()>48:messages.pop_front()
			social.emit(p)
		Channel.AUDIO:
			if p.size()!=4 or not p[2] is PackedByteArray or p[2].size()!=256 or not p[3] is bool:return
			if not ready or not contacts.get("voice",false) or not p[1] in contacts.get("contacts",[]):return
			if p[1] in contacts.get("muted",[]) or p[1] in contacts.get("blocked",[]):return
			# An unreliable audio datagram may arrive after the reliable
			# change of call state. Recheck at the receiver before playing.
			if contacts.get("caller",0) or contacts.get("dialing",0):return
			if contacts.get("call",0)!=(p[1] if p[3] else 0):return
			sound_packets+=1
			voice_packet.emit(p[1],p[2],p[3])
		Channel.PONG:ping=Time.get_ticks_msec()-p[1]

func move(axes:PackedFloat32Array)->void:
	if not ready:return
	if axes.size()!=INITIAL.size():return
	input_tick+=1
	# Preserve changes such as release of the throttle. Periodic reliable
	# snapshots bound idle intervals when ENet throttles the disposable stream.
	var buttons:=int(absf(axes[0])+absf(axes[1])>.04)
	for i in [3,5,6,7,8]:
		buttons|=int(axes[i]>.04)<<i
	buttons|=(roundi(axes[9])+1)<<9
	var keyframe:=buttons!=_last_buttons or input_tick%10==0
	_last_buttons=buttons
	link.send(1,[Channel.CONTROL,input_tick,axes],0 if keyframe else 1)

func command(op:String,item:="",amount:=0)->bool:
	if waiting or not ready:return false
	waiting=true
	sequence+=1
	link.send(1,[Channel.ACTION,sequence,op,item,amount])
	return true

func advance()->void:
	if not _open:return
	link.advance()
	var now:=Time.get_ticks_msec()
	if ready and now-_ping_at>1100:
		_ping_at=now
		link.send(1,[Channel.PING,now],3)
	if not ready and now-_created>13000:
		reason="Servidor local indisponível"
		rejected.emit(reason)
		leave()
	elif ready and link.wire.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:_disconnect(1)

func leave()->void:
	if _open and link.link_up:
		link.send(1,[Channel.BYE])
		link.advance()
	if _open:link.close()
	_open=false
	ready=false
	waiting=false
