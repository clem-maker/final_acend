extends "res://shared/scripts/plant.gd"

const ORDER := ["Return","Intake","Bypass"]
const VENTS := [Vector3(-4,0,6), Vector3(3.6,0,-9), Vector3(15,0,-13)]
var power := false
var isolated := false
var flow := 0
var routed := false
var cycle_time := 0.
var press: Node3D
var jets := []
var sirens := []
var switches := {}
var last_window := -1
var flash: OmniLight3D
var steam: AudioStreamPlayer3D

func build():
	wide = 9.
	plant(21,8.4)
	# West service rooms connect via the rear utility tunnel and the turbine hall.
	for interval in [[-24.,-16.8],[-15.2,-.8],[.8,15.2],[16.8,24.]]:
		var depth: float = interval[1]-interval[0]
		var z: float = (interval[0]+interval[1])*.5
		block(Vector3(-9,2,z),Vector3(.28,4,depth),"stone",true)
		block(Vector3(-8.84,1.3,z),Vector3(.08,.27,depth),"a76a31")
		block(Vector3(-8.84,3.8,z),Vector3(.12,.27,depth),"oxide")
	for s in [-1,1]:
		partition(Vector3(-13.35,0,8*s),8.7)
		block(Vector3(-18.9,2.4,8*s),Vector3(2.6,1.52,1.5),wall,true)
		prop(VENT,Vector3(-18.95,1.58,8*s),Vector3(2.4,1.4,.15),0,false)
	block(Vector3(-15,4.12,0),Vector3(12,.24,48),wall,true)
	for j in 3:
		var z := 16-j*16
		passage("Bay"+str(j),-9,z,PI/2,["A    /    WORKSHOP","B    /    GENERATOR","C    /    ELECTRICAL"][j])
		block(Vector3(-9,3.73,z),Vector3(.31,.56,1.64),wall,true)
		lamp(-14,z+1,Color("ffd4a2"),3.2,j==2,3.69)
		lamp(-19,z-4,Color("87aaa9"),1.95,false,3.67)
		lamp(-7,z,Color("ffe1af"),3.1,false,3.82)
	# Workshop and load isolation
	rack(-16.7,22.9,4)
	for x in [-12,-15]:
		prop("metal_desk",Vector3(x,0,11.44),Vector3(2.93,1.,1.16))
		prop("toolbox_red",Vector3(x+.68,1,11.47),Vector3(.73,.38,.43))
		prop("gas_can",Vector3(x-.74,1,11.51),Vector3(.38,.57,.31))
	machine("power_box_01",Vector3(-13.5,.9,11.3),Vector3(1.,1.6,.47),PI,false)
	button("Isolate",Vector3(-13.5,1.54,11.81),"Isolate damaged workshop circuit")
	lettering(Vector3(-13.5,2.64,11.48),"MAINTENANCE  /  COLD START",0,3.7)
	for z in [-4,4]:
		for x in [-16,-12]:
			machine("portable_generator",Vector3(x,0,z),Vector3(3.42,2.24,2.13),0. if z<0 else PI)
			line3(Vector3(x,1,z),Vector3(x,4,z),.24,"oxide")
	button("Auxiliary",Vector3(-14,1.47,-2.62),"Start auxiliary bus")
	block(Vector3(-14,.6,-2.62),Vector3(.6,1.2,.23),wall,true)
	for x in [-12,-15,-17]:
		prop("server_rack",Vector3(x,0,-21),Vector3(1.37,2.54,.9))
		machine("power_box_01",Vector3(x,1.04,-9.36),Vector3(1.15,1.84,.5),PI)
	button("Lift",Vector3(-15,1.42,-20.3),"Enable evacuation circuit")
	# Stair treads share one smooth, baked ramp per flight with the automaton.
	for side in [-1,1]: ramp(side)
	tier(Vector3(10,3.07,0),Vector3(4.6,.26,16.08))
	for x in [7.78,12.22]:
		rail(x,-7.95,7.95,3.2,3.2)
		for z in [-7.85,0,7.85]:
			block(Vector3(x,1.45,z),Vector3(.33,2.9,.45),"oxide",true)
	for z in [-6,-2,2]:
		var id: String = ["Bypass","Return","Intake"][(z+6)>>2]
		var at := Vector3(11.13,4.55,z)
		block(at-Vector3.UP*.9,Vector3(.88,.9,.53),wall,true)
		button(id,at,"Prime "+id.to_lower()+" valve","80cbd2")
		if not server:
			var wheel := TorusMesh.new()
			wheel.inner_radius = .2
			wheel.outer_radius = .25
			var w := MeshInstance3D.new()
			w.mesh = wheel
			w.rotation.x = PI/2
			w.position = at+Vector3(0,-.55,.34)
			w.material_override = finish("a53f23")
			art.add_child(w)
			switches[id] = w
	block(Vector3(10,5.75,5.25),Vector3(4.51,.91,.15),wall)
	lettering(Vector3(10,5.75,5.35),"COOLANT  /  START ORDER\nRETURN    ›    INTAKE    ›    BYPASS",0,2.86)
	lettering(Vector3(10,5.75,5.15),"RETURN    ›    INTAKE    ›    BYPASS",PI,2.78)
	button("Reroute",Vector3(8.82,4.58,-6.02),"Transfer pressure to the lift motor")
	block(Vector3(8.82,3.81,-6.02),Vector3(.61,1.22,.25),wall,true)
	# Crane rails, hydraulic press, boiler drums and industrial storage.
	machine("overhead_crane",Vector3(-.2,6.14,0),Vector3(16.,1.73,12.38),0,false)
	for z in [-19,-11,-4,4,11,19]:
		block(Vector3(0,7.95,z),Vector3(42,.56,.47),"oxide")
		lamp(0,z,Color("e9cfaa"),4.7,z==-11,5.42)
		lamp(16,z,Color("9cbfc4"),4.6,z==4,5.1)
		lamp(10,z,Color("ecb478"),3.4,false,6.83)
		for x in [-20,-5,6,19]:
			block(Vector3(x,6.9,z),Vector3(.16,2.,.18),wall)
	for x in [-7.,-6.24,5.56,13.4,14.4,18.]:
		pipe(x,6.7 if x>7 else 5.95,.36 if x>7 else .24)
	for i in 6:
		cable(Vector3(-8.8,5.8,9+i*.12),Vector3(5.5,6.7,12+i*.22),2+i*.18,.026+i*.004)
	for x in [-4.3,4.]:
		for z in [-15.,0.,14.]:
			line3(Vector3(x,.3,z),Vector3(x,4.65,z),1.37,"oxide")
			obstacle(Vector3(x,2.42,z),Vector3(2.52,4.84,2.52))
			for y in [.38,.6,3.98,4.51]:
				line3(Vector3(x,y-.07,z),Vector3(x,y+.07,z),1.45,wall)
			for i in 6:
				line3(Vector3(x-1+i*.36,4.6,z),Vector3(x-1+i*.36,7.92,z),.123,wall)
			lettering(Vector3(x,2.4,z+1.384),"P   /   "+str(int(z+20)),0,5.7)
	for z in [-14,3,15]:
		rack(15.7,z+3.1,2)
		for i in 3: machine("barrel_03",Vector3(17+i,0,z),Vector3(.87,1.32,.87))
	for x in [2.91,5.09]:
		line3(Vector3(x,0,6),Vector3(x,5.9,6),.21,wall)
		obstacle(Vector3(x,2.9,6),Vector3(.43,5.8,.43))
	block(Vector3(4,4.8,6),Vector3(2.67,.68,2.),"oxide")
	if not server:
		block(Vector3(4,3.,6),Vector3(1.82,1.,1.82),wall)
		press = art.get_child(-1)
		flash = OmniLight3D.new()
		flash.position = Vector3(3.6,1.22,-9)
		flash.light_color = Color("7acaff")
		flash.omni_range = 5
		art.add_child(flash)
		steam = AudioStreamPlayer3D.new()
		steam.stream = noise(3)
		steam.max_distance = 15
		art.add_child(steam)
	for j in 4:
		var v: Vector3 = (VENTS+[Vector3(4,0,6)])[j]
		for i in range(-4,5):
			for side in [-1,1]:
				block(v+Vector3(i*.29,.013,1.21*side),Vector3(.16,.02,.37),"d49e3b",false,.42)
		if j<3: prop("kit/Prop_Vent_Big",v+Vector3.UP*.014,Vector3(2.,.04,1.54),0,false)
		if not server:
			if j<3: jets.append(jet(v,j==1))
			var red := OmniLight3D.new()
			red.position = v+Vector3.UP*.64
			red.light_color = Color("fd4012")
			red.omni_range = 3.9
			art.add_child(red)
			sirens.append(red)
	lettering(Vector3(10,2.85,17.32),"↑    D   /   COOLANT PLATFORM",0,3.36)
	block(Vector3(10,2.85,17.2),Vector3(4,.57,.13),wall)
	for x in [8.2,11.8]: line3(Vector3(x,3,17.2),Vector3(x,8.3,17.2),.047,wall)

