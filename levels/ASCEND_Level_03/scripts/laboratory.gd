extends "res://shared/scripts/sector.gd"
var purged := false
var isolated := false
var warning: Label
var puddles := {}
var count := 0
var trap_clock := 0.0
const VENTS := [Vector3(0,.04,-13),Vector3(-13,.04,4),Vector3(13,.04,12),Vector3(0,.04,6),Vector3(13,.04,-5)]
const SLIME = preload("res://levels/ASCEND_Level_03/scripts/ooze.gdshader")

func build():
	lab = true
	tint = Color("7ea9cf")
	shell(["SECURITY","RESEARCH","CHEMICAL","OBSERVATION","CONTROL","CONTAINMENT"])
	lock_gate(["East2","E-8"],"Amber")
	lock_gate(["West2","W-8"],"Black")
	lock_gate(["West1","W8"],"Blue")
	prop("kit/Prop_Crate3",Vector3(1.34,0,21.6),Vector3(.84,.85,.82))
	for z in [-21,-13,-5,4,12,20]:
		for side in [-1,1]:
			var x: float = 2.45*side
			prop("kit/Prop_PipeHolder",Vector3(x,2.88,z),Vector3(3.92,.59,.79),PI/2,false)
			block(Vector3(x,3.2,z),Vector3(.11,.13,7.99),"+347b67")
			block(Vector3(x,.006,z),Vector3(.095,.01,6.45),"c5aa62")
			if z==-5 or z==12: prop("kit/Prop_Barrel_Large",Vector3(x,0,z),Vector3(.71,1.17,.71))
	for v in VENTS:
		prop("kit/Prop_Vent_Big",v-Vector3.UP*.04,Vector3(2,.035,1),0,false)
		prop("kit/Prop_Fan_Small",v+Vector3.UP*3.13,Vector3(1.71,.32,1.71),0,false)
	for s in [-1,1]:
		for z in [-16,0,16]:
			for i in [0,1,2,3]:
				var x: float = s*(6.1+1.36*i)
				if z==0 and s>0: continue
				prop("lab/counter_counter_3_shelves",Vector3(x,0,z-7.03),Vector3(1.35,.96,1.17))
				prop("lab/cabinet_cabinet_two_shelves",Vector3(x,1.74,z-7.55),Vector3(1.35,1.13,.61))
				vessels(x,z-7.02,.96,i)
			prop("kit/Column_Pipes",Vector3(s*11,0,z+4),Vector3(.83,3.48,.86))
			block(Vector3(s*11,2.82,z+4),Vector3(.9,.065,.9),"+52ba8e")
	# Badge office
	for x in [-7,-11,-15.8]:
		desk(x,19,PI)
		prop("server_rack",Vector3(x,0,23.2),Vector3(1.41,2.32,1),PI)
		prop("kit/Prop_Computer",Vector3(x,0,13),Vector3(.97,1.52,.62))
	evidence("Blue",Vector3(-6.47,.87,19),"469cff","BLUE   /   Chemical clearance\nReport 07   •   Material recovered live from the return vents.")
	# Wet bench and specimen processing
	for x in [7,10,15.4]:
		for z in [13,19]:
			bench(x,z)
	prop("lab/counter_counter_sink",Vector3(17,0,16),Vector3(1.3,1.39,1.16),-PI/2)
	# Chemical stores
	for z in [-4.6,4.6]:
		for x in [-7,-10,-15.35]:
			if x==-15.35 and z>0: continue
			prop("metal_shelf",Vector3(x,0,z),Vector3(2.34,2.45,.94))
			for i in 3:
				prop("kit/Prop_Barrel_Large",Vector3(x+i*.75-.75,0,z+1.12),Vector3(.65,1.16,.65))
	desk(-15.35,4.5,PI)
	evidence("Amber",Vector3(-14.86,.87,4.5),"ffaf3d","AMBER   /   Containment clearance\nReport 11   •   Direct light slows the colony. Avoid fresh trails.")
	# Observation gallery and emergency isolation terminal
	for x in [7,10,15.5]:
		pod(x,-5)
		desk(x,4.8,PI)
		block(Vector3(x,1.66,-2.36),Vector3(3,3.32,.16),"548b8a52",true)
		block(Vector3(x,.55,-2.36),Vector3(3.02,1.1,.19),"26343b")
		block(Vector3(x,2.91,-2.36),Vector3(3,.13,.19),"+27785d")
	terminal("Air",7,1.6,"Isolate air return")
	# Containment hall, breach at station C
	for x in [6.8,10.2,15.3]:
		pod(x,-20)
		pod(x,-12)
		for j in 3: spill(Vector3(x+j*.33,.017,-18.5+j*.33),.6+j*.13)
	prop("kit/Prop_Crate3",Vector3(16,0,-16),Vector3(1.23,.86,1.18),.17)
	evidence("Black",Vector3(16,.86,-16),"fc6166","BLACK   /   Incident command\nReport 19   •   Filter rupture. Isolate air in Observation before purging.")
	terminal("Purge",10,-14.5,"Purge chambers")
	prop("kit/Prop_Cable_1",Vector3(7,0,-15),Vector3(1.81,.06,2.72),.82,false)
	prop("kit/Prop_Computer",Vector3(6,0,-14),Vector3(1.31,.43,1.29),.72)
	for x in [6.8,10.2,15.3]:
		for z in [-20,-12,-5]:
			var sign_z: float = z+(1.02 if z!= -12 else -1.02)
			block(Vector3(x,.3,sign_z),Vector3(.66,.23,.09),"232b32")
			lettering(Vector3(x,.31,sign_z+(.06 if z!= -12 else -.06)),"C / %02d"%int(x),0.0 if z!= -12 else PI,1.98)
	for i in 4:
		block(Vector3(-.2+i*.14,2.4,-5.27),Vector3(.036,2.1-.18*i,.036),"0d1216",false)
	for z in [-10,6,21]:
		for s in [-1,1]:
			block(Vector3(3.21*s,1.5,z),Vector3(.22,.96,.4),"2b3534")
			block(Vector3(3.08*s,1.5,z),Vector3(.065,.61,.082),"+ed562b")
	# Control
	for z in [-21,-19,-17,-15,-13,-11]:
		prop("server_rack",Vector3(-17,0,z),Vector3(1.32,2.5,1.12),PI/2)
	for x in [-8,-11,-14.7]:
		for z in [-19.2,-12.4]:
			prop("kit/Prop_Computer",Vector3(x,0,z),Vector3(1.25,1.72,.69),0.0 if z< -16 else PI)
	terminal("Reset",-10,-16,"Disable containment lockdown")
	for x in [-2.7,2.7]:
		for z in [-18,-11,-3,8,18]:
			lamp(x,z,Color("4effac"),1.15,z==-11,2.92)
	if not server:
		warning = Label.new()
		$Display.add_child(warning)
		warning.position = Vector2(32,98)
		warning.modulate = Color("90ffbc")

