@tool
extends Node3D
static var boxes := {}
static var office_finishes := {}
const COMPUTER := preload("res://levels/ASCEND_Level_01/models/office/Office Cubicle/ComputerSetup/textures/Mat_ComputerSetup_BaseColor.png")
const DESK := preload("res://levels/ASCEND_Level_01/models/office/Office Cubicle/DeskSetup/textures/Mat_DeskSetup_BaseColor.png")
## Size in metres. Origin at floor, visual pivot centred in the footprint.
@export var size := Vector3.ONE:
	set(value):
		size = value
		if is_node_ready(): rebuild()
@export var model: PackedScene:
	set(value):
		model = value
		if is_node_ready(): rebuild()
@export var finish: Material:
	set(value):
		finish = value
		if is_node_ready(): rebuild()
@export var solid := true
@export var fit_model := true
@export var offset := Vector3.ZERO
@export var angles := Vector3.ZERO
@export var stretch := Vector3.ONE
@export var collision_size := Vector3.ZERO
@export var collision_offset := Vector3.ZERO

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	var slot := $VisualSlot
	for old in slot.get_children():
		slot.remove_child(old)
		old.queue_free()
	if has_node("Collision"):
		var shape := BoxShape3D.new()
		shape.size = size if collision_size == Vector3.ZERO else collision_size
		$Collision.shape = shape
		$Collision.position = Vector3.UP*shape.size.y*.5 + collision_offset
		$Collision.disabled = not solid
	if not Engine.is_editor_hint() and get_node("/root/Coop").dedicated: return
	slot.transform = Transform3D.IDENTITY
	if model:
		var obj := model.instantiate() as Node3D
		slot.add_child(obj)
		# The original FBX references lowercase textures on a case-sensitive export.
		var folder := model.resource_path.get_base_dir().get_base_dir().get_file()
		if model.resource_path.begins_with("res://levels/ASCEND_Level_01/models/office/Office Cubicle/") and folder in ["ComputerSetup","DeskSetup"]:
			if not office_finishes.has(folder):
				var mat := StandardMaterial3D.new()
				mat.albedo_texture = COMPUTER if folder=="ComputerSetup" else DESK
				mat.roughness = .62
				office_finishes[folder] = mat
			for part in obj.find_children("*","MeshInstance3D",true,false):
				part.material_override = office_finishes[folder]
		if fit_model:
			var bounds := AABB()
			var parts := obj.find_children("*","MeshInstance3D",true,false)
			if obj is MeshInstance3D: parts.append(obj)
			for mesh in parts:
				var box: AABB = (slot.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
				bounds = bounds.merge(box) if bounds.has_surface() else box
			var factor := size / bounds.size.max(Vector3.ONE*.001)
			obj.transform = Transform3D(Basis.from_scale(factor),Vector3.UP*size.y*.5-factor*bounds.get_center())*obj.transform
	else:
		var mesh := MeshInstance3D.new()
		if not boxes.has(size):
			var box := BoxMesh.new()
			box.size = size
			boxes[size] = box
		mesh.mesh = boxes[size]
		mesh.material_override = finish
		if not solid:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position.y = size.y*.5
		slot.add_child(mesh)
	slot.position = offset
	slot.rotation_degrees = angles
	slot.scale = stretch
