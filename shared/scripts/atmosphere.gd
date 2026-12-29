extends "res://shared/scripts/interior.gd"
## Non-interactive detail. Kept in a separate branch so the simulation, sight
## lines and navigation bake never depend on the presence of decorative art.
@export_range(0,5) var floor_id := 0
const AGE = "res://shared/assets/Textures/Concrete043D/Concrete043D_2K-JPG_Color.jpg"
const FILM = "res://shared/assets/Textures/SurfaceImperfections018/SurfaceImperfections018_2K-JPG_Opacity.jpg"
const COMMON = "res://shared/assets/models/"
var rng := RandomNumberGenerator.new()
var clock := 0.
var whirr: AudioStreamPlayer
var tubes := {}
var dirt := {}

func _ready():
	if server:
		set_process(false)
		return
	rng.seed = 1924 + floor_id
	var page := ShaderMaterial.new()
	page.shader = load("res://shared/scripts/paper.gdshader")
	page.set_shader_parameter("age",load(AGE))
	surfaces.sheet = page
	texture("rust","res://levels/ASCEND_Level_04/textures/Metal025/Metal025","996646",1.3,.73)
	match floor_id:
		0: street()
		1: office()
		2: ward()
		3: wet_lab()
		4: cells()
		5: mill()
	batch()
	motes()
	ambience()

func _process(delta):
	if server: return
	clock += delta
	var steady = get_node("/root/Coop").voice.prefs["Reduce flashes"]
	for pair in fittings:
		var t := fposmod(clock+pair[0].position.z,10.64)
		pair[0].light_energy = pair[1]*(.08 if not steady and (t<.079 or (t>.22 and t<.39)) else 1.)
	if whirr: whirr.volume_db = -25.+1.7*sin(clock*.46)

func ambience():
	# Low ventilation and distant pressure changes. No audio on the authority.
	var stream := AudioStreamWAV.new()
	var hz := 16000
	var len_sec := 7
	stream.mix_rate = hz
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = len_sec*hz
	var data := PackedByteArray()
	data.resize(stream.loop_end*2)
	var deep := 0.
	var hi := 0.
	var pitch: float = [44,59,61,73,53,47][floor_id]
	for i in stream.loop_end:
		var t := i/float(hz)
		hi = lerpf(hi,rng.randf_range(-1,1),.065)
		deep = lerpf(deep,hi,.014)
		var pulse := .39+.19*sin(t*TAU*3./7.)
		var motor := .26*sin(t*TAU*pitch)+.075*sin(t*TAU*(pitch*2.+1.))
		var air := deep*3.1+hi*.32
		var envelope := minf(1.,minf(t,len_sec-t)*4.)
		data.encode_s16(i*2,clampi(int((air+motor*pulse)*envelope*31000),-32767,32767))
	stream.data = data
	whirr = AudioStreamPlayer.new()
	whirr.bus="Ambience"
	whirr.stream = stream
	whirr.volume_db = -25
	add_child(whirr)
	whirr.play()

func motes():
	var dust := CPUParticles3D.new()
	dust.amount = 1400
	dust.lifetime = 9
	dust.preprocess = 6.
	dust.position.y = 2.4
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(20,2.1,25)
	dust.direction = Vector3.RIGHT
	dust.initial_velocity_max = .14
	dust.gravity = Vector3(.003,-.017,0.)
	var mote := QuadMesh.new()
	mote.size = Vector2(.011,.011)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.87,.86,.75,.34)
	mote.material = mat
	dust.mesh = mote
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(dust)

func batch():
	# Batch repeated paper, broken plaster, cables, bottles and shelf fittings per zone.
	var bins := {}
	for m in art.get_children():
		if not m is MeshInstance3D: continue
		var key := [m.mesh,m.material_override,Vector2i(floori(m.position.x/12),floori(m.position.z/12))]
		if not bins.has(key): bins[key]=[]
		bins[key].append(m)
	for key in bins:
		var items: Array = bins[key]
		if items.size()<4: continue
		var group := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i].transform)
			items[i].free()
		group.multimesh = mm
		group.material_override = key[1]
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end = 29
		group.visibility_range_end_margin = 3
		art.add_child(group)

