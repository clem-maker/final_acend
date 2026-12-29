extends Node3D
const LOGS=[
"DISPATCH  /  23:16    The tower is empty. Someone keeps calling the lift from above.",
"PAYROLL  /  23:21    H. Vale clocked in again. We cancelled that badge in March.",
"ADMISSIONS  /  23:27    Vale asked us to disconnect the call bell. It rang inside the walls.",
"LAB  /  23:34    The culture responds to the lift motor. Each trip repeats the last pulse.",
"WATCH  /  23:39    All beds accounted for. Camera 03 still shows a patient walking north.",
"SERVICE  /  23:45    We cut the mains. The lift began supplying the building."]
const SPOTS=[
[Vector3(1.63,.002,62.55)],
[Vector3(-28.45,.25,13.2),Vector3(-7.3,.25,15.2),Vector3(-28.4,.25,-13.7)],
[Vector3(-12.5,.02,14),Vector3(15,.02,3.55),Vector3(-12,.02,-17.5)],
[Vector3(-6.3,.02,15.1),Vector3(-12,.02,2.7),Vector3(12,.02,-16.5)],
[Vector3(-9,.02,13.85),Vector3(9.2,.02,14.4),Vector3(8.7,.02,-15.3)],
[Vector3(-12,.02,14.6),Vector3(-13,.02,-.6),Vector3(-12,.02,-17.45)]]
const NOISE=["step_metal_01.ogg","door_knock_1.wav","big_distant_thump_1.wav","door_slam_01.ogg","light_flicker_buzz.ogg","chain_rattle.ogg","creature_growl_low.ogg","pipe_backup_1.wav","metal_clank.ogg"]
var net
var room
var floor_id
var scene
var me
var crew
var lift
var boxes=[]
var gone=0
var hud
var tint
var next=0.
var delay=0.
var rng=RandomNumberGenerator.new()
var mode
var authority
var fx=0.
var cue=-1
var foot={}
var cabin_light=0.
var inside_display:Label3D
var original=""
var flash
var label_time=0.
var ambience
var added_effect=false
var online=false
var timer=0.
var doc
var mission

