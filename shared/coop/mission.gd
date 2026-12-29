extends CanvasLayer
## Local presentation of the existing floor state, including replayed interactions.
var field
var level
var objective:Label
var panel:=PanelContainer.new()
var scroll:=ScrollContainer.new()
var content:=VBoxContainer.new()
var current:Label
var completed:Label
var files:Label
var extra:Label

func line(size:int, color:String) -> Label:
	var label:=Label.new()
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color(color))
	content.add_child(label)
	return label

func setup(owner_field):
	field=owner_field
	level=field.scene
	layer=127
	objective=level.get_node_or_null("Display/Objective")
	if field.floor_id==3: extra=level.warning
	if field.floor_id==4: extra=level.feed_label
	panel.hide()
	add_child(panel)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("0a1013f7")
	style.border_color=Color("c68a50")
	style.border_width_left=3
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(content)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	var accent="e9ac69"
	line(15,accent).text="ASCEND     /     MISSION   %02d         •         TAB"%field.floor_id
	current=line(21,"f1ece2")
	line(14,accent).text="COMPLETED"
	completed=line(16,"b2d0bd")
	line(14,accent).text="FIELD NOTES"
	files=line(16,"d1d6d6")
	get_viewport().size_changed.connect(layout)
	layout()

func layout_label(label:Label,top:float,bottom:float,font:int,inset:float):
	if not label: return
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left=inset
	label.offset_right=-inset
	label.offset_top=top
	label.offset_bottom=bottom-get_viewport().get_visible_rect().size.y
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE

func layout():
	var size=get_viewport().get_visible_rect().size
	var margin=clampf(size.x*.032,12,52)
	var font=clampi(roundi(minf(size.x/55.,size.y/34.)),13,21)
	var h=size.y
	layout_label(objective,margin*.42,margin*.42+font*4.4,font,margin)
	layout_label(extra,margin*.42+font*4.4,margin*.42+font*7,font,margin)
	layout_label(field.me.prompt,h*.51,h*.61,font,margin)
	layout_label(field.hud,h*.83,h-9,font,margin)
	if field.floor_id>=2: layout_label(level.notes,h*.62,h*.825,font,margin)
	if field.floor_id: layout_label(level.get_node("Display/Result"),margin,h-margin,font+3,margin)
	if field.online and not field.room.over: layout_label(field.room.status,h*.28,h*.4,font,margin)
	panel.size=Vector2(minf(730.,size.x-2*margin),minf(645.,h-2*margin))
	panel.position=(size-panel.size)*.5

func refresh():
	var done:=PackedStringArray()
	var task="Collect a flashlight and reach the elevator"
	var notes=field.LOGS[field.floor_id]
	if objective: task=objective.text
	match field.floor_id:
		0:
			if field.me.equipment.current:
				done.append("Flashlight collected")
				task="Enter the tower elevator with your crew" if field.online else "Enter the tower elevator"
		1:
			if level.outage or level.installed: done.append("Reception reached")
			for key in level.CIRCUITS:
				if key in level.installed: done.append(level.CIRCUITS[key]+" fuse installed")
				elif field.me.inventory.get(key,0): done.append(level.CIRCUITS[key]+" fuse collected")
		2,3:
			for id in level.collected: done.append(str(id)+(" file read" if field.floor_id==2 else " clearance recovered"))
			if field.floor_id==3:
				if level.isolated: done.append("Air return isolated")
				if level.purged: done.append("Chambers purged")
			if level.history: notes+="\n\n"+"\n\n".join(level.history)
		4:
			if level.power: done.append("Security power restored")
			if level.released: done.append("Lockdown disabled")
		5:
			if level.isolated: done.append("Fault isolated")
			if level.power: done.append("Auxiliary power started")
			if level.flow==3: done.append("Coolant primed")
			if level.routed: done.append("Pressure rerouted")
	if field.floor_id>=2 and level.cleared: done.append("North elevator unlocked")
	current.text=task.strip_edges()
	completed.text="\n".join(done) if done else "No tasks completed on this floor yet."
	files.text=notes

func _process(delta):
	if not field: return
	var show_tab=Input.is_key_pressed(KEY_TAB) and not field.net.voice.editing and not get_node("/root/FloorTransition").busy
	if field.online: show_tab=show_tab and field.room.running and not field.room.over and not field.room.travelling
	elif field.floor_id: show_tab=show_tab and not level.finished
	if panel.visible!=show_tab:
		# Don't let long HUD strings protrude from either side of the panel.
		var labels=[objective,extra,field.hud,field.me.prompt]
		if field.online: labels.append(field.room.status)
		if field.floor_id>=2: labels.append(level.notes)
		for label in labels:
			if label: label.self_modulate.a=0. if show_tab else 1.
		panel.visible=show_tab
		scroll.scroll_vertical=0
	if show_tab:
		refresh()
		var direction=int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP))
		if direction: scroll.scroll_vertical+=direction*maxi(1,roundi(delta*340))

func _input(event):
	if panel.visible and event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: scroll.scroll_vertical-=54
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: scroll.scroll_vertical+=54
