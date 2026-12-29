extends Node
## One reserved party per process. Its Comms child relays private crew audio.
signal changed
const FLOORS = ["res://levels/ASCEND_Intro/scenes/intro.tscn", "res://levels/ASCEND_Level_01/scenes/main.tscn", "res://levels/ASCEND_Level_02/scenes/hospital.tscn", "res://levels/ASCEND_Level_03/scenes/laboratory.tscn", "res://levels/ASCEND_Level_04/scenes/quarantine.tscn", "res://levels/ASCEND_Level_05/scenes/machine.tscn"]
const RELEASE = "ASCEND-P4.1-20261229.1"
var voice
var settings = [1,true,true,0]
var claims := {}
var stock := {}
var saved_stock := {}
var dedicated := OS.has_feature("dedicated_server") or OS.get_cmdline_user_args().has("--server")
var connected := false
var pending := false
var party := {}
var code := ""
var message := ""
var epoch := 0
var world
var limits := {}
var timeout := {}
var capacity := 4
var stats_at := 0
var host_id := 0
var checkpoint := {}
var restarts := {}
var tickets := {}
var absent := {}
var ticket := ""
var last_address := ""

# One-use in-memory credentials are private to the original connection.
@rpc("authority","reliable")
func grant(value: String):
	ticket = value

func grant_ticket(id: int):
	tickets[id] = Crypto.new().generate_random_bytes(24).hex_encode()
	grant.rpc_id(id,tickets[id])

@rpc("any_peer","reliable")
func resume_round(key: String):
	var id := multiplayer.get_remote_sender_id()
	if not allowed(id,"resume",900) or party.has(id): return
	if not world or not absent.has(key) or world.travelling or world.over or party.size()>=capacity:
		notice.rpc_id(id,"No reserved place on this floor")
		return
	var saved: Array = absent[key]
	absent.erase(key)
	party[id] = saved[0]
	var state: Array = saved[1]
	if saved[2]!=epoch:
		state[0] = world.actors.values()[0].global_transform
		if saved[3]!=null and saved[4]==world.index: state[1] = saved[3]
	if saved[4]!=world.index: saved[3] = state[1]
	if saved[3]!=null: checkpoint[id] = saved[3]
	timeout[id] = Time.get_ticks_msec()+60000
	grant_ticket(id)
	world.add_returning(id,state)
	var recovered = saved_stock.get(key,[0,false,epoch])
	saved_stock.erase(key)
	stock[id] = recovered[0]
	world.actors[id].down = recovered[1] and recovered[2]==epoch
	publish()
	for peer in party:
		if peer!=id: returned.rpc_id(peer,epoch,id,state)
	load_floor.rpc_id(id,world.index,epoch,world.lamps)
	var views := {}
	for peer in world.actors:
		var a = world.actors[peer]
		if a.station: views[peer] = a.station.view_id(a)
	catch_up.rpc_id(id,epoch,world.used,world.supply_ids(),views,world.running)
	log_event("Resumed peer %d" % id)

@rpc("authority","reliable")
func returned(serial: int,id: int,state: Array):
	if world and epoch==serial and not world.actors.has(id): world.add_returning(id,state)

@rpc("authority","reliable")
func catch_up(serial: int,paths: Array,ids: Array,views: Dictionary,live: bool):
	if not world or serial!=epoch: return
	world.restock(ids)
	for path in paths:
		var a = world.level.get_node_or_null(path)
		if a: a.interact(world.me)
	for peer in views: world.level.resume_view(world.actors[peer],views[peer])
	if live: world.apply("go",[])


func verify_peer(id:int,data:PackedByteArray):
	if data==RELEASE.to_utf8_buffer():
		multiplayer.complete_auth(id)
	else:
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _ready() -> void:
	voice = preload("res://shared/coop/voice.gd").new()
	voice.name = "Comms"
	add_child(voice)
	multiplayer.auth_timeout = 5.
	multiplayer.auth_callback = verify_peer
	multiplayer.peer_authenticating.connect(func(id): multiplayer.send_auth(id,RELEASE.to_utf8_buffer()))
	multiplayer.peer_authentication_failed.connect(func(_id):
		if not dedicated: leave.call_deferred("Incompatible build or handshake timeout. Update both clients and server."))

	multiplayer.server_relay = false
	multiplayer.peer_disconnected.connect(depart)
	multiplayer.connected_to_server.connect(func():
		connected = true
		pending = false
		note("Connected   /   Create or join a private lobby"))
	multiplayer.connection_failed.connect(leave.bind("Could not reach server"))
	multiplayer.server_disconnected.connect(leave.bind("Connection lost"))
	if dedicated:
		if "--verify-server" in OS.get_cmdline_user_args():
			verify_server.call_deferred()
		elif check_dependencies():
			serve()
		else:
			get_tree().quit(1)

