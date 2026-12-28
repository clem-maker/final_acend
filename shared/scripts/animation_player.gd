extends Node

@export var animation_player: AnimationPlayer
@export var blend_time := 0.18
@export var jump_blend := 0.10
@export var movement_threshold := 0.15

@onready var player: CharacterBody3D = get_parent()
var current: StringName
var was_airborne := false
var idle_weight := 1.0


func _ready() -> void:
	animation_player.add_animation_library(&"ascend", preload("res://shared/assets/animations/player.res"))
	play_clip(&"idle", 0.0)
	animation_player.advance(0.0)


func _physics_process(delta: float) -> void:
	idle_weight = move_toward(idle_weight, 1.0 if current == &"idle" else 0.0, delta / maxf(blend_time, 0.01))
	# The parent has just called move_and_slide(). Read the resulting local motion.
	var motion := player.global_basis.inverse() * player.velocity
	var speed := Vector2(motion.x, motion.z).length()
	animation_player.speed_scale = lerpf(1.0, 0.72, player.crouch_amount) if speed > movement_threshold and player.grounded else 1.0
	if not player.grounded:
		play_clip(&"jump", jump_blend)
		was_airborne = true
		return
	if was_airborne:
		# Sprint is evaluated before move_and_slide, so it settles one tick after landing.
		was_airborne = false
		return

	if speed < movement_threshold:
		play_clip(&"idle", blend_time)
	elif player.is_sprinting and motion.z < 0.0:
		play_clip(&"run", blend_time)
	elif absf(motion.x) > absf(motion.z) + 0.01:
		play_clip(&"strafe_right" if motion.x > 0 else &"strafe_left", blend_time)
	elif motion.z > 0.0:
		play_clip(&"walk_back", blend_time)
	elif current == &"idle":
		play_clip(&"start_walk", blend_time)
	elif current != &"start_walk" or not animation_player.is_playing() or (
		animation_player.current_animation_position >= animation_player.current_animation_length - blend_time
	):
		play_clip(&"walk", blend_time)


func play_clip(clip: StringName, fade: float) -> void:
	if current == clip:
		return
	current = clip
	var name_in_library := "ascend/" + clip
	var rate := 1.0
	if clip == &"jump":
		var flight_time: float = 2.0 * player.jump_velocity / absf(player.get_gravity().y)
		rate = animation_player.get_animation(name_in_library).length / flight_time
	animation_player.play(name_in_library, fade, rate)
