## Server storage. Client supplies an opaque resumption key, never an account file.
extends RefCounted
const Account=preload("res://economy/account.gd")
var root:=""
var keys:={}
var ephemeral:=false
var memory:={}
var _random:=Crypto.new()
var next_id:=0

func _init(path:String)->void:
	root=path
	ephemeral=path.is_empty()
	next_id=100000+_random.generate_random_bytes(4).decode_u32(0)%800000
	if not ephemeral:DirAccess.make_dir_recursive_absolute(root)

static func digest(key:PackedByteArray)->PackedByteArray:
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(key)
	return hash.finish()

func _key(id:int)->PackedByteArray:
	if ephemeral or keys.has(id):return keys.get(id,PackedByteArray())
	var path:=root.path_join(str(id)+".ident")
	if not FileAccess.file_exists(path):return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)

func auth(id:int,token:PackedByteArray)->Array:
	if id==0 and token.is_empty():
		if keys.size()>=900000:return []
		for j in 900000:
			id=next_id
			next_id=100000+(next_id-99999)%900000
			if not _key(id).is_empty():continue
			token=_random.generate_random_bytes(32)
			var proof:=digest(token)
			if not ephemeral:
				if FileAccess.file_exists(root.path_join(str(id)+".save")):continue
				var f:=FileAccess.open(root.path_join(str(id)+".ident"),FileAccess.WRITE)
				if not f:return []
				f.store_buffer(proof)
				f.flush()
				if f.get_error()!=OK:return []
				f.close()
			keys[id]=proof
			return [id,token]
		return []
	if id<100000 or id>999999 or token.size()!=32:return []
	var proof:=_key(id)
	if proof.size()!=32 or not _random.constant_time_compare(proof,digest(token)):return []
	return [id,token]

func profile(id:int,fresh:bool)->Account:
	if ephemeral:
		if not memory.has(id):memory[id]=Account.new(id)
		return memory[id]
	var account:=Account.new(id,root.path_join(str(id)+".save"))
	if fresh:
		if not account.save():return null
	elif not account.load_save():return null
	return account
