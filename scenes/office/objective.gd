extends RefCounted
## A floor can supply its own inventory keys and location names.
var locations: Dictionary
var installed: Array[StringName] = []

func _init(keys: Dictionary) -> void:
	locations = keys.duplicate()

func missing(actor: CharacterBody3D) -> PackedStringArray:
	var remaining := PackedStringArray()
	for key in locations:
		if not installed.has(key) and actor.inventory.get(key,0)==0:
			remaining.append(locations[key])
	return remaining

func deposit(actor: CharacterBody3D) -> int:
	var previous := installed.size()
	for key in locations:
		if installed.has(key) or actor.inventory.get(key,0)<1: continue
		actor.inventory[key] -= 1
		if actor.inventory[key]==0: actor.inventory.erase(key)
		installed.append(key)
	return installed.size()-previous

func complete() -> bool:
	return installed.size()==locations.size()