func tier(at: Vector3,size: Vector3,angle := 0.):
	var body = obstacle(at,size)
	body.rotation.x = angle
	body.set_meta("tier",true)
	if is_zero_approx(angle): block(at,size,wall)

func rail(x: float,from: float,to: float,a: float,b: float):
	for y in [.53,1.05]:
		line3(Vector3(x,a+y,from),Vector3(x,b+y,to),.05,"d78c34")
	for i in 9:
		var t := i/8.
		var at := Vector3(x,lerpf(a,b,t),lerpf(from,to,t))
		line3(at,at+Vector3.UP*1.05,.049,wall)
	var pitch := -atan2(b-a,to-from)
	var body = obstacle(Vector3(x,.52+(a+b)*.5,(from+to)*.5),Vector3(.11,1.04,Vector2(to-from,b-a).length()))
	body.rotation.x = pitch
	body.set_meta("tier",true)

func ramp(s: int):
	var angle := atan(.4)*s
	tier(Vector3(10,1.49,s*12),Vector3(4.6,.2,8.63),angle)
	for i in 20:
		var at := Vector3(10,(i+.5)*.16-.07,(15.8-i*.4)*s)
		block(at,Vector3(4.55,.14,.41),wall)
		block(at+Vector3(0,.067,.16*s),Vector3(4.53,.014,.042),"d29138")
	for x in [7.78,12.22]:
		if s==1: rail(x,8,16,3.2,0.)
		else: rail(x,-16,-8,0.,3.2)

