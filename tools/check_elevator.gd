extends SceneTree
# Run with Godot --fixed-fps 60 --script tools/check_elevator.gd
# Allow real time for the startup audio even when running at a fixed timestep.
# Append -- --flashlight to exercise the equipped path as well.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func press(action: StringName) -> void:
	Input.action_press(action)
	await frames(3)
	Input.action_release(action)
	await frames(8)

func verify_lamp(item, player, powered: bool) -> void:
	var beam = item.get_node("Beam")
	check(item.equipped.get_connections().size()==1, "Expected one equipped listener")
	check(item.used.get_connections().size()==1, "Expected one used listener")
	check(item.get_parent()==player.equipment and player.equipment.current==item, "Wrong holder")
	check(beam.player==player and beam.camera==player.camera, "Stale actor or camera")
	check(beam.powered==powered and beam.visible==powered, "Unexpected flashlight power")

func verify_player() -> void:
	check(get_nodes_in_group("local_player").size() == 1, "Expected one local player")
	check(root.find_children("*","Camera3D",true,false).size() == 1, "Duplicate camera")
	check(get_first_node_in_group("local_player").find_children("*","Skeleton3D",true,false).size() == 1, "Duplicate rig")
	var bodies := root.find_children("body","MeshInstance3D",true,false)
	check(bodies.size() == 1 and (bodies[0].layers & root.get_camera_3d().cull_mask) != 0, "Body count or camera layers")

func blocked(lift: Node3D, a: Vector3, b: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(lift.to_global(a),lift.to_global(b))
	ray.exclude = [get_first_node_in_group("local_player").get_rid()]
	return not lift.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func verify_cabin(lift: Node3D, closed: bool) -> void:
	var center := Vector3(0,1,-1.5)
	for side in [-1,1]:
		check(blocked(lift,center,Vector3(side*2,1,-1.5)), "Missing side wall")
		check(blocked(lift,Vector3(side*.5,1,.1),Vector3(side*.5,1,-.8)) == closed, "Door collision")
	check(blocked(lift,center,center+Vector3.UP*2), "Missing ceiling")
	check(blocked(lift,center,center+Vector3.DOWN*1.1), "Missing floor")
	check(blocked(lift,center,center+Vector3.FORWARD*2), "Missing back wall")

func run() -> void:
	if change_scene_to_file("res://shared/scenes/loading_screen.tscn") != OK:
		quit(1)
		return
	await scene_changed
	if current_scene.scene_file_path == "res://shared/scenes/loading_screen.tscn":
		var deadline := Time.get_ticks_msec() + 20000
		while not current_scene or current_scene.scene_file_path == "res://shared/scenes/loading_screen.tscn":
			if Time.get_ticks_msec() > deadline:
				push_error("Loading screen did not advance to Intro")
				quit(1)
				return
			await process_frame
	await frames(15)
	verify_player()
	var player = get_first_node_in_group("local_player")
	var lift = current_scene.get_node_or_null("IntroCity/MainTowerSlot/Elevator")
	if not player or not lift or not lift.has_method("open_doors"):
		push_error("Missing player or elevator controller")
		quit(1)
		return
	verify_cabin(lift,true)
	player.set_process_input(false)
	player.rotation.y = 0
	var lamp = current_scene.get_node("IntroCity/FlashlightPickup/Flashlight")
	await press(&"flashlight")
	check(not player.equipment.current and not lamp.get_node("Beam").powered, "F before pickup")
	var equipped := OS.get_cmdline_user_args().has("--flashlight")
	if equipped:
		player.head.rotation.x = -.9
		await frames(6)
		check(player.prompt.visible, "No pickup prompt")
		await press(&"interact")
		verify_lamp(lamp,player,false)
		check(not current_scene.has_node("IntroCity/FlashlightPickup"), "Pickup remained in city")
		await press(&"flashlight")
		verify_lamp(lamp,player,true)
		await press(&"flashlight")
		verify_lamp(lamp,player,false)
		await press(&"flashlight")
		verify_lamp(lamp,player,true)
	player.head.rotation.x = 0
	Input.action_press("up")
	Input.action_press("sprint")
	for i in 1060:
		await physics_frame
		if player.position.z < -44.9:
			break
	Input.action_release("sprint")
	Input.action_release("up")
	await frames(100)
	check(player.position.z < -44, "Street blocked")
	verify_cabin(lift,false)
	Input.action_press("up")
	await frames(28)
	Input.action_release("up")
	await frames(30)
	check(absf(lift.to_local(player.global_position).z+.4)<.35, "Expected player in doorway")
	Input.action_press("down")
	await frames(23)
	Input.action_release("down")
	await frames(30)
	check(lift.to_local(player.global_position).z > 0, "Unable to back out")
	Input.action_press("up")
	await frames(90)
	Input.action_release("up")
	var manager = root.get_node("FloorTransition")
	var black := false
	for i in 300:
		await physics_frame
		if not is_instance_valid(lift) or not lift.is_inside_tree():
			break
		if manager.curtain.modulate.a > 0 and not black:
			verify_cabin(lift,true)
			await RenderingServer.frame_post_draw
			black = manager.curtain.modulate.a >= 1
	check(black, "Expected fully black curtain before changing floors")
	await frames(70)
	if not current_scene or current_scene.scene_file_path != "res://levels/ASCEND_Level_01/scenes/main.tscn":
		push_error("Did not arrive in Main")
		quit(1)
		return
	verify_player()
	lift = current_scene.get_node("Elevator")
	verify_cabin(lift,false)
	player = get_first_node_in_group("local_player")
	check(player.global_position.distance_to(lift.get_node("Arrival").global_position)<.05, "Incorrect spawn")
	check(manager.curtain.modulate.a == 0, "Overlay remained visible")
	if equipped:
		verify_lamp(lamp,player,true)
		check(not current_scene.has_node("FlashlightPickup"), "Duplicate pickup in Main")
		await press(&"flashlight")
		verify_lamp(lamp,player,false)
		await press(&"flashlight")
		verify_lamp(lamp,player,true)
	else:
		check(not player.equipment.current and current_scene.has_node("FlashlightPickup"), "Unexpected ownership")
	Input.action_press("up")
	await frames(70)
	Input.action_release("up")
	check(lift.to_local(player.global_position).z > 1 and player.is_on_floor(), "Cannot leave Main elevator")
	# Stop the looping score and let the mixer release any outstanding switch audio.
	root.get_node("Soundmanager/musik_intro").stop()
	for voice in root.find_children("*","AudioStreamPlayer",true,false): voice.stop()
	await frames(180)
	print("Intro to Main failures: ", failures)
	unload_current_scene()
	var limit := Time.get_ticks_msec()+500
	while Time.get_ticks_msec()<limit: await process_frame
	quit(failures)
