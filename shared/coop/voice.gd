extends Node
# 20 ms frames, mono 16 kHz, logarithmic companding. No audio written to disk.
const DIR="res://shared/assets/field/"
const BUSES=["Master","music","vfx","Ambience","Voice","Radio"]
const KEYS=["Mute","Talk","Transmit"]
var prefs={"Voice chat":true,"Voice activation":false,"Device":"Default","Gain":1.0,"Threshold":.018,"Reduce flashes":false,"Play intro":true,"Mute":KEY_M,"Talk":KEY_V,"Transmit":KEY_B}
var muted=true
var blocked={}
var meters={}
var radios={}
var speakers={}
var limits={}
var mic:AudioStreamPlayer
var tap:AudioEffectCapture
var testing=false
var tail=0
var interference=0.
var clips={}
var net
var editing=false
var intro_done=false
var popup
var bus=-1
var resample=0.
var waveform=PackedFloat32Array()

func _ready():
	net=get_parent()
	if net.dedicated:
		set_process(false)
		set_process_input(false)
		return
	get_tree().auto_accept_quit=false
	var cfg=ConfigFile.new()
	cfg.load("user://comms.cfg")
	for key in BUSES:
		if AudioServer.get_bus_index(key)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,key)
		prefs[key]=db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(key)))
	for key in prefs: prefs[key]=cfg.get_value("local",key,prefs[key])
	apply_audio()

func apply_audio():
	for key in BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(key),linear_to_db(prefs[key]))

func save():
	var cfg=ConfigFile.new()
	for key in prefs: cfg.set_value("local",key,prefs[key])
	cfg.save("user://comms.cfg")

func _input(e):
	if editing or not e is InputEventKey or not e.pressed or e.echo: return
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	if e.keycode==prefs.Mute and net.code: mute(not muted)
	if e.keycode==KEY_F9 and (net.world or not get_tree().get_nodes_in_group("local_player").is_empty()):
		if is_instance_valid(popup): popup.close_panel()
		else: open_settings()
		get_viewport().set_input_as_handled()

func open_settings():
	if is_instance_valid(popup): return
	popup=load("res://shared/coop/settings.gd").new()
	add_child(popup)

func mute(value):
	muted=value or not prefs["Voice chat"] or not net.code
	if muted: stop_capture()
	else: start_capture()

func start_capture():
	if is_instance_valid(mic) or net.dedicated: return
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Private input")
		AudioServer.set_bus_mute(bus,true)
		tap=AudioEffectCapture.new()
		tap.buffer_length=.15
		AudioServer.add_bus_effect(bus,tap)
	if prefs.Device in AudioServer.get_input_device_list(): AudioServer.input_device=prefs.Device
	tap.clear_buffer()
	mic=AudioStreamPlayer.new()
	mic.bus="Private input"
	mic.stream=AudioStreamMicrophone.new()
	add_child(mic)
	mic.play()

func stop_capture():
	if is_instance_valid(mic):
		mic.stop()
		mic.queue_free()
		mic=null
	if tap: tap.clear_buffer()
	waveform.clear()
	resample=0.
	tail=0
	meters.erase(0)
	radios.erase(multiplayer.get_unique_id() if net.connected else 0)

func forget(id):
	if speakers.has(id):
		var player=speakers[id]
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
		speakers.erase(id)
	limits.erase(id)
	meters.erase(id)
	radios.erase(id)

func flush():
	for id in speakers.keys(): forget(id)
	meters.clear()
	radios.clear()
	interference=0
	tail=0
	resample=0.
	if tap: tap.clear_buffer()
	waveform.clear()

func reset():
	mute(true)
	testing=false
	flush()
	blocked.clear()
	if is_instance_valid(popup): popup.close_panel()

func toggle_peer(id):
	if blocked.has(id): blocked.erase(id)
	else:
		blocked[id]=true
		forget(id)

func _process(dt):
	interference=maxf(0,interference-dt)
	var now=Time.get_ticks_msec()
	for id in meters.keys():
		if now-meters[id][0]>170:
			if radios.has(id): sound("clicky_button_1.wav",-18,"Radio")
			forget(id)
			if id==0 and net.connected: radios.erase(multiplayer.get_unique_id())
	if not mic or not prefs["Voice chat"]: return
	if not testing and (muted or not net.connected or not net.code):
		mute(true)
		return
	var rate=AudioServer.get_mix_rate()/16000.
	var count=tap.get_frames_available()
	if count<2: return
	if count>AudioServer.get_mix_rate()*.105:
		tap.clear_buffer()
		return
	var radio=net.world!=null and Input.is_key_pressed(prefs.Transmit)
	var held=Input.is_key_pressed(prefs.Talk) or radio
	if not testing and (editing or ending or muted or (net.world and not held and not prefs["Voice activation"])):
		tap.clear_buffer()
		waveform.clear()
		resample=0.
		tail=0
		return
	var frames=tap.get_buffer(count)
	while int(resample)<count:
		var frame=frames[int(resample)]
		waveform.append(clampf((frame.x+frame.y)*.5*prefs.Gain,-1,1))
		resample+=rate
	resample-=count
	while waveform.size()>=320:
		var chunk=waveform.slice(0,320)
		waveform=waveform.slice(320)
		transmit(chunk,radio)

