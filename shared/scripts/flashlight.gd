extends SpotLight3D

# Range and half-angle use the native SpotLight3D Inspector controls.
@export_range(0.1, 16.0, 0.1) var brightness := 5.2
@export_range(0.0, 2.0, 0.05) var motion_intensity := 1.0
@export_range(0.0, 0.025, 0.001) var haze_density := 0.005

const CLICK_ON := preload("res://shared/assets/sounds/flashlight_on.wav")
const CLICK_OFF := preload("res://shared/assets/sounds/flashlight_off.wav")

var player: CharacterBody3D
var camera: Node3D
@onready var lens: Node3D = get_parent()
@onready var sound: AudioStreamPlayer = $Switch


var powered := false
var charge := 0.0
var exposure := 1.0
var stride := 0.0
var swing := 0.0
var aim := Quaternion.IDENTITY
var original_environment: Environment
var haze: Environment


func _ready() -> void:
	set_process(false)


func on_equipped(actor: CharacterBody3D) -> void:
	player = actor
	camera = actor.camera


func toggle() -> void:
	if not is_instance_valid(player) or player.equipment.current != lens:
		return
	powered = not powered
	sound.stream = CLICK_ON if powered else CLICK_OFF
	sound.play()
	if powered and not visible:
		aim = camera.global_basis.get_rotation_quaternion()
		light_energy = 0.0
		exposure = close_range_factor()
		enable_scattering()
		show()
		set_process(true)


func _process(delta: float) -> void:
	charge = move_toward(charge, 1.0 if powered else 0.0, delta * (14.0 if powered else 25.0))
	if charge == 0.0:
		light_energy = 0.0
		swing = 0.0
		hide()
		set_process(false)
		if haze and camera.environment == haze:
			camera.environment = original_environment
		haze = null
		return

	var intensity := smoothstep(0.0, 1.0, charge)
	exposure = lerpf(exposure, close_range_factor(), 1.0 - exp(-18.0 * delta))
	light_energy = brightness * intensity * exposure
	if haze:
		haze.volumetric_fog_density = haze_density * intensity

	# Integrate the gait by distance, fading to rest independently of camera bob.
	var speed := Vector2(player.velocity.x, player.velocity.z).length() if player.grounded else 0.0
	stride = fmod(stride + speed * delta * 2.25, TAU)
	swing = lerpf(swing, minf(speed / maxf(player.walk_speed, 0.01), 1.6), 1.0 - exp(-9.0 * delta))
	var motion := swing * motion_intensity
	global_position = lens.to_global(Vector3.FORWARD * 0.008)

	var facing := camera.global_basis.get_rotation_quaternion()
	aim = aim.slerp(facing, 1.0 - exp(-16.0 * delta)).normalized()
	# Bound lag on fast turns. Converge on the crosshair about four metres ahead.
	var lag := minf(1.0, 0.13 * motion_intensity / maxf(0.0001, aim.angle_to(facing)))
	var origin := camera.to_local(global_position)
	var pitch := atan2(-origin.y, 4.0 + origin.z) + 0.008 * cos(2 * stride + 0.45) * motion
	var yaw := atan2(origin.x, 4.0 + origin.z) + 0.011 * sin(stride - 0.35) * motion
	aim = facing.slerp(aim, lag).normalized()
	global_basis = Basis(aim) * Basis.from_euler(Vector3(pitch, yaw, 0))


func close_range_factor() -> float:
	var ray: RayCast3D = player.ray
	if not ray.is_colliding():
		return 1.0
	var distance := ray.global_position.distance_to(ray.get_collision_point())
	return lerpf(0.045, 1.0, pow(clampf(distance / 2.35, 0.0, 1.0), 2.2))


func enable_scattering() -> void:
	# Leave authored floor fog intact and avoid allocating volumetrics on other renderers.
	if not camera is Camera3D or haze_density <= 0.0 or RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	original_environment = camera.environment
	var source := original_environment if original_environment else get_world_3d().environment
	if not source or source.volumetric_fog_enabled:
		return
	haze = source.duplicate()
	haze.volumetric_fog_enabled = true
	haze.volumetric_fog_density = 0.0
	haze.volumetric_fog_length = minf(spot_range, 24.0)
	haze.volumetric_fog_ambient_inject = 0.0
	haze.volumetric_fog_gi_inject = 0.0
	haze.volumetric_fog_sky_affect = 0.0
	haze.volumetric_fog_temporal_reprojection_amount = 0.65
	camera.environment = haze


func restore_power(active: bool) -> void:
	haze = null
	original_environment = null
	aim = camera.global_basis.get_rotation_quaternion()
	powered = active
	charge = 1.0 if active else 0.0
	visible = active
	set_process(active)
	if active:
		enable_scattering()
