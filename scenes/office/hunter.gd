extends CharacterBody3D
signal caught
enum State { IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, ATTACK, RETURN }
@export var model: PackedScene
@export var idle := "Zombie|ZombieIdle"
@export var walk := "Zombie|ZombieWalk"
@export var run := "Zombie|ZombieRun"
@export var bite := "Zombie|ZombieBite"
@export var walk_speed := 1.32
@export var chase_speed := 3.68
@export var sight := 15.0
@export var view_degrees := 115.0
@export var hearing := 9.0
@export var reach := 1.32
@export var grace := 18.0
@export var lost_time := 2.4
@export var route := PackedVector2Array([Vector2(-16,9),Vector2(7,9),Vector2(7,0),Vector2(3,0),Vector2(-28,0),Vector2(-28,-9),Vector2(8,-9),Vector2(8,0),Vector2(-28,0),Vector2(-28,9),Vector2(-16,9),Vector2(-16,16)])
var state := State.IDLE
var player: CharacterBody3D
var anim: AnimationPlayer
var waypoint := 0
var goal := Vector3.ZERO
var memory := 0.0
var timer := 0.0
var refresh := 0.0
var active := false
@onready var agent := $Agent

func _ready() -> void:
	if get_node("/root/Coop").dedicated:
		hide()
		$Collision.disabled = true
		return
	var skin := model.instantiate()
	$VisualSlot.add_child(skin)
	if model.resource_path.ends_with("/ZombieSmooth.fbx"):
		var decay := ShaderMaterial.new()
		decay.shader = preload("res://scenes/office/decay.gdshader")
		decay.set_shader_parameter("distress",preload("res://recources/level_01/textures/PaintedPlaster014/PaintedPlaster014_2K-JPG_Color.jpg"))
		for mesh in skin.find_children("*","MeshInstance3D",true,false):
			mesh.material_override = decay
	var players := skin.find_children("*","AnimationPlayer",true,false)
	if players:
		anim = players[0]
		for clip in [idle,walk,run]:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		play(idle)
	hide()
	$Collision.disabled = true

func play(clip: String) -> void:
	if anim and anim.has_animation(clip) and anim.current_animation != clip:
		anim.play(clip,.21)

func wake(actor: CharacterBody3D) -> void:
	player = actor
	timer = grace
	active = true

func patrol_point() -> Vector3:
	var p := route[waypoint]
	return Vector3(p.x,.25,p.y)

func enter(next: State, duration := 0.0) -> void:
	state = next
	timer = duration
	refresh = 0
	if state in [State.PATROL,State.RETURN]:
		goal = patrol_point()

func clear_view() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.52,player.camera.global_position)
	ray.exclude = [get_rid(),player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(delta: float) -> void:
	if not active: return
	if get_parent().get("coop_round"):
		var nearest := INF
		var candidate: CharacterBody3D
		for actor in get_tree().get_nodes_in_group("office_actor"):
			if not actor.get("peer_id"): continue
			player = actor
			var score := global_position.distance_squared_to(actor.global_position)
			if not clear_view(): score += 400.0
			if score < nearest:
				nearest = score
				candidate = actor
		player = candidate
		if not player: return
	timer -= delta
	if state == State.IDLE:
		if timer > 0 or position.distance_to(player.position)<7: return
		show()
		$Collision.disabled = false
		enter(State.PATROL)
	var diff := player.global_position-global_position
	diff.y = 0
	var distance := diff.length()
	var facing := global_basis.z.dot(diff.normalized()) > cos(deg_to_rad(view_degrees*.5))
	var seen := distance < sight and (facing or distance<2.1) and clear_view()
	var noise: float = player.velocity.length()
	var heard: bool = player.crouch_amount < .2 and noise>2 and distance<hearing*(1.55 if noise>5 else .65)
	if state == State.ATTACK:
		if timer>0: return
		if distance<reach+.12 and clear_view():
			active = false
			caught.emit()
			return
		enter(State.SEARCH,1.1)
		return
	if seen:
		if distance<reach:
			enter(State.ATTACK,.52)
			play(bite)
			return
		if state!=State.CHASE: enter(State.CHASE)
		memory = lost_time
		goal = player.global_position
	elif state == State.CHASE:
		memory -= delta
		if memory<=0: enter(State.INVESTIGATE,6)
	elif heard:
		if state!=State.INVESTIGATE: enter(State.INVESTIGATE)
		timer = 7
		goal = player.global_position
	elif state==State.SEARCH:
		rotate_y(delta*1.62)
		play(idle)
		if timer<=0: enter(State.RETURN)
		return
	elif state==State.INVESTIGATE and timer<=0:
		enter(State.SEARCH,3.8)
	refresh -= delta
	if refresh<=0:
		agent.target_position = goal
		refresh = .23
	var next: Vector3 = agent.get_next_path_position()
	if agent.is_navigation_finished() and state!=State.CHASE:
		if state==State.INVESTIGATE:
			enter(State.SEARCH,3.5)
		else:
			waypoint = (waypoint+1)%route.size()
			enter(State.PATROL)
		return
	var dir := next-global_position
	dir.y = 0
	dir = dir.normalized()
	if dir.length_squared()>.1:
		rotation.y = lerp_angle(rotation.y,atan2(dir.x,dir.z),1-exp(-delta*9))
	for door in get_tree().get_nodes_in_group("office_door"):
		if not door.open and door.global_position.distance_to(global_position)<1.65:
			door.toggle()
	var chasing := state==State.CHASE
	velocity = dir*(chase_speed if chasing else walk_speed)
	velocity.y = -1
	move_and_slide()
	play(run if chasing else walk)
