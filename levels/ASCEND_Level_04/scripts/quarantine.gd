extends "res://shared/scripts/plant.gd"

const FEEDS = [
	[Vector3(-3.4,3.35,21),Vector3(0,1.3,6),"SOUTH CHECKPOINT"],
	[Vector3(-16,3.32,10),Vector3(-9,1,16),"EMERGENCY POWER"],
	[Vector3(3.4,3.36,5),Vector3(-1,1,-7),"CELL BLOCK"],
	[Vector3(5,3.26,-9),Vector3(12,1,-19),"EVAC CONTROL"],
	[Vector3(16,3.28,21),Vector3(9,1,13),"WATCH OFFICE"]]
var vents := [Vector3(-12,.08,4),Vector3(12,.08,18),Vector3(12,.08,4),Vector3(-10,.08,-17)]
var booths := {}
var viewers := {}
var view: Camera3D
var power := false
var released := false
var feed_label: Label
var warning := -1
var vent_lights := []

func build():
	wide = 4.
	plant(17,4.)
	for side in [-1,1]:
		var x: float = side*4.
		for interval in [[-24.,-15.8],[-14.2,-.8],[.8,13.2],[14.8,24.]]:
			var mid: float = (interval[0]+interval[1])/2
			var extent: float = interval[1]-interval[0]
			block(Vector3(x,2,mid),Vector3(.22,4,extent),wall,true)
			block(Vector3(x-.13*side,.61,mid),Vector3(.07,1.16,extent),"stone")
			block(Vector3(x-.13*side,1.27,mid),Vector3(.07,.063,extent),"952f20")
		for z in [-8,8]:
			partition(Vector3(7*side,0,z),6)
			partition(Vector3(15.3*side,0,z),3.4)
			for k in range(7):
				block(Vector3((6+k*.54)*side,.01,z+side*.4),Vector3(.31,.018,.65),"b88145",false,.45)
		for j in 3:
			var z: int = [14,0,-15][j]
			var label: String = (["01  /  GENERATOR","WEST CELLS","EVIDENCE STORES"] if side<0 else ["02  /  CCTV","EAST CELLS","03  /  EVAC"])[j]
			passage(("W" if side<0 else "E")+str(j),x,z,-side*PI/2,label)
			block(Vector3(x,3.72,z),Vector3(.23,.56,1.61),wall,true)
			for s in [-1,1]:
				lamp(11*side,z+s*3.4,Color("d1463c") if j==1 else Color("afcfd1"),2.9,s==side)
		pipe(3.52*side,3.55,.14)
		for z in [-19,-10,-4,4,10,19]:
			block(Vector3(3.88*side,2.95,z),Vector3(.22,.21,.9),"+fc3428")
			lettering(Vector3(3.86*side,1.94,z),"Q  /  "+str(24-z),-side*PI/2,5.1,"bbada1")
		for z in [-4,4]: cell(side,z)
		for z in [-17,17]: prop(BANK,Vector3(side*16.36,0,z),Vector3(2.27,2.21,.77),side*PI/2)
	for z in [-21,-13,-5,2,10,18,22]:
		lamp(0,z,Color("de3729") if z in [-13,2,10] else Color("c2d5dd"),3.12,z in [-5,18],3.72)
	lettering(Vector3(0,2.94,12),"01   POWER   ‹       /       ›   SURVEILLANCE   02",0,3.45)
	block(Vector3(0,2.96,11.9),Vector3(5.5,.57,.135),"151b20")
	for x in [-2,2]: line3(Vector3(x,3.2,12),Vector3(x,4,12),.026,wall)
	prop(BLAST,Vector3(-2.87,.02,-5.1),Vector3(2.56,2.73,.46),.46)
	prop(CAMERA,Vector3(-2.25,.04,-4.24),Vector3(.64,.39,.45),.67,false)
	cable(Vector3(-3,3.81,-3),Vector3(2,3.85,-6),1.2)
	for vent in vents:
		if not server:
			var beacon := OmniLight3D.new()
			beacon.position = vent+Vector3.UP*2.7
			beacon.light_color = Color("ff771b")
			beacon.omni_range = 4.5
			beacon.light_energy = 0.
			art.add_child(beacon)
			vent_lights.append(beacon)
		prop(VENT,Vector3(vent.x,3.48,vent.z),Vector3(1.75,.39,1.5),0,false)
		block(Vector3(vent.x,3.5,vent.z),Vector3(1.52,.04,1.14),"121518")
	# Ducts cross the cell corridor. Their exits are announced on both peers.
	for x in [-12,0,12]:
		prop("vent_duct",Vector3(x,3.42,-.5),Vector3(1.3,.51,18.3),0,false)
	for x in [-14,-8]:
		machine("portable_generator",Vector3(x,0,10.6),Vector3(3.45,2.16,2.38))
		machine("barrel_03",Vector3(x,0,18.6),Vector3(.86,1.22,.86))
	button("Power",Vector3(-10,1.4,11.86),"Start emergency generator")
	block(Vector3(-10,.65,11.86),Vector3(.65,1.3,.23),wall,true)
	for x in [7,10,13]:
		prop("metal_desk",Vector3(x,0,11.4),Vector3(2.95,.84,1.1))
		for y in [1.32,2.26]:
			block(Vector3(x,y,10.97),Vector3(2.68,.9,.19),"1c2528")
			block(Vector3(x,y,11.08),Vector3(2.52,.77,.04),"355356")
			lettering(Vector3(x,y,11.12),"•   CAM  /  "+str(x)+( "    /   LOST" if y>2 else "    /   LIVE"),0,2.4,"97cbbf")
	button("Surveillance",Vector3(8,1.33,12.01),"View security feeds")
	panels.Surveillance.set_meta("viewer",true)
	button("Lockdown",Vector3(11,1.33,12.01),"Release containment lockdown")
	for i in FEEDS.size():
		var a: Vector3 = FEEDS[i][0]
		prop(CAMERA,a-Vector3.UP*.13,Vector3(.34,.26,.45),a.direction_to(FEEDS[i][1]).signed_angle_to(Vector3.FORWARD,Vector3.DOWN),false)
		block(a-Vector3.UP*.11,Vector3(.086,.045,.086),"+f9311c")
	for i in 3:
		rack(-14,-21+i*4.,3)
		prop("server_rack",Vector3(15.8,0,-12-i*2),Vector3(1.24,2.44,1),-PI/2)
	block(Vector3(10,1.22,-18.5),Vector3(4.5,2.44,.7),wall,true)
	button("Evacuate",Vector3(10,1.42,-18.02),"Activate emergency evacuation")
	lettering(Vector3(10,2.19,-18.1),"Q  /  EVACUATION",0,4)
	for at in [Vector3(-2.79,0,10.5),Vector3(2.7,0,-10),Vector3(-6,0,-2),Vector3(6,0,3),Vector3(14,0,17),Vector3(-15,0,14)]:
		locker(at)
	for id in ["E2"]:
		lock_gate([id],"Control")
	if not server:
		feed_label = Label.new()
		$Display.add_child(feed_label)
		feed_label.position = Vector2(32,86)
		feed_label.add_theme_color_override("font_color",Color("d9b677"))
		feed_label.add_theme_font_size_override("font_size",17)