func setup(world,stage,num,local):
	net=get_node("/root/Coop")
	room=world
	online=room!=null
	authority=net.dedicated or not online
	scene=stage
	floor_id=num
	me=local
	lift=scene.find_child("Elevator",true,false)
	crew=room.actors if online else {0:me}
	mode=net.settings[0]
	rng.seed=net.settings[3]+num*971
	if not online and not num:
		net.stock.clear()
		net.claims.clear()
	gone=net.claims.get(num,0) if authority else 0
	var locs=SPOTS[num].duplicate()
	if num: locs.push_back(locs.pop_at(rng.randi_range(0,2)))
	for i in (1 if not num or mode>=2 else 2):
		var spot=locs[i]
		var query=PhysicsRayQueryParameters3D.create(spot+Vector3.UP*.43,spot-Vector3.UP*.7,1)
		var floor_hit=get_world_3d().direct_space_state.intersect_ray(query)
		if floor_hit: spot=floor_hit.position
		else: spot.y=[0.,.25,0.,0.,0.,0.][num]
		var point=Node3D.new()
		add_child(point)
		point.global_position=spot
		boxes.append(point)
		if not net.dedicated:
			var model=load("res://shared/coop/props.gd").new()
			point.add_child(model)
			model.equipment("kit")
			var light=OmniLight3D.new()
			point.add_child(light)
			light.position.y=.35
			light.light_energy=.34
			light.omni_range=.94
			light.light_color=Color("ffcc9a")
	if num:
		var h=scene.hunter
		h.hearing*=[.76,1.,1.16,1.29][mode]
		h.sight*=[.8,1.,1.12,1.24][mode]
		h.chase_speed*=[.9,1.,1.08,1.16][mode]
		h.grace*=[1.4,1.,.84,.7][mode]
		h.lost_time*=[.68,1.,1.3,1.6][mode]
		h.search_time=[2.5,3.5,5.,7.][mode]
		if mode>=2 or (net.settings[3] and rng.randf()<.35): h.waypoint=rng.randi_range(0,h.route.size()-1)
		if num in [2,3]:
			for key in (["Ward","Theatre"] if num==2 else ["Amber","Blue"]):
				var evidence=scene.get_node_or_null("Structure/"+key)
				if evidence: evidence.position.x+=rng.randf_range(-.16,.16)
	schedule()
	if net.dedicated: return
	var layer=CanvasLayer.new()
	layer.layer=124
	add_child(layer)
	tint=ColorRect.new()
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.color=Color.TRANSPARENT
	hud=Label.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hud.position.y-=68
	hud.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_color_override("font_color",Color("ffd098"))
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_font_size_override("font_size",17)
	ambience=AudioStreamPlayer.new()
	ambience.stream=load(net.voice.DIR+"amb_"+["wind_night","fluorescent_hum","distant_rumble","fluorescent_hum","distant_rumble","distant_rumble"][num]+"_loop.ogg")
	ambience.bus="Ambience"
	ambience.volume_db=-25
	ambience.pitch_scale=[.88,.8,1.23,.56,.7,.5][num]
	add_child(ambience)
	if num:
		var bus=AudioServer.get_bus_index("Ambience")
		if not AudioServer.get_bus_effect_count(bus):
			AudioServer.add_bus_effect(bus,AudioEffectReverb.new())
			added_effect=true
		var reverb=AudioServer.get_bus_effect(bus,0)
		if reverb is AudioEffectReverb:
			reverb.wet=[0.,.09,.22,.15,.19,.28][num]
			reverb.room_size=[0.,.4,.8,.54,.75,.9][num]
	ambience.finished.connect(ambience.play)
	ambience.play()
	flash=OmniLight3D.new()
	lift.add_child(flash)
	flash.position=Vector3(0,2,-1.7)
	flash.light_color=Color("ff3917")
	flash.omni_range=3.
	flash.light_energy=0.
	cabin_light=lift.get_node("Downlight").light_energy
	inside_display=lift.get_node("Indicator").duplicate()
	lift.add_child(inside_display)
	inside_display.position=Vector3(0,2.38,-3.04)
	inside_display.pixel_size=.004
	for a in crew.values(): decorate(a)
	doc=Label3D.new()
	doc.text="▤   DISPATCH   /   "+str(num)+"    [Tab]"
	doc.pixel_size=.00125
	doc.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	doc.modulate=Color("ffcd90")
	boxes[0].add_child(doc)
	doc.position.y=.24
	mission=load("res://shared/coop/mission.gd").new()
	add_child(mission)
	mission.setup.call_deferred(self)

func decorate(a):
	if net.dedicated: return
	var gear=load("res://shared/coop/props.gd").new()
	a.add_child(gear)
	gear.attach(a)

func schedule():
	next=rng.randf_range(24.,51.)*[1.45,1.,.79,.61][mode]
	if OS.is_debug_build() and "--fast-events" in OS.get_cmdline_user_args(): next=4.

