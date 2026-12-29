## The offline profile and the test server never share saves. Transport is
## loopback-only until encrypted session establishment and moderation ship.
extends RefCounted

const VERSION:=6
const PORT:=28668
const LIMIT:=100
const MAX_CLIENT_BYTES:=1200
const MAX_SERVER_BYTES:=512*1024
const MAX_PER_POLL:=512
enum { HELLO, WELCOME, ERROR, CONTROL, ACTION, RECEIPT, FRAME, VEHICLES, CROWD, TRAFFIC, SOCIAL, EVENT, STYLE, PING, PONG, BYE, SLICE, AUDIO, RESULT, CATALOG }
var wire:=ENetMultiplayerPeer.new()
var sent:=0
var received:=0
var malformed:=0
var lost:=0
var link_up:=false
var server:=false
var latency:=0
var loss:=0.
var _waiting:=[]
var _slices:={}
var largest_datagram:=0
var _peers:={}
var _rng:=RandomNumberGenerator.new()
signal connected(id:int)
signal departed(id:int)
signal delivered(id:int, packet:Array)

static func option(key:String,otherwise:="")->String:
	for token in OS.get_cmdline_user_args():
		if token.begins_with("--"+key+"="):return token.get_slice("=",1)
	return otherwise

func _connected(id:int)->void:
	_peers[id]=true
	if not server:link_up=true
	connected.emit(id)

func _departed(id:int)->void:
	_peers.erase(id)
	if not server:link_up=false
	departed.emit(id)

func open(host:bool,port:int)->Error:
	server=host
	wire.peer_connected.connect(_connected)
	wire.peer_disconnected.connect(_departed)
	_rng.seed=56291
	if host:
		wire.set_bind_ip("127.0.0.1")
		var result:=wire.create_server(port,LIMIT,4)
		link_up=result==OK
		return result
	return wire.create_client("127.0.0.1",port,4)

func send(to:int,packet:Array,stream:=0)->void:
	if not link_up:return
	var data:=var_to_bytes(packet)
	if stream>0 and data.size()>1300 and server:
		# Large car/crowd groups are grouped by channel and server tick.
		# Discard the old group on the next tick when a slice was lost.
		for offset in range(0,data.size(),1120):
			send(to,[SLICE,stream,packet[1],offset,data.size(),data.slice(offset,offset+1120)],stream)
		return
	if stream>0:largest_datagram=maxi(largest_datagram,data.size())
	if stream!=0 and loss>0. and _rng.randf()<loss:
		lost+=1
		return
	if latency>0:
		_waiting.append([Time.get_ticks_msec()+latency,to,data,stream])
	else:_flush(to,data,stream)

func _flush(to:int,data:PackedByteArray,stream:int)->void:
	if not link_up or not _peers.has(to):return
	wire.set_target_peer(to)
	wire.transfer_channel=stream
	wire.transfer_mode=MultiplayerPeer.TRANSFER_MODE_RELIABLE if stream==0 else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	if wire.put_packet(data)==OK:sent+=data.size()

func advance()->void:
	if wire.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:return
	wire.poll()
	if not server and not link_up and wire.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		link_up=true
		_peers[1]=true
		connected.emit(1)
	var now:=Time.get_ticks_msec()
	while _waiting.size() and _waiting[0][0]<=now:
		var p:Array=_waiting.pop_front()
		_flush(p[1],p[2],p[3])
	for i in mini(MAX_PER_POLL,wire.get_available_packet_count()):
		var who:=wire.get_packet_peer()
		var raw:=wire.get_packet()
		received+=raw.size()
		if raw.size()<8 or raw.size()>(MAX_CLIENT_BYTES if server else MAX_SERVER_BYTES):
			malformed+=1
			continue
		# Object deserialization is deliberately disabled in both directions.
		var decoded:Variant=bytes_to_var(raw)
		if not decoded is Array or decoded.is_empty() or not decoded[0] is int:
			malformed+=1
			continue
		if decoded[0]==SLICE:
			if not server and who==1:_collect(decoded)
			continue
		delivered.emit(who,decoded)

func _collect(p:Array)->void:
	if p.size()!=6 or p[1] not in [1,2,3] or not p[2] is int or not p[3] is int or not p[4] is int or not p[5] is PackedByteArray:return
	var piece:PackedByteArray=p[5]
	var part:int=p[3]
	var total:int=p[4]
	if total>MAX_SERVER_BYTES or total<1 or part<0 or part>=total or part%1120 or piece.size()!=mini(total-part,1120):return
	if not _slices.has(p[1]) or _slices[p[1]].tick<p[2]:
		_slices[p[1]]={"tick":p[2],"bytes":total,"parts":{}}
	var row:Dictionary=_slices[p[1]]
	if row.tick!=p[2] or row.bytes!=total:return
	row.parts[part]=piece
	if row.parts.size()!=(total+1119)/1120:return
	var buffer:=PackedByteArray()
	for index in range(0,total,1120):buffer.append_array(row.parts[index])
	var decoded:Variant=bytes_to_var(buffer)
	if decoded is Array and decoded.size()>=2 and decoded[0] in [CROWD,VEHICLES,FRAME] and decoded[1]==row.tick:delivered.emit(1,decoded)
	row.parts.clear()

func close()->void:
	link_up=false
	_waiting.clear()
	_peers.clear()
	wire.close()
