@tool
extends StaticBody3D
# The GLB is a solid facade. Keep its threshold surround and two recessed
# panels, omitting the solid backing and bottom cap to open a real passage.
const MODEL = preload("res://shared/assets/meshes/elevator.glb")
## Optional complete visual kit in metres. The two leaves use their centre pivots.
@export var interior: PackedScene
@export var left_panel: PackedScene
@export var right_panel: PackedScene
@export var visual_transform := Transform3D.IDENTITY
@export var left_transform := Transform3D.IDENTITY
@export var right_transform := Transform3D.IDENTITY
@export var collision_overrides: Dictionary[String, AABB] = {}
var shape_index := 0

func finish(tint: String, metal := .6, rough := .36) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _ready() -> void:
	var steel := finish("899398",.48)
	var graphite := finish("242930")
	var rail := finish("c1a477",.64,.24)
	var lamp := finish("e9faff")
	lamp.emission_enabled = true
	lamp.emission = Color("d6efff")
	lamp.emission_energy_multiplier = 2
	var source := MODEL.instantiate()
	var faces: PackedVector3Array = source.get_child(0).mesh.get_faces()
	source.free()
	var parts := [SurfaceTool.new(),SurfaceTool.new(),SurfaceTool.new()]
	for part in parts:
		part.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,faces.size(),3):
		var bounds := AABB(faces[i],Vector3.ZERO).expand(faces[i+1]).expand(faces[i+2])
		var panel := bounds.size.z < .001 and absf(bounds.position.z+.75)<.001
		if not panel and (bounds.end.z > -.749 or bounds.end.y < -.999):
			continue
		var side := signf(-bounds.get_center().x) if panel else 0.0
		for j in 3:
			var v := faces[i+j]
			var point := Vector3(-1.8*v.x,1.58*(v.y+1),-1.6*(v.z+1))
			if panel:
				point.x = side * remap(absf(v.x),.0193,.7715,.002,1.39)
				point -= Vector3(side*.695,1.4,-.4)
			parts[int(side)+1].add_vertex(point)
	for i in 3:
		parts[i].generate_normals()
		var surface := MeshInstance3D.new()
		surface.mesh = parts[i].commit()
		surface.material_override = graphite if i==1 else steel
		[get_node("../Left"),self,get_node("../Right")][i].add_child(surface)
	for s in [-1,1]:
		block(Vector3(s*1.595,1.58,-.34),Vector3(.41,3.16,.68),graphite,true)
		block(Vector3(s*1.73,1.58,-1.94),Vector3(.14,3.16,2.52),graphite,true)
		for z in [-1.12,-1.92,-2.72]:
			block(Vector3(s*1.649,1.44,z),Vector3(.02,2.78,.78),steel)
		block(Vector3(s*1.58,.99,-1.91),Vector3(.06,.06,2.25),rail)
		block(Vector3(s*1.401,1.39,.008),Vector3(.032,2.78,.025),rail)
		var door := get_node("../Left" if s<0 else "../Right")
		block(Vector3(-s*.672,0,.009),Vector3(.029,2.79,.029),graphite,false,door)
	block(Vector3(0,1.58,-3.15),Vector3(3.4,3.16,.1),graphite,true)
	for x in [-1.24,-.414,.414,1.24]:
		block(Vector3(x,1.44,-3.09),Vector3(.81,2.78,.02),steel)
	block(Vector3(0,.99,-3.02),Vector3(3,.06,.06),rail)
	block(Vector3(0,-.048,-1.6),Vector3(3.6,.1,3.2),finish("383e43",.24,.24),true)
	block(Vector3(0,2.98,-1.6),Vector3(3.6,.36,3.2),graphite,true)
	block(Vector3(0,2.97,.012),Vector3(.78,.26,.02),finish("090b10"))
	for z in [-.95,-1.85,-2.75]:
		block(Vector3(0,2.775,z),Vector3(1.52,.04,.16),lamp)
	for z in [-.07,-.18,-.29]:
		block(Vector3(0,.005,z),Vector3(2.78,.006,.022),rail)
	replace_visual(self,interior,visual_transform)
	replace_visual($"../Left",left_panel,left_transform)
	replace_visual($"../Right",right_panel,right_transform)

func replace_visual(body: Node3D, scene: PackedScene, adjustment: Transform3D) -> void:
	if not scene: return
	for child in body.get_children():
		if child is MeshInstance3D: child.hide()
	var slot := Node3D.new()
	slot.name = "VisualSlot"
	body.add_child(slot)
	var model := scene.instantiate() as Node3D
	slot.add_child(model)
	model.transform = adjustment * model.transform

func block(at: Vector3, size: Vector3, mat: Material, collide := false, parent: Node = self) -> void:
	var view := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	view.mesh = box
	view.position = at
	parent.add_child(view)
	if collide:
		var col := CollisionShape3D.new()
		col.name = ["LeftJamb","LeftWall","RightJamb","RightWall","Rear","Floor","Ceiling"][shape_index]
		shape_index += 1
		if collision_overrides.has(col.name):
			var bounds := collision_overrides[col.name]
			size = bounds.size
			at = bounds.get_center()
		var shape := BoxShape3D.new()
		shape.size = size
		col.position = at
		col.shape = shape
		add_child(col)
