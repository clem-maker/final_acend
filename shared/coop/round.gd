extends Node
## A fresh round owns one floor. Only the server steps gameplay.
var net
var field
var index: int
var level
var lift
var actors := {}
var lamps := {}
var loaded := {}
var controls := {}
var presses := {}
var targets := {}
var doors := []
var bag: Dictionary[StringName,int] = {}
var running := false
var travelling := false
var over := false
var tick := 0
var me
var hunter_target: Array = []
var animation_time := 0.0
var spectator: Camera3D
var watching := 0
var state_start := 0
var last_motion := -1
var status: Label
var slots: Array[Node3D] = []
var used: Array = []
const PICKUP := preload("res://shared/scenes/flashlight_pickup.tscn")

# The server decides the supply. Marker zero also serves a direct offline launch.
func prepare_supply():
	var item = level.find_child("FlashlightPickup",true,false)
	if not item: return
	var holder = item.get_parent()
	if not index:
		for i in 4: slots.append(holder.get_node("Torch%d" % i))
	else:
		for dx in [0.,-.19,.19,-.36]:
			var marker := Marker3D.new()
			marker.position = item.position + Vector3.RIGHT*dx
			marker.position.y = 1.122 if index==1 else .892
			holder.add_child(marker)
			slots.append(marker)
	item.free()
	restock()

func restock(ids := []):
	if slots.is_empty(): return
	var required := actors.size()-lamps.size()
	var existing := supply_ids()
	if ids:
		for k in existing.duplicate():
			if k not in ids:
				slots[k].get_parent().get_node("FlashlightPickup"+(str(k) if k else "")).free()
				existing.erase(k)
	while existing.size()>required:
		var i: int = existing.pop_back()
		slots[i].get_parent().get_node("FlashlightPickup"+(str(i) if i else "")).free()
	for i in slots.size():
		if existing.size()>=required: break
		if i in existing or (ids and i not in ids): continue
		var item := PICKUP.instantiate()
		item.name = "FlashlightPickup"+(str(i) if i else "")
		item.transform = slots[i].transform
		slots[i].get_parent().add_child(item)
		existing.append(i)

func give_lamp(actor, on: bool):
	var pickup := PICKUP.instantiate()
	add_child(pickup)
	actor.equipment.equip(pickup.get_node("Flashlight"),actor)
	pickup.queue_free()
	if not net.dedicated: actor.equipment.current.get_node("Beam").restore_power(on)


func add_returning(id: int, state: Array):
	var actor = load("res://shared/scenes/player.tscn").instantiate()
	actor.name = "Peer%d" % id
	actor.peer_id = id
	actor.inventory = bag
	actor.collision_layer = 2
	actor.collision_mask = 1
	actor.get_node("Head/Camera3D/InteractionRay").collision_mask = 1
	var cam = actor.get_node("Head/Camera3D")
	var socket := Node3D.new()
	socket.transform = cam.transform
	cam.replace_by(socket)
	cam.free()
	socket.name = "Camera3D"
	if net.dedicated:
		actor.get_node("AnimationController").free()
		actor.get_node("rigged_charakter").free()
	else:
		var tag := Label3D.new()
		tag.text = net.party[id][0]
		tag.font_size = 30
		tag.position.y = 2.26
		tag.pixel_size = .002
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.add_child(tag)
	actors[id] = actor
	actors.values()[0].get_parent().add_child(actor)
	actor.add_to_group("office_actor")
	actor.global_transform = state[0]
	field.decorate(actor)
	if state[1]!=null:
		lamps[id] = state[1]
		give_lamp(actor,state[1])
	restock()

func supply_ids() -> Array:
	var result := []
	for i in slots.size():
		var item = slots[i].get_parent().get_node_or_null("FlashlightPickup"+(str(i) if i else ""))
		if item and not item.is_queued_for_deletion(): result.append(i)
	return result

