extends Node3D
## The item origin is the working end of the tool. Local -Z points forward.
signal equipped(actor: CharacterBody3D)
signal used

@export var item_id: StringName
@export var use_action: StringName
@export var view_position: Vector3
@export var view_rotation_degrees: Vector3


func equip_to(holder: Node3D, actor: CharacterBody3D) -> void:
	reparent(holder, false)
	position = view_position
	rotation_degrees = view_rotation_degrees
	equipped.emit(actor)


func use() -> void:
	used.emit()
