extends Node3D
## Camera-local socket. Transfer the actual item so world and view never coexist.
const Item = preload("res://scripts/equipment_item.gd")
@onready var camera: Camera3D = get_parent()
var current: Item
var clearance := PhysicsRayQueryParameters3D.new()


func can_equip(item: Item) -> bool:
	return is_instance_valid(item) and not is_instance_valid(current)


func equip(item: Item, actor: CharacterBody3D) -> void:
	if not can_equip(item):
		return
	current = item
	clearance.exclude = [actor.get_rid()]
	item.reparent(self, false)
	item.position = item.view_position
	item.rotation_degrees = item.view_rotation_degrees
	item.equipped.emit(actor)


func update_equipment(captured: bool) -> void:
	if not is_instance_valid(current):
		return
	# Keep the rear of the tool in view on narrower displays.
	var viewport_size := camera.get_viewport().get_visible_rect().size
	current.position.x = current.view_position.x * minf(1.0, viewport_size.aspect() / (16.0 / 9.0))
	# Pull the socket towards the eye at walls without changing its screen projection.
	clearance.from = global_position
	clearance.to = camera.to_global(current.position)
	var hit := get_world_3d().direct_space_state.intersect_ray(clearance)
	var ratio := 1.0
	if not hit.is_empty():
		var length := clearance.from.distance_to(clearance.to)
		ratio = clampf((clearance.from.distance_to(hit.position) - 0.045) / length, 0.21, 1.0)
	scale = Vector3.ONE * ratio
	if captured and current.use_action and Input.is_action_just_pressed(current.use_action):
		current.used.emit()