func setup(session, floor_index: int, carried: Dictionary) -> bool:
	net = session
	index = floor_index
	lamps = carried.duplicate()
	var packed := load(net.FLOORS[index]) as PackedScene
	if not packed or not packed.can_instantiate(): return false
	level = packed.instantiate()
	if not level: return false
	if index > 0 and not "coop_round" in level:
		level.free()
		return false
	var first = level.find_child("Player",true,false)
	lift = level.find_child("Elevator",true,false)
	if index>=2 and (not level.has_method("sample") or not level.has_node("Hunter") or not level.has_node("ArrivalLift/Arrival")):
		level.free()
		return false
	if not first or not first.has_method("simulate") or not lift or not lift.has_method("position_leaves"):
		level.free()
		return false
	var parent = first.get_parent()
	lift.coop_round = self
	if "coop_round" in level: level.coop_round = self
	var ids: Array = net.party.keys()
	if not net.dedicated:
		ids.erase(multiplayer.get_unique_id())
		ids.push_front(multiplayer.get_unique_id())
	for id in ids:
		var actor = first if actors.is_empty() else load("res://shared/scenes/player.tscn").instantiate()
		if actor != first:
			actor.name = "Peer%d" % id
			parent.add_child(actor)
		actors[id] = actor
		actor.peer_id = id
		actor.inventory = bag
		# Players cannot obstruct each other in the cabin or occlude pickup rays.
		actor.collision_layer = 2
		actor.collision_mask = 1
		actor.get_node("Head/Camera3D/InteractionRay").collision_mask = 1
		if not net.dedicated and id==multiplayer.get_unique_id():
			me = actor
		else:
			var cam = actor.get_node("Head/Camera3D")
			var socket := Node3D.new()
			socket.transform = cam.transform
			cam.replace_by(socket)
			cam.free()
			socket.name = "Camera3D"
		if net.dedicated:
			actor.get_node("AnimationController").free()
			actor.get_node("rigged_charakter").free()
	add_child(level)
	var spawn: Transform3D = first.global_transform
	if index>=2: spawn = level.get_node("ArrivalLift/Arrival").global_transform
	for id in actors:
		var actor = actors[id]
		var slot: int = net.party.keys().find(id)
		var offset: float = [0.0,-0.75,0.75,0.0][slot]
		actor.global_transform = spawn.translated_local(Vector3(offset,0,(-.84 if index else .84) if slot==3 else 0.0))
		actor.add_to_group("office_actor")
		if lamps.has(id):
			give_lamp(actor,lamps[id])
		if actor != me and not net.dedicated:
			var tag := Label3D.new()
			tag.text = net.party[id][0]
			tag.font_size = 30
			tag.position.y = 2.26
			tag.pixel_size = .002
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			actor.add_child(tag)
	prepare_supply()
	field=preload("res://shared/coop/field.gd").new()
	add_child(field)
	field.setup(self,level,index,me)
	doors = get_tree().get_nodes_in_group("office_door")
	if not net.dedicated:
		me.camera.make_current()
		var hud := CanvasLayer.new()
		hud.layer = 126
		add_child(hud)
		status = Label.new()
		hud.add_child(status)
		status.position = Vector2(30,124)
		status.add_theme_color_override("font_shadow_color",Color.BLACK)
		status.text = "Waiting for team…"
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		net.log_event("Simulation actors=%d cameras=%d" % [actors.size(),find_children("*","Camera3D",true,false).size()])

	return actors.size()==net.party.size() and (net.dedicated or is_instance_valid(me))

func drop(id: int) -> void:
	if not actors.has(id): return
	if watching==id: stop_watching()
	var old = actors[id]
	if old.station: old.station.release(old)
	actors.erase(id)
	if not net.dedicated:
		net.stock.erase(id)
		for helper in actors.values():
			if helper.rescuing==id:
				field.cancel(helper)
				helper.field_pose.patient=null
				helper.field_pose.grip=[]
	lamps.erase(id)
	controls.erase(id)
	presses.erase(id)
	loaded.erase(id)
	targets.erase(id)
	if old.name == &"Player":
		old.name = "Departed"
		var next = actors.values()[0]
		next.name = "Player"
		if "player" in level: level.player = next
	old.get_parent().remove_child(old)
	old.queue_free()
	if net.dedicated and actors.values().all(func(a):return a.down): finish(false)
	restock()

func should_trip() -> bool:
	var outside := false
	for actor in actors.values():
		if actor.down: continue
		if lift.to_local(actor.global_position).z < .42: return false
		if actor.position.x<2.8 or absf(actor.position.z)>6: outside = true
	return outside

func set_input(id: int, axis: Vector2, look: Vector2, flags: int) -> void:
	if not actors.has(id) or actors[id].down: return
	controls[id] = [axis.limit_length(),look,flags,Time.get_ticks_msec()]

func queue_action(id: int, button: int, look: Vector2) -> void:
	if not running or travelling or over or not actors.has(id) or actors[id].down: return
	if not presses.has(id): presses[id] = {}
	presses[id][button] = look

func aim(actor, look: Vector2) -> void:
	actor.rotation.y = wrapf(look.x,-PI,PI)
	actor.head.rotation.x = clampf(look.y,-1.553,1.553)
	actor.head.position.z = -.15-.095*smoothstep(.35,1.5,-actor.head.rotation.x)

