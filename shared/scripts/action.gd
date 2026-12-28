extends "res://shared/scripts/interaction.gd"
signal requested
@export var collect_key: StringName

func get_prompt() -> String:
	return title

func interact(actor: CharacterBody3D) -> void:
	if not can_interact(actor): return
	if collect_key:
		enabled = false
		actor.collect(collect_key)
		get_parent().queue_free()
	requested.emit()