func bench(x: float,z: float):
	block(Vector3(x,.44,z),Vector3(1.82,.88,2.9),"33454e",true)
	block(Vector3(x,.93,z),Vector3(1.93,.1,3.07),"92a7a4",true)
	for i in 3:
		block(Vector3(x,.24+i*.23,z),Vector3(1.85,.022,2.85),"162329")
	prop("lab/machine_microscope",Vector3(x+.41,.98,z+.74),Vector3(.25,.62,.38),.4)
	prop("lab/machine_centrifuge",Vector3(x-.36,.98,z-.78),Vector3(.53,.44,.47))
	vessels(x,z,.98,1)
	prop("lab/machine_electronic_scale",Vector3(x-.41,.98,z+.74),Vector3(.4,.13,.38))

func vessels(x: float,z: float,y: float,idx: int):
	prop("lab/bottle_test_tube_rack",Vector3(x-.25,y,z),Vector3(.49,.21,.17))
	for i in 3:
		var key: String = ["erlenmeyer_flask_medium","reagent_bottle_large","round_bottom_flask_medium"][(idx+i)%3]
		prop("lab/bottle_glassware_"+key,Vector3(x+.1+i*.19,y,z+.13*(i%2)),Vector3(.154,.32,.154))
	if idx==2: prop("lab/machine_desiccator",Vector3(x-.29,y,z-.32),Vector3(.38,.47,.38))

func pod(x: float,z: float):
	var base := Vector3(x,0,z)
	obstacle(base+Vector3.UP*1.65,Vector3(1.82,3.3,1.82))
	if server: return
	for i in 5:
		var obj := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.height = [3.,.46,.47,.063,.071][i]
		cylinder.top_radius = .79 if i==0 else .96
		cylinder.bottom_radius = cylinder.top_radius
		obj.mesh = cylinder
		obj.material_override = finish(["37be9477","2e3e41","2e3e41","+36a982","+319776"][i])
		art.add_child(obj)
		obj.position = base+Vector3.UP*[1.67,.23,3.2,.47,2.94][i]
	for i in 4:
		var theta := (i+.5)*PI*.5
		block(base+Vector3(.82*sin(theta),1.69,.82*cos(theta)),Vector3(.092,2.67,.092),"243034")
	for i in 6:
		var tissue := MeshInstance3D.new()
		tissue.mesh = SphereMesh.new()
		tissue.scale = Vector3(.89,.68,.78)
		tissue.position = base+Vector3(.24*sin(i),.6+i*.37,.22*cos(i))
		var flesh := ShaderMaterial.new()
		flesh.shader = SLIME
		tissue.material_override = flesh
		art.add_child(tissue)
	lamp(x,z+1.34,Color("49ed9a"),1.21,false,2.92)

