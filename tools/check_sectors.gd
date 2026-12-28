extends SceneTree
var p
var room
var host := true
func _initialize(): run.call_deferred()
func pause(sec):
	await create_timer(sec).timeout
func walk(x,z):
	var target := Vector2(x,z)
	for j in 290:
		if room.level.finished:
			print("captured ",p.position)
			quit(1)
			return
		var d := target-Vector2(p.position.x,p.position.z)
		if d.length()<.32: break
		p.rotation.y = atan2(-d.x,-d.y)
		Input.action_press("up")
		if d.length()>2: Input.action_press("sprint")
		else: Input.action_release("sprint")
		await physics_frame
	Input.action_release("up")
	Input.action_release("sprint")
	await pause(.32)
	if is_instance_valid(p) and Vector2(p.position.x,p.position.z).distance_to(target)>.65:
		print("Blocked ",target,p.position)
		quit(1)
func use(x,y,z,_chosen):
	var d = Vector3(x,y,z)-p.head.global_position
	p.rotation.y = atan2(-d.x,-d.z)
	p.head.rotation.x = atan2(d.y,Vector2(d.x,d.z).length())
	await pause(.15)
	print("use ",p.position,p.prompt.text," ",p.prompt.visible," hunt ",room.level.hunter.position)
	if not p.prompt.visible: quit(1)
	Input.action_press("interact")
	await pause(.06)
	Input.action_release("interact")
	await pause(.25)
	p.head.rotation.x = 0

func run():
	var lab=OS.get_cmdline_user_args().has("lab")
	change_scene_to_file("res://levels/ASCEND_Level_03/scenes/laboratory.tscn" if lab else "res://levels/ASCEND_Level_02/scenes/hospital.tscn")
	await scene_changed
	await pause(.5)
	if not lab:
		room={"level":current_scene}
		p=current_scene.player
		await hospital()
		await scene_changed
		await pause(1.2)
	room={"level":current_scene}
	p=current_scene.player
	await laboratory()
	await pause(3.2)
	print("END ",current_scene.get_node("Display/Result").text)
	check(current_scene.finished and current_scene.cleared and current_scene.lift.state==4)
	quit()
func pass_gate(side,z):
	var width = room.level.wide
	await walk(0,z)
	await walk(side*(width-1.42),z)
	await use(side*width,1.42,z,host)
	await pause(.82)
	await walk(side*(width+1.72),z)

func hospital():
	await walk(0,16)
	await pass_gate(-1,16)
	await walk(-13.5,16)
	await walk(-13.55,11.86)
	await use(-14.17,.875,10.5,host)
	await walk(-13.5,16)
	await walk(0,16)
	await pass_gate(1,0)
	await walk(4.2,3.35)
	await walk(16.8,3.65)
	await walk(16.8,4.32)
	await use(16,.915,5.6,not host)
	await walk(16.8,3.35)
	await walk(4.2,3.35)
	await walk(4.2,0)
	await walk(0,0)
	await pass_gate(-1,-16)
	await walk(-13.1,-16)
	await walk(-13.14,-20.3)
	await use(-14.3,.995,-21.4,host)
	await walk(-13.1,-16)
	await walk(0,-16)
	await pass_gate(1,-16)
	await walk(8,-16)
	await walk(8,-22)
	print("FILES ",room.level.collected)
	for i in [3,0,6,5,11]:
		await use(8+(i%3-1)*.383,1.57-floorf(i/3.0)*.318,-23.56,host)
	await pause(.3)
	print("PANEL ",room.level.digits,room.level.cleared)
	check(room.level.cleared)
	await walk(8,-16)
	await walk(0,-16)
	await leave_sector()

func laboratory():
	await walk(0,16)
	await pass_gate(-1,16)
	await walk(-6.5,16)
	await walk(-6.5,17.42)
	await use(-6.47,.915,19,not host)
	await walk(-6.5,16)
	await walk(0,16)
	await pass_gate(-1,0)
	await walk(-14.88,0)
	await walk(-14.88,2.95)
	await use(-14.86,.915,4.5,host)
	await walk(-14.88,0)
	await walk(0,0)
	await pass_gate(1,-16)
	await walk(14.55,-16)
	await use(16,.905,-16,not host)
	print("BADGES ",room.level.collected)
	await walk(13,-16)
	await walk(13,-9.6)
	await use(13,1.43,-8,host)
	await pause(.82)
	await walk(13,2.54)
	await walk(8.48,2.66)
	await use(7,1.4,2.11,host)
	await walk(13,2.52)
	await walk(13,-13.6)
	await walk(11.45,-13.56)
	await use(10,1.4,-13.99,not host)
	await walk(11.45,-16)
	await walk(0,-16)
	await pass_gate(-1,-16)
	await walk(-8.38,-16)
	await walk(-8.42,-14.53)
	await use(-10,1.4,-15.49,host)
	await pause(.3)
	print("LOCKDOWN ",room.level.isolated,room.level.purged,room.level.cleared)
	check(room.level.cleared)
	await walk(-8.45,-16)
	await walk(0,-16)
	await leave_sector()

func leave_sector():
	await walk(0,-22.47)
	await pause(1.48)
	await walk(0,-26.07)

func check(ok):
	if not ok:
		push_error("Route failed")
		quit(1)

