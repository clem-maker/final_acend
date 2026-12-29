extends "res://shared/scripts/hunter.gd"
## Quarantine stalker and service automaton. Navigation, attacks and sensory
## memory live on the authority. Only the stalker can take a marked duct.
@export var mechanical := false
var transit := 0.0
var duct_delay := 24.0
var entrance := -1
var outlet := -1
var phase := 0.0
var sound: AudioStreamPlayer3D
var stride := 0.0
var last_state := State.IDLE

func _ready():
	super()
	floor_snap_length = .38
	if get_node("/root/Coop").dedicated: return
	if mechanical or appearance.ends_with("alien2low_poly.glb"):
		for part in $VisualSlot.find_children("*","MeshInstance3D",true,false):
			if mechanical:
				var skin = part.get_active_material(0).duplicate()
				skin.albedo_color = Color("87654b")
				skin.metallic = .72
				skin.roughness = .51
				part.material_override = skin
			else:
				var hide_mat := ShaderMaterial.new()
				hide_mat.shader = load("res://levels/ASCEND_Level_04/scripts/chitin.gdshader")
				part.material_override = hide_mat
	sound = AudioStreamPlayer3D.new()
	add_child(sound)
	sound.max_distance = 23
	sound.unit_size = 3
	sound.stream = get_parent().noise(1 if mechanical else 2)

func _process(delta):
	if not visible or not sound: return
	var moving := state in [State.CHASE,State.PATROL,State.RETURN,State.INVESTIGATE]
	var rush := state in [State.CHASE,State.ATTACK]
	var speed := 13. if rush else 7. if moving else 2.
	var room = get_parent().coop_round
	phase = room.animation_time*speed if room else phase+delta*speed
	if not mechanical:
		$VisualSlot.position.y = .10 + absf(sin(phase))*(.063 if moving else .012)
		$VisualSlot.rotation.z = (.26 if state==State.ATTACK else 0.) + .037*sin(phase)
		for part in $VisualSlot.find_children("*","MeshInstance3D",true,false):
			if part.material_override is ShaderMaterial:
				part.set_instance_shader_parameter("phase",phase)
				part.set_instance_shader_parameter("stride",1. if moving else .05)
	stride -= delta
	if (stride<=0 and moving) or (last_state!=state and rush):
		stride = .37 if rush else .76
		sound.pitch_scale = .68 if state==State.ATTACK else 1.15 if rush else .91
		sound.volume_db = -3 if rush else -9
		sound.play()
	last_state = state

func can_hear(actor: CharacterBody3D, distance: float) -> bool:
	if not super(actor,distance): return false
	# Solid partitions attenuate noise. Running still carries across a doorway.
	return clear_view(actor) or distance < hearing*(.58 if actor.is_sprinting else .25)

func disturb(at: Vector3):
	if active and visible and position.distance_to(at)<hearing*1.52 and state not in [State.ATTACK,State.CHASE]:
		entrance = -1
		enter(State.INVESTIGATE,12)
		goal = at

func _physics_process(delta: float) -> void:
	if not active: return
	var room = get_parent().coop_round
	if room and (not room.running or room.travelling or room.over): return
	if not mechanical:
		var vents: Array = get_parent().vents
		if transit>0:
			transit -= delta
			if transit<=0:
				position = vents[outlet]
				show()
				$Collision.disabled = false
				enter(State.SEARCH,2.4)
				outlet = -1
			return
		duct_delay -= delta
		if state in [State.CHASE,State.ATTACK]: entrance = -1
		if duct_delay<0 and state==State.PATROL and entrance<0:
			entrance = 0
			for i in vents.size():
				if position.distance_to(vents[i])<position.distance_to(vents[entrance]): entrance = i
			enter(State.INVESTIGATE,10)
			goal = vents[entrance]
			duct_delay = 31
		if entrance>=0 and position.distance_to(vents[entrance])<1.1:
			outlet = (entrance+1+waypoint%2)%vents.size()
			entrance = -1
			transit = 3.2
			hide()
			$Collision.disabled = true
			return
		if state!=State.INVESTIGATE: entrance = -1
	super(delta)


func _exit_tree():
	if sound: sound.stop()
