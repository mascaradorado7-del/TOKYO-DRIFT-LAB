## Run the same map in client or authoritative mode. No startup menu.
extends Node
const App=preload("res://main.gd")
const Server=preload("res://net/server.gd")
func _ready()->void:
	if "--server" in OS.get_cmdline_user_args():
		var authority:=Server.new()
		add_child(authority)
		if not authority._open:get_tree().quit(2)
		return
	var app:=App.new()
	add_child(app)
