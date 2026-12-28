extends "res://shared/scripts/sector.gd"
## Shared industrial fittings. All prop positions denote the bottom centre.
const COMMON = "res://shared/assets/models/"
const SECURITY = "res://levels/ASCEND_Level_04/models/"
const METAL = "res://levels/ASCEND_Level_04/textures/Metal025/Metal025"
const CONCRETE = "res://shared/assets/Textures/Concrete043D/Concrete043D"
const WORKS = "res://levels/ASCEND_Level_05/models/"
const VENT = SECURITY+"louvred-wall-vent-v1-lod0.glb"
const BANK = SECURITY+"locker-room-tall-lockers-v1-lod0.glb"
const BLAST = SECURITY+"scifi-corridor-door-v1-lod0.glb"
const CAMERA = SECURITY+"local/Security Camera by J-Toastie - a6J7IDufQP.glb"
var lamps := {}
var panels := {}
var effects := {}
var clank: AudioStreamPlayer3D
var notice_label: Label3D

func noise(kind: int) -> AudioStreamWAV:
	if effects.has(kind): return effects[kind]
	var stream := AudioStreamWAV.new()
	var rate := 22050
	stream.mix_rate = rate
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var n := int(rate*[.9,.52,.86,1.35][kind])
	bytes.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 302+kind
	var air := 0.
	for i in n:
		var t := float(i)/rate
		var hiss := rng.randf_range(-1,1)
		air = lerpf(air,hiss,.118)
		var v := 0.
		match kind:
			0: v = (.5*sin(t*415.)+air*.6+sin(t*1321.)*.22)*exp(-6*t)
			1: v = (sin(305*t)*.46+air+sin(t*1424)*.24)*exp(-13*t)+hiss*.22*exp(-35*absf(.162-t))
			2: v = (sin(485*t+6.*sin(23*t))*.23+air*.98+sin(960*t)*.1)*sin(3.65*t)
			3: v = (.28*hiss+air)*sin(2.32*t)
		bytes.encode_s16(i*2,clampi(int(v*27200),-32767,32767))
	stream.data = bytes
	effects[kind] = stream
	return stream

func plant(width: float,height: float):
	deck = "deck"
	wall = "wall"
	texture(deck,CONCRETE,"9c9690" if height>5 else "889094",4.4,.62)
	texture(wall,METAL,"978071" if height>5 else "83939d",3.1,.81)
	texture("oxide",METAL,"985735",1.3,.76)
	texture("stone",CONCRETE,"b9bdbe",3.4,.87)
	block(Vector3(0,-.14,0),Vector3(width*2,.28,48),deck,true)
	block(Vector3(0,height+.14,0),Vector3(width*2,.28,48),wall,true)
	for s in [-1,1]:
		block(Vector3(width*s,height/2,0),Vector3(.32,height,48),"stone",true)
		for edge in [-24,24]:
			block(Vector3(s*(width+1.76)/2,height/2,edge),Vector3(width-1.76,height,.32),wall,true)
		for z in range(-22,24,4):
			block(Vector3(s*(width-.32),height/2,z),Vector3(.36,height,.51),wall,true)
			block(Vector3(s*(width-.52),1,z),Vector3(.042,.27,.54),"a88747")
	for edge in [-24,24]:
		block(Vector3(0,(height+3.1)*.5,edge),Vector3(3.54,height-3.1,.36),wall,true)
		lettering(Vector3(0,3.32,edge-signi(edge)*.2),"EVAC    •    LIFT" if edge<0 else "ARRIVAL",0. if edge<0 else PI,3.5)
	for z in range(-22,24,4):
		block(Vector3(0,height-.14,z),Vector3(width*2,.25,.24),"343638")
		for x in [-2,2]:
			block(Vector3(x,.007,z),Vector3(.09,.01,3.75),"ab8846")
	prop("military_ammo_box",Vector3(1.34,0,21.6),Vector3(.91,.85,.66))
	if not server:
		clank = AudioStreamPlayer3D.new()
		clank.stream = noise(0)
		clank.unit_size = 4
		add_child(clank)

func button(id: String, at: Vector3, caption: String, hue := "e7aa56"):
	var a = station(id,at,Vector3(.72,.86,.27),caption)
	a.operated.connect(operate.bind(id))
	panels[id] = a
	block(at,Vector3(.72,.86,.26),wall)
	block(at+Vector3.BACK*.14,Vector3(.62,.65,.045),"091315")
	block(at+Vector3(0,-.22,.19),Vector3(.28,.11,.08),"+"+hue)
	lamps[id] = lettering(at+Vector3(0,.1,.17),id.to_upper(),0,1.65,hue)
	lamp(at.x,at.z+.6,Color(hue),.72,false,at.y+1.48)

func signal_at(id: String, text: String):
	var at: Vector3 = panels[id].get_parent().position
	if not server:
		lamps[id].text = text
		lamps[id].modulate = Color("72efb1")
		clank.stream = noise(0)
		clank.position = at
		clank.play()
	if server or not coop_round: hunter.disturb(at)
	refresh_hud()

func operate(_actor: CharacterBody3D,_id: String): pass

func machine(key: String, at: Vector3, size: Vector3, yaw := 0., solid := true):
	var path := COMMON if key in ["barrel_03","trashbag","cardboard_box_01"] else WORKS
	return prop(path+key+"/"+key+"_2k.gltf",at,size,yaw,solid)

func rack(x: float,z: float,bays: int):
	for j in bays:
		var at := Vector3(x+j*2.35,0,z)
		prop("metal_shelf",at,Vector3(2.31,2.38,.8))
		for i in 3:
			for h in 3:
				if (i+j*3+h)%4==0: continue
				machine("cardboard_box_01",at+Vector3(.68*(i-1),.16+.63*h,0),Vector3(.56,.39,.59),.075*(h-i),false)

func line3(a: Vector3,b: Vector3,r: float,coat: String):
	if server: return
	var length := a.distance_to(b)
	var key := Vector2(r,snappedf(length,.01))
	if not meshes.has(key):
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = length
		c.radial_segments = 12
		c.rings = 1
		meshes[key] = c
	var m := MeshInstance3D.new()
	m.mesh = meshes[key]
	m.material_override = finish(coat)
	m.position = (a+b)*.5
	m.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	art.add_child(m)

func pipe(x: float,y: float,r: float):
	line3(Vector3(x,y,-23.9),Vector3(x,y,23.9),r,"oxide")
	for z in range(-22,24,4):
		line3(Vector3(x,y,z-.09),Vector3(x,y,z+.09),r+.065,wall)
		block(Vector3(x,y+r,z),Vector3(.075,.52,.074),"353332")

func cable(a: Vector3,b: Vector3,sag: float,r := .027):
	var start := a
	for i in range(1,13):
		var f := i/12.
		var to := a.lerp(b,f)-Vector3.UP*(4*f*(1-f)*sag)
		line3(start,to,r,"151719")
		start = to

