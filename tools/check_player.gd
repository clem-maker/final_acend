# Godot 4.8 --headless --script tools/check_player.gd
extends SceneTree


func _initialize() -> void:
	check_player.call_deferred()


func check_player() -> void:
	var player := preload("res://shared/scenes/player.tscn").instantiate()
	root.add_child(player)
	var animator: AnimationPlayer = player.get_node("AnimationController").animation_player
	var skeleton: Skeleton3D = player.get_node("rigged_charakter/Skeleton3D")
	var mesh: MeshInstance3D = skeleton.get_node("body")
	var camera: Camera3D = player.get_node("Head/Camera3D")
	var view := camera.global_transform
	assert((camera.cull_mask & mesh.layers) != 0)
	var head: MeshInstance3D = skeleton.get_node("HeadBone/HeadMesh")
	assert(head.is_visible_in_tree() and head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	assert((camera.cull_mask & head.layers) == 0)
	assert(head.get_parent().bone_idx == skeleton.find_bone("CC_Base_Head"))
	assert(mesh.get_active_material(0).albedo_texture != null)
	assert(mesh.get_active_material(0).roughness_texture != null)
	var hip := skeleton.find_bone("CC_Base_Hip")
	for clip in ["idle", "start_walk", "walk", "run", "walk_back", "strafe_left", "strafe_right", "jump"]:
		var key: String = "ascend/" + clip
		assert(animator.has_animation(key))
		var animation := animator.get_animation(key)
		for i in animation.get_track_count():
			var path := animation.track_get_path(i)
			assert(animator.get_node(animator.root_node).get_node(NodePath(path.get_concatenated_names())) == skeleton)
			assert(skeleton.find_bone(path.get_subname(0)) >= 0)
		animator.play(key, 0.0)
		animator.advance(0.0)
		var initial := PackedVector3Array()
		for i in skeleton.get_bone_count():
			initial.append(skeleton.get_bone_global_pose(i).origin)
		var displacement := 0.0
		for sample in 30:
			animator.advance(animation.length / 31.0)
			assert(camera.global_transform.is_equal_approx(view))
			var origin := skeleton.get_bone_global_pose(hip).origin
			assert(Vector2(origin.x, origin.z).length() < 0.0001)
			for i in skeleton.get_bone_count():
				var position := skeleton.get_bone_global_pose(i).origin
				displacement = maxf(displacement, initial[i].distance_to(position))
		assert(displacement > 0.001)
		print("%s: maximum joint displacement %.3f m" % [clip, displacement])
	player.free()
	quit()
