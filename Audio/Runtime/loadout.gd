## The car's mechanical inventory is read-only. Paths here, unlike direct
## dependencies, do not pull the entire sound library into RAM at start-up.
extends Resource
const Component=preload("res://Audio/Runtime/component.gd")
@export var defaults:Dictionary
@export var catalog:Dictionary
@export var option_rules:Dictionary

func has_part(slot:String,id:String)->bool:
	return slot in Component.SLOTS and catalog.has(slot) and catalog[slot].has(id)

func resolve(options:Dictionary,overrides:Dictionary)->Dictionary:
	var selection:=defaults.duplicate()
	# A factory option can have its own acoustic variant. Explicit component
	# IDs take precedence over option rules and can also be previewed locally.
	for key in option_rules:
		var value:String=str(options.get(key,""))
		if option_rules[key].has(value):
			selection.merge(option_rules[key][value],true)
	for slot:String in Component.SLOTS:
		var part:String=str(options.get(slot,""))
		if has_part(slot,part):selection[slot]=part
	selection.merge(overrides,true)
	return selection