# ResourceLoader follows Godot's .import and .remap entries in the actual PCK.
# Scene dependency discovery alone misses script inheritance and some preloads.
func check_dependencies() -> bool:
	var ok := true
	for path in FLOORS + [
		"res://shared/assets/meshes/player_head.res",
		"res://levels/ASCEND_Level_01/models/office/Office Cubicle/ComputerSetup/textures/Mat_ComputerSetup_BaseColor.png",
		"res://levels/ASCEND_Level_01/models/office/Office Cubicle/DeskSetup/textures/Mat_DeskSetup_BaseColor.png",
		"res://levels/ASCEND_Level_02/scripts/hospital.gd",
		"res://levels/ASCEND_Level_03/scripts/laboratory.gd",
		"res://levels/ASCEND_Level_03/scripts/slime.gd",
		"res://levels/ASCEND_Level_03/scripts/ooze.gdshader",
		"res://shared/scripts/sector.gd",
		"res://shared/scripts/interior.gd",
		"res://shared/scripts/action.gd",
		"res://shared/scenes/door.tscn",
		"res://shared/scripts/hunter.gd",
		"res://shared/coop/voice.gd", "res://shared/coop/field.gd",
		"res://shared/coop/round.gd", "res://levels/ASCEND_Intro/scripts/kit.gd",
		"res://levels/ASCEND_Intro/models/buildings/Textures/T_Concrete_BaseColor.png",
		"res://levels/ASCEND_Intro/models/buildings/Textures/T_dark_interior.png",
		"res://levels/ASCEND_Intro/models/buildings/Textures/T_lit_interior_1.png",
		"res://levels/ASCEND_Intro/models/buildings/Textures/T_lit_interior_2.png",
		"res://shared/scenes/player.tscn", "res://shared/scenes/flashlight_pickup.tscn",
		"res://levels/ASCEND_Level_01/scripts/objective.gd", "res://levels/ASCEND_Level_01/scripts/decay.gdshader",
		"res://levels/ASCEND_Level_01/scenes/cartridge.tscn", "res://shared/assets/meshes/elevator.glb",
		"res://shared/assets/animations/player.res", "res://shared/assets/meshes/flashlight.res",
		"res://shared/assets/images/flashlight_beam.res", "res://shared/assets/sounds/flashlight_on.wav",
		"res://shared/assets/sounds/flashlight_off.wav"
	]:
		if not ResourceLoader.exists(path):
			push_error("Missing dedicated server dependency: " + path)
			ok = false
	return ok

func verify_server() -> void:
	var ok := check_dependencies()
	if ok:
		# Exercise the real two-actor setup, including a carried light, without binding UDP.
		party = {2:["Check A",true],3:["Check B",true]}
		for i in FLOORS.size():
			if not mount(i,{} if i==0 else {2:true}):
				ok = false
				break
			if not world.find_children("*","Camera3D",true,false).is_empty() or world.actors.size()!=2:
				ok = false
			if i>=2:
				var sector = world.level
				if not sector.has_method("sample") or not sector.get_node("Hunter").has_method("wake") or not sector.space.navigation_mesh or not sector.lift.locked or sector.gates.size()!=[0,0,10,10,6,3][i]:
					push_error("Missing floor systems in " + FLOORS[i])
					ok = false
			log_event("Checked " + FLOORS[i])
			clear_world()
			await get_tree().process_frame
		party.clear()
	log_event("Server package check passed" if ok else "Server package check FAILED")
	get_tree().quit(0 if ok else 1)

func note(value: String) -> void:
	message = value
	changed.emit()

func log_event(entry: String) -> void:
	print(Time.get_datetime_string_from_system(true),"Z  ",entry)

func serve() -> void:
	var cfg := ConfigFile.new()
	var args := OS.get_cmdline_user_args()
	if "--config" in args:
		var idx := args.find("--config")+1
		if idx >= args.size() or cfg.load(args[idx]) != OK:
			push_error("Cannot read server configuration")
			get_tree().quit(1)
			return
	var port := int(cfg.get_value("server","port",7000))
	var address := str(cfg.get_value("server","bind","127.0.0.1"))
	capacity = clampi(int(cfg.get_value("server","players",4)),1,4)
	var peer := ENetMultiplayerPeer.new()
	if not address.is_valid_ip_address() or port < 1 or port > 65535:
		push_error("Invalid bind address or port")
		get_tree().quit(1)
		return
	peer.set_bind_ip(address)
	if peer.create_server(port,8) != OK:
		push_error("ENet bind failed")
		get_tree().quit(1)
		return
	multiplayer.peer_connected.connect(func(id):
		timeout[id] = Time.get_ticks_msec()+60000
		log_event("Connected peer %d" % id))
	multiplayer.multiplayer_peer = peer
	Engine.max_fps = 60
	log_event(RELEASE+"  Listening on %s UDP %s" % [address,port])

