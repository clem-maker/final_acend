extends SkeletonModifier3D

const Player = preload("res://shared/scripts/player.gd")

# Applied after playback, without editing the shared animation library.
@onready var player: Player = get_node("../../..")
@onready var skeleton := get_skeleton()
@onready var hip := skeleton.find_bone("CC_Base_Hip")
@onready var waist := skeleton.find_bone("CC_Base_Waist")
@onready var neck := skeleton.find_bone("CC_Base_NeckTwist01")
@onready var head_mesh: MeshInstance3D = get_node_or_null("../HeadBone/HeadMesh") as MeshInstance3D


func _process_modification() -> void:
	if not is_instance_valid(player) or not is_instance_valid(skeleton):
		return

	if is_instance_valid(head_mesh) and is_instance_valid(player.head):
		head_mesh.rotation.x = clampf(-player.head.rotation.x, -0.65, 0.8)

	var weight: float = player.crouch_amount
	# The supplied idle faces diagonally, with one foot almost directly behind the other.
	var idle: float = player.get_node("AnimationController").idle_weight
	var stance := skeleton.get_bone_global_pose(hip)
	stance.basis = Basis(Vector3.UP, 0.52 * idle) * stance.basis
	skeleton.set_bone_global_pose(hip, stance)

	var drop := Vector3(0, -player.crouch_drop, -0.105) * weight
	var pelvis := skeleton.get_bone_global_pose(hip)
	pelvis.origin += drop
	skeleton.set_bone_global_pose(hip, pelvis)
	var spine := skeleton.get_bone_global_pose(waist)
	var collar := skeleton.get_bone_global_pose(neck).origin - spine.origin
	# Limit forward bend under the local view, especially during the jump tuck.
	var limit := asin(clampf((0.115 - spine.origin.z) / Vector2(collar.y, collar.z).length(), -1, 1))
	var excess := maxf(0, atan2(collar.z, collar.y) + 0.24 * weight - limit)
	spine.basis = Basis(Vector3.RIGHT, 0.24 * weight - excess * player.look_down) * spine.basis
	skeleton.set_bone_global_pose(waist, spine)
	if weight <= 0.0 and idle <= 0.0:
		return
	for side in ["L", "R"]:
		var arm := skeleton.find_bone("CC_Base_" + side + "_Upperarm")
		var pose := skeleton.get_bone_global_pose(arm)
		pose.basis = Basis(Vector3.RIGHT, -0.34 * idle) * pose.basis
		skeleton.set_bone_global_pose(arm, pose)
		bend_leg("CC_Base_" + side + "_", drop, idle, weight)


func bend_leg(prefix: String, drop: Vector3, idle: float, weight: float) -> void:
	# Two-link IK. Preserve each animated ankle target and shoe orientation.
	var thigh := skeleton.find_bone(prefix + "Thigh")
	var calf := skeleton.find_bone(prefix + "Calf")
	var foot := skeleton.find_bone(prefix + "Foot")
	var upper := skeleton.get_bone_global_pose(thigh)
	var lower := skeleton.get_bone_global_pose(calf)
	var ankle := skeleton.get_bone_global_pose(foot)
	var a := upper.origin.distance_to(lower.origin)
	var b := lower.origin.distance_to(ankle.origin)
	var goal := ankle.origin - drop
	goal.z = lerpf(goal.z, 0.19, idle)
	goal.x = lerpf(goal.x, 0.145 if prefix == "CC_Base_L_" else -0.145, idle)
	var reach := goal - upper.origin
	var axis := reach.normalized()
	var length := clampf(reach.length(), absf(a - b) + 0.001, a + b - 0.001)
	var along := (a*a - b*b + length*length) / (2.0 * length)
	var pole := (lower.origin - upper.origin).slide((ankle.origin - upper.origin).normalized()).slide(axis)
	pole += Vector3(0.45 if prefix == "CC_Base_L_" else -0.45, 0, 1).slide(axis) * (weight * 0.55 + idle * 0.35)
	var knee := upper.origin + axis * along + pole.normalized() * sqrt(maxf(0, a*a - along*along))
	var turn := Quaternion((lower.origin - upper.origin).normalized(), (knee - upper.origin).normalized())
	upper.basis = Basis(turn) * upper.basis
	skeleton.set_bone_global_pose(thigh, upper)
	lower = skeleton.get_bone_global_pose(calf)
	var shin := skeleton.get_bone_global_pose(foot).origin - lower.origin
	turn = Quaternion(shin.normalized(), (upper.origin + axis * length - lower.origin).normalized())
	lower.basis = Basis(turn) * lower.basis
	skeleton.set_bone_global_pose(calf, lower)
	ankle.origin = skeleton.get_bone_global_pose(foot).origin
	skeleton.set_bone_global_pose(foot, ankle)
