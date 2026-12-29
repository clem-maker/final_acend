extends Node3D
@onready var leaf := $Leaf
@onready var action := $Leaf/Interaction
var sealed := false
var open := false
var moving := false

func _ready() -> void:
	action.title = "Open door"
	action.requested.connect(toggle)
	$Button/Interaction.title = action.title
	$Button/Interaction.requested.connect(toggle)

func occupied() -> bool:
	for body in get_tree().get_nodes_in_group("office_actor"):
		var p := to_local(body.global_position)
		if absf(p.z)<.65 and absf(p.x)<1.22:
			return true
	return false

func toggle() -> void:
	if sealed or moving or (open and occupied()): return
	moving = true
	action.enabled = false
	$Button/Interaction.enabled = false
	open = not open
	var net=get_node("/root/Coop")
	if not net.dedicated: net.voice.sound("lock_latch_01.ogg" if open else "door_slam_01.ogg",-17.,"vfx",global_position)

func _physics_process(delta: float) -> void:
	if not moving: return
	if not open and occupied(): open = true
	var goal := 1.68 if open else 0.0
	leaf.position.x = move_toward(leaf.position.x,goal,delta*2.7)
	if leaf.position.x == goal:
		moving = false
		action.enabled = true
		action.title = "Close door" if open else "Open door"
		$Button/Interaction.enabled = true
		$Button/Interaction.title = action.title
