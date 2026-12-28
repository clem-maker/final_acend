@tool
extends Node3D
## Swap this PackedScene in the Inspector. The collision envelope, lights and
## transition area remain with the slot, outside the replaceable visual.
@export var model: PackedScene:
	set(value):
		model = value
		if is_node_ready():
			refresh()
var visual: Node3D


func _ready() -> void:
	refresh()


func refresh() -> void:
	if is_instance_valid(visual):
		remove_child(visual)
		visual.queue_free()
	if not Engine.is_editor_hint() and get_node("/root/Coop").dedicated: return
	if model:
		visual = model.instantiate()
		add_child(visual)