func step_actor(id: int, delta: float) -> void:
	var actor = actors[id]
	var axis := Vector2.ZERO
	var flags := 0
	if not actor.station and controls.has(id) and Time.get_ticks_msec()-controls[id][3]<350:
		var cmd: Array = controls[id]
		axis = cmd[0]
		if not actor.down: aim(actor,cmd[1])
		flags = cmd[2]
	var buttons: Dictionary = presses.get(id,{})
	if field.assist(actor,flags&4 and axis.is_zero_approx() and not buttons.has(0),delta):
		presses.erase(id)
		return
	actor.simulate(delta,axis,bool(flags & 1),bool(flags & 2),buttons.has(0))
	if actor.station:
		if buttons.has(1) or buttons.has(0):
			var exit_view := buttons.has(1)
			if exit_view: actor.station.release(actor)
			else: actor.station.cycle(actor)
			net.broadcast("view",[id,exit_view])
		presses.erase(id)
		return
	if buttons.has(1):
		aim(actor,buttons[1])
		var action = actor.aimed_action()
		if not action: field.take(actor)
		if action:
			if index: level.hunter.investigate(actor.global_position)
			var path: NodePath = level.get_path_to(action)
			# Clients never supply target paths, item IDs, positions or outcomes.
			if action.get("kind")!=4 and index>0 and not action.get_parent().get_parent().is_in_group("office_door") and not action.has_meta("viewer"):
				used.append(path)
			action.interact(actor)
			if actor.equipment.current and not lamps.has(id): lamps[id] = false
			if action.has_meta("viewer"):
				if actor.station: net.broadcast("seated",[id,actor.station.view_id(actor)])
			else: net.broadcast("use",[id,path])
			net.log_event("Peer %d used %s" % [id,path])
	if buttons.has(2) and lamps.has(id):
		lamps[id] = not lamps[id]
		net.broadcast("light",[id,lamps[id]])
		net.log_event("Peer %d lamp %s" % [id,lamps[id]])
	presses.erase(id)

func step_cabin(delta: float) -> void:
	if lift.locked or loaded.size()!=actors.size(): return
	var all_inside := true
	for actor in actors.values():
		if actor.down: continue
		var p: Vector3 = lift.to_local(actor.global_position)
		if lift.automatic_open and lift.state==lift.State.CLOSED and absf(p.y)<1.3 and absf(p.x)<2 and p.z<2.8 and p.z>-.4:
			lift.open_doors()
		if p.z>=-.68-actor.capsule.radius or p.z<=-3.1 or absf(p.x)>=1.55 or absf(p.y)>1.3 or not actor.is_on_floor():
			all_inside = false
	if lift.automatic_close and lift.state==lift.State.OPEN and all_inside:
		lift.dwell += delta
		if lift.dwell >= lift.inside_delay:
			lift.close_doors()
			for actor in actors.values(): actor.velocity = Vector3.ZERO
	else: lift.dwell = 0

func arrive() -> void:
	if not net.dedicated or not travelling or over: return
	if index+1>=net.FLOORS.size():
		finish(true)
		return
	net.broadcast("fade",[])
	await get_tree().create_timer(.85).timeout
	if is_inside_tree(): net.begin.call_deferred(index+1)

func finish(success: bool) -> void:
	if not net.dedicated or over: return
	over = true
	net.log_event("Round ended success=%s" % success)
	net.broadcast("end",[success])

func stop_watching():
	if not watching: return
	if actors.has(watching):
		for part in watch_parts(actors[watching]): part.layers=part.get_meta("previous_layers")
	watching=0
	if is_instance_valid(spectator):
		spectator.clear_current(false)
		spectator.queue_free()
		spectator=null
	me.camera.make_current()
	me.get_node("HUD").show()

func watch_parts(actor) -> Array:
	var parts=actor.find_children("*","Label3D",true,false)
	parts.append(actor.get_node("rigged_charakter/Skeleton3D/HeadBone/HeadMesh"))
	return parts

func follow_survivor(cycle:=false):
	if not me.down or over:
		stop_watching()
		return
	var live=actors.keys().filter(func(peer):return actors[peer]!=me and not actors[peer].down)
	live.sort()
	if live.is_empty():
		stop_watching()
		return
	if live.has(watching) and (not cycle or live.size()==1): return
	var id:int=live[(live.find(watching)+1)%live.size()]
	stop_watching()
	watching=id
	var subject=actors[id]
	# Only the observer gets this camera. The subject retains a passive socket.
	spectator=Camera3D.new()
	spectator.near=me.camera.near
	spectator.cull_mask=me.camera.cull_mask
	spectator.set_cull_mask_value(20,true)
	spectator.set_cull_mask_value(19,false)
	for part in watch_parts(subject):
		part.set_meta("previous_layers",part.layers)
		part.layers=1<<18
	subject.camera.add_child(spectator)
	spectator.make_current()
	me.get_node("HUD").hide()

