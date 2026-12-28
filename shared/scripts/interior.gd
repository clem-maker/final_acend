extends Node3D
## All dimensions in metres. Only the server and offline game bake navigation.
const DOOR = preload("res://shared/scenes/door.tscn")
const ACTION = preload("res://shared/scripts/action.gd")
@export var replacements: Dictionary[String,PackedScene] = {}
@export var shell_visual: PackedScene
@export_range(0.5,2.0) var light_scale := 1.0
@onready var space: NavigationRegion3D = $Structure
@onready var art: Node3D = $Visuals
@onready var server: bool = get_node("/root/Coop").dedicated
var surfaces := {}
var meshes := {}
var prefabs := {}
var gates := {}
var fittings := []
var lab := false
var wide := 2.2
var tint := Color("acd6dc")
var deck := ""
var wall := ""

func finish(code: String):
	if surfaces.has(code): return surfaces[code]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(code.trim_prefix("+"))
	mat.roughness = .52
	if code.begins_with("+"):
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.1
	if mat.albedo_color.a<1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = .17
	surfaces[code] = mat
	return mat

func texture(key: String, prefix: String, shade: String, pitch: float, gloss: float):
	if server: return
	var m := ShaderMaterial.new()
	m.shader = load("res://shared/scripts/finish.gdshader")
	for pair in [["skin","Color"],["relief","NormalGL"],["grain","Roughness"]]:
		m.set_shader_parameter(pair[0],load(prefix+"_2K-JPG_"+pair[1]+".jpg"))
	m.set_shader_parameter("tint",Color(shade))
	m.set_shader_parameter("pitch",pitch)
	m.set_shader_parameter("sheen",gloss)
	surfaces[key] = m

func block(at: Vector3, size: Vector3, color: String, solid := false, angle := 0.0, structural := false):
	if solid: obstacle(at,size,angle)
	if server or (structural and shell_visual): return
	var obj := MeshInstance3D.new()
	if not meshes.has(size):
		var b := BoxMesh.new()
		b.size = size
		meshes[size] = b
	obj.mesh = meshes[size]
	obj.material_override = finish(color)
	obj.position = at
	obj.rotation.y = angle
	if not solid: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(obj)
	if solid and size.y>=2.4 and maxf(size.x,size.z)>3. and minf(size.x,size.z)>.1:
		var cover := OccluderInstance3D.new()
		var bounds := BoxOccluder3D.new()
		bounds.size = size-Vector3.ONE*.065
		cover.occluder = bounds
		cover.transform = obj.transform
		art.add_child(cover)

func obstacle(at: Vector3, size: Vector3, angle := 0.0):
	var body := StaticBody3D.new()
	space.add_child(body)
	body.position = at
	body.rotation.y = angle
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body

