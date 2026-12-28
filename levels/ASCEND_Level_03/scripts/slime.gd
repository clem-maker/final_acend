extends "res://shared/scripts/hunter.gd"
enum Mode { CRAWL, LURK, DUCT, EMERGE }
var mode := Mode.LURK
var mode_time := 0.0
var vent_timer := 22.0
var dazzled := false
var visor := 0.0
var cooldown := 0.0
var next_vent := Vector3.ZERO
var vent := 0
var original := Vector3.ONE

func _ready():
	super()
	original = $VisualSlot.scale
	if get_node("/root/Coop").dedicated: return
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://levels/ASCEND_Level_03/scripts/ooze.gdshader")
	for part in $VisualSlot.find_children("*","MeshInstance3D",true,false):
		part.material_override = wet

func _process(delta: float):
	if not visible: return
	var flat := mode!=Mode.CRAWL
	var pose_scale := original*Vector3(1.34,.054,1.21) if flat else original
	if mode==Mode.EMERGE: pose_scale = original*Vector3(1.1,.45,.94)
	$VisualSlot.scale = $VisualSlot.scale.lerp(pose_scale,1-exp(-delta*7))

func exposed(actor) -> bool:
	var online = get_parent().coop_round
	var light: bool = online.lamps.get(actor.peer_id,false) if online else is_instance_valid(actor.equipment.current) and actor.equipment.current.get_node("Beam").powered
	if not light: return false
	var ray: Vector3 = global_position+Vector3.UP*.65-actor.camera.global_position
	return ray.length()<10 and -actor.camera.global_basis.z.dot(ray.normalized())>.93 and clear_view(actor)

func _physics_process(delta: float):
	if not active: return
	if state==State.IDLE:
		super(delta)
		return
	var floor_node = get_parent()
	var online = floor_node.coop_round
	if online and (online.over or online.travelling or not online.running): return
	var nearest := INF
	var beam := false
	for actor in floor_node.crew():
		nearest = minf(nearest,position.distance_to(actor.position))
		if exposed(actor): beam = true
	vent_timer -= delta
	mode_time += delta
	cooldown -= delta
	visor -= delta
	if beam and cooldown<=0:
		visor = 2.45
		cooldown = 6.0
	dazzled = visor>0
	if mode==Mode.DUCT:
		if mode_time>2.25:
			position = next_vent
			mode = Mode.LURK
			mode_time = 0
			show()
		return
	if mode==Mode.LURK:
		velocity = Vector3.ZERO
		play(idle)
		if nearest<7 or mode_time>8:
			mode = Mode.EMERGE
			mode_time = 0
		return
	if mode==Mode.EMERGE:
		if mode_time<1.12: return
		mode = Mode.CRAWL
		mode_time = 0
		enter(State.PATROL)
	if vent_timer<0 and state not in [State.ATTACK,State.CHASE]:
		var routes: Array = floor_node.VENTS
		var drain: Vector3 = routes[0]
		for v in routes:
			if position.distance_to(v)<position.distance_to(drain): drain = v
		if position.distance_to(drain)<1.25:
			for i in routes.size():
				vent = (vent+1)%routes.size()
				var point: Vector3 = routes[vent]
				if point==drain or floor_node.crew().any(func(a): return a.position.distance_to(point)<5.5): continue
				next_vent = point
				mode = Mode.DUCT
				mode_time = 0
				vent_timer = 23.0
				hide()
				return
		elif vent_timer> -12:
			state = State.INVESTIGATE
			goal = drain
			timer = 5
		else: vent_timer = 8
	var factor := .27 if dazzled else 1.0
	var old_walk := walk_speed
	var old_chase := chase_speed
	walk_speed *= factor
	chase_speed *= factor
	super(delta)
	walk_speed = old_walk
	chase_speed = old_chase
