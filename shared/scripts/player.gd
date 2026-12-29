extends CharacterBody3D

## World-space ground position, with Z mapped to the second component.
signal player_position_changed(position_xz: Vector2)

@export_group("Movement")
@export var walk_speed := 4.5
@export var sprint_speed := 7.0
@export var crouch_speed := 2.1
@export var acceleration := 18.0
@export var deceleration := 22.0
@export var jump_velocity := 4.5
@export var air_control := 0.35
@export var crouch_drop := 0.49

@export_group("Interaction")
@export_range(0.5, 6.0, 0.1, "suffix:m") var interaction_distance := 2.5

@export_group("Camera")
@export var mouse_sensitivity := 0.002
@export var normal_fov := 75.0
@export var sprint_fov := 82.0
@export var fov_speed := 8.0
@export var bob_frequency := 2.0
@export var bob_amplitude := 0.025

@onready var head: Node3D = $Head
@onready var camera: Node3D = $Head/Camera3D
@onready var camera_base_position := camera.position
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var capsule: CapsuleShape3D = collider.shape
@onready var equipment := $Head/Camera3D/EquipmentHolder
@onready var ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var prompt: Label = $HUD/Prompt
@onready var standing_height := capsule.height
@onready var standing_center := collider.position.y
@onready var eye_height := head.position.y

var last_position_xz := Vector2.INF
var inventory: Dictionary[StringName, int] = {}
var bob_time := 0.0
var is_sprinting := false
var crouch_amount: float = 0.0
var grounded := true
var look_down := 0.0
var clearance := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	if not peer_id: offline_field.call_deferred()
	var local := is_multiplayer_authority() if peer_id==0 else camera is Camera3D
	set_process_input(local)
	set_physics_process(local)
	if local:
		# Layer 20 is reserved for the wearer's animated head. Remote heads
		# stay on the world layer and lights still see both for shadows.
		$rigged_charakter/Skeleton3D/HeadBone/HeadMesh.layers = 1 << 19
		camera.set_cull_mask_value(20, false)
		camera.current = true
	$HUD.visible = local
	ray.enabled = local
	if local:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		add_to_group("local_player")
		camera.fov = normal_fov
	ray.add_exception(self)
	# Only test the overhead volume added by standing, never the floor contact.
	var cap := CapsuleShape3D.new()
	cap.radius = capsule.radius
	clearance.shape = cap
	clearance.exclude = [get_rid()]
	clearance.collision_mask = collision_mask
	clearance.margin = 0.0


func offline_field():
	if not is_inside_tree() or peer_id: return
	var net=get_node("/root/Coop")
	var level=get_tree().current_scene
	if not level or net.dedicated or net.world: return
	var index=net.FLOORS.find(level.scene_file_path)
	if index<0: return
	if index==0: net.settings=[1,true,true,randi()]
	var field=load("res://shared/coop/field.gd").new()
	field.name="Field"
	level.add_child(field)
	field.setup(null,level,index,self)

func _input(event: InputEvent) -> void:
	if get_node("/root/Coop").voice.editing: return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not station and not rescuing and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if down:
			head.rotation.y=clampf(head.rotation.y-event.screen_relative.x*mouse_sensitivity,-1.45,1.45)
		else: rotate_y(-event.screen_relative.x * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x - event.screen_relative.y * mouse_sensitivity,
				deg_to_rad(-89.0), deg_to_rad(89.0))


var terrain_speed := 1.0
var peer_id := 0
var station: Node
var concealed := false
var down=false
var rescuing=0
var care=0.
var recovery=0.
var field_pose

func _physics_process(delta: float) -> void:
	if peer_id: return
	if station:
		if Input.is_action_just_pressed("interact"): station.release(self)
		elif Input.is_action_just_pressed("jump"): station.cycle(self)
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var axis := Input.get_vector("left","right","up","down") if captured else Vector2.ZERO
	simulate(delta,axis,captured and Input.is_action_pressed("crouch"),Input.is_action_pressed("sprint"),captured and Input.is_action_just_pressed("jump"))
	update_camera(delta)
	equipment.update_equipment(captured)
	update_interaction(captured)


func simulate(delta: float, input: Vector2, duck: bool, sprint: bool, jump: bool) -> void:
	if station:
		velocity = Vector3.ZERO
		is_sprinting = false
		return
	update_stance(delta,duck)
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif crouch_amount == 0.0 and jump:
		velocity.y = jump_velocity

	is_sprinting = (crouch_amount == 0.0 and input.y < 0 and is_on_floor()
			and sprint)
	var speed := sprint_speed if is_sprinting else lerpf(walk_speed, crouch_speed, crouch_amount)
	var direction := global_basis * Vector3(input.x, 0, input.y)
	var rate := deceleration if input.is_zero_approx() else acceleration
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(direction.x, direction.z) * speed * terrain_speed, rate * delta * (1.0 if is_on_floor() else air_control))
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()
	grounded = is_on_floor()
	report_position()


func report_position() -> void:
	var position_xz := Vector2(global_position.x, global_position.z)
	if position_xz != last_position_xz:
		last_position_xz = position_xz
		player_position_changed.emit(position_xz)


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
	apply_stance(move_toward(crouch_amount, target, delta * 4.5))

func apply_stance(amount: float) -> void:
	crouch_amount = amount
	var drop := crouch_amount * crouch_drop
	capsule.height = standing_height - drop
	collider.position.y = standing_center - drop * 0.5
	head.position.y = eye_height - drop


func update_camera(delta: float) -> void:
	# Lean over the torso without pushing the eyes beyond the capsule radius.
	look_down = smoothstep(0.35, 1.5, -head.rotation.x)
	head.position.z = -0.15 - 0.095 * look_down
	if not down and not rescuing: $rigged_charakter.position.z = 0.205 * look_down
	var speed := Vector2(velocity.x, velocity.z).length()
	var offset := Vector3.ZERO
	if grounded and speed > 0.2:
		bob_time += delta * speed * bob_frequency
		offset = Vector3(cos(bob_time * 0.5) * 0.65, sin(bob_time), 0)
		offset *= bob_amplitude * minf(speed / walk_speed, 1.0)
	camera.position = camera.position.lerp(camera_base_position + offset, 1.0 - exp(-13.0 * delta))
	if camera is Camera3D: camera.fov = lerpf(camera.fov, sprint_fov if is_sprinting else normal_fov, 1.0 - exp(-fov_speed * delta))


func aimed_action() -> Node:
	ray.target_position = Vector3.FORWARD * interaction_distance
	ray.force_raycast_update()
	var hit := ray.get_collider() as Node
	if not hit:
		return null
	var action := hit.get_node_or_null("Interaction")
	if not action or not action.has_method("can_interact") or not action.can_interact(self):
		return null
	return action

func update_interaction(captured: bool) -> void:
	prompt.hide()
	var action := aimed_action() if captured else null
	if not action: return
	prompt.text = "[E] " + action.get_prompt()
	prompt.show()
	if not peer_id and Input.is_action_just_pressed("interact"):
		var stage=get_tree().current_scene
		if stage and stage.get("hunter"): stage.hunter.investigate(global_position)
		action.interact(self)
		prompt.hide()


func _on_fall_zone_body_entered(_body: Node3D) -> void:
	if _body == self and is_multiplayer_authority():
		position = Vector3(0, 1.25, 0)
		report_position()


func collect(item: StringName) -> void:
	inventory[item] = inventory.get(item, 0) + 1
