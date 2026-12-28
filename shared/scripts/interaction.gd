extends Node
## Add as a child named Interaction to a StaticBody3D, AnimatableBody3D or Area3D.
## Doors use a hinge at the target origin. Buttons and switches emit activated for floor logic.
const Item = preload("res://shared/scripts/equipment_item.gd")
enum Kind { DOOR, ELEVATOR, SWITCH, COLLECTIBLE, EQUIPMENT }
signal activated(actor: CharacterBody3D, active: bool)

@export var kind: Kind
@export var enabled := true
@export var title := ""
@export var target: Node3D
@export var open_degrees := 90.0
@export var item_id: StringName
@export var equipment_item: Item
var active := false
var closed_yaw := 0.0
var motion: Tween


func _ready() -> void:
	if not target:
		target = get_parent()
	closed_yaw = target.rotation.y
	if kind == Kind.SWITCH and target != get_parent():
		active = target.visible


func get_prompt() -> String:
	match kind:
		Kind.DOOR:
			return ("Close " if active else "Open ") + (title if title else "door")
		Kind.ELEVATOR:
			return title if title else "Call elevator"
		Kind.SWITCH:
			return ("Turn off " if active else "Turn on ") + (title if title else "switch")
		Kind.EQUIPMENT:
			return "Pick up " + (title if title else str(equipment_item.item_id))
		_:
			return "Pick up " + (title if title else str(item_id))


func can_interact(actor: CharacterBody3D) -> bool:
	if not enabled or not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if kind == Kind.EQUIPMENT:
		return actor.equipment.can_equip(equipment_item)
	return true


func interact(actor: CharacterBody3D) -> void:
	if not can_interact(actor):
		return
	active = not active
	match kind:
		Kind.DOOR:
			if motion and motion.is_valid():
				motion.kill()
			motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			motion.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			var yaw := closed_yaw + (deg_to_rad(open_degrees) if active else 0.0)
			motion.tween_property(target, "rotation:y", yaw, 0.65)
		Kind.ELEVATOR:
			active = true
		Kind.SWITCH:
			if target != get_parent():
				target.visible = active
		Kind.EQUIPMENT:
			enabled = false
			actor.equipment.equip(equipment_item, actor)
			target.queue_free()
		Kind.COLLECTIBLE:
			enabled = false
			actor.collect(item_id if item_id else StringName(target.name))
			target.queue_free()
	activated.emit(actor, active)