func cell(side: int,z: int):
	var x := 8.*side
	for dz in [-2.7,2.7]:
		block(Vector3(6.1*side,1.74,z+dz),Vector3(4.2,3.48,.18),"stone",true)
	var breached := side<0 and z<0
	if not breached: obstacle(Vector3(x,1.72,z),Vector3(.18,3.44,5.4))
	else:
		for s in [-1,1]: obstacle(Vector3(x,1.72,z+s*1.95),Vector3(.18,3.44,1.5))
	for i in range(-10,11):
		if breached and abs(i)<5: continue
		var b := Vector3(x,0,z+i*.25)
		line3(b,b+Vector3(.9 if breached and abs(i)==5 else 0.,3.45,0),.044,"oxide")
	block(Vector3(x,3.33,z),Vector3(.3,.34,5.52),wall)
	prop("surgery_bed",Vector3(5.26,0,z),Vector3(.98,1.12,2.24),.32 if breached else 0.)
	lettering(Vector3(x-side*.15,2.35,z+2.55),"SUBJECT  "+str(z+9+side),0,3.2)
	lamp(6*side,z,Color("ff2c19"),2.3,breached)
	if breached:
		prop("gas_can",Vector3(-9.2,0,z+1),Vector3(.44,.55,.3),1.2)
		cable(Vector3(-7,3.5,z),Vector3(-8.1,1.05,z+1.3),.65)

func locker(at: Vector3):
	var id := "Locker"+str(booths.size())
	var a = station(id,at+Vector3.UP*1.16,Vector3(1.19,2.32,1.23),"Open hiding locker")
	a.set_meta("viewer",true)
	a.operated.connect(enter_booth.bind(id))
	for s in [-1,1]: block(at+Vector3(.575*s,1.16,0),Vector3(.064,2.32,1.19),wall)
	block(at+Vector3(0,1.16,-.56),Vector3(1.12,2.32,.08),wall)
	block(at+Vector3(0,2.29,0),Vector3(1.19,.06,1.2),wall)
	var hinge := Node3D.new()
	art.add_child(hinge)
	hinge.position = at+Vector3(-.55,0,.57)
	if not server:
		for pair in [[1.14,0.57],[.71,1.965],[.057,1.225],[.057,1.355],[.057,1.485],[.057,1.595]]:
			block(at+Vector3(0,pair[1],.57),Vector3(1.1,pair[0],.065),wall)
			art.get_child(-1).reparent(hinge)
		block(at+Vector3(.38,.93,.62),Vector3(.065,.24,.1),"9ea5a2")
		art.get_child(-1).reparent(hinge)
		lettering(at+Vector3(0,2.04,.61),"HIDE    /    "+str(booths.size()+1),0,2.4).reparent(hinge)
	booths[id] = {"at":at,"hinge":hinge,"action":a,"open":false,"actor":null}