func _input(event: InputEvent) -> void:
	if net.voice.editing or not me or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_F10: net.leave.call_deferred()
	elif over and event.keycode==KEY_R: net.lobby.rpc_id(1,"retry")
	elif me.down and event.keycode==KEY_SPACE: follow_survivor(true)

func _physics_process(delta: float) -> void:
	tick += 1
	if not net.dedicated:
		render_players(delta)
		return
	if over: return
	if not running:
		if actors.is_empty() or loaded.size()!=actors.size(): return
		running = true
		net.log_event("Simulation running on floor %d" % index)
		net.broadcast("go",[])
	if not travelling:
		for id in actors:
			if loaded.has(id): step_actor(id,delta)
		step_cabin(delta)
	if tick%3==0:
		var states := []
		for id in actors:
			var a = actors[id]
			states.append([id,a.global_position,a.rotation.y,a.head.rotation.x,a.velocity,a.crouch_amount,a.grounded,a.is_sprinting,a.down,a.rescuing,a.care,net.stock.get(id,0)])
		var leaves := PackedFloat32Array()
		for door in doors: leaves.append(door.leaf.position.x)
		var monster := []
		if index==1:
			var h = level.hunter
			monster = [h.position,h.rotation.y,h.state,h.visible,level.outage,level.flicker.light_energy]
		if level.has_method("sample"):
			var h = level.hunter
			monster = [h.position,h.rotation.y,h.state,h.visible,level.sample()]
		if monster:
			if last_motion != monster[2]:
				last_motion = monster[2]
				state_start = tick
			monster.append(float(tick-state_start)/Engine.physics_ticks_per_second)
		var packet := [states,lift.state,lift.aperture,leaves,monster,travelling,field.gone]
		for id in actors: net.snapshot.rpc_id(id,net.epoch,packet)

func apply(kind: String, data: Array) -> void:
	match kind:
		"kit": field.pickup(data[0])
		"recovered": net.voice.sound("lock_latch_01.ogg")
		"disturbance": field.play_event(data[0],data[1])
		"go":
			running = true
			status.text = ""
		"seated":
			if actors.has(data[0]): level.resume_view(actors[data[0]],data[1])
		"view":
			if actors.has(data[0]) and actors[data[0]].station:
				var actor = actors[data[0]]
				if data[1]: actor.station.release(actor)
				else: actor.station.cycle(actor)
		"use":
			var action = level.get_node_or_null(data[1])
			if action and actors.has(data[0]):
				action.interact(actors[data[0]])
				if actors[data[0]].equipment.current and not lamps.has(data[0]): lamps[data[0]] = false
		"light":
			if not actors.has(data[0]): return
			var item = actors[data[0]].equipment.current
			lamps[data[0]] = data[1]
			if item and item.get_node("Beam").powered!=data[1]: item.use()
		"fade":
			get_node("/root/FloorTransition").fade(1,.8)
		"end":
			over = true
			stop_watching()
			if me.station: me.station.release(me)
			me.set_process_input(false)
			me.get_node("HUD").hide()
			if level.has_node("Display"): level.get_node("Display").hide()
			status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			status.add_theme_font_size_override("font_size",22)
			get_node("/root/FloorTransition").fade(1,.46)
			status.text = ("ASCEND     /     05     •     FLOOR CLEARED\nEmergency lift restored. End of current campaign.\n" if data[0] else "SIGNAL LOST") + "     [R] Vote to restart     [F10] Disconnect"