func terminal(id: String,x: float,z: float,title: String):
	var pos := Vector3(x,0,z)
	block(pos+Vector3.UP*.73,Vector3(1.61,1.46,.64),"213032",true)
	block(pos+Vector3.UP*1.71,Vector3(1.61,.64,.58),"131f26",true)
	prop("kit/Prop_AccessPoint",pos+Vector3(0,.78,.32),Vector3(.57,.4,.32),0,false)
	lettering(pos+Vector3(0,1.75,.31),id.to_upper()+"    /    03",0,3.1)
	var indicator := Vector3(x,1.44,z+.357)
	block(indicator,Vector3(1.52,.064,.06),"+e76a40")
	var a = station(id,pos+Vector3(0,1.4,.51),Vector3(1.6,1.28,.42),title)
	a.requested.connect(func():
		feedback_at(pos+Vector3.UP*1.41)
		if collected.size()!=3: notify("Incident command card required")
		elif id=="Air": isolated = true
		elif not isolated: notify("Isolate the air return in Observation")
		elif id=="Purge": purged = true
		elif not purged: notify("Purge the tanks in Containment")
		else: unlock()
		if (id=="Air" and isolated) or (id=="Purge" and purged) or cleared:
			a.enabled = false
			block(indicator+Vector3.BACK*.034,Vector3(1.52,.068,.064),"+47dd8e")
		refresh_hud()
	)

func objective() -> String:
	var task := "Security   /   Find the blue card"
	if collected.has("Blue"): task = "Chemical   /   Recover amber clearance"
	if collected.has("Amber"): task = "Containment   /   Find incident command's black card"
	if collected.has("Black"): task = "Observation   /   Isolate air return"
	if isolated: task = "Containment   /   Purge chambers"
	if purged: task = "Control   /   Release lockdown"
	if cleared: task = "Lockdown lifted   /   North elevator"
	return "03    /    %d of 3    •    "%collected.size()+task

func spill(at: Vector3,r: float):
	if server: return null
	var patch := MeshInstance3D.new()
	patch.mesh = SphereMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SLIME
	patch.material_override = mat
	patch.scale = Vector3(2*r,.046,1.74*r)
	patch.position = at
	art.add_child(patch)
	return patch

func tick_sector(delta: float):
	trap_clock -= delta
	if hunter.visible and hunter.active and hunter.mode==0 and hunter.velocity.length()>.3 and trap_clock<=0:
		count += 1
		trap_clock = 1.15
		var point: Vector3 = hunter.position
		point.y = .024
		puddles[count] = [point,7.0,spill(point,.85)]
	for key in puddles.keys():
		puddles[key][1] -= delta
		if puddles[key][1]<=0:
			if not server: puddles[key][2].queue_free()
			puddles.erase(key)
	for actor in crew():
		actor.terrain_speed = 1.0
		for trail in puddles.values():
			if actor.position.distance_to(trail[0])<.84: actor.terrain_speed = .49
	if not server: show_warning(player)

func show_warning(actor):
	var slow := false
	for trail in puddles.values():
		if actor.position.distance_to(trail[0])<.84: slow = true
	warning.text = "Corrosive residue   /   Movement slowed" if slow else "Light disruption" if hunter.dazzled else "Movement in the ducts" if hunter.mode==2 else ""

func sample() -> Array:
	var marks := {}
	for key in puddles: marks[key] = puddles[key][0]
	return [hunter.mode,hunter.dazzled,marks]

func restore(packet: Array):
	hunter.mode = packet[0]
	hunter.dazzled = packet[1]
	if hunter.mode!=hunter.Mode.CRAWL: hunter.play(hunter.idle)
	var marks: Dictionary = packet[2]
	for key in marks:
		if not puddles.has(key): puddles[key] = [marks[key],0,spill(marks[key],.85)]
	for key in puddles.keys():
		if not marks.has(key):
			puddles[key][2].queue_free()
			puddles.erase(key)
	show_warning(player)
