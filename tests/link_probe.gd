extends SceneTree
const Client=preload("res://net/client.gd")
var c:=Client.new()
var count:=0
func _initialize()->void:
	print("LINK BEGIN ",c.start(int(Client.Channel.option("port","28668"))))
func _physics_process(_dt:float)->bool:
	count+=1
	c.advance()
	if c.ready and c.sequence==0:c.command("base","",0)
	if c.ready:c.move(Client.INITIAL)
	if count>128 and c.count>=8 and c.receipts.size():
		print("LINK READY ",c.uid," people=",c.avatars.size()/9," server=",c.server_pop," ping=",c.ping," frames=",c.count," cabs=",c.cabs.size()/8," peds=",c.residents.size()/7," receipts=",c.receipts)
		c.leave()
		quit(0)
	elif count>1200 or c.reason!="":
		print("LINK TIMEOUT ",c.ready," ",c.reason)
		c.leave()
		quit(1)
	return false
