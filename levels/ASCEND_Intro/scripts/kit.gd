@tool
extends Node3D
## Construction helpers shared by the streets and the removable tower.
## All visible geometry comes from the pack. Batches are transient editor previews
## and are rebuilt from the same layout when the scene runs.
var asset_library: Script
const INTERIORS = [
	preload("res://levels/ASCEND_Intro/models/buildings/Textures/T_dark_interior.png"),
	preload("res://levels/ASCEND_Intro/models/buildings/Textures/T_lit_interior_1.png"),
	preload("res://levels/ASCEND_Intro/models/buildings/Textures/T_lit_interior_2.png")
]
var sources := {}
var meshes := {}
var batches := {}
var shapes := {}
var group: Node3D
var solids: StaticBody3D


func section(label: String) -> void:
	flush()
	group = Node3D.new()
	group.name = label
	add_child(group)
	solids = null


func flush() -> void:
	for key in batches:
		var list: Array = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[key]
		multi.instance_count = list.size()
		for i in list.size():
			multi.set_instance_transform(i, list[i])
		var draw := MultiMeshInstance3D.new()
		draw.name = key
		draw.multimesh = multi
		draw.lod_bias = 0.32
		var fixture: bool = group.name == "StreetFurniture" and key.begins_with("Metal_Column")
		if fixture or group.name == "Perimeter" or key.contains("Street_") or key.contains("Sidewalk") or key.contains("Decal") or key.contains("Glow") or key.contains("Distant"):
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(draw)
	batches.clear()


func source(id: String) -> Mesh:
	if not sources.has(id):
		if not asset_library: asset_library = load("res://levels/ASCEND_Intro/scripts/assets.gd")
		var scene: Node = asset_library.PACK[id].instantiate()
		sources[id] = scene.get_child(0).mesh
		scene.free()
	return sources[id]


func night_mesh(id: String, style: String) -> Mesh:
	var mesh := source(id).duplicate() as Mesh
	for i in mesh.get_surface_count():
		var original := mesh.surface_get_material(i) as StandardMaterial3D
		var mat := original.duplicate() as StandardMaterial3D
		var label := original.resource_name
		if style.begins_with("Glow"):
			mat.emission_enabled = true
			mat.emission = Color("ffbf76") if style == "GlowAmber" else Color("92defa")
			mat.emission_energy_multiplier = 3.2
		elif label.begins_with("MI_FakeInterior"):
			var lit := style in ["Warm","Ice","Foyer"]
			if not mat.albedo_texture:
				mat.albedo_texture = INTERIORS[1 if lit else 0]
			if label.ends_with("_4") or label.ends_with("_3"):
				lit = false
			if label.ends_with("_2") and style == "Ice":
				lit = false
			mat.albedo_color = Color("6c8091") if not lit else Color("b0b7bc")
			mat.emission_enabled = lit
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color("a4ddff") if style == "Ice" else Color("ffd2a0")
			mat.emission_energy_multiplier = 0.76 if style == "Foyer" else (0.32 if style == "Warm" else 0.24)
		elif label == "MI_Trim_Dark":
			mat.albedo_color = Color(.22,.36,.44)
		elif label.begins_with("MI_RedBrick"):
			mat.albedo_color = Color(.48,.65,.76)
		elif label == "MI_Glass":
			mat.albedo_color = Color(.085,.15,.19,.3)
			mat.roughness = .28
		elif label == "MI_Asphalt":
			mat.albedo_color = Color("485764")
			mat.roughness_texture = null
			mat.roughness = .29
			mat.metallic = .16
		elif label == "MI_StreetDecals":
			mat.albedo_color = Color("aab0b1")
		elif id.begins_with("Sidewalk"):
			mat.albedo_texture = preload("res://levels/ASCEND_Intro/models/buildings/Textures/T_Concrete_BaseColor.png")
			mat.albedo_color = Color("65747f")
			mat.roughness = .62
		elif style == "Bronze":
			mat.albedo_color = Color("816853")
		elif style == "Iron":
			mat.albedo_color = Color("48545f")
		elif style == "Stone":
			mat.albedo_color = Color("738897")
		else:
			continue
		mesh.surface_set_material(i, mat)
	return mesh


# Place by horizontal centre and bottom, independent of each GLTF pivot.
func put(id: String, at: Vector3, yaw := 0.0, size := Vector3.ONE, style := "", roll := 0.0) -> void:
	if not Engine.is_editor_hint() and get_node("/root/Coop").dedicated: return
	var key := id + style
	if not meshes.has(key):
		meshes[key] = night_mesh(id, style)
	var box: AABB = meshes[key].get_aabb()
	var pivot := box.get_center()
	pivot.y = box.position.y
	var placement_basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis.from_scale(size)
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(placement_basis, at - placement_basis * pivot))


func solid(at: Vector3, size: Vector3, label := "Solid") -> void:
	if not solids:
		solids = StaticBody3D.new()
		solids.name = "Collision"
		group.add_child(solids)
	if not shapes.has(size):
		var box := BoxShape3D.new()
		box.size = size
		shapes[size] = box
	var col := CollisionShape3D.new()
	col.name = label + str(solids.get_child_count())
	col.position = at + Vector3.UP * size.y * .5
	col.shape = shapes[size]
	solids.add_child(col)


func pool(at: Vector3, tint: Color, power: float, reach: float, shadows := false) -> void:
	if not Engine.is_editor_hint() and get_node("/root/Coop").dedicated: return
	var light := OmniLight3D.new()
	light.name = "Pool" + str(group.get_child_count())
	light.position = at
	light.light_color = tint
	light.light_energy = power * .72
	light.light_specular = .7
	light.omni_range = reach
	light.omni_attenuation = 1.18
	light.shadow_enabled = shadows
	light.distance_fade_enabled = true
	light.distance_fade_begin = 92
	light.distance_fade_length = 30
	light.distance_fade_shadow = 19
	group.add_child(light)
