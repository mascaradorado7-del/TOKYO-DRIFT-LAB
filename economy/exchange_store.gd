## Single-writer city book. A pending file contains the COMPLETE post-trade
## state, never credentials. Recovery replays absolute balances, not credits.
extends RefCounted
const Registry=preload("res://net/registry.gd")
const Account=Registry.Account
const BOOK:="market.book"
const PENDING:="market.pending"
const EMPTY:={"version":1,"owners":{},"stock":{},"serial":0,"revision":0}
var registry:Registry
var book:Dictionary=EMPTY.duplicate(true)
var locked:=false

func _init(storage:Registry)->void:
	registry=storage
	if not registry.ephemeral:locked=not _open()

func _read(name:String)->Dictionary:
	var file:=FileAccess.open(registry.root.path_join(name),FileAccess.READ)
	if not file:return {}
	var data=file.get_var(false)
	file.close()
	return data if data is Dictionary else {}

func _write(name:String,data:Dictionary)->bool:
	var at:=registry.root.path_join(name)
	var f:=FileAccess.open(at+".new",FileAccess.WRITE)
	if not f:return false
	f.store_var(data,false)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(at+".new",at)==OK

func _valid(state:Dictionary)->bool:
	return state.get("version")==1 and state.get("stock") is Dictionary and state.get("owners") is Dictionary and state.get("serial") is int and state.get("revision") is int

func _open()->bool:
	var root:=registry.root
	if FileAccess.file_exists(root.path_join(PENDING)):
		if not _apply(_read(PENDING)):return false
	if FileAccess.file_exists(root.path_join(BOOK)):
		var state:=_read(BOOK)
		if not _valid(state):return false
		book=state
		return true
	# First run after 0.5. Do not choose a winner if legacy players owned
	# the same house. Keep conflicting homes off the exchange for review.
	var dir:=DirAccess.open(root)
	if not dir:return false
	for file in dir.get_files():
		if not file.ends_with(".save"):continue
		var data:=_read(file)
		if not data.get("homes") is Array or not data.get("uid") is int:return false
		for key in data.homes:
			if key=="home":continue
			book.owners[key]=0 if book.owners.has(key) else data.uid
	return _write(BOOK,book)

func _apply(intent:Dictionary)->bool:
	if not intent.get("state") is Dictionary or not _valid(intent.state) or not intent.get("profiles") is Dictionary:return false
	for uid in intent.profiles:
		var data:Dictionary=intent.profiles[uid]
		if not uid is int or uid<100000 or uid>999999 or data.get("uid")!=uid:return false
		if not Account.new(uid).restore(data):return false
	for uid in intent.profiles:
		var name:=str(uid)+".save"
		# Retain a fallback copy of the same ownership generation. Recovering
		# from one damaged profile cannot bring back an already sold car.
		for suffix in ["",".old"]:
			if not _write(name+suffix,intent.profiles[uid]):return false
	if not _write(BOOK,intent.state):return false
	if DirAccess.remove_absolute(registry.root.path_join(PENDING))!=OK:return false
	book=intent.state
	return true

func prepare(state:Dictionary,profiles:Array)->Dictionary:
	var intent:={"state":state,"profiles":{}}
	state.revision=book.revision+1
	for account:Account in profiles:intent.profiles[account.uid]=account.snapshot()
	return intent

## Callers work on private account copies until the intent has been accepted.
## A failure after that point locks out all further writes until recovery.
func commit(state:Dictionary,profiles:Array)->bool:
	if locked:return false
	var intent:=prepare(state,profiles)
	if registry.ephemeral:
		book=state
		return true
	if not _write(PENDING,intent):return false
	if not _apply(intent):
		locked=true
		return false
	return true