func jet(v: Vector3,sparks: bool):
	var fx := CPUParticles3D.new()
	art.add_child(fx)
	fx.position = v+Vector3.UP*.12
	fx.amount = 65 if sparks else 150
	fx.lifetime = .66 if sparks else 1.15
	fx.direction = Vector3.UP
	fx.spread = 47 if sparks else 22
	fx.gravity = Vector3.DOWN*8. if sparks else Vector3(.3,.2,0)
	fx.initial_velocity_min = 4. if sparks else 1.15
	fx.initial_velocity_max = 7. if sparks else 2.3
	var bead := SphereMesh.new()
	bead.radius = .017 if sparks else .14
	bead.height = .12 if sparks else .29
	bead.radial_segments = 5
	bead.rings = 3
	bead.material = finish("+91d7ff" if sparks else "bcc9cf22")
	fx.mesh = bead
	fx.emitting = false
	return fx

func operate(_actor: CharacterBody3D,id: String):
	match id:
		"Isolate":
			isolated = true
			notify("Fault isolated   /   Generator bay B can restart")
		"Auxiliary":
			if not isolated:
				notify("Open the workshop isolator first")
				return
			power = true
			notify("Auxiliary live   /   Red floor lights warn of pressure discharge")
		"Return","Intake","Bypass":
			if not power or flow==3: return
			if not server: create_tween().tween_property(switches[id],"rotation:y",PI,.4).as_relative()
			if id!=ORDER[flow]:
				flow = 0
				notify("Pressure lost   /   Follow the order on the south gantry sign")
				for key in ORDER:
					if not server: lamps[key].text = key.to_upper()
				refresh_hud()
				hunter.disturb(Vector3(10,3.2,0))
				return
			flow += 1
			signal_at(id,"PRIMED")
			return
		"Reroute":
			if flow<3:
				notify("Prime all three coolant lines in order")
				return
			routed = true
			notify("Pressure holding   /   Evacuation breaker enabled")
		"Lift":
			if not routed:
				notify("Transfer motor offline   /   Reroute from upper D")
				return
			unlock()
	panels[id].enabled = false
	signal_at(id,"ONLINE")

func objective():
	if cleared: return "05   /   Emergency elevator online   •   North"
	if routed: return "05   /   Throw the lift breaker   •   Electrical C, north-west"
	if flow==3: return "05   /   Reroute machinery   •   Upper D, north console"
	if power: return "05   /   Prime coolant in order   •   D, east stairs   %d / 3\nAvoid flashing grates and the press" % flow
	if isolated: return "05   /   Start auxiliary power   •   Generator B, west"
	return "05   /   Isolate fault   •   Workshop A, south-west"

func tick_sector(delta: float):
	if not power or cleared: return
	cycle_time = fposmod(cycle_time+delta,36.)
	var t := fposmod(cycle_time,9.)
	if t<5. or t>6.65: return
	for actor in crew():
		if actor.down: continue
		var at: Vector3 = actor.position
		if at.y>1.55: continue
		for v in VENTS+[Vector3(4,0,6)]:
			if Vector2(at.x-v.x,at.z-v.z).length()<.97:
				if coop_round: coop_round.field.hit(actor)
				else: end(false)
				return

func _process(_delta):
	if server or not is_node_ready(): return
	var t := fposmod(cycle_time,9.)
	var live := power and not cleared
	var warning := live and t>3.1 and t<6.65
	var active := warning and t>=5.
	var position_y := smoothstep(4.55,5.,t)*(1.-smoothstep(6.65,7.64,t)) if live else 0.
	press.position.y = 3.-position_y*2.35
	for i in sirens.size():
		if i<jets.size(): jets[i].emitting = active
		sirens[i].light_energy = (2.+sin(t*16.)) if warning else 0.
	flash.light_energy = (4.+sin(t*73.)*3.) if active else 0.
	if active and last_window!=1:
		steam.position = VENTS[0]
		steam.play()
	last_window = int(active)
	if live and cycle_time>31.8 and cycle_time<32.3:
		for pair in fittings: pair[0].light_energy = .03

func sample() -> Array:
	return [cycle_time,flow,power,routed,isolated,cleared]

func restore(packet: Array):
	cycle_time = packet[0]