func spot(at: Vector3,size: Vector2,colour: String,wet := false,vertical := false):
	var key := colour+str(wet,vertical)
	if not dirt.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shared/scripts/residue.gdshader")
		mat.set_shader_parameter("flecks",load(FILM))
		mat.set_shader_parameter("corrosion",load(AGE))
		mat.set_shader_parameter("pigment",Color(colour))
		mat.set_shader_parameter("liquid",wet)
		mat.set_shader_parameter("wall",vertical)
		dirt[key] = mat
	var patch := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	patch.mesh = quad
	patch.material_override = dirt[key]
	patch.position = at+Vector3.UP*.006
	if not vertical: patch.rotation = Vector3(-PI/2,rng.randf_range(-.45,.45),0)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(patch)

func papers(at: Vector3,n: int,radius: float):
	for i in n:
		var p := at+Vector3(rng.randfn()*.43*radius,.008+.00065*i,rng.randfn()*.4*radius)
		block(p,Vector3(.228,.002,.312),"sheet",false,rng.randf_range(-1.3,1.3))

func debris(at: Vector3,n := 32,glass := false):
	for i in n:
		var p := at+Vector3(rng.randfn()*.64,.018,rng.randfn()*.38)
		block(p,Vector3(.073,.021,.12),"9dcfbf9c" if glass else ["5d584d","937a64","313638"][i%3],false,rng.randf_range(0,PI))
		var obj = art.get_child(-1)
		obj.scale = Vector3(rng.randf_range(.27,1.43),rng.randf_range(.58,1.38),rng.randf_range(.18,.9))
		obj.rotation.x = rng.randf_range(-.2,.2)

func junk(key: String,pos: Vector3,yaw := 0.):
	var size: Vector3 = {"trashbag":Vector3(.57,.65,.56),"cardboard_box_01":Vector3(.55,.48,.64),"barrel_03":Vector3(.69,1.06,.69)}[key]
	return prop(COMMON+key+"/"+key+"_2k.gltf",pos,size,yaw,false)

func litter(pos: Vector3):
	junk("trashbag",pos,.28)
	junk("trashbag",pos+Vector3(.43,0,.24),-1.6).scale *= .76
	junk("cardboard_box_01",pos-Vector3(.48,0,.14),.38)
	papers(pos,8,.93)
	spot(pos,Vector2(3.2,2.56),"2b251e")

func light(at: Vector3,color: String,energy: float,radius: float,failing := false):
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.5
	l.shadow_enabled = true
	l.distance_fade_enabled = true
	l.distance_fade_begin = 13
	l.distance_fade_length = 9
	l.distance_fade_shadow = 8
	art.add_child(l)
	if failing: fittings.append([l,energy])

func drain(a: Vector3,b: Vector3,r: float,colour: String):
	var span := a.distance_to(b)
	var key := Vector2(snappedf(span,.02),r)
	if not tubes.has(key):
		var tube := CylinderMesh.new()
		tube.top_radius = r
		tube.bottom_radius = r
		tube.height = span+.012
		tube.radial_segments = 8
		tube.rings = 1
		tubes[key] = tube
	var obj := MeshInstance3D.new()
	obj.mesh = tubes[key]
	obj.material_override = finish(colour)
	obj.position = (a+b)*.5
	obj.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	art.add_child(obj)

func loop(a: Vector3,b: Vector3,drop: float,width := .017):
	var prev := a
	for i in range(1,11):
		var t := i*.1
		var next := a.lerp(b,t)-Vector3.UP*4*t*(1-t)*drop
		drain(prev,next,width,"18181a")
		prev = next

func pipework(at: Vector3,length: float,angle := 0.):
	for k in 3:
		var begin := at+Vector3(0,.172*k,.14*k)
		var direction := Vector3.RIGHT.rotated(Vector3.UP,angle)
		drain(begin,begin+direction*length,.064,"rust" if k!=1 else "495359")
		for i in range(0,int(length),2):
			drain(begin+direction*i,begin+direction*(i+.1),.084,"343639")
	loop(at,at+Vector3.RIGHT.rotated(Vector3.UP,angle)*length,.77)
	loop(at+Vector3.UP*.2,at+Vector3.RIGHT.rotated(Vector3.UP,angle)*length,1.44,.012)

func wreck(at: Vector3):
	var chair = prop("folding_chair",at+Vector3.UP*.31,Vector3(.63,1.06,.61),.38,false)
	chair.rotation.z = PI/2
	var screen = prop("crt_monitor",at+Vector3(.76,.25,.23),Vector3(.56,.51,.5),1.1,false)
	screen.rotation.x = -PI*.5
	debris(at+Vector3(1.,0,0),17,true)
	papers(at,12,1.)

