extends SceneTree
const Server=preload("res://net/server.gd")
var server:=Server.new()
func _initialize()->void:
	server._store_path=""
	server._expiry=5
	root.add_child.call_deferred(server)