func receive(data: Array) -> void:
	field.gone=data[6]
	for row in data[0]: targets[row[0]] = row
	if lift.state!=data[1]:
		var sound = lift.opening_sound if data[1]==lift.State.OPENING else lift.closing_sound if data[1]==lift.State.CLOSING else null
		if sound:
			lift.get_node("Motor").stream = sound
			lift.get_node("Motor").play()
	lift.state = data[1]
	lift.position_leaves(data[2])
	for i in doors.size():
		var d = doors[i]
		var x: float = data[3][i]
		d.moving = false
		d.leaf.position.x = x
		d.open = x>1.67
		for action in [d.action,d.get_node("Button/Interaction")]:
			action.enabled = d.open or x<.01
			if not d.sealed: action.title = "Close door" if d.open else "Open door"
	hunter_target = data[4]
	if hunter_target:
		var h = level.hunter
		if hunter_target[3] and (not h.visible or h.position.distance_squared_to(hunter_target[0])>16.):
			# Never interpolate across a vent teleport or a late join.
			h.position = hunter_target[0]
			h.rotation.y = hunter_target[1]
			h.reset_physics_interpolation()
		h.visible = hunter_target[3]
		animation_time = hunter_target.back()
		h.state = hunter_target[2]
		if not "mode" in h or hunter_target[4][0]==0:
			var clip = [h.idle,h.walk,h.walk,h.run,h.idle,h.bite,h.walk,h.idle][h.state]
			h.play(clip)
			if h.anim and h.anim.current_animation==clip and h.anim.current_animation_length>0:
				var duration:float = h.anim.current_animation_length
				var at := fposmod(animation_time,duration)
				if h.anim.get_animation(clip).loop_mode==Animation.LOOP_NONE:
					at=minf(animation_time,duration)
				if absf(h.anim.current_animation_position-at)>.18: h.anim.seek(at,true)
		if level.has_method("restore"):
			level.restore(hunter_target[4])
			travelling = data[5]
			return
		if hunter_target[4] and not level.outage:
			level.outage = true
			lift.locked = true
			lift.get_node("ElevatorCall/Interaction").enabled = false
			lift.get_node("Indicator").text = "—"
			level.switch_lights(false)
			level.update_objective()
		level.flicker.light_energy = 1.6 if net.voice.prefs["Reduce flashes"] and level.outage else hunter_target[5]
	travelling = data[5]

func render_players(delta: float) -> void:
	if over:
		if net.message.begins_with("Restart votes"): status.text = net.message+"    [R] Vote   [F10] Disconnect"
		return
	var blend := 1.0-exp(-delta*24)
	if hunter_target:
		var h = level.hunter
		animation_time += delta
		h.position = h.position.lerp(hunter_target[0],blend)
		h.rotation.y = lerp_angle(h.rotation.y,hunter_target[1],blend)
	for id in actors:
		if not targets.has(id): continue
		var a = actors[id]
		var row: Array = targets[id]
		a.global_position = a.global_position.lerp(row[1],blend)
		if a!=me or row[9] or (row[8] and not a.down):
			a.rotation.y = lerp_angle(a.rotation.y,row[2],blend)
			a.head.rotation.x = lerp_angle(a.head.rotation.x,row[3],blend)
		a.velocity = row[4]
		a.apply_stance(lerpf(a.crouch_amount,row[5],blend))
		a.grounded = row[6]
		a.is_sprinting = row[7]
		if a.down!=row[8] and a==me:
			a.set_process_input(not row[8])
			a.head.rotation.y=0.
			if not row[8]:
				a.rotation.y=row[2]
				a.head.rotation.x=row[3]
		a.down=row[8]
		a.rescuing=row[9] if actors.has(row[9]) else 0
		a.care=row[10] if a.rescuing else 0.
		net.stock[id]=row[11]
		a.equipment.update_equipment(false)
	follow_survivor()
	if watching:
		var subject=actors[watching]
		subject.update_camera(delta)
		spectator.fov=subject.sprint_fov if subject.is_sprinting else subject.normal_fov
	me.report_position()
	me.update_camera(delta)
	var captured:bool = Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not net.voice.editing
	me.update_interaction(not me.down and not me.rescuing and not me.station and running and captured and not travelling)
	if not running: return
	if me.down:
		status.text = "Watching  %s    [Space] Next survivor" % net.party[watching][0] if watching else "Waiting for crew"
		return
	status.text = "" if captured else "[F10] Disconnect     Click to resume"
	if travelling: return
	if captured and actors.size()>1:
		if lift.state==lift.State.OPEN and lift.automatic_close and lift.to_local(me.global_position).z < -.9:
			status.text = "Waiting for crew in elevator"
		elif index==1 and not level.outage and not lift.final_stop and not should_trip():
			status.text = "Leave the elevator together"
	var look := Vector2(me.rotation.y,me.head.rotation.x)
	if tick%2==0:
		var axis := Input.get_vector("left","right","up","down") if captured else Vector2.ZERO
		var flags := int(Input.is_action_pressed("crouch"))+2*int(Input.is_action_pressed("sprint")) if captured else 0
		if captured and Input.is_action_pressed("interact"): flags|=4
		net.steer.rpc_id(1,net.epoch,axis,look,flags)
	if captured:
		var keys := ["jump","interact","flashlight"]
		for i in keys.size():
			if Input.is_action_just_pressed(keys[i]): net.action.rpc_id(1,net.epoch,i,look)