func street():
	for row in [[-6.64,58.4],[6.68,44.5],[-7.65,22.],[7.54,10.],[-7.5,-18.],[7.1,-28.]]:
		var v := Vector3(row[0],.052,row[1])
		litter(v)
		prop("dumpster",v+Vector3(0,0,1.6),Vector3(1.95,1.38,1.),PI/2,false)
		spot(v+Vector3(-signf(v.x)*2,0,1.),Vector2(3.1,6.),"141d24",true)
		debris(v+Vector3(-signf(v.x),0,-1.2))
	for s in [-1,1]:
		for z in [-22,13,48]:
			drain(Vector3(9.14*s,0,z),Vector3(9.14*s,12,z),.106,"rust")
			prop("security_camera",Vector3(8.83*s,3.8,z),Vector3(.38,.47,.77),-.73*s,false)
			prop("hazard_sign",Vector3(8.91*s,1.7,z+.56),Vector3(.47,.67,.06),-s*PI/2,false)
			loop(Vector3(9*s,7.8,z),Vector3(9*s,6.6,z+8),1.7,.035)
	for z in [55,32,-13]:
		for j in 3:
			loop(Vector3(-9,8,z+j*.19),Vector3(9,8.5,z+j*.25),1.75+j*.47,.029)
	for i in 4:
		prop("traffic_cone",Vector3(-4.65+i*.23,.017,59-i*1.41),Vector3(.49,.81,.49),.2*i,false)
	prop("road_barricade",Vector3(-4.1,.017,55.25),Vector3(2.1,1.13,.53),.43,false)
	light(Vector3(-4,1.26,55),"fc7843",1.8,4,true)
	papers(Vector3(-2,.021,54),27,2.8)
	for z in [-28,17,47]: spot(Vector3(1,.018,z),Vector2(5,7),"182a33",true)
	light(Vector3(.85,.96,62.25),"deb182",.7,2.7)

func office():
	for entry in get_parent().get_node("Office").find_children("metal_desk*","Node3D",true,false):
		if not "size" in entry: continue
		var top: Vector3 = entry.position+Vector3.UP*entry.size.y
		var i := int(absf(top.x*4+top.z))
		if i%2==0:
			papers(top+Vector3(-.57,0,.02),6,.21)
			drain(top+Vector3(-.49,0,.17),top+Vector3(-.49,.136,.17),.054,"936646")
		if i%3==0:
			block(top+Vector3(.48,.045,.02),Vector3(.23,.084,.31),"755032",false,-.17)
			papers(top+Vector3(.47,.086,.03),4,.08)
	for row in [[-5.2,-14.5],[-11.2,-2.36],[-16,4.81],[-25,-3.88],[-30.5,16.3],[-32,-14.6],[-8,16.3],[6.1,-15.]]:
		var v := Vector3(row[0],0,row[1])
		spot(v,Vector2(4.6,3.),"261510",true)
		papers(v,28,1.65)
		junk("cardboard_box_01",v,.45)
		debris(v)
	for v in [Vector3(-6,0,-17.5),Vector3(-13,0,3.28),Vector3(-30.8,0,18.)]:
		wreck(v)
	for row in [[-6.5,-15.],[-10.,1.],[-22.,-3.],[-32.,-16.],[-31.,14.],[-5.,16.],[6.,-15.]]:
		var v := Vector3(row[0],2.96,row[1])
		block(v+Vector3.UP*.24,Vector3(1.97,.05,.97),"181819")
		loop(v+Vector3(-.7,.22,0),v+Vector3(.73,.24,.1),.78)
		block(v+Vector3(-.53,0,.15),Vector3(.84,.056,.91),"787365")
		art.get_child(-1).rotation.z = -.48
		light(v-Vector3.UP*.42,"efd8aa" if v.x>-12 else "aacadf",2.4,6.1,v.z<0)
	for at in [Vector3(-8.8,.01,-2.16),Vector3(-16,.01,2.1),Vector3(-23,.01,-2.),Vector3(-5.3,.01,-15.),Vector3(-30.8,.01,15.8)]:
		papers(at,19,1.42)
		spot(at,Vector2(3.2,2.1),"301f17")
		for j in 3:
			var v: Vector3 = at+Vector3(.4*j,.035*j,-.45*j)
			block(v+Vector3.UP*.021,Vector3(.29,.048,.36),"87684c",false,j*.4)
			papers(v+Vector3.UP*.047,5,.11)
	for row in [[-15,-2.5],[-8,-4.7],[-31,17],[-4.8,-16.2]]:
		var v := Vector3(row[0],2.42,row[1])
		light(v,"adc5ce" if v.z<0 else "ffb768",1.58,4.7)
	for x in [-12.7,-19.3,-25.5]:
		prop("filing_cabinet",Vector3(x,0,-6),Vector3(.86,1.41,.63),.12,false)
		litter(Vector3(x+.88,0,-6))
	for z in [-18,18]:
		pipework(Vector3(-34,2.85,z),4.6)
		spot(Vector3(-31,1.56,signi(z)*19.88),Vector2(4,3.1),"241813",false,true)

