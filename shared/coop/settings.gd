extends CanvasLayer
var comms
var list=VBoxContainer.new()
var bind=""
var last
var report=Label.new()
var monitor
var old_mouse
var focus

func _ready():
	comms=get_parent()
	comms.editing=true
	old_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	layer=157
	var back=ColorRect.new()
	back.color=Color("070d10fa")
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll=ScrollContainer.new()
	back.add_child(scroll)
	scroll.follow_focus=true
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	margin.add_theme_constant_override("margin_left",32)
	margin.add_theme_constant_override("margin_top",20)
	margin.add_theme_constant_override("margin_bottom",28)
	scroll.add_child(margin)
	margin.add_child(list)
	list.add_theme_constant_override("separation",7)
	title("A S C E N D    /    SETTINGS")
	focus=button(list,"Return   ·   Esc",close_panel)
	focus.grab_focus()
	title("COMMUNICATION    /    Mic off until unmuted")
	for key in ["Voice chat","Voice activation"]:
		toggle(key)
	var devices=OptionButton.new()
	row("Microphone").add_child(devices)
	for d in AudioServer.get_input_device_list():
		devices.add_item(d)
		if d==comms.prefs.Device: devices.select(devices.item_count-1)
	devices.item_selected.connect(func(i):
		comms.prefs.Device=devices.get_item_text(i)
		comms.stop_capture()
		if comms.testing or not comms.muted: comms.start_capture())
	slider("Gain",3.)
	slider("Threshold",.16)
	var test=row("Local test only")
	monitor=button(test,"Start mic test",test_input)
	var wave=load("res://shared/coop/wave.gd").new()
	wave.comms=comms
	test.add_child(wave)
	for key in comms.KEYS:
		var b=button(row({"Talk":"Proximity","Mute":"Mute microphone","Transmit":"Radio"}[key]),OS.get_keycode_string(comms.prefs[key]),func(): pass)
		b.custom_minimum_size.x=125
		b.pressed.connect(func():
			if bind: last.text=OS.get_keycode_string(comms.prefs[bind])
			bind=key
			last=b
			b.text="Press key…")
	list.add_child(report)
	if comms.net.code:
		for id in comms.net.party:
			var own=id==multiplayer.get_unique_id()
			var b=button(row(comms.net.party[id][0]),"",func(): pass)
			var update=func(): b.text="Unmute" if (comms.muted if own else comms.blocked.has(id)) else "Mute"
			update.call()
			b.pressed.connect(func():
				if own: comms.mute(not comms.muted)
				else: comms.toggle_peer(id)
				update.call())
	title("MIX    /    LOCAL")
	for key in comms.BUSES: slider(key,1.)
	title("DISPLAY")
	toggle("Reduce flashes")
	toggle("Play intro")
	button(list,"Save and return",close_panel)

func title(value):
	var l=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",Color("edb476"))
	list.add_child(l)

func row(key):
	var box=HBoxContainer.new()
	list.add_child(box)
	var label=Label.new()
	label.text=key
	label.custom_minimum_size.x=188
	box.add_child(label)
	return box

func button(parent,text,callback):
	var b=Button.new()
	b.text=text
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func toggle(key):
	var check=CheckButton.new()
	check.text=key
	check.button_pressed=comms.prefs[key]
	list.add_child(check)
	check.toggled.connect(func(on):
		comms.prefs[key]=on
		if key=="Voice chat" and not on:
			comms.testing=false
			comms.mute(true)
			comms.flush()
			monitor.text="Start mic test")

func slider(key,maximum):
	var r=row({"vfx":"Sound effects","music":"Music"}.get(key,key))
	var s=HSlider.new()
	s.custom_minimum_size.x=208
	s.max_value=maximum
	s.step=.001
	s.value=comms.prefs[key]
	r.add_child(s)
	var l=Label.new()
	l.text=str(snappedf(s.value,.001))
	r.add_child(l)
	s.value_changed.connect(func(v):
		comms.prefs[key]=v
		l.text=str(snappedf(v,.001))
		comms.apply_audio())

func test_input():
	if not comms.prefs["Voice chat"]: return
	comms.testing=not comms.testing
	monitor.text="Stop mic test" if comms.testing else "Start mic test"
	if comms.testing: comms.start_capture()
	elif comms.muted: comms.stop_capture()

func _input(e):
	if e is InputEventMouseButton: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not e is InputEventKey or not e.pressed or e.echo: return
	if bind:
		get_viewport().set_input_as_handled()
		var busy=e.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_TAB,KEY_R,KEY_F9,KEY_F10,KEY_NONE]
		for k in comms.KEYS:
			if k!=bind and comms.prefs[k]==e.keycode: busy=true
		for action in InputMap.get_actions():
			if not str(action).begins_with("ui_") and InputMap.event_is_action(e,action): busy=true
		if not busy: comms.prefs[bind]=e.keycode
		report.text="Key reserved or in use" if busy else ""
		last.text=OS.get_keycode_string(comms.prefs[bind])
		bind=""
	elif e.keycode in [KEY_ESCAPE,KEY_F9]:
		get_viewport().set_input_as_handled()
		close_panel()

func close_panel():
	comms.testing=false
	if comms.muted: comms.stop_capture()
	comms.save()
	comms.editing=false
	Input.mouse_mode=old_mouse
	queue_free()
