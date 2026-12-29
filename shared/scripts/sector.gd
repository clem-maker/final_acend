extends "res://shared/scripts/interior.gd"
## Shared checkpoint, group objectives, actor lifecycle and two-lift floor contract.
var coop_round
@onready var player := $Player
@onready var hunter := $Hunter
@onready var lift := $Elevator
@onready var manager := get_node("/root/FloorTransition")
@onready var hud := $Display/Objective
var finished := false
var started := false
var cleared := false
var elapsed := 0.0
var checkpoint := {}
var had_light := false
var light_on := false
var click: AudioStreamPlayer3D
var message := ""
var feedback := 0.0
var collected := {}
var locks := {}
var history := []
var notes: Label

func _ready():
	player.global_transform = $ArrivalLift/Arrival.global_transform
	player.add_to_group("office_actor")
	$ArrivalLift.locked = true
	$ArrivalLift.get_node("ElevatorCall/Interaction").enabled = false
	lift.locked = true
	lift.get_node("ElevatorCall/Interaction").enabled = false
	lift.get_node("Indicator").text = "—"
	lift.finished_floor.connect(end.bind(true))
	hunter.caught.connect(end.bind(false))
	if not server:
		click = AudioStreamPlayer3D.new()
		click.stream = load("res://shared/assets/sounds/flashlight_on.wav")
		click.pitch_scale = 1.35
		click.volume_db = -8
		click.max_distance = 8
		add_child(click)
		notes = Label.new()
		$Display.add_child(notes)
		notes.set_anchors_preset(Control.PRESET_CENTER)
		notes.position = Vector2(-310,90)
		notes.size = Vector2(620,140)
		notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notes.add_theme_font_size_override("font_size",19)
		notes.add_theme_color_override("font_shadow_color",Color.BLACK)
		notes.add_theme_constant_override("shadow_offset_y",2)
	build()
	if server or not coop_round: bake()
	if not coop_round: remember.call_deferred()
	refresh_hud()

func build(): pass
func objective() -> String: return ""
func tick_sector(_delta: float): pass
func sample() -> Array: return []
func restore(_packet: Array): pass

func remember():
	while manager.busy: await get_tree().process_frame
	checkpoint = player.inventory.duplicate()
	had_light = is_instance_valid(player.equipment.current)
	if had_light: light_on = player.equipment.current.get_node("Beam").powered

func crew() -> Array:
	return coop_round.actors.values().filter(func(a): return not a.down) if coop_round else [player]

func _physics_process(delta: float):
	if finished or manager.busy: return
	if coop_round and (not coop_round.running or coop_round.over or coop_round.travelling): return
	elapsed += delta
	var steady = not server and get_node("/root/Coop").voice.prefs["Reduce flashes"]
	for pair in fittings:
		var t := fposmod(elapsed+pair[0].position.z,7.3)
		pair[0].light_energy = pair[1]*(.15 if not steady and (t<.08 or (t>.22 and t<.29)) else 1.0)
	if not server:
		feedback = maxf(0,feedback-delta)
		notes.text = "\n\n".join(history) if Input.is_key_pressed(KEY_TAB) else message if feedback>0 else ""
	if coop_round and not server: return
	if not started:
		for actor in crew():
			if actor.position.z < 21:
				started = true
				hunter.wake(actor)
				break
	if lift.state==lift.State.CLOSING:
		hunter.active = false
		return
	tick_sector(delta)

func lock_gate(ids: Array, required: String):
	for id in ids:
		locks[id] = required
		gates[id].sealed = true
		for a in [gates[id].action,gates[id].get_node("Button/Interaction")]:
			a.title = "Restricted  /  "+required+" card required"

func refresh_hud():
	for id in locks:
		var d = gates[id]
		if d.sealed and collected.has(locks[id]):
			d.sealed = false
			for a in [d.action,d.get_node("Button/Interaction")]: a.title = "Open door"
	hud.text = objective()+"\n[TAB]  Review files" if history else objective()

func feedback_at(at: Vector3):
	if click:
		click.position = at
		click.play()

func notify(text: String):
	message = text
	feedback = 5.5

func unlock():
	if cleared: return
	cleared = true
	lift.power_up()
	notify("Transfer authorised   /   North elevator online")
	refresh_hud()

func evidence(id: String, at: Vector3, color: String, file: String):
	var size := Vector3(.35,.03,.43) if not lab else Vector3(.24,.032,.16)
	var a = station(id,at+Vector3.UP*.045,Vector3(.51,.12,.48),("Take "+id+" access card" if lab else "Read patient file  /  "+id))
	var stamp := Node3D.new()
	a.get_parent().add_child(stamp)
	if not server:
		if replacements.has(id):
			var model: Node3D = replacements[id].instantiate()
			model.position.y -= .045
			stamp.add_child(model)
		for i in (0 if replacements.has(id) else 3):
			var view := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = [size,Vector3(size.x,.008,.047),Vector3(size.x*.6,.007,.012)][i]
			view.mesh = b
			view.position = Vector3(0,[-.028,-.008,-.007][i],[0.,-size.z*.26,.03][i])
			view.material_override = finish(["dbd4bb","+"+color,"272f32"][i])
			stamp.add_child(view)
		var beacon := OmniLight3D.new()
		beacon.light_color = Color(color)
		beacon.light_energy = .42
		beacon.omni_range = .84
		beacon.position.y = .19
		stamp.add_child(beacon)
	a.requested.connect(func():
		if collected.has(id): return
		collected[id] = true
		feedback_at(at)
		a.enabled = false
		a.get_parent().queue_free()
		history.append(file)
		if not lab: history.sort()
		notify(file)
		refresh_hud()
	)

func end(success: bool):
	if finished: return
	finished = true
	hunter.active = false
	for actor in crew():
		if actor.station: actor.station.release(actor)
	if coop_round:
		coop_round.finish(success)
		return
	player.set_physics_process(false)
	player.set_process_input(false)
	hud.hide()
	notes.hide()
	player.get_node("HUD").hide()
	if not success: await manager.fade(1,.46)
	$Display.layer = 125
	$Display/Result.text = ("ASCEND    /    05\nEmergency lift restored. End of current campaign." if success else "SIGNAL LOST")+"\n\n[ R ]    Restart at elevator"
	$Display/Result.show()

func _input(event: InputEvent):
	if coop_round or not $Display/Result.visible or manager.busy: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
		$Display/Result.hide()
		player.inventory.assign(checkpoint)
		if had_light: player.equipment.current.get_node("Beam").powered = light_on
		lift.destination = scene_file_path
		lift.destination_spawn = NodePath("ArrivalLift/Arrival")
		manager.travel(lift,player)