func ward():
	for x in [-5.3,-9.6,-15.4]:
		for z in [10.5,21.5]:
			var v := Vector3(x,0,z)
			for i in 15:
				var pos := v+Vector3(-1.54+sin(i*1.86)*.046,1.19,i*.26-1.83)
				block(pos,Vector3(.041,2.01,.31),"596f70" if i%2 else "818e85",false,.42 if i%2 else -.42)
			var delta := 1 if z<16 else -1
			spot(v+Vector3(0,0,delta*1.33),Vector2(2.86,3.1),"42241b",true)
			papers(v+Vector3(.72,0,delta*1.41),9,.8)
			debris(v+Vector3(-.65,0,delta),17)
			if x!=-15.4:
				drain(v+Vector3(.85,.83,0),v+Vector3(.85,1.12,0),.059,"644134")
				loop(v+Vector3(.46,1.34,.12),v+Vector3(1.26,.9,.16),.74,.01)
		spot(Vector3(x,1.67,8.14),Vector2(3,3.5),"403427",false,true)
	litter(Vector3(-10.8,0,14.1))
	wreck(Vector3(-5.3,0,18.3))
	for x in [7,15]:
		spot(Vector3(x,0,.57),Vector2(3.18,4.1),"53241f",true)
		for j in 6:
			var start := Vector3(x+.55+j*.22,.032,1.3+sin(j))
			drain(start,start+Vector3(.1,.01,.17),.022,"e6d6aa")
			papers(start,3,.32)
		drain(Vector3(x+.89,0,-1.3),Vector3(x+.89,2.17,-1.3),.023,"778383")
		block(Vector3(x+.76,1.83,-1.32),Vector3(.22,.37,.09),"a9b5b4aa")
		loop(Vector3(x+.77,1.66,-1.3),Vector3(x+.13,1.04,-.46),.66,.008)
		pipework(Vector3(x-1.83,2.99,-3.9),3.7)
		debris(Vector3(x,0,-2.24),29,true)
		litter(Vector3(x+1.34,0,-4.2))
	for z in [18,6,-3,-12,-21]:
		var v := Vector3(1.54 if z>0 else -1.55,0,z)
		debris(v)
		spot(v,Vector2(2.6,5),"312721",true)
		papers(v,9,.92)
		loop(v+Vector3(-.3,3.43,0),v+Vector3(.22,3.46,.86),1.3)
	light(Vector3(-9.2,2.63,12.87),"abb7a0",1.8,4,true)

func wet_lab():
	for x in [7.,10.,15.4]:
		for z in [13.,19.]:
			var v := Vector3(x,.99,z)
			for j in 5:
				var b := v+Vector3(.56,.02,j*.17-1.16)
				drain(b,b+Vector3.UP*(.2+.034*j),.063,"719e91ad")
				drain(b+Vector3.UP*(.21+.034*j),b+Vector3.UP*(.23+.034*j),.048,"b09c7f")
			papers(v+Vector3(-.45,0,.84),4,.24)
			spot(Vector3(x+.55,.006,z+1.16),Vector2(3.,3.7),"315d23",true)
			debris(Vector3(x-1.21,.01,z+.93),22,true)
			loop(v+Vector3(.18,0,1.14),v+Vector3(.4,2.48,1.2),.66,.012)
			block(v+Vector3(0,1.83,0),Vector3(1.6,.16,.47),"20252b")
			block(v+Vector3(0,1.74,0),Vector3(1.47,.038,.39),"+79e3bc")
			for s in [-1,1]: drain(v+Vector3(s*.61,1.8,0),v+Vector3(s*.61,2.48,0),.018,"282a29")
		light(Vector3(x,2.08,13.2),"78d997",1.21,3.45)
	for x in [6.8,10.2,15.3]:
		pipework(Vector3(x-.75,2.94,-21.6),3.53,-PI/2)
		debris(Vector3(x,0,-18.56),36,true)
		spot(Vector3(x,1.58,-23.85),Vector2(2.65,3.2),"243d22",false,true)
		for i in 4:
			var v := Vector3(x+.22*i,.11,-18.66)
			block(v,Vector3(.063,.22,.036),"a8fff477",false,i*.63)
			art.get_child(-1).rotation.z = i*.37
	loop(Vector3(6,3.45,-19),Vector3(7,.17,-17),.88,.037)
	light(Vector3(5,1.38,-17),"cd7d4e",1.24,3.9,true)
	for z in [18,5,-12]:
		spot(Vector3(1.13,0,z),Vector2(2.2,6.1),"193323",true)
		papers(Vector3(-2,0,z+2),10,.97)
		debris(Vector3(-2,0,z+2),17,true)
	litter(Vector3(16,0,10.7))

