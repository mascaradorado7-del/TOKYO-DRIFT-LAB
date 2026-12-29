## The dealer and the player marketplace share the exact same preview bay.
extends RefCounted
const Vehicle=preload("res://physics/vehicle.gd")
const Rig=preload("res://vehicles/silvia_s15/rig.gd")
const Parts=preload("res://vehicles/silvia_s15/equipment.gd")

static func display(app,model_id:String,mods:Dictionary)->Vehicle:
	# A separate exhibition stand. No collider, input, forces or ownership.
	var preview:=Vehicle.new()
	preview.position=app.place.pos+Vector3(-7.7,.51,-1.4)
	preview.rotation.y=PI*.88
	preview.freeze=true
	app.add_child(preview)
	preview.collision_mask=0
	preview.collision_layer=0
	preview.power.running=false
	preview.power.rpm=0
	for w in preview.wheels:
		w.compression=Vehicle.S.FREE_DROP+Vehicle.S.RADIUS-Vehicle.S.CG
		w.touching=true
		w.contact_point=Vector3.UP*.011
	var skin:=Rig.new()
	skin.quality=app.hud.budget
	skin.skin_id=Rig.Fleet.civilian(model_id)
	preview.add_child(skin)
	var parts:=Parts.new()
	preview.add_child(parts)
	parts.attach(preview,skin)
	parts.basic=app.hud.quality==app.hud.SMOOTH
	parts.cosmetic(mods)
	var key:=OmniLight3D.new()
	key.position=Vector3(-1.6,3.7,-1.5)
	key.omni_range=8.5
	key.light_energy=6.
	key.shadow_enabled=false
	key.visible=app.hud.quality!=app.hud.SMOOTH
	key.light_color=Color("e3f5ff")
	preview.add_child(key)
	return preview
