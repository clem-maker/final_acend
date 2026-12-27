extends SceneTree
# Deterministic controller run. Use --fixed-fps 60 --script tools/check_office.gd
# The pauses in Storage and Electrical let the patrol pass.
var p
var m
var h
var errors := 0
func _initialize():run.call_deferred()
func wait(n):
	for i in n:await physics_frame
func check(ok,msg):
	if not ok:
		print("FAIL ",msg," ",p.position)
		errors+=1
func walk(x,z):
	var target=Vector2(x,z)
	Input.action_press("up")
	Input.action_press("sprint")
	for i in 380:
		var d=target-Vector2(p.position.x,p.position.z)
		if d.length()<.22:break
		if d.length()<1.8:Input.action_release('sprint')
		p.rotation.y=atan2(-d.x,-d.y)
		await physics_frame
		if m.finished:break
	Input.action_release("up")
	Input.action_release("sprint")
	await wait(16)
	check(Vector2(p.position.x,p.position.z).distance_to(target)<.59,str(target))
func use(x,y,z):
	Input.action_release("up")
	await wait(16)
	var d=Vector3(x,y,z)-p.get_node("Head").global_position
	p.rotation.y=atan2(-d.x,-d.z)
	p.head.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
	await wait(3)
	print("use ",p.position,p.prompt.visible,p.prompt.text," AI ",h.state,h.position)
	check(p.prompt.visible,"interact")
	Input.action_press("interact")
	await wait(2)
	Input.action_release("interact")
	p.head.rotation.x=0
	await wait(4)
func door(x,s):
	await walk(x,9.44*s)
	await use(x,1.5,11*s)
	await wait(42)
	await walk(x,12.4*s)
func run():
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	m=current_scene
	p=m.player
	h=m.hunter
	p.set_process_input(false)
	await wait(20)
	for dst in [Vector3(-32.5,.35,-17.8),Vector3(-30.4,.35,14),Vector3(-6,.35,18),Vector3(4.4,.35,-14),Vector3(-16,.35,16),Vector3(-16,.35,-13),Vector3(-6,.35,-13),Vector3(5,.35,13),Vector3(-32,.35,0)]:
		var path=NavigationServer3D.map_get_path(m.get_world_3d().navigation_map,Vector3(7,.35,0),dst,true)
		check(path.size()>0 and path[-1].distance_to(dst)<.65,str(dst))
	await walk(9.45,0)
	await walk(9.45,-4)
	await walk(8,-5.7)
	await walk(8,-9)
	await walk(5,-9)
	check(m.outage and m.lift.locked,"outage")
	await door(5,-1)
	await walk(4.4,-14.1)
	await use(4.4,1.1,-15.84)
	await walk(5,-12.6)
	await walk(5,-9)
	await walk(-30,-9)
	await door(-30,-1)
	await walk(-32.5,-12.55)
	await walk(-32.5,-17.5)
	await use(-32.5,1.1,-19.2)
	await walk(-32.5,-12.55)
	await walk(-30,-12.5)
	await walk(-30,-9)
	await walk(-29,-8)
	await walk(-29,8)
	await door(-30,1)
	await walk(-30,14)
	await use(-31.84,1.1,14)
	await wait(660)
	await walk(-30,9)
	await walk(-6,9)
	await door(-6,1)
	await walk(-6,17.85)
	await use(-6,1.6,19.61)
	check(m.installed.size()==3,"power")
	check(not m.lift.locked and m.lift.final_stop,"elevator unlocked")
	await walk(-6,9)
	await wait(340)
	await walk(7.85,9)
	await walk(7.85,0)
	await walk(10.3,0)
	await wait(80)
	await walk(13.45,0)
	await wait(210)
	print("complete ",m.finished,m.get_node("Display/Result").text,errors)
	check(m.finished and m.installed.size()==3 and m.lift.state==4,"completion")
	if not errors:
		var event=InputEventKey.new()
		event.keycode=KEY_R
		event.pressed=true
		Input.parse_input_event(event)
		await wait(145)
		m=current_scene
		p=m.player
		check(not m.finished and not m.outage and not m.hunter.active and m.installed.is_empty(),"restart")
		check(get_nodes_in_group("local_player").size()==1,"single player")
		print("Restart at ",p.position,". Failures ",errors)
	quit(errors)