func cells():
	for z in [-19,-6,5,16]:
		var s := -1 if z<0 else 1
		spot(Vector3(s*2.6,0,z),Vector2(3.2,5.7),"331b18",true)
		debris(Vector3(s*2.92,0,z))
		loop(Vector3(3.52,3.91,z),Vector3(-1.,3.94,z+1),1.32,.031)
	for x in [-12,12]:
		for z in [-4,4]:
			var v := Vector3(x,0,z)
			debris(v,48)
			spot(v,Vector2(4.9,3.2),"331414",true)
			pipework(v+Vector3(-2,3.28,1.2),3.9)
		light(Vector3(x,2.8,-1),"c7b9aa",1.85,5.7)
	for z in [0,-5,18]:
		prop("jersey_barrier",Vector3(2.89,0,z),Vector3(2.33,.75,.61),1.26,false)
		prop("hazard_sign",Vector3(2.45,.36,z+.32),Vector3(.6,.44,.03),-1.19,false)
	papers(Vector3(9,0,13.74),28,1.43)
	wreck(Vector3(13.45,0,14.62))
	prop("desk_radio",Vector3(9,.842,11.58),Vector3(.5,.31,.31),.21,false)
	litter(Vector3(-14.6,0,20.75))
	spot(Vector3(-7.3,0,-4.),Vector2(5,3.),"541713",true)
	debris(Vector3(-7.9,0,-4.14),53,true)
	for z in [-15,-2,10]:
		light(Vector3(-2.76,2.68,z),"99aeb9",1.07,4.6,z<0)

func mill():
	for x in [-6.,5.,14.]:
		for z in [-16,1,14]:
			spot(Vector3(x,0,z),Vector2(5.3,5.8),"211911",true)
			debris(Vector3(x,0,z))
			for j in 3:
				var at := Vector3(x+j*.17,.045,z+1.02)
				drain(at,at+Vector3(.31,.012,j*.16),.044,"rust")
				loop(Vector3(x+j*.12,7.82,z),Vector3(x+.5,5.53,z+2.14),1.6+j*.4,.031)
	for z in [-18.,0.,13.]:
		pipework(Vector3(-17.7,3.24,z-2.31),6.5)
		spot(Vector3(-14,0,z),Vector2(5,4),"231913",true)
		junk("cardboard_box_01",Vector3(-16.65,0,z),.27)
		for j in 6:
			drain(Vector3(-17,3.9,z+j*.13),Vector3(-17,.07,z+j*.13),.056,"rust")
	light(Vector3(6.7,2.45,14.43),"92abb3",3.3,7,true)
	light(Vector3(-12.4,2.,12.32),"e9af71",1.74,4.9)
	papers(Vector3(-13.1,0,12.37),20,1.51)
	litter(Vector3(-17.1,0,20.5))
	for x in [-15.,-12.]:
		papers(Vector3(x,1,11.49),7,.3)
		for j in 3: drain(Vector3(x-.3,1.036,11.61+j*.08),Vector3(x+.11,1.036,11.69+j*.08),.025,"rust")
	for z in [-11.,4.,11.]:
		pipework(Vector3(13.2,5.53,z),7.2)
		junk("barrel_03",Vector3(18.9,0,z+.64))
		litter(Vector3(19.2,0,z-1.6))
	parts("modular_pipes","pipe_140cm_metal",Vector3(-16.87,0,13.6),2.3)
	parts("modular_electric_cables","cable_straight_long",Vector3(7.84,3.32,6.),1.8)

func parts(pack: String,part: String,at: Vector3,size: float):
	var model = load(COMMON+pack+"/"+pack+"_2k.gltf").instantiate()
	var piece = model.find_child(part,true,false)
	for i in 6:
		var detail := MeshInstance3D.new()
		detail.mesh = piece.mesh
		detail.position = at+Vector3(i*.11,0,0)
		detail.scale = Vector3.ONE*size
		detail.rotation.z = 0.
		art.add_child(detail)
	model.free()

func _exit_tree():
	if whirr: whirr.stop()
