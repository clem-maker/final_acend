
extends Node

@export_group("Animation Player")
@export var animation_player: AnimationPlayer

@export_group("Animation Libraries")
@export var idle: AnimationLibrary
@export var walk: AnimationLibrary
@export var run: AnimationLibrary
@export var walk_back: AnimationLibrary
@export var strafe_left: AnimationLibrary
@export var strafe_right: AnimationLibrary
@export var start_walk: AnimationLibrary
@export var jump: AnimationLibrary

@export_group("Animation Settings")
@export var blend_time: float = 0.20
@export var jump_blend: float = 0.10
@export var movement_threshold: float = 0.15
@export var sprint_threshold: float = 5.5

@onready var player := get_parent() as CharacterBody3D

var current_animation: String = ""


func _ready() -> void:

	if animation_player == null or player == null:
		push_error("AnimationController is not configured.")
		set_process(false)
		return

	var library := AnimationLibrary.new()

	add_clip(library, idle, "idle", true)
	add_clip(library, walk, "walk", true)
	add_clip(library, run, "run", true)
	add_clip(library, walk_back, "walk_back", true)
	add_clip(library, strafe_left, "strafe_left", true)
	add_clip(library, strafe_right, "strafe_right", true)
	add_clip(library, start_walk, "start_walk", false)
	add_clip(library, jump, "jump", false)

	animation_player.add_animation_library("ascend", library)

	play_animation("idle", 0.0)


func add_clip(
	target: AnimationLibrary,
	source: AnimationLibrary,
	clip_name: String,
	looping: bool
) -> void:

	if source == null:
		push_warning("Missing animation: " + clip_name)
		return

	for animation_name in source.get_animation_list():

		if str(animation_name).to_upper() == "RESET":
			continue

		var animation := source.get_animation(
			animation_name
		).duplicate(true) as Animation

		if looping:
			animation.loop_mode = Animation.LOOP_LINEAR
		else:
			animation.loop_mode = Animation.LOOP_NONE

		target.add_animation(clip_name, animation)
		return


func _process(_delta: float) -> void:

	var local_velocity := (
		player.global_transform.basis.inverse()
		* player.velocity
	)

	var horizontal_speed := Vector2(
		local_velocity.x,
		local_velocity.z
	).length()

	# Jump and airborne
	if not player.is_on_floor():
		play_animation("jump", jump_blend)
		return

	# Idle
	if horizontal_speed < movement_threshold:
		play_animation("idle", blend_time)
		return

	# Running forward
	if horizontal_speed > sprint_threshold:
		if local_velocity.z < -absf(local_velocity.x):
			play_animation("run", blend_time)
			return

	# Sideways movement
	if absf(local_velocity.x) > absf(local_velocity.z):

		if local_velocity.x > 0.0:
			play_animation("strafe_right", blend_time)
		else:
			play_animation("strafe_left", blend_time)

		return

	# Walking backwards
	if local_velocity.z > 0.0:
		play_animation("walk_back", blend_time)
		return

	# Start walking from idle
	if current_animation == "idle":
		if animation_player.has_animation("ascend/start_walk"):
			play_animation("start_walk", blend_time)
			return

	# Let the start animation finish
	if current_animation == "start_walk":
		if animation_player.is_playing():
			return

	# Normal forward movement
	play_animation("walk", blend_time)


func play_animation(
	animation_name: String,
	transition: float
) -> void:

	if current_animation == animation_name:
		return

	var full_name := "ascend/" + animation_name

	if not animation_player.has_animation(full_name):
		return

	current_animation = animation_name

	animation_player.play(
		full_name,
		transition,
		1.0
	)