func can_reach(a,p):
	var origin=a.head.global_position
	if origin.distance_to(p)>2.47: return false
	var ray=PhysicsRayQueryParameters3D.create(origin,p,1)
	ray.exclude=[a.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func nearby(a):
	for i in boxes.size():
		if gone & (1<<i): continue
		var point=boxes[i].global_position+Vector3.UP*.09
		if -a.head.global_basis.z.dot(a.head.global_position.direction_to(point))>.95 and can_reach(a,point): return i
	return -1

func take(a):
	var i=nearby(a)
	if i<0: return false
	gone|=1<<i
	net.claims[floor_id]=gone
	net.stock[a.peer_id]=net.stock.get(a.peer_id,0)+1
	if floor_id: scene.hunter.investigate(a.global_position)
	if online: net.broadcast("kit",[i])
	else: pickup(i)
	return true

func pickup(i):
	gone|=1<<i
	boxes[i].hide()
	label_time=5
	net.voice.sound("lock_latch_01.ogg",-14.)

func candidate(a):
	for b in crew.values():
		if not b.down or a==b or not b.grounded: continue
		if a.position.distance_to(b.position)>1.65: continue
		if can_reach(a,b.global_position+Vector3.UP*.31): return b
	return null

func cancel(a):
	a.rescuing=0
	a.care=0.

func hit(a):
	if not authority or not online or room.travelling or room.over or a.down or a.recovery>0: return
	if a.station:
		a.station.release(a)
		net.broadcast("view",[a.peer_id,true])
	room.controls.erase(a.peer_id)
	room.presses.erase(a.peer_id)
	a.down=true
	a.is_sprinting=false
	cancel(a)
	a.velocity=Vector3.ZERO
	for b in crew.values():
		if b.rescuing==a.peer_id: cancel(b)
	if crew.values().all(func(b):return b.down): room.finish(false)

func assist(a,held,dt):
	a.recovery=maxf(0.,a.recovery-dt)
	if a.down:
		# A mid-jump hit still has to settle on the floor.
		if not a.grounded: a.simulate(dt,Vector2.ZERO,false,false,false)
		cancel(a)
		return true
	var b=candidate(a) if held and not a.station and net.stock.get(a.peer_id,0)>0 else null
	if not b or crew.values().any(func(other):return other!=a and other.rescuing==b.peer_id):
		cancel(a)
		return false
	if a.rescuing!=b.peer_id: cancel(a)
	a.rescuing=b.peer_id
	a.care+=dt/[7.,9.,10.,12.][mode]
	a.velocity=Vector3.ZERO
	a.is_sprinting=false
	a.rotation.y=atan2(a.position.x-b.position.x,a.position.z-b.position.z)
	if a.care>=1.:
		net.stock[a.peer_id]-=1
		b.down=false
		b.recovery=3.
		cancel(a)
		net.broadcast("recovered",[b.peer_id])
	return true

func trigger(kind,at):
	if not authority or not net.settings[2 if kind>=9 else 1]: return
	if online: net.broadcast("disturbance",[kind,at])
	else: play_event(kind,at)

func ride():
	if not authority or not net.settings[2]: return 0.
	if rng.randf()>[.28,.52,.7,.91][mode] and not (OS.is_debug_build() and "--fast-events" in OS.get_cmdline_user_args()): return 0.
	trigger(rng.randi_range(9,11),lift.to_global(Vector3(0,1.34,-2)))
	return 1.65

func play_event(kind,at):
	cue=kind
	fx=1.6 if kind>=9 else 1.3
	if kind in [4,9,10,11]: net.voice.interference=2.
	if kind==8:
		for door in get_tree().get_nodes_in_group("office_door"):
			if door.global_position.is_equal_approx(at) and not door.has_meta("scored"):
				door.set_meta("scored",true)
				# Scars travel with the panel. Its collider and lock remain intact.
				var marks=load("res://shared/coop/props.gd").new()
				door.leaf.add_child(marks)
				for side in [-1,1]:
					for i in 4:
						var scratch=marks.piece(marks,Vector3(.1*i-.26,1.34+.035*i,.069*side),Vector3(.016,.68-i*.068,.007),"725339")
						scratch.rotation.z=.42+.033*i
				break
	if kind==10:
		original=lift.get_node("Indicator").text
		lift.get_node("Indicator").text="▼   13"
	net.voice.sound(NOISE[kind] if kind<9 else ["light_flicker_buzz.ogg","chain_rattle.ogg","door_knock_1.wav"][kind-9],-10.,"vfx",at)

func _physics_process(dt):
	if online and (not room.running or room.over): return
	if authority and ((not online and lift.state!=lift.State.DEPARTING) or (online and not room.travelling)):
		next-=dt
		if next<=0:
			schedule()
			if net.settings[1] and crew.size():
				var a=crew.values()[rng.randi_range(0,crew.size()-1)]
				var kind=[0,0,1,1,2,2,3,4,4,5,6,7,8][rng.randi_range(0,12)]
				var at=a.global_position+a.global_basis.z*rng.randf_range(2.,6.)+Vector3.UP*(3. if kind==5 else 1.)
				if kind==8:
					for door in get_tree().get_nodes_in_group("office_door"):
						if not door.open and door.global_position.distance_to(a.global_position)<9:
							at=door.global_position
							break
				if kind==3:
					for door in get_tree().get_nodes_in_group("office_door"):
						if door.open and not door.moving and not door.sealed and not door.occupied() and door.global_position.distance_to(a.global_position)<11:
							at=door.global_position
							door.toggle()
							break
				trigger(kind,at)
	if net.dedicated: return
	if not online and not net.voice.editing and Input.is_action_just_pressed("interact") and not me.station and not me.aimed_action() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: take(me)
	fx=maxf(0.,fx-dt)
	label_time=maxf(0.,label_time-dt)
	if fx==0 and cue==10:
		lift.get_node("Indicator").text=original
		cue=-1
	inside_display.text=lift.get_node("Indicator").text
	if cue>=9: lift.get_node("Downlight").light_energy=cabin_light*(1.-smoothstep(0.,.42,fx))
	flash.light_energy=1.6*minf(fx*4,1.) if cue>=9 else 0.
	var pulse=sin(fx*17)*.12 if not net.voice.prefs["Reduce flashes"] else 0.
	tint.color=Color(.012,.009,.009,(.47+pulse)*smoothstep(0.,.4,fx) if cue in [4,9] else 0.)
	var info=""
	for i in boxes.size(): boxes[i].visible=not (gone & (1<<i))
	for actor in crew.values():
		actor.field_pose.help_up=0.
	for actor in crew.values():
		if actor.rescuing and crew.has(actor.rescuing):
			var patient_pose=crew[actor.rescuing].field_pose
			patient_pose.help_up=smoothstep(.86,1.,actor.care)
			actor.field_pose.patient=patient_pose
		else:
			actor.field_pose.patient=null
		if actor.grounded and actor.velocity.length()>1.4 and not actor.down:
			foot[actor.peer_id]=foot.get(actor.peer_id,0.)-dt
			if foot[actor.peer_id]<=0:
				foot[actor.peer_id]=.32 if actor.is_sprinting else .51
				var surface=["gravel","wood","concrete","metal","concrete","metal"][floor_id]
				net.voice.sound("step_"+surface+"_0"+str(randi_range(1,2))+".ogg",-23. if actor.crouch_amount>.1 else -15.,"vfx",actor.global_position)
	if floor_id and scene.hunter.visible:
		timer-=dt
		if timer<0:
			net.voice.sound("breath_slow_01.ogg",-18.,"vfx",scene.hunter.global_position)
			timer=randf_range(6.,13.)
	var patient=candidate(me)
	if me.down: info="DOWN   /   Waiting for first aid"
	elif me.rescuing: info="TREATING    "+str(int(me.care*100))+"%    /    Hold E"
	elif patient: info="Hold E    /    Revive" if net.stock.get(me.peer_id,0) else "First aid kit needed"
	elif label_time>0: info=LOGS[floor_id]
	elif nearby(me)>=0 and not me.station: info="[E]    First aid kit"
	elif online:
		info="KITS   "+str(net.stock.get(me.peer_id,0))+"     /     "+("MIC OFF" if net.voice.muted else "RADIO" if net.voice.radios.has(me.peer_id) else "MIC ON")+"    ·    F9"
		if mode==3: info=""
	hud.text=info
	hud.visible=not me.station

func _exit_tree():
	if ambience:
		ambience.stop()
		if is_instance_valid(net) and is_instance_valid(net.voice): net.voice.stop_effects()
		var bus=AudioServer.get_bus_index("Ambience")
		if added_effect and bus>=0 and AudioServer.get_bus_effect_count(bus): AudioServer.remove_bus_effect(bus,0)
