extends Node3D
signal finished_floor
var locked := false
var final_stop := false
const Player = preload("res://shared/scripts/player.gd")
@export_file("*.tscn") var destination := ""
@export var destination_spawn := NodePath("Elevator/Arrival")
@export var starts_open := false
@export var automatic_open := true
@export var automatic_close := true
@export_range(.25,5,.05) var door_duration := 1.15
@export_range(0,5,.05) var inside_delay := .32
@export_range(0,5,.05) var departure_delay := .45
@export_range(.1,5,.05) var fade_duration := .8
@export var opening_sound: AudioStream
@export var closing_sound: AudioStream
@export var floor_label := "G"

enum State { CLOSED, OPENING, OPEN, CLOSING, DEPARTING }
var state := State.CLOSED
var aperture := 0.0
var coop_round
var dwell := 0.0
@onready var player: Player = get_tree().get_first_node_in_group("local_player")

func _ready() -> void:
	$Indicator.text = "▲   " + floor_label
	$ElevatorCall/Floor.text = floor_label
	for leaf in [$Left,$Right]:
		leaf.get_node("CollisionShape3D").shape = leaf.get_node("CollisionShape3D").shape.duplicate()
	$ElevatorCall.called.connect(func(_actor): open_doors())
	if starts_open:
		set_open()

func set_open() -> void:
	position_leaves(1.0)
	state = State.OPEN

func position_leaves(progress: float) -> void:
	# Only retain the exposed panel plus a short overlap inside each jamb.
	# The trailing edges must never protrude through a freestanding cabin.
	aperture = progress
	var edge := progress * 1.425
	var width := minf(1.39,1.58-edge)
	for leaf in [$Left,$Right]:
		var side := -1.0 if leaf == $Left else 1.0
		leaf.position.x = side * (edge + width*.5)
		leaf.get_node("CollisionShape3D").shape.size.x = width
		for part in leaf.get_children():
			if part.name == "VisualSlot":
				part.scale.x = width/1.39
			if part is MeshInstance3D:
				if part.mesh is BoxMesh:
					part.position.x = -side*(width*.5-.023)
				else:
					part.scale.x = width/1.39

func _physics_process(delta: float) -> void:
	if coop_round or locked: return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("local_player")
		return
	var p := to_local(player.global_position)
	if absf(p.y) > 1.3:
		dwell = 0
		return
	if automatic_open and state == State.CLOSED and absf(p.x)<2 and p.z<2.8 and p.z>-.4:
		open_doors()
	if automatic_close and state == State.OPEN and (final_stop or not destination.is_empty()):
		# Keep the entire capsule behind the door sweep, even during a sprint.
		if p.z < -.68-player.capsule.radius and p.z > -3.1 and absf(p.x)<1.55 and player.is_on_floor():
			dwell += delta
			if dwell >= inside_delay:
				close_doors()
		else:
			dwell = 0

func slide(opening: bool) -> void:
	var sound := opening_sound if opening else closing_sound
	if sound and not coop_round:
		$Motor.stream = sound
		$Motor.play()
	var motion := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(position_leaves,0.0 if opening else 1.0,1.0 if opening else 0.0,door_duration)
	await motion.finished

func open_doors() -> void:
	if locked or state != State.CLOSED:
		return
	state = State.OPENING
	await slide(true)
	set_open()

func close_doors() -> void:
	if state != State.OPEN or dwell <= 0:
		return
	dwell = 0
	state = State.CLOSING
	if coop_round:
		coop_round.travelling = true
	else:
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
	await slide(false)
	state = State.DEPARTING
	var field=coop_round.field if coop_round else get_tree().current_scene.get_node_or_null("Field")
	var extra=field.ride() if field else 0.
	await get_tree().create_timer(departure_delay+extra).timeout
	if coop_round:
		coop_round.arrive()
		return
	var manager := get_node("/root/FloorTransition")
	if final_stop and (destination.is_empty() or not ResourceLoader.exists(destination)):
		player.set_process_input(false)
		await manager.fade(1,fade_duration)
		finished_floor.emit()
		return
	manager.travel(self,player)

func power_down() -> void:
	locked = true
	$ElevatorCall/Interaction.enabled = false
	$Indicator.text = "—"
	state = State.CLOSING
	await slide(false)
	state = State.CLOSED

func power_up() -> void:
	locked = false
	$ElevatorCall/Interaction.enabled = true
	$Indicator.text = "▲   " + floor_label
	automatic_close = true
	final_stop = true

func recover() -> void:
	state = State.CLOSED
	automatic_close = false
	player.set_physics_process(true)
	player.set_process_input(true)
	open_doors()
