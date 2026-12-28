extends "check_sectors.gd"
# Two independent clients against a running loopback server. No test RPCs.
var net
var pin_file := "res://.godot/coop-pin"
var start := Time.get_ticks_msec()

func _initialize():
	run.call_deferred()

func _process(_delta):
	if Time.get_ticks_msec()-start>590000:
		print("Timeout ",net.message, " ",p.position if is_instance_valid(p) else "-")
		quit(1)
	return false

func pause(seconds):
	await create_timer(seconds).timeout

func press(key):
	Input.action_press(key)
	await pause(.06)
	Input.action_release(key)
	await pause(.25)

func walk(x,z):
	var target := Vector2(x,z)
	var until := Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<until and not room.over:
		var d := target-Vector2(p.position.x,p.position.z)
		if d.length()<.83: break
		p.rotation.y = atan2(-d.x,-d.y)
		Input.action_press("up")
		if d.length()>2 and not Input.is_action_pressed("crouch"): Input.action_press("sprint")
		else: Input.action_release("sprint")
		await physics_frame
	Input.action_release("up")
	Input.action_release("sprint")
	await pause(.32)
	print("walk ",target," -> ",p.position)

func run():
	net = root.get_node("Coop")
	# An exported PCK is read-only. Keep the loopback rendezvous outside it.
	if OS.get_cmdline_user_args().has("packed"):
		pin_file = OS.get_user_data_dir().path_join("coop-test-pin")
	host = OS.get_cmdline_user_args().has("host")
	change_scene_to_file("res://shared/coop/menu.tscn")
	await scene_changed
	current_scene.mode = 1
	net.dial("127.0.0.1",7000)
	await net.changed
	if host:
		net.reserve.rpc_id(1,"Lead","",true)
		while not net.code: await net.changed
		var file := FileAccess.open(pin_file,FileAccess.WRITE)
		file.store_string(net.code)
		file.close()
	else:
		while not FileAccess.file_exists(pin_file): await process_frame
		net.reserve.rpc_id(1,"Second","BAD",false)
		await pause(1.1)
		assert(net.party.is_empty())
		net.reserve.rpc_id(1,"Second",FileAccess.get_file_as_string(pin_file),false)
	while not net.code: await net.changed
	net.lobby.rpc_id(1,"ready")
	if host:
		while net.party.size()<2 or not net.party.values().all(func(row): return row[1]): await net.changed
		net.lobby.rpc_id(1,"start")
	await wait_floor(0)
	var other = room.actors.values()[1]
	assert(p.is_processing_input() and not other.is_processing_input())
	assert(p.peer_id==net.multiplayer.get_unique_id())
	var yaw: float = p.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(90 if host else -90,10)
	Input.parse_input_event(motion)
	await pause(.35)
	print("mouse local/remote ",p.rotation.y," ",other.rotation.y)
	assert(absf(p.rotation.y-yaw)>.1)
	p.set_process_input(false)
	p.rotation.y = 0
	p.head.rotation.x = 0
	await pause(.15)
	await press("flashlight")
	assert(not p.equipment.current)
	if host:
		p.head.rotation.x = -.9
		await pause(.2)
		print("pickup ",p.prompt.visible,p.prompt.text)
		await press("interact")
		await press("flashlight")
		p.head.rotation.x = 0
	else:
		Input.action_press("crouch")
		await pause(.5)
		print("duck ",p.crouch_amount)
		assert(p.crouch_amount>.85)
		Input.action_release("crouch")
		await pause(.45)
		await press("jump")
		print("jump ",p.position)
		assert(not p.grounded and p.position.y>.1)
	await pause(.4)
	print("lights ",room.lamps)
	assert(room.lamps.size()==1 and room.lamps.values()[0])
	assert((p.equipment.current!=null)==host)
	assert(not room.level.has_node("IntroCity/FlashlightPickup"))
	assert(room.supply_ids().size()==1)
	await pause(.64)
	if not host:
		var delta = Vector3(.61,.042,62.55)-p.head.global_position
		p.rotation.y = atan2(-delta.x,-delta.z)
		p.head.rotation.x = atan2(.042-p.position.y-p.eye_height,Vector2(.61-p.position.x,62.55-p.position.z).length()-.19)
		await pause(.2)
		print("aim ",p.prompt.text,p.prompt.visible,p.position)
		await press("interact")
		await press("flashlight")
		p.head.rotation.x = 0.
	else: await pause(.82)
	await pause(.32)
	print("both equipped ",room.lamps)
	assert(room.lamps.size()==2 and room.supply_ids().is_empty())
	assert(room.level.find_children("*","Skeleton3D",true,false).size()==2)
	Input.action_press("up")
	Input.action_press("sprint")
	p.rotation.y = 0
	await pause(4)
	assert(p.position.z<45 and other.position.z<46 and absf(p.position.x-other.position.x)>.5)
	assert(other.get_node("AnimationController").current==&"run")
	print("midway ",p.position,room.actors.values()[1].position,room.actors.values()[1].get_node("AnimationController").current)
	while p.position.z > -44.85: await physics_frame
	Input.action_release("up")
	Input.action_release("sprint")
	await pause(1.55)
	Input.action_press("up")
	await pause(1.2)
	Input.action_release("up")
	print("Cabin ",room.lift.to_local(p.global_position))
	await wait_floor(1)
	print("Main ",p.position,room.lamps)
	assert(room.lamps.size()==2 and room.lamps.values().all(func(v):return v))
	assert(room.lift.aperture==1.0)
	# Let the slower client inspect the carried light before the host switches it off.
	await pause(.85)
	if host: await press("flashlight")
	else: await pause(.31)
	await pause(.3)
	assert(not room.lamps[net.host_id])
	if OS.get_cmdline_user_args().has("resume"):
		if not host:
			net.leave()
			await pause(1.3)
			net.dial("127.0.0.1",7000)
			while not net.connected: await net.changed
			net.resume_round.rpc_id(1,net.ticket)
			await wait_floor(1)
		else:
			await pause(.8)
			check(room.actors.size()==1)
			while room.actors.size()<2: await process_frame
		await pause(.8)
		check(room.actors.size()==2 and room.lamps.size()==2 and room.supply_ids().is_empty())
		check(p.equipment.current and p.equipment.current.get_node("Beam").powered==(not host))
		print("Resume complete ",room.lamps)
	if OS.get_cmdline_user_args().has("death"):
		await walk(9.45,0)
		await walk(7.85,0)
		await walk(7.85,9)
		await walk(-9,9)
		while is_instance_valid(room) and not room.over: await process_frame
		if not is_instance_valid(room):
			push_error("Server disconnected before capture")
			quit(1)
			return
		print("caught ",room.status.text)
		assert(room.status.text.contains("SIGNAL LOST"))
		await pause(.7)
		net.lobby.rpc_id(1,"retry")
		while room==net.world: await process_frame
		await wait_floor(1)
		print("reset ",p.inventory,room.lamps)
		await pause(1)
		net.leave()
		await pause(.4)
		quit()
		return
	await walk(9.45,0)
	await walk(9.45,-4)
	await walk(8,-5.7)
	await walk(8,-9)
	await walk(5,-9)
	await door(5,-1)
	await walk(4.4,-14.1)
	await use(4.4,1.1,-15.84,host)
	await walk(5,-12.6)
	await walk(5,-9)
	await walk(-30,-9)
	await door(-30,-1)
	await walk(-32.5,-12.55)
	await walk(-32.5,-17.5)
	await use(-32.5,1.1,-19.2,not host)
	await walk(-32.5,-12.55)
	await walk(-30,-12.5)
	await walk(-30,-9)
	await walk(-29,-8)
	await walk(-29,8)
	await door(-30,1)
	await walk(-30,14)
	await use(-31.84,1.1,14,host)
	await pause(.7)
	print("TEAM ",p.inventory)
	assert(p.inventory.size()==3)
	# Leave Storage once patrol has passed the junction, even on slower clients.
	while room.level.hunter.position.z>4 and not room.over: await physics_frame
	await walk(-30,9)
	await walk(-6,9)
	await door(-6,1)
	await walk(-6,17.85)
	await use(-6,1.6,19.61,not host)
	await pause(.5)
	print("installed ",room.level.installed)
	assert(room.level.installed.size()==3 and not room.lift.locked)
	await walk(-6,9)
	await walk(7.85,9)
	await walk(7.85,0)
	await walk(10.3,0)
	await pause(1.5)
	await walk(13.45,0)
	await wait_floor(2)
	assert(p.equipment.current!=null and room.lamps.size()==2)
	await hospital()
	await wait_floor(3)
	assert(p.equipment.current!=null and room.lamps.size()==2)
	await laboratory()
	await wait_floor(4)
	await quarantine()
	await wait_floor(5)
	await machine()
	while not room.over: await process_frame
	print(room.status.text)
	assert(room.status.text.contains("CLEARED") and room.level.cleared)
	await pause(.6)
	net.lobby.rpc_id(1,"retry")
	while room==net.world: await process_frame
	await wait_floor(5)
	if not host:
		net.leave()
		await pause(.3)
		quit()
		return
	await pause(1)
	print("remaining ",room.actors.size())
	assert(room.actors.size()==1)
	net.leave()
	await pause(.5)
	quit()