func swing(b: Dictionary,opened: bool):
	b.open = opened
	b.action.title = "Enter locker" if opened else "Open hiding locker"
	if not server:
		if b.has("tween") and b.tween.is_valid(): b.tween.kill()
		b.tween = create_tween().set_trans(Tween.TRANS_SINE)
		b.tween.tween_property(b.hinge,"rotation:y",-1.56 if opened else 0.,.39)
		feedback_at(b.at)

func enter_booth(actor: CharacterBody3D,id: String):
	var b: Dictionary = booths[id]
	if b.actor or actor.station: return
	if not b.open:
		swing(b,true)
		return
	b.actor = actor
	b.action.enabled = false
	swing(b,false)
	resume_view(actor,id)

func resume_view(actor: CharacterBody3D,id: String):
	if actor.station: return
	actor.station = self
	viewers[actor] = id
	actor.velocity = Vector3.ZERO
	if booths.has(id):
		var b: Dictionary = booths[id]
		if b.open: swing(b,false)
		b.actor = actor
		b.action.enabled = false
		actor.concealed = true
		actor.global_position = b.at-Vector3.UP*.184
		actor.rotation.y = PI
		actor.head.rotation.x = 0.
	if not actor.camera is Camera3D: return
	view = Camera3D.new()
	art.add_child(view)
	view.near = .025
	view.fov = 78.
	view.make_current()
	actor.get_node("HUD").hide()
	if actor.concealed:
		view.position = booths[id].at+Vector3(0,1.42,.34)
		view.rotation.y = PI
		view.set_cull_mask_value(20,false)
		feed_label.text = "HIDDEN    /    [E] Leave locker"
	else: show_feed(actor)

func view_id(actor): return viewers[actor]

func cycle(actor):
	if actor.concealed: return
	viewers[actor] = str((int(viewers[actor])+1)%FEEDS.size())
	if actor.camera is Camera3D: show_feed(actor)

func show_feed(actor):
	var i := int(viewers[actor])
	var pair: Array = FEEDS[i]
	view.position = pair[0]+pair[0].direction_to(pair[1])*.38
	view.look_at(pair[1])
	view.set_cull_mask_value(20,true)
	feed_label.text = "●   CAM 0%d   /   %s     [SPACE] Switch    [E] Leave" % [i+1,pair[2]]

func release(actor):
	if not viewers.has(actor): return
	if actor.concealed:
		var b: Dictionary = booths[viewers[actor]]
		b.actor = null
		b.action.enabled = true
		actor.global_position = b.at+Vector3(0,-.17,1.17)
		actor.concealed = false
		swing(b,true)
	actor.station = null
	viewers.erase(actor)
	if actor.camera is Camera3D:
		actor.camera.make_current()
		actor.get_node("HUD").show()
		view.queue_free()
		feed_label.text = ""

func operate(actor: CharacterBody3D,id: String):
	match id:
		"Power":
			power = true
			notify("Watch office online. Release containment at the east console.")
		"Surveillance":
			if power: resume_view(actor,"0")
			else: notify("No signal   /   Start the west generator")
			return
		"Lockdown":
			if not power:
				notify("No power   /   West generator offline")
				return
			released = true
			collected.Control = true
			notify("Containment open   /   Evacuation control is north-east")
		"Evacuate":
			if not released:
				notify("Disable lockdown in the watch office")
				return
			unlock()
	panels[id].enabled = false
	signal_at(id,"ONLINE")

func objective():
	if cleared: return "04   /   Evacuation active   •   North elevator"
	if released: return "04   /   Activate evacuation   •   North-east control"
	if power: return "04   /   Disable lockdown   •   East watch office"
	return "04   /   Restore security power   •   West generator"

func _process(_delta):
	if server or not is_node_ready(): return
	for i in vent_lights.size(): vent_lights[i].light_energy = (2.8+sin(elapsed*18.)*2.6) if i==hunter.outlet else 0.
	if hunter.outlet!=warning:
		warning = hunter.outlet
		if warning>=0:
			notify("Duct pressure rising   /   Stay clear of overhead vents")
			clank.position = vents[warning]+Vector3.UP*3.
			clank.stream = noise(3)
			clank.play()

func sample() -> Array:
	var mask := 0
	var i := 0
	for b in booths.values():
		if b.open: mask |= 1<<i
		i += 1
	return [hunter.outlet,mask]

func restore(packet: Array):
	hunter.outlet = packet[0]
	var i := 0
	for b in booths.values():
		var opened := bool(packet[1] & (1<<i))
		if b.open!=opened and not b.actor: swing(b,opened)
		i += 1
