extends Node3D
const CIRCUITS := {&"records":"Archive", &"finance":"Finance", &"stores":"Storage"}
const CARTRIDGE = preload("res://levels/ASCEND_Level_01/scenes/cartridge.tscn")
@onready var player := $Player
@onready var panel := $Office/Maintenance/Switchboard
@onready var hunter := $Hunter
@onready var lift := $Elevator
@onready var manager := get_node("/root/FloorTransition")
var objective := preload("res://levels/ASCEND_Level_01/scripts/objective.gd").new(CIRCUITS)
var installed: Array[StringName]:
	get: return objective.installed
var coop_round
var outage := false
var finished := false
@onready var flicker: OmniLight3D = $Office/Systems.find_children("*","OmniLight3D")[0]
var pulses := 0.0
var checkpoint := {}
var had_light := false
var light_on := false

func _ready() -> void:
	var music := get_node_or_null("/root/Soundmanager/musik_intro") as AudioStreamPlayer
	if music and music.playing and music.stream.resource_path.ends_with("Title Screen.wav"):
		music.stop()
	player.global_transform = $Elevator/Arrival.global_transform
	player.add_to_group("office_actor")
	$Office/Records/RecordsFuse/Interaction.collect_key = &"records"
	$Office/Offices/FinanceFuse/Interaction.collect_key = &"finance"
	$Office/Storage/StoresFuse/Interaction.collect_key = &"stores"
	for item in [$Office/Records/RecordsFuse,$Office/Offices/FinanceFuse,$Office/Storage/StoresFuse]:
		var action = item.get_node("Interaction")
		action.title = "Take fuse  /  " + CIRCUITS[action.collect_key]
		action.requested.connect(update_objective)
	panel.get_node("Interaction").requested.connect(insert)
	panel.get_node("Interaction").title = "Check power"
	lift.finished_floor.connect(end.bind(true))
	hunter.caught.connect(end.bind(false))
	$Display/Objective.text = "01    /    OPERATIONS     •     Enter reception"
	if not coop_round or coop_round.net.dedicated: build_navigation()
	if not coop_round: remember.call_deferred()

func remember() -> void:
	while manager.busy:
		await get_tree().process_frame
	checkpoint = player.inventory.duplicate()
	had_light = is_instance_valid(player.equipment.current)
	if had_light: light_on = player.equipment.current.get_node("Beam").powered

func build_navigation() -> void:
	# Bake the floor and solid furniture, with pocket doors treated as traversable.
	var mesh := NavigationMesh.new()
	mesh.cell_size = .125
	mesh.cell_height = .1
	mesh.agent_height = 1.9
	mesh.agent_radius = .5
	mesh.agent_max_climb = .1
	mesh.region_min_size = 1
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map,mesh.cell_size)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map,mesh.cell_height)
	var data := NavigationMeshSourceGeometryData3D.new()
	for col in $Office.find_children("*","CollisionShape3D",true,false):
		if col.disabled or not col.shape is BoxShape3D or col.get_parent().name=="Leaf": continue
		var b := BoxMesh.new()
		b.size = col.shape.size
		var local: Transform3D = $Office.global_transform.affine_inverse()*col.global_transform
		if local.origin.y-b.size.y*.5>2: continue
		# Extend elevated obstructions to ground to exclude their footprint.
		if local.origin.y>.01:
			var top := local.origin.y+b.size.y*.5
			local.origin.y = top*.5
			b.size.y = top
		data.add_faces(b.get_faces(),local)
	NavigationServer3D.bake_from_source_geometry_data(mesh,data)
	$Office.navigation_mesh = mesh

func _physics_process(delta: float) -> void:
	if coop_round and (not coop_round.net.dedicated or coop_round.travelling or not coop_round.running): return
	if finished or manager.busy: return
	if not outage and not objective.complete() and (coop_round.should_trip() if coop_round else (player.position.x<2.8 or absf(player.position.z)>6)):
		outage = true
		lift.power_down()
		hunter.wake(player)
		switch_lights(false)
		update_objective()
	if outage and not objective.complete():
		pulses += delta
		var dark := fmod(pulses,9.0)
		flicker.light_energy = .22 if not get_node("/root/Coop").voice.prefs["Reduce flashes"] and (dark<.09 or (dark>.21 and dark<.29)) else 1.6
	if lift.state==lift.State.CLOSING and not lift.locked:
		hunter.active = false

func switch_lights(on: bool) -> void:
	for lamp in get_tree().get_nodes_in_group("main"):
		if $Office.is_ancestor_of(lamp): lamp.visible = on

func update_objective() -> void:
	var missing := objective.missing(player)
	var held := CIRCUITS.size()-installed.size()-missing.size()
	var task := "Find fuses   /   " + "   ·   ".join(missing) if missing else "Install fuses   /   Electrical"
	$Display/Objective.text = "01    /    POWER FAILURE     •     " + task + "\nCarried  %d     Installed  %d / 3" % [held,installed.size()]
	var action := panel.get_node("Interaction")
	action.title = "Insert fuses" if held else "Missing  /  " + ", ".join(missing)
	if objective.complete():
		action.enabled = false
		flicker.light_energy = 1.6
		switch_lights(true)
		lift.power_up()
		$Display/Objective.text = "01    /    Power restored     •     Return to the elevator"

func insert() -> void:
	objective.deposit(player)
	for key in installed:
		if panel.has_node(NodePath(key)): continue
		var fuse := CARTRIDGE.instantiate()
		fuse.name = key
		panel.add_child(fuse)
		fuse.position = Vector3((1-CIRCUITS.keys().find(key))*.33,.70,.31)
		fuse.rotation.z = PI/2
	update_objective()

func end(success: bool) -> void:
	if finished: return
	finished = true
	if coop_round:
		coop_round.finish(success)
		return
	player.set_physics_process(false)
	player.set_process_input(false)
	hunter.active = false
	$Display/Objective.hide()
	player.get_node("HUD").hide()
	if not success:
		await manager.fade(1,.46)
	$Display.layer = 125
	$Display/Result.text = ("01    /    FLOOR CLEARED" if success else "SIGNAL LOST") + "\n\n[ R ]    Restart at elevator"
	$Display/Result.show()

func _input(event: InputEvent) -> void:
	if coop_round: return
	if not $Display/Result.visible or manager.busy: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
		$Display/Result.hide()
		player.inventory.assign(checkpoint)
		if had_light:
			player.equipment.current.get_node("Beam").powered = light_on
		lift.destination = scene_file_path
		lift.destination_spawn = NodePath("Elevator/Arrival")
		manager.travel(lift,player)