func use(x,y,z,chosen):
	var d = Vector3(x,y,z)-p.head.global_position
	p.rotation.y = atan2(-d.x,-d.z)
	p.head.rotation.x = atan2(d.y,Vector2(d.x,d.z).length())
	await pause(.15)
	print("use ",p.prompt.text," ",p.prompt.visible,room.level.hunter.position)
	if chosen: await press("interact")
	else: await pause(.31)
	p.head.rotation.x = 0

func door(x,s):
	await walk(x,9.44*s)
	await use(x,1.5,11*s,host)
	await pause(.85)
	await walk(x,12.4*s)

func leave_sector():
	# Continue through the automatic doors as the gap clears during pursuit.
	await walk(0,-26.07)

func wait_floor(i):
	while not net.world or net.world.index!=i or not net.world.running: await process_frame
	room = net.world
	p = room.me
	if i>0: p.set_process_input(false)
	await pause(.35)
	print("Floor ",i," players ",room.actors.size()," cameras ",root.find_children("*","Camera3D",true,false).size()," captured ",Input.mouse_mode)
	assert(root.get_camera_3d()==p.camera and get_nodes_in_group("local_player").size()==1)
	assert(root.find_children("*","Camera3D",true,false).size()==1)
	if i>0:
		assert(p.equipment.current and room.lamps.size()==room.actors.size() and room.supply_ids().is_empty())
	var heads: Array = room.level.find_children("HeadMesh","MeshInstance3D",true,false)
	assert(heads.size()==room.actors.size())
	for actor in room.actors.values():
		var rig: Skeleton3D = actor.get_node("rigged_charakter/Skeleton3D")
		var face: MeshInstance3D = rig.get_node("HeadBone/HeadMesh")
		assert(face.is_visible_in_tree() and face.mesh != null)
		assert(face.get_parent().bone_idx == rig.find_bone("CC_Base_Head"))
		assert(face.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		assert(((p.camera.cull_mask & face.layers) != 0) == (actor != p))
		print("Head ",actor.peer_id," local=",actor==p," rendered=",bool(p.camera.cull_mask & face.layers))
