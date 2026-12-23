
extends CharacterBody3D

# MOVEMENT
@export_group("Movement")
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var acceleration: float = 18.0
@export var deceleration: float = 22.0
@export var jump_velocity: float = 4.5
@export var air_control: float = 0.35

# CAMERA
@export_group("Camera")
@export var mouse_sensitivity: float = 0.002
@export var normal_fov: float = 75.0
@export var sprint_fov: float = 82.0
@export var fov_speed: float = 8.0

# HEAD BOB
@export_group("Head Bob")
@export var bob_frequency: float = 2.0
@export var bob_amplitude: float = 0.025

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var bob_time: float = 0.0
var camera_base_position: Vector3
var is_sprinting: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.current = true
	camera.fov = normal_fov
	camera_base_position = camera.position


func _unhandled_input(event: InputEvent) -> void:

	# Release mouse only with ESC
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return

	# Capture mouse again with left click
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Mouse look
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			rotate_y(-event.relative.x * mouse_sensitivity)

			head.rotate_x(-event.relative.y * mouse_sensitivity)

			head.rotation.x = clampf(
				head.rotation.x,
				deg_to_rad(-89.0),
				deg_to_rad(89.0)
			)


func _physics_process(delta: float) -> void:

	var mouse_captured: bool = (
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	)

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Jump
	if mouse_captured and is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity

	# Movement input
	var input_dir := Input.get_vector(
		"left",
		"right",
		"up",
        "down"
	)

	if not mouse_captured:
		input_dir = Vector2.ZERO

	# Sprint
	is_sprinting = (
		mouse_captured
		and Input.is_action_pressed("sprint")
		and input_dir.y < 0.0
		and is_on_floor()
	)

	var speed: float = walk_speed

	if is_sprinting:
		speed = sprint_speed

	# Movement direction
	var direction := (
		global_transform.basis *
		Vector3(input_dir.x, 0.0, input_dir.y)
	).normalized()

	# Air control
	var control: float = 1.0

	if not is_on_floor():
		control = air_control

	# Acceleration
	if direction != Vector3.ZERO:

		velocity.x = move_toward(
			velocity.x,
			direction.x * speed,
			acceleration * control * delta
		)

		velocity.z = move_toward(
			velocity.z,
			direction.z * speed,
			acceleration * control * delta
		)

	else:

		velocity.x = move_toward(
			velocity.x,
			0.0,
			deceleration * control * delta
		)

		velocity.z = move_toward(
			velocity.z,
			0.0,
			deceleration * control * delta
		)

	move_and_slide()

	update_camera(delta)


func update_camera(delta: float) -> void:

	var horizontal_speed := Vector2(
		velocity.x,
		velocity.z
	).length()

	# Head bob
	var target_position := camera_base_position

	if is_on_floor() and horizontal_speed > 0.2:

		bob_time += delta * horizontal_speed * bob_frequency

		target_position.x += cos(bob_time * 0.5) * bob_amplitude
		target_position.y += sin(bob_time) * bob_amplitude

	camera.position = camera.position.lerp(
		target_position,
		1.0 - exp(-12.0 * delta)
	)

	# Dynamic FOV
	var target_fov: float = normal_fov

	if is_sprinting:
		target_fov = sprint_fov

	camera.fov = lerpf(
		camera.fov,
		target_fov,
		1.0 - exp(-fov_speed * delta)
	)


func _on_fall_zone_body_entered(body: Node3D) -> void:
	position = Vector3(0,1.25,0)
