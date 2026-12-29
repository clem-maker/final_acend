extends CanvasLayer
# The overlay survives scene changes. Each floor owns its own single player.
var busy := false
var curtain := ColorRect.new()

func _ready() -> void:
	layer = 120
	curtain.color = Color.BLACK
	curtain.modulate.a = 0
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func fade(alpha: float, seconds: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.tween_property(curtain,"modulate:a",alpha,seconds).finished

func travel(lift: Node3D, actor: CharacterBody3D) -> void:
	if busy:
		return
	busy = true
	var seconds: float = lift.fade_duration
	var path: NodePath = lift.destination_spawn
	actor.set_process_input(false)
	await fade(1,seconds)
	await RenderingServer.frame_post_draw
	# A restart can dispose of the floor while this autoload is fading.
	if not is_instance_valid(lift) or not lift.is_inside_tree() or not is_instance_valid(actor) or not actor.is_inside_tree():
		curtain.modulate.a = 0
		busy = false
		return
	var packed := load(lift.destination) as PackedScene
	var next := packed.instantiate() if packed else null
	var marker := next.get_node_or_null(path) as Marker3D if next else null
	var arrivals := next.find_children("*","CharacterBody3D",true,false) if next else []
	var players := arrivals.filter(func(n): return n.get_script() == preload("res://shared/scripts/player.gd"))
	if not marker or players.size()!=1:
		if next:
			next.free()
		push_error("Elevator requires an arrival marker and one player in " + lift.destination)
		lift.recover()
		await fade(0,seconds)
		busy = false
		return
	var arriving: CharacterBody3D = players[0]
	var item: Node = actor.equipment.current
	var powered: bool = is_instance_valid(item) and item.has_node("Beam") and item.get_node("Beam").powered
	arriving.inventory = actor.inventory.duplicate()
	arriving.mouse_sensitivity = actor.mouse_sensitivity
	if is_instance_valid(item):
		item.process_mode = Node.PROCESS_MODE_DISABLED
		item.reparent(self,false)
		item.hide()
		for pickup in next.find_children("*","Area3D",true,false):
			if is_instance_valid(pickup) and pickup.scene_file_path == "res://shared/scenes/flashlight_pickup.tscn":
				pickup.free()
		var prop := next.get_node_or_null("flashlight")
		if prop and prop.scene_file_path == "res://shared/assets/meshes/flashlight.glb":
			prop.free()
	var tree := get_tree()
	tree.change_scene_to_node(next)
	await tree.scene_changed
	if not is_instance_valid(arriving) or tree.current_scene != next:
		if is_instance_valid(item):
			item.queue_free()
		curtain.modulate.a = 0
		busy = false
		return
	arriving.set_physics_process(false)
	arriving.set_process_input(false)
	arriving.global_transform = marker.global_transform
	arriving.reset_physics_interpolation()
	if marker.get_parent().has_method("set_open"):
		marker.get_parent().set_open()
	if is_instance_valid(item):
		arriving.equipment.equip(item,arriving)
		item.process_mode = Node.PROCESS_MODE_INHERIT
		item.show()
		if item.has_node("Beam"):
			item.get_node("Beam").restore_power(powered)
	await fade(0,seconds)
	busy = false
	if not is_instance_valid(arriving) or tree.current_scene != next:
		return
	arriving.set_physics_process(true)
	arriving.set_process_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
