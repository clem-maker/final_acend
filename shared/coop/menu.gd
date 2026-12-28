extends Control

var mode := 0
var net
var address := LineEdit.new()
var port := LineEdit.new()
var nick := LineEdit.new()
var pin := LineEdit.new()
var panel := VBoxContainer.new()
const AMBER := Color("eab780")
const PALE := Color("c2d1d1")

func _exit_tree() -> void:
	for node in [address,port,nick,pin,panel]:
		if not node.get_parent(): node.free()

func _ready() -> void:
	net = get_node("/root/Coop")
	if net.dedicated:
		hide()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	scroll.add_child(margin)
	margin.add_theme_constant_override("margin_left",48)
	margin.add_theme_constant_override("margin_top",36)
	margin.add_theme_constant_override("margin_bottom",24)
	margin.add_child(panel)
	panel.custom_minimum_size.x = 355
	panel.add_theme_constant_override("separation",10)
	for field in [address,port,nick,pin]:
		field.custom_minimum_size.y = 38
		field.add_theme_color_override("font_color",PALE)
		field.add_theme_stylebox_override("normal",box(Color("172126")))
	address.placeholder_text = "Server IP or hostname"
	port.text = "7000"
	port.max_length = 5
	nick.placeholder_text = "Player name"
	nick.max_length = 20
	pin.placeholder_text = "Private lobby code"
	pin.max_length = 10
	net.changed.connect(refresh)
	refresh()

func box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.border_width_left = 2
	style.border_color = AMBER
	return style

func line(value: String, height := 14, color := PALE) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",height)
	label.add_theme_color_override("font_color",color)
	panel.add_child(label)

func button(title: String, callback: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = title
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 42
	b.disabled = disabled
	for state in ["normal","disabled","focus","hover","pressed"]:
		b.add_theme_stylebox_override(state,box(Color("182125") if state in ["normal","disabled"] else Color("524335")))
	b.pressed.connect(callback)
	panel.add_child(b)

func refresh() -> void:
	visible = net.world==null
	for child in panel.get_children():
		panel.remove_child(child)
		if not child is LineEdit: child.queue_free()
	if not visible: return
	line("N I G H T   S H I F T     /     0 1",12,AMBER)
	line("A S C E N D",52,Color("eef1e8"))
	if not mode:
		line(" ")
		button("Singleplayer",func(): get_tree().change_scene_to_file("res://shared/scenes/loading_screen.tscn"))
		button("Multiplayer",func(): mode = 1; refresh())
		button("Quit",get_tree().quit)
		return
	if net.message: line(net.message,14,AMBER)
	if not net.connected:
		if not net.pending:
			line("SERVER ADDRESS     /     UDP PORT")
			panel.add_child(address)
			panel.add_child(port)
			button("Connect to Server",func(): net.dial(address.text.strip_edges(),port.text.to_int()))
			button("Back",func(): mode = 0; refresh())
		else: button("Cancel",net.leave)
		return
	if net.party.is_empty():
		if net.ticket: button("Resume session",func(): net.resume_round.rpc_id(1,net.ticket))
		line("PLAYER NAME")
		panel.add_child(nick)
		button("Create Private Lobby",func(): net.reserve.rpc_id(1,nick.text,"",true))
		panel.add_child(pin)
		button("Join Private Lobby",func(): net.reserve.rpc_id(1,nick.text,pin.text.strip_edges().to_upper(),false))
	else:
		var id := multiplayer.get_unique_id()
		var everyone := true
		line("CREW     /     "+net.code,18)
		for peer in net.party:
			var row: Array = net.party[peer]
			line(("READY     " if row[1] else "WAIT       ")+row[0]+("   /   Leader" if peer==net.host_id else ""),16,AMBER if row[1] else PALE)
			everyone = everyone and row[1]
		button("Not ready" if net.party[id][1] else "Ready",func(): net.lobby.rpc_id(1,"ready"))
		button("Start game",func(): net.lobby.rpc_id(1,"start"),not everyone or id!=net.host_id)
	button("Disconnect",net.leave)

func _draw() -> void:
	if not visible: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	draw_rect(Rect2(Vector2.ZERO,size),Color("080e11"))
	var center := size.x*.76
	for i in 100:
		var t := i*.01
		draw_circle(Vector2(center,size.y*.58),size.y*(1.0-t),Color("080e11").lerp(Color("445963"),t*t))
	for layer in 3:
		var x := size.x*.34
		while x<size.x:
			var w := rng.randf_range(38,102)
			var y := size.y*rng.randf_range(.27,.78)+layer*size.y*.13
			draw_rect(Rect2(x,y,w,size.y),[Color("24343c"),Color("142127"),Color("0b141a")][layer])
			x+=w+2
	for tier in 3:
		var w := size.y*(.24-tier*.055)
		var y := size.y*(.29-tier*.085)
		draw_rect(Rect2(center-w*.5,y,w,size.y if tier==0 else .085*size.y),Color("0c1519"))
		for col in range(5,int(w)-3,9):
			for row in range(6,int(size.y*.71 if tier==0 else .08*size.y),12):
				draw_rect(Rect2(center-w*.5+col,y+row,4,7),AMBER if rng.randf()<.037 else Color("1d2b31"))
	draw_line(Vector2(center,size.y*.12),Vector2(center,size.y*.06),PALE,1)
	draw_circle(Vector2(center,size.y*.06),2,Color("ff5533"))
	for i in 850:
		var p := Vector2(rng.randf()*size.x,rng.randf()*size.y)
		draw_line(p,p+Vector2(-3,13),Color(1,1,1,.046))
	for i in 100:
		draw_rect(Rect2(0,0,size.x*(.72-i*.004),size.y),Color(.02,.036,.048,.045))