func prop(key: String, at: Vector3, size: Vector3, angle := 0.0, solid := true):
	if solid: obstacle(at+Vector3.UP*size.y*.5,size,angle)
	if server: return
	if not prefabs.has(key):
		var path := "res://levels/ASCEND_Level_01/models/industrial/glb/"+key+".glb"
		if key.contains("://"): path = key
		if key.begins_with("surgery_"): path = "res://levels/ASCEND_Level_02/models/surgery/surgery_prop_"+key.substr(8)+"_01.glb"
		if key=="lock": path = "res://levels/ASCEND_Level_02/items/keypad/scene.gltf"
		if key.begins_with("kit/"): path = "res://levels/ASCEND_Level_03/models/"+key+".gltf"
		if key.begins_with("lab/"): path = "res://levels/ASCEND_Level_03/models/"+key+".glb"
		prefabs[key] = replacements[key] if replacements.has(key) else load(path)
	var slot := Node3D.new()
	art.add_child(slot)
	slot.position = at
	slot.rotation.y = angle
	var model: Node3D = prefabs[key].instantiate()
	slot.add_child(model)
	var bounds := AABB()
	var parts := model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D: parts.append(model)
	for part in parts:
		if part.name.ends_with("_collider"):
			part.hide()
			continue
		var b: AABB = (slot.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
		bounds = bounds.merge(b) if bounds.has_surface() else b
	var factor := size/bounds.size.max(Vector3.ONE*.001)
	model.transform = Transform3D(Basis.from_scale(factor),Vector3.UP*.5*size.y-factor*bounds.get_center())*model.transform

	return slot

func lettering(at: Vector3, words: String, angle := 0.0, scale_mm := 3.0, color := "d9ebe7"):
	if server: return null
	var label := Label3D.new()
	art.add_child(label)
	label.position = at
	label.rotation.y = angle
	label.text = words
	label.modulate = Color(color)
	label.font_size = 56
	label.pixel_size = scale_mm*.001
	label.outline_size = 2
	return label

func lamp(x: float,z: float, hue: Color, strength: float, flickers := false, height := 3.36):
	if server: return
	var pos := Vector3(x,height,z)
	block(pos,Vector3(.58,.13,1.52),"303b41")
	block(pos-Vector3.UP*.075,Vector3(.49,.025,1.42),"+"+hue.to_html(false))
	var l := OmniLight3D.new()
	l.position = pos-Vector3.UP*.46
	l.omni_range = 7.6
	l.omni_attenuation = 1.48
	l.light_color = hue
	l.light_energy = strength*light_scale
	l.shadow_enabled = (abs(x)<1.0 and abs(z)<20) or (abs(x)==8 and z in [-1,15])
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20
	l.distance_fade_length = 9
	l.distance_fade_shadow = 11
	art.add_child(l)
	if flickers: fittings.append([l,l.light_energy])

func partition(pos: Vector3, length: float, axis := 0.0):
	var y := Vector3.UP
	block(pos+y*1.76,Vector3(length,3.52,.19),wall,true,axis,true)
	block(pos+y*.68,Vector3(length,1.36,.22),deck,false,axis,true)
	for h in [.09,1.31,3.36]:
		block(pos+y*h,Vector3(length,.105,.26),"283436" if lab else "394842",false,axis,true)
	if lab:
		for h in [1.48,2.99]:
			block(pos+y*h,Vector3(length,.036,.235),"60706e",false,axis,true)

func passage(id: String, x: float,z: float, angle: float, caption: String):
	var pos := Vector3(x,0,z)
	var d := DOOR.instantiate()
	d.name = id
	d.position = pos
	d.rotation.y = angle
	if replacements.has(id): d.get_node("Leaf").model = replacements[id]
	space.add_child(d)
	gates[id] = d
	block(pos+Vector3.UP*2.95,Vector3(1.62,1.1,.22),wall,true,angle)
	for s in [-1,1]:
		var f: Vector3 = Vector3.BACK.rotated(Vector3.UP,angle)*s
		block(pos+Vector3.UP*2.79+f*.14,Vector3(1.98,.42,.055),"1b3338",false,angle)
		lettering(pos+Vector3.UP*2.79+f*.172,caption,angle if s>0 else angle+PI,2.85)
		block(pos+Vector3.RIGHT.rotated(Vector3.UP,angle)*.83*s+Vector3.UP*1.21,Vector3(.09,2.42,.285),"283536",false,angle)
	if lab:
		prop("kit/Door_Frame_Square",pos,Vector3(2.2,2.56,.31),angle,false)

func shell(rooms: Array):
	wide = 3.5 if lab else 2.2
	deck = "deck"
	wall = "wall"
	var path := "res://levels/ASCEND_Level_0"+("3" if lab else "2")+"/textures/"
	texture(deck,path+("DiamondPlate002" if lab else "Tiles133B"),"9eabb1" if lab else "96aba7",2.4 if lab else 3.2,.53)
	texture(wall,path+("Concrete034" if lab else "PaintedPlaster014"),"96a6a8" if lab else "ebdfcb",3.3,.96)
	if shell_visual and not server: art.add_child(shell_visual.instantiate())
	block(Vector3(0,-.14,0),Vector3(36,.28,48),deck,true,0,true)
	block(Vector3(0,3.62,0),Vector3(36,.24,48),wall,true,0,true)
	for s in [-1,1]:
		partition(Vector3(18*s,0,0),48,PI/2)
		for edge in [-24,24]:
			partition(Vector3(s*9.88,0,edge),16.24)
		for i in 3:
			var z := 16-i*16
			for side in [-1,1]:
				partition(Vector3(wide*s,0,z+side*4.4),7.2,PI/2)
			passage(("West" if s<0 else "East")+str(i),wide*s,z,-PI/2*s,rooms[i*2+int(s>0)])
		for z in [-8,8]:
			partition(Vector3((wide+12.2)*.5*s,0,z),12.2-wide)
			partition(Vector3(15.9*s,0,z),4.2)
			passage(("W" if s<0 else "E")+str(z),13*s,z,0,"SERVICE   /   "+("N" if z<0 else "S"))
		for z in range(-22,24,4):
			if lab:
				prop("kit/Column_Pipes",Vector3((wide-.38)*s,0,z),Vector3(.51,3.48,.5))
			else:
				block(Vector3(s*(wide-.165),.94,z),Vector3(.085,.12,3.72),"4c524b")
	for z in range(-24,25,2):
		block(Vector3(0,3.47,z),Vector3(36,.06,.034),"343b3c",false,0,true)
	for x in range(-18,19,2):
		block(Vector3(x,3.466,0),Vector3(.033,.06,48),"343b3c",false,0,true)
	for z in [-21,-15,-7,0,8,15,21]:
		lamp(0,z,tint if z!= -21 else Color("efab75"),2.85 if z!=8 else .55,z in [-7,15])
	for s in [-1,1]:
		for z in [-16,0,16]:
			lamp(8*s,z-1,tint,2.95,z==0 and s<0)
			lamp(15*s,z+3,Color("65d9ad") if lab else Color("e4c59c"),2.45)
	for z in [-24,24]:
		block(Vector3(0,3.33,z),Vector3(3.6,.34,.23),wall,true)
	lettering(Vector3(0,3.3,-23.86),"TRANSFER    /    EXIT",0,3.1)
	lettering(Vector3(0,3.3,23.86),"ARRIVALS",PI,3.1)

func station(id: String, at: Vector3, size: Vector3, title: String):
	var body = obstacle(at,size)
	body.name = id
	var a := ACTION.new()
	a.name = "Interaction"
	a.title = title
	body.add_child(a)
	return a

func desk(x: float,z: float,angle := 0.0):
	prop("metal_desk",Vector3(x,0,z),Vector3(2.5,.87,1.05),angle)
	prop("crt_monitor",Vector3(x-.62,.87,z),Vector3(.58,.48,.46),angle)
	prop("folding_chair",Vector3(x+.25,0,z+1.23*cos(angle)),Vector3(.5,.91,.53),angle+PI+.2)

func bake():
	var mesh := NavigationMesh.new()
	mesh.cell_size = .125
	mesh.cell_height = .1
	mesh.agent_height = 1.9
	mesh.agent_radius = .5
	mesh.agent_max_climb = .2 if has_method("ramp") else .1
	mesh.region_min_size = 1
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map,mesh.cell_size)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map,mesh.cell_height)
	var data := NavigationMeshSourceGeometryData3D.new()
	for body in space.get_children():
		if not body is StaticBody3D: continue
		var b := BoxMesh.new()
		b.size = body.get_child(0).shape.size
		var local: Transform3D = body.transform
		if body.has_meta("tier"):
			data.add_faces(b.get_faces(),local)
			continue
		if local.origin.y-b.size.y*.5>2: continue
		if local.origin.y>.01:
			var top := local.origin.y+b.size.y*.5
			local.origin.y = top*.5
			b.size.y = top
		data.add_faces(b.get_faces(),local)
	NavigationServer3D.bake_from_source_geometry_data(mesh,data)
	space.navigation_mesh = mesh