func measure(id,samples):
	var bars=PackedFloat32Array()
	bars.resize(14)
	var power=0.
	for i in samples.size():
		var a=absf(samples[i])
		power+=a*a
		var j=int(i*14./samples.size())
		bars[j]=maxf(bars[j],a)
	if id==0 and sqrt(power/samples.size())<prefs.Threshold: return false
	meters[id]=[Time.get_ticks_msec(),bars]
	return true

func transmit(samples,radio):
	if measure(0,samples): tail=6
	elif tail<=0: return
	else: tail-=1
	if testing or muted or not net.connected or not net.code: return
	var bytes=PackedByteArray()
	bytes.resize(320)
	for i in 320:
		var a=samples[i]
		bytes[i]=128+roundi(signf(a)*log(1.+255.*absf(a))*22.9)
	var id=multiplayer.get_unique_id()
	if radio:
		if not radios.has(id): sound("clicky_button_1.wav",-16,"Radio")
		radios[id]=true
	else: radios.erase(id)
	send_frame.rpc_id(1,net.epoch if net.world else -1,radio,bytes)

@rpc("any_peer","call_remote","unreliable_ordered",2)
func send_frame(serial:int,radio:bool,data:PackedByteArray):
	var id=multiplayer.get_remote_sender_id()
	if not net.dedicated or data.size()!=320 or not net.party.has(id): return
	var now=Time.get_ticks_msec()
	var credit=limits.get(id,[now,6.])
	credit[1]=minf(8.,credit[1]+(now-credit[0])*.052)
	credit[0]=now
	limits[id]=credit
	if credit[1]<1.: return
	credit[1]-=1
	var room=net.world
	if serial!=(net.epoch if room else -1) or (radio and not room): return
	if room and (not room.loaded.has(id) or not room.actors.has(id) or room.over): return
	for peer in net.party:
		if peer==id: continue
		if room:
			if not room.loaded.has(peer) or not room.actors.has(peer): continue
			if not radio and room.actors[id].position.distance_to(room.actors[peer].position)>22: continue
		hear.rpc_id(peer,serial,id,radio,data)

@rpc("authority","call_remote","unreliable_ordered",2)
func hear(serial:int,id:int,radio:bool,data:PackedByteArray):
	if net.dedicated or not prefs["Voice chat"] or blocked.has(id) or not net.party.has(id) or data.size()!=320: return
	var room=net.world
	if serial!=(net.epoch if room else -1) or (room and not room.actors.has(id)): return
	if not is_instance_valid(speakers.get(id)) or radios.has(id)!=radio:
		forget(id)
		var out
		if room and not radio:
			out=AudioStreamPlayer3D.new()
			out.unit_size=3.
			out.max_distance=22
			room.actors[id].head.add_child(out)
		else:
			out=AudioStreamPlayer.new()
			add_child(out)
		out.bus="Radio" if radio else "Voice"
		if radio:
			sound("clicky_button_1.wav",-18,"Radio")
			radios[id]=true
		var gen=AudioStreamGenerator.new()
		gen.mix_rate=16000
		gen.buffer_length=.16
		out.stream=gen
		out.set_meta("filter",[0.,0.,0.])
		out.play()
		# Initial 40 ms of playout headroom for packet bunching on Wi-Fi.
		var playback=out.get_stream_playback()
		if playback:
			var pad=PackedVector2Array()
			pad.resize(640)
			playback.push_buffer(pad)
		speakers[id]=out
	var player=speakers[id]
	var filter=player.get_meta("filter")
	var audio=PackedVector2Array()
	var raw=PackedFloat32Array()
	for byte in data:
		var v=byte-128
		var a=signf(v)*(exp(absf(v)/22.9)-1.)/255.
		raw.append(a)
		if radio:
			filter[1]=.9*(filter[1]+a-filter[0])
			filter[0]=a
			filter[2]+=.58*(filter[1]-filter[2])
			a=.65*tanh(filter[2]*2.)+randf_range(-1.,1.)*(.002 if interference<=0 else .024)
		audio.append(Vector2.ONE*a)
	measure(id,raw)
	var output=player.get_stream_playback()
	if output and output.can_push_buffer(320): output.push_buffer(audio)

func sound(file,db=-12.,channel="vfx",place=null):
	if net.dedicated: return
	var out
	if place==null: out=AudioStreamPlayer.new()
	else: out=AudioStreamPlayer3D.new()
	out.set_meta("one_shot",true)
	out.bus=channel
	if not clips.has(file): clips[file]=load(DIR+file)
	out.stream=clips[file]
	out.volume_db=db
	out.pitch_scale=randf_range(.94,1.05)
	add_child(out)
	if place!=null:
		out.global_position=place
		out.unit_size=4
		out.max_distance=32
	out.finished.connect(out.queue_free)
	out.play()

# Comms survives scene changes, but a floor's one-shot sounds must not.
func stop_effects():
	for child in get_children():
		if child.has_meta("one_shot"):
			child.stop()
			child.queue_free()

var ending=false
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not net.dedicated: shutdown()

func shutdown():
	if ending: return
	ending=true
	stop_capture()
	if net.connected or net.pending: net.leave()
	var tree=get_tree()
	if tree.current_scene: tree.current_scene.queue_free()
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D: child.stop()
	await tree.create_timer(.15,true,false,true).timeout
	tree.quit()

func _exit_tree():
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D: child.stop()
