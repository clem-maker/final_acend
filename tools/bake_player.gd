# Regenerate with Godot 4.8 --headless --script tools/bake_player.gd after FBX import.
extends SceneTree

const DIR := "res://shared/assets/animations/"
const CLIPS := ["idle", "walk", "run", "walk_back", "strafe_left", "strafe_right", "start_walk", "jump"]
const CENTER := {
	"Hips": "Hip", "Spine": "Waist", "Spine1": "Spine01", "Spine2": "Spine02",
	"Neck": "NeckTwist01", "Head": "Head",
}
const LIMBS := {
	"UpLeg": "Thigh", "Leg": "Calf", "Foot": "Foot", "ToeBase": "ToeBase",
	"Shoulder": "Clavicle", "Arm": "Upperarm", "ForeArm": "Forearm", "Hand": "Hand",
}


func _initialize() -> void:
	var model := preload("res://shared/assets/meshes/rigged_charakter.fbx").instantiate()
	var target: Skeleton3D = model.get_node("Skeleton3D")
	var library := AnimationLibrary.new()
	for clip in CLIPS:
		# AnimationLibrary imports omit the source rest pose. Read it directly from the FBX.
		var path: String = DIR + clip + ".fbx"
		var doc := FBXDocument.new()
		var state := FBXState.new()
		if doc.append_from_file(path, state) != OK:
			quit(1)
			return
		var scene := doc.generate_scene(state)
		var source: Skeleton3D = scene.find_child("Skeleton3D", true, false)
		var tracks: AnimationLibrary = load(path)
		var anim := bake(tracks.get_animation("mixamo_com"), source, target, clip)
		if anim == null or library.add_animation(clip, anim) != OK:
			quit(1)
			return
		scene.free()
	model.free()
	quit(ResourceSaver.save(library, DIR + "player.res", ResourceSaver.FLAG_COMPRESS))


func bone_map() -> Dictionary:
	var names := CENTER.duplicate()
	for side in ["Left", "Right"]:
		var prefix: String = side[0] + "_"
		for limb in LIMBS:
			names[side + limb] = prefix + LIMBS[limb]
		for finger in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			for joint in range(1, 4):
				names[side + "Hand" + finger + str(joint)] = prefix + finger.replace("Middle", "Mid") + str(joint)
	return names


func rotation(skeleton: Skeleton3D, index: int) -> Quaternion:
	if index == -1:
		return Quaternion.IDENTITY
	return skeleton.get_bone_global_rest(index).basis.get_rotation_quaternion()


func bake(input: Animation, src: Skeleton3D, dst: Skeleton3D, clip: String) -> Animation:
	var output := Animation.new()
	# Skip the stationary lead-in and use only the airborne section of the jump.
	var start := 0.0
	var end := input.length
	if clip == "jump":
		start = 0.73
		end = 1.4
	elif clip == "start_walk":
		start = 0.85
		end = 1.5
	else:
		output.loop_mode = Animation.LOOP_LINEAR
	output.length = end - start
	var names := bone_map()
	var align: Dictionary[int, Quaternion] = {}
	# Bring the CC arms up to the Mixamo reference pose, including hands and fingers.
	for side in ["Left", "Right"]:
		var arm := dst.find_bone("CC_Base_" + names[side + "Arm"])
		var source_arm := src.find_bone("mixamorig_" + side + "Arm")
		var lift := Quaternion(rotation(dst, arm) * Vector3.UP, rotation(src, source_arm) * Vector3.UP)
		var pending: Array[int] = [arm]
		while not pending.is_empty():
			var bone: int = pending.pop_back()
			align[bone] = lift
			for child in dst.get_bone_children(bone):
				pending.push_back(child)

	for i in input.get_track_count():
		var name := String(input.track_get_path(i).get_subname(0)).trim_prefix("mixamorig_")
		var target_name: String = "CC_Base_" + names[name]
		var s := src.find_bone("mixamorig_" + name)
		var d := dst.find_bone(target_name)
		assert(s >= 0 and d >= 0)
		var parent := dst.get_bone_parent(d)
		var track := output.add_track(input.track_get_type(i))
		output.track_set_path(track, NodePath("Skeleton3D:" + target_name))
		# Convert both endpoints of a local joint rotation via skeleton space.
		# Using the actual CC parent also accounts for the extra pelvis and neck bones.
		var parent_rest: Quaternion = align.get(parent, Quaternion.IDENTITY) * rotation(dst, parent)
		var bone_rest: Quaternion = align.get(d, Quaternion.IDENTITY) * rotation(dst, d)
		var before := parent_rest.inverse() * rotation(src, src.get_bone_parent(s))
		var after := rotation(src, s).inverse() * bone_rest
		for frame in range(ceili(output.length * 30) + 1):
			var t := minf(frame / 30.0, output.length)
			if input.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var q := input.rotation_track_interpolate(i, t + start)
				output.rotation_track_insert_key(track, t, (before * q * after).normalized())
			else:
				assert(name == "Hips" and input.track_get_type(i) == Animation.TYPE_POSITION_3D)
				# Retain vertical gait motion only. Physics supplies the jump arc.
				var hip := dst.get_bone_global_rest(d).origin
				if clip != "jump":
					hip.y *= input.position_track_interpolate(i, t + start).y / src.get_bone_global_rest(s).origin.y
				output.position_track_insert_key(track, t, dst.get_bone_global_rest(parent).affine_inverse() * hip)
	return output
