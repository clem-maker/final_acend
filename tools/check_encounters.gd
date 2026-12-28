extends SceneTree
# Contact and recovery tests. Run with a rendered client and a fixed 60 Hz clock.
var failures := 0

func _initialize():
	run.call_deferred()

func wait_frames(n: int):
	for i in n: await physics_frame

func verify(ok: bool, what: String):
	print(what," ",ok)
	if not ok:
		failures += 1
		push_error(what)

func run():
	for index in [2,3]:
		change_scene_to_file(root.get_node("Coop").FLOORS[index])
		await scene_changed
		await wait_frames(8)
		var floor_node = current_scene
		var h = floor_node.hunter
		var actor = floor_node.player
		actor.set_physics_process(false)
		actor.position = Vector3(0,-.18,10)
		h.position = Vector3(0,0,4)
		h.grace = 0
		h.rotation.y = PI
		await wait_frames(2)
		h.active = true
		h.show()
		h.enter(h.State.PATROL)
		verify(h.anim.has_animation(h.run) and h.anim.has_animation(h.bite),"Hunter rig")
		actor.velocity = Vector3(6,0,0)
		verify(h.can_hear(actor,11),"Sprint audible")
		actor.velocity.x = 4
		verify(not h.can_hear(actor,11),"Walking falloff")
		actor.crouch_amount = 1
		verify(not h.can_hear(actor,2),"Crouch")
		actor.crouch_amount = 0
		actor.velocity = Vector3.ZERO
		if index==3:
			h.mode = h.Mode.CRAWL
			h.vent_timer = -1
			h.position = Vector3(0,0,-13)
			await wait_frames(8)
			verify(h.mode==h.Mode.DUCT and not h.visible,"Duct entry")
			await wait_frames(145)
			verify(h.mode==h.Mode.LURK and h.visible and h.position.x!=0,"Duct exit and ambush")
			h.position = Vector3(0,0,4)
			h.mode_time = 0
			await wait_frames(5)
			verify(h.mode==h.Mode.EMERGE,"Proximity emergence")
			floor_node.get_node("FlashlightPickup/Interaction").interact(actor)
			actor.equipment.current.use()
			actor.head.rotation.x = -.14
			await wait_frames(83)
			verify(h.dazzled and h.velocity.length()<1.6,"Beam slow")
			verify(floor_node.puddles.size()>0,"Slime trail")
			await wait_frames(75)
			verify(not h.dazzled,"Light resistance")
			actor.position = floor_node.puddles.values()[0][0]
			await wait_frames(2)
			verify(actor.terrain_speed<1,"Trail hazard")
		h.position = Vector3(0,0,4)
		actor.position = Vector3(0,-.18,4.78)
		await wait_frames(94)
		verify(floor_node.finished and floor_node.get_node("Display/Result").visible,"Capture")
		var ev := InputEventKey.new()
		ev.keycode = KEY_R
		ev.pressed = true
		Input.parse_input_event(ev)
		await wait_frames(142)
		verify(current_scene!=floor_node and current_scene.collected.is_empty() and not current_scene.finished and current_scene.lift.locked,"Checkpoint reset")
		verify(get_nodes_in_group("local_player").size()==1,"Single player")
	print("Failures ",failures)
	quit(failures)
