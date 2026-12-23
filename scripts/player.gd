extends CharacterBody3D

@export_group("Movement")
@export var walk_speed := 4.5
@export var sprint_speed := 7.0
@export var crouch_speed := 2.1
@export var acceleration := 24.0
@export var deceleration := 28.0
@export var jump_velocity := 4.5
@export var air_control := 0.35
@export var crouch_drop := 0.49

@export_group("Camera")
@export var mouse_sensitivity := 0.002
@export var normal_fov := 75.0
@export var sprint_fov := 82.0
@export var fov_speed := 8.0
@export var bob_frequency := 2.0
@export var bob_amplitude := 0.016

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var capsule: CapsuleShape3D = collider.shape
@onready var lamp: SpotLight3D = $Flashlight
@onready var ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var prompt: Label = $HUD/Prompt
@onready var lamp_energy := lamp.light_energy
@onready var standing_height := capsule.height
@onready var standing_center := collider.position.y
@onready var eye_height := head.position.y

var inventory: Dictionary[StringName, int] = {}
var bob_time := 0.0
var is_sprinting := false
var crouch_amount := 0.0
var grounded := true
var look_down := 0.0
var clearance := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	var local := is_multiplayer_authority()
	set_process_input(local)
	set_physics_process(local)
	set_process(local)
	camera.current = local
	$HUD.visible = local
	ray.enabled = local
	if not local:
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.fov = normal_fov
	ray.add_exception(self)
	# Only test the overhead volume added by standing, never the floor contact.
	var cap := CapsuleShape3D.new()
	cap.radius = capsule.radius
	clearance.shape = cap
	clearance.exclude = [get_rid()]
	clearance.collision_mask = collision_mask
	clearance.margin = 0.0
	lamp.global_basis = camera.global_basis


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x - event.screen_relative.y * mouse_sensitivity,
				deg_to_rad(-89.0), deg_to_rad(89.0))


func _physics_process(delta: float) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	update_stance(delta, captured and Input.is_action_pressed("crouch"))
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif captured and crouch_amount == 0.0 and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Input.get_vector("left", "right", "up", "down") if captured else Vector2.ZERO
	is_sprinting = (crouch_amount == 0.0 and input.y < 0 and is_on_floor()
			and Input.is_action_pressed("sprint"))
	var speed := sprint_speed if is_sprinting else lerpf(walk_speed, crouch_speed, crouch_amount)
	var direction := global_basis * Vector3(input.x, 0, input.y)
	var rate := deceleration if input.is_zero_approx() else acceleration
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(direction.x, direction.z) * speed, rate * delta * (1.0 if is_on_floor() else air_control))
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()
	grounded = is_on_floor()
	update_camera(delta)
	if captured and Input.is_action_just_pressed("flashlight"):
		lamp.visible = not lamp.visible
	update_interaction(captured)


func update_stance(delta: float, crouching: bool) -> void:
	var target := 1.0 if crouching else 0.0
	if target == crouch_amount:
		return
	if target == 0.0:
		var top := collider.position + Vector3.UP * (capsule.height * 0.5 - capsule.radius)
		var extra := standing_height - capsule.height
		var extension := clearance.shape as CapsuleShape3D
		extension.height = capsule.radius * 2.0 + extra
		clearance.transform = Transform3D(Basis.IDENTITY, to_global(top + Vector3.UP * extra * 0.5))
		if not get_world_3d().direct_space_state.intersect_shape(clearance, 1).is_empty():
			return
	crouch_amount = move_toward(crouch_amount, target, delta * 4.5)
	var drop := crouch_amount * crouch_drop
	capsule.height = standing_height - drop
	collider.position.y = standing_center - drop * 0.5
	head.position.y = eye_height - drop


func update_camera(delta: float) -> void:
	# Lean over the torso without pushing the eyes beyond the capsule radius.
	look_down = smoothstep(0.35, 1.5, -head.rotation.x)
	head.position.z = -0.15 - 0.095 * look_down
	$rigged_charakter.position.z = 0.205 * look_down
	var speed := Vector2(velocity.x, velocity.z).length()
	var offset := Vector3.ZERO
	if grounded and speed > 0.2:
		bob_time += delta * speed * bob_frequency
		offset = Vector3(cos(bob_time * 0.5) * 0.65, sin(bob_time), 0)
		offset *= bob_amplitude * minf(speed / walk_speed, 1.0)
	camera.position = camera.position.lerp(offset, 1.0 - exp(-13.0 * delta))
	camera.fov = lerpf(camera.fov, sprint_fov if is_sprinting else normal_fov, 1.0 - exp(-fov_speed * delta))


func _process(delta: float) -> void:
	# Reduce glare on close walls, the floor and the body during crouching.
	var power := lamp_energy
	if ray.is_colliding():
		var distance := ray.global_position.distance_to(ray.get_collision_point())
		power *= lerpf(0.225, 1.0, smoothstep(1.05, 2.35, distance))
	lamp.light_energy = lerpf(lamp.light_energy, power, 1.0 - exp(-14.0 * delta))
	# Smoothing in world space keeps both yaw and pitch inertia independent of bob.
	lamp.global_position = camera.global_position + camera.global_basis * Vector3(0.055, -0.035, 0)
	lamp.global_basis = lamp.global_basis.slerp(camera.global_basis, 1.0 - exp(-18.0 * delta)).orthonormalized()


func update_interaction(captured: bool) -> void:
	prompt.hide()
	if not captured:
		return
	ray.force_raycast_update()
	var hit := ray.get_collider() as Node
	if not hit:
		return
	var action := hit.get_node_or_null("Interaction")
	if not action or not action.has_method("interact") or not action.enabled:
		return
	prompt.text = "[E]   " + action.get_prompt()
	prompt.show()
	if Input.is_action_just_pressed("interact"):
		action.interact(self)
		prompt.hide()


func _on_fall_zone_body_entered(body: Node3D) -> void:
	if body == self and is_multiplayer_authority():
		position = Vector3(0, 1.25, 0)


func collect(item: StringName) -> void:
	inventory[item] = inventory.get(item, 0) + 1
