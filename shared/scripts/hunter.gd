extends CharacterBody3D
signal caught
enum State { IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, ATTACK, RETURN, SUSPICIOUS }
@export_file("*.glb","*.tscn","*.gltf") var appearance := ""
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
var search_time=3.5
var stalled=0.
var previous_spot=Vector3.ZERO
func investigate(at:Vector3):
	if not active or not visible or state in [State.CHASE,State.ATTACK,State.IDLE] or position.distance_to(at)>hearing*.84: return
	enter(State.SUSPICIOUS,.34)
	goal=at

var active := false
@onready var agent := $Agent

func _ready() -> void:
	if get_node("/root/Coop").dedicated:
		hide()
		$Collision.disabled = true
		return
	if not model:
		if ResourceLoader.exists(appearance):
			model = load(appearance) as PackedScene
		if not model:
			# Source checkouts can lack the private optimized models.
			if appearance.ends_with("alien2low_poly.glb"):
				model = load("res://shared/assets/meshes/alien2.glb")
			else:
				model = load("res://levels/ASCEND_Level_02/monsters/Mint.glb")
				idle = "idle-subtle"
				walk = "zombie-walk"
				run = "jog"
				bite = "punch-cross"
				$VisualSlot.scale = Vector3.ONE
			push_warning("Missing hunter visual %s. Using %s" % [appearance,model.resource_path])
	var skin := model.instantiate()
	$VisualSlot.add_child(skin)
	for part in $VisualSlot.find_children("*","MeshInstance3D",true,false):
		part.layers = 1
		# Skinning and shader-driven limbs can move beyond the imported bounds.
		part.extra_cull_margin = 1.25
	if model.resource_path.ends_with("/ZombieSmooth.fbx"):
		var decay := ShaderMaterial.new()
		decay.shader = preload("res://levels/ASCEND_Level_01/scripts/decay.gdshader")
		decay.set_shader_parameter("distress",preload("res://levels/ASCEND_Level_01/textures/PaintedPlaster014/PaintedPlaster014_2K-JPG_Color.jpg"))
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

func clear_view(actor: CharacterBody3D) -> bool:
	if actor.concealed or actor.down or actor.recovery>0: return false
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.52,actor.camera.global_position)
	# Co-op capsules share layer 2 and can overlap. Test world occlusion,
	# otherwise two players can obscure each other's eyes at the same spot.
	if actor.peer_id: ray.collision_mask = actor.collision_mask
	ray.exclude = [get_rid(),actor.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func can_see(actor: CharacterBody3D, diff: Vector3) -> bool:
	var facing := global_basis.z.dot(diff.normalized()) > cos(deg_to_rad(view_degrees*.5))
	var lit=actor.equipment.current and (get_parent().coop_round.lamps.get(actor.peer_id,false) if actor.peer_id else actor.equipment.current.get_node("Beam").powered)
	return diff.length()<sight*(1.15 if lit else 1.)*(1.0-.45*actor.crouch_amount) and (facing or diff.length()<2.1) and clear_view(actor)

func can_hear(actor: CharacterBody3D, distance: float) -> bool:
	var noise := actor.velocity.length()
	return not actor.concealed and actor.crouch_amount < .2 and noise>2 and distance<hearing*(1.55 if noise>5 else .65)

func select_target(actors: Dictionary) -> void:
	# A teammate behind the hunter must not mask a visible player ahead.
	# Keep the original attack target until the bite resolves or they leave.
	if state==State.ATTACK:
		if is_instance_valid(player) and player.is_inside_tree(): return
		enter(State.SEARCH,1.1)
	var best := INF
	var priority := -1
	player = null
	for actor: CharacterBody3D in actors.values():
		if actor.down: continue
		var diff := actor.global_position-global_position
		diff.y = 0
		var distance := diff.length()
		var rank := 0
		if state!=State.IDLE:
			if can_see(actor,diff): rank = 2
			elif can_hear(actor,distance): rank = 1
		if rank>priority or (rank==priority and distance<best):
			priority = rank
			best = distance
			player = actor

func _physics_process(delta: float) -> void:
	if not active: return
	if get_parent().get("coop_round") and (not get_parent().coop_round.running or get_parent().coop_round.travelling or get_parent().coop_round.over): return
	var round_node = get_parent().get("coop_round")
	if round_node:
		select_target(round_node.actors)
		if not player: return
	timer -= delta
	if state == State.IDLE:
		if timer > 0 or position.distance_to(player.position)<7: return
		show()
		$Collision.disabled = false
		enter(State.PATROL)
	var diff := player.global_position-global_position
	diff.y = 0
	var distance := player.global_position.distance_to(global_position)
	var seen := can_see(player,diff)
	var heard := can_hear(player,distance)
	if state == State.ATTACK:
		if timer>0: return
		if distance<reach+.12 and clear_view(player):
			if round_node:
				round_node.field.hit(player)
				enter(State.SEARCH,1.7)
				return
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
	elif state==State.SUSPICIOUS:
		if timer>0: return
		enter(State.INVESTIGATE,7.)
	elif heard:
		if state!=State.INVESTIGATE:
			investigate(player.global_position)
			if state==State.SUSPICIOUS: return
			enter(State.INVESTIGATE)
		timer = 7
		goal = player.global_position
	elif state==State.SEARCH:
		rotate_y(delta*1.62)
		play(idle)
		if timer<=0: enter(State.RETURN)
		return

	if state==State.INVESTIGATE and timer<=0:
		enter(State.SEARCH,search_time)
		return
	if position.distance_to(previous_spot)>.25:
		previous_spot=position
		stalled=0.
	else: stalled+=delta
	if stalled>4. and state!=State.CHASE:
		waypoint=(waypoint+1)%route.size()
		enter(State.RETURN)
		stalled=0.
	refresh -= delta
	if refresh<=0:
		agent.target_position = goal
		refresh = .23
	var next: Vector3 = agent.get_next_path_position()
	if agent.is_navigation_finished() and state!=State.CHASE:
		if state==State.INVESTIGATE:
			enter(State.SEARCH,search_time)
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
		if not door.sealed and not door.open and door.global_position.distance_to(global_position)<1.65:
			door.toggle()
	var chasing := state==State.CHASE
	velocity = dir*(chase_speed if chasing else walk_speed)
	velocity.y = -1
	move_and_slide()
	play(run if chasing else walk)
