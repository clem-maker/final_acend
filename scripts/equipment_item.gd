extends Node3D
## The item origin is the working end of the tool. Local -Z points forward.
#signal equipped(actor: CharacterBody3D)
#signal used

@export var item_id: StringName
@export var use_action: StringName
@export var view_position: Vector3
@export var view_rotation_degrees: Vector3