func _process(_delta: float) -> void:
	if not dedicated or not multiplayer.multiplayer_peer is ENetMultiplayerPeer: return
	var now := Time.get_ticks_msec()
	for id in timeout.keys():
		if now > timeout[id]:
			timeout.erase(id)
			multiplayer.multiplayer_peer.disconnect_peer(id)
	if now >= stats_at:
		stats_at = now+30000
		log_event("players=%d fps=%d physics_ms=%.2f memory_MiB=%.1f" % [party.size(),Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,OS.get_static_memory_usage()/1048576.0])

func dial(address: String, port: int) -> void:
	if dedicated or pending or connected: return
	if address.is_empty() or port < 1 or port > 65535:
		note("Enter a server address and valid port")
		return
	var endpoint := address+":"+str(port)
	if last_address!=endpoint: ticket = ""
	last_address = endpoint
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address,port) != OK:
		note("Check server address")
		return
	pending = true
	multiplayer.multiplayer_peer = peer
	note("Connecting…")

func leave(reason := "Disconnected") -> void:
	if dedicated: return
	voice.reset()
	connected = false
	pending = false
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	clear_world()
	party.clear()
	stock.clear()
	claims.clear()
	code = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	note(reason)

func clear_world() -> void:
	if world:
		remove_child(world)
		world.queue_free()
		world = null
	get_node("/root/FloorTransition").curtain.modulate.a = 0

func depart(id: int) -> void:
	if not dedicated: return
	log_event("Disconnected peer %d" % id)
	timeout.erase(id)
	voice.forget(id)
	limits.erase(id)
	if not party.has(id): return
	if world and tickets.has(id):
		saved_stock[tickets[id]] = [stock.get(id,0),world.actors[id].down,epoch]
		var actor = world.actors[id]
		if actor.station: actor.station.release(actor)
		absent[tickets[id]] = [party[id],[actor.global_transform,world.lamps.get(id)],epoch,checkpoint.get(id),world.index]
	if world:
		for helper in world.actors.values():
			if helper.rescuing==id: world.field.cancel(helper)
	stock.erase(id)
	tickets.erase(id)
	party.erase(id)
	checkpoint.erase(id)
	restarts.erase(id)
	if party.is_empty():
		code = ""
		absent.clear()
		saved_stock.clear()
		claims.clear()
		settings = [1,true,true,0]
		clear_world()
		multiplayer.multiplayer_peer.refuse_new_connections = false
		return
	if world:
		world.drop(id)
		log_event("Remaining crew %d" % party.size())
	# ENet may have closed several channels in this poll. Let the whole
	# disconnect batch drain before broadcasting the surviving roster.
	if not updating:
		updating = true
		refresh_crew.call_deferred()

var updating := false

func refresh_crew() -> void:
	updating = false
	if party.is_empty(): return
	publish()
	if world and restarts.size()==party.size(): begin(world.index,true)

func allowed(id: int, kind: String, interval: int) -> bool:
	if not dedicated or id <= 1: return false
	var now := Time.get_ticks_msec()
	if not limits.has(id): limits[id] = {}
	if now < limits[id].get(kind,0): return false
	limits[id][kind] = now + interval
	return true

func publish() -> void:
	host_id = party.keys()[0]
	for id in party:
		roster.rpc_id(id,party,code,host_id)
		rules.rpc_id(id,settings)

@rpc("authority","reliable")
func rules(values:Array):
	settings = values
	changed.emit()

@rpc("any_peer","reliable")
func configure(mode:int, events:bool, lifts:bool):
	var id = multiplayer.get_remote_sender_id()
	if dedicated and not world and id==host_id and party.has(id) and mode in range(4):
		settings = [mode,events,lifts,0]
		publish()

@rpc("authority","reliable")
func roster(members: Dictionary, pin: String, leader: int) -> void:
	for id in party:
		if not members.has(id): voice.forget(id)
	party = members
	code = pin
	host_id = leader
	if world:
		for id in world.actors.keys():
			if not party.has(id): world.drop(id)
	note("Private lobby   /   "+code)

@rpc("authority","reliable")
func notice(value: String) -> void:
	note(value)

@rpc("any_peer","reliable")
func reserve(nick: String, pin: String, create: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not allowed(id,"join",900) or party.has(id): return
	nick = nick.strip_edges()
	if nick.length()<1 or nick.length()>20 or not nick.is_valid_filename() or "\n" in nick:
		notice.rpc_id(id,"Enter a name of 1–20 characters")
		return
	if world or party.size()>=capacity or (create and not party.is_empty()) or (not create and (code.is_empty() or pin!=code)):
		notice.rpc_id(id,"Lobby unavailable or invalid code")
		return
	if create: code = Crypto.new().generate_random_bytes(5).hex_encode().to_upper()
	party[id] = [nick,false]
	grant_ticket(id)
	timeout.erase(id)
	log_event("Admitted peer %d" % id)
	publish()

@rpc("any_peer","reliable")
func lobby(cmd: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not dedicated or not party.has(id) or cmd not in ["ready","start","retry"]: return
	if not allowed(id,cmd,150): return
	if world:
		if cmd=="retry" and world.over:
			restarts[id] = true
			if restarts.size()==party.size(): begin(world.index,true)
			else:
				for member in party: notice.rpc_id(member,"Restart votes   %d / %d" % [restarts.size(),party.size()])
		return
	if cmd=="ready":
		party[id][1] = not party[id][1]
		publish()
	elif cmd=="start" and id==host_id and party.values().all(func(row): return row[1]):
		begin(0)

func begin(index: int, retry := false) -> void:
	if not dedicated or party.is_empty() or index<0 or index>=FLOORS.size(): return
	if not world:
		claims.clear()
		stock.clear()
		settings[3] = randi()
		if "--no-horror" in OS.get_cmdline_user_args(): settings = [settings[0],false,false,settings[3]]
		publish()
	if not retry:
		checkpoint = world.lamps.duplicate() if world else {}
	elif world:
		# Keep newly issued lamps even when objectives roll back.
		checkpoint.merge(world.lamps,false)
	restarts.clear()
	epoch += 1
	log_event("Loading floor %d epoch %d" % [index,epoch])
	# Never release clients into a level without a working server simulation.
	if not mount(index,checkpoint):
		for id in party: multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	for id in party:
		timeout[id] = Time.get_ticks_msec()+60000
		load_floor.rpc_id(id,index,epoch,checkpoint)

func mount(index: int, lights: Dictionary) -> bool:
	voice.flush()
	clear_world()
	var controller := load("res://shared/coop/round.gd") as Script
	if not controller or not controller.can_instantiate():
		push_error("Cannot initialize co-op round")
		return false
	world = controller.new()
	world.name = "Round"
	add_child(world)
	if not world.setup(self,index,lights):
		push_error("Cannot initialize " + FLOORS[index])
		clear_world()
		return false
	changed.emit()
	return true

@rpc("authority","reliable")
func load_floor(index: int, serial: int, lights: Dictionary) -> void:
	epoch = serial
	if not mount(index,lights):
		leave.call_deferred("Floor load failed. Check the game files.")
		return
	loaded.rpc_id(1,serial)

@rpc("any_peer","reliable")
func loaded(serial: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if dedicated and world and serial==epoch and party.has(id):
		timeout.erase(id)
		world.loaded[id] = true
		log_event("Peer %d ready on floor %d (%d/%d)" % [id,world.index,world.loaded.size(),party.size()])

@rpc("any_peer","call_remote","unreliable_ordered",1)
func steer(serial: int, axis: Vector2, look: Vector2, flags: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if dedicated and world and epoch==serial and party.has(id) and allowed(id,"move",8) and axis.is_finite() and axis.length_squared()<=1.01 and look.is_finite():
		world.set_input(id,axis,look,flags)

@rpc("any_peer","reliable")
func action(serial: int, button: int, look: Vector2) -> void:
	var id := multiplayer.get_remote_sender_id()
	if dedicated and world and epoch==serial and party.has(id) and look.is_finite() and button in [0,1,2] and allowed(id,str(button),130):
		world.queue_action(id,button,look)

@rpc("authority","call_remote","unreliable_ordered",1)
func snapshot(serial: int, data: Array) -> void:
	if world and epoch==serial: world.receive(data)

@rpc("authority","reliable")
func event(serial: int, kind: String, data: Array) -> void:
	if world and epoch==serial: world.apply(kind,data)

func broadcast(kind: String, data: Array) -> void:
	for id in party: event.rpc_id(id,epoch,kind,data)
