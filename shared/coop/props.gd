extends Node3D
var lid:Node3D
var gauze:MeshInstance3D
var kit:Node3D
var radio:Node3D
var badge:Label3D
var actor
var base:Transform3D
var last=0.
var raise_radio=0.
var support=Vector3.ZERO
var lamp:OmniLight3D
var hand=Vector3.ZERO
var dressing:MeshInstance3D
var falling=0.
var fold=0.
var help_up=0.
var bracing=0.
var patient
var limb=[]
var grip=[]
var progress=0.

# BoneAttachment follows the final pose, including the crouch modifier.
func treatment_arm(from: Vector3):
	if limb.is_empty():
		var skeleton=actor.get_node("rigged_charakter/Skeleton3D")
		for side in ["L","R"]:
			var anchors=[]
			for joint in ["Forearm","Hand"]:
				var anchor=BoneAttachment3D.new()
				anchor.bone_name="CC_Base_"+side+"_"+joint
				skeleton.add_child(anchor)
				anchors.append(anchor)
			limb.append(anchors)
	var left=limb[0][1].global_position
	var right=limb[1][1].global_position
	return limb[0] if from.distance_squared_to(left)<from.distance_squared_to(right) else limb[1]

func piece(parent,pos,dimensions,tone):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=dimensions
	var finish=surface(Color(tone),null,5.)
	m.material_override=finish
	parent.add_child(m)
	m.position=pos
	return m

func surface(color,skin,density):
	var coat=ShaderMaterial.new()
	coat.shader=load("res://shared/coop/wear.gdshader")
	coat.set_shader_parameter("density",density)
	coat.set_shader_parameter("tint",color)
	coat.set_shader_parameter("textured",skin!=null)
	if skin: coat.set_shader_parameter("skin",skin)
	coat.set_shader_parameter("grime",load("res://shared/assets/Textures/Concrete043D/Concrete043D_2K-JPG_Color.jpg"))
	coat.set_shader_parameter("pits",load("res://shared/assets/Textures/SurfaceImperfections018/SurfaceImperfections018_2K-JPG_Opacity.jpg"))
	return coat

func equipment(kind):
	var source=load("res://shared/assets/field/"+kind+".glb").instantiate()
	var item=Node3D.new()
	add_child(item)
	var tool=kind=="radio"
	for src in source.find_children("*","MeshInstance3D",true,false):
		var visual=MeshInstance3D.new()
		visual.mesh=src.mesh
		item.add_child(visual)
		var bounds=src.get_aabb()
		var s=(.26 if tool else .345)/bounds.size[bounds.size.max_axis_index()]
		visual.scale=Vector3.ONE*s
		visual.position=-bounds.get_center()*s+Vector3.UP*bounds.size.y*s*.5
		for i in src.mesh.get_surface_count():
			var old=src.get_active_material(i)
			visual.set_surface_override_material(i,surface(old.albedo_color,old.albedo_texture,s*4.))
	source.free()
	if tool:
		piece(item,Vector3(.034,.12,0),Vector3(.012,.035,.019),"b26435")
		for i in 6: piece(item,Vector3(0,.084+i*.006,.026),Vector3(.047,.002,.003),"1b1a19")
	else:
		piece(item,Vector3(0,.125,0),Vector3(.329,.009,.223),"d6cfad")
		piece(item,Vector3(0,.131,0),Vector3(.113,.004,.038),"ae3023")
		piece(item,Vector3(0,.131,0),Vector3(.038,.004,.113),"ae3023")
		for x in [-.11,.11]:
			piece(item,Vector3(x,.08,.116),Vector3(.038,.05,.01),"615544")
			piece(item,Vector3(x,.08,.122),Vector3(.026,.008,.003),"948873")
		var plate=Label3D.new()
		item.add_child(plate)
		plate.text="F I R S T   A I D    /    0 1"
		plate.font_size=32
		plate.pixel_size=.00041
		plate.position=Vector3(0,.034,.119)
		plate.modulate=Color("2e3229")
	return item

func attach(a):
	actor=a
	actor.field_pose=self
	base=a.get_node("rigged_charakter").transform
	radio=equipment("radio")
	radio.visible=false
	badge=Label3D.new()
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.pixel_size=.0028
	badge.modulate=Color("f9b388")
	add_child(badge)
	badge.position.y=1.1
	set_process(true)

func open_case():
	kit=Node3D.new()
	add_child(kit)
	piece(kit,Vector3(0,.047,0),Vector3(.345,.088,.229),"948974")
	piece(kit,Vector3(0,.092,0),Vector3(.317,.01,.215),"3e3830")
	for i in 4: piece(kit,Vector3(-.12+i*.079,.103,-.042),Vector3(.068,.025,.085),"d1c5a5")
	lid=Node3D.new()
	kit.add_child(lid)
	lid.position=Vector3(0,.095,-.116)
	piece(lid,Vector3(0,.022,.116),Vector3(.35,.045,.232),"c3b598")
	piece(lid,Vector3(0,.046,.116),Vector3(.126,.004,.037),"aa241e")
	piece(lid,Vector3(0,.046,.116),Vector3(.037,.004,.126),"aa241e")
	gauze=MeshInstance3D.new()
	gauze.mesh=CylinderMesh.new()
	gauze.mesh.top_radius=.042
	gauze.mesh.bottom_radius=.042
	gauze.mesh.height=.103
	gauze.rotation.z=PI*.5
	add_child(gauze)
	dressing=MeshInstance3D.new()
	dressing.mesh=CylinderMesh.new()
	dressing.mesh.top_radius=.058
	dressing.mesh.bottom_radius=.058
	dressing.mesh.height=.10
	dressing.rotation.x=PI*.5
	dressing.material_override=surface(Color("ece2c6"),null,4.)
	add_child(dressing)
	lamp=OmniLight3D.new()
	lamp.light_color=Color("ffdbab")
	lamp.light_energy=.45
	lamp.omni_range=1.7
	kit.add_child(lamp)
	lamp.position=Vector3.UP*.63

func _process(dt):
	if not actor: return
	var rig=actor.get_node("rigged_charakter")
	var local=actor.camera is Camera3D
	var v=get_node("/root/Coop").voice
	var tx=v.radios.has(actor.peer_id) and not actor.down and not actor.rescuing
	raise_radio=move_toward(raise_radio,float(tx),dt*5.)
	radio.visible=raise_radio>0.
	badge.text="" if local else "▼  DOWN" if actor.down else "RADIO" if tx else "●" if v.meters.has(actor.peer_id) else ""
	falling=move_toward(falling,float(actor.down),dt*(2. if actor.down else 1.18))
	fold=move_toward(fold,float(actor.rescuing!=0),dt*2.7)
	var fall=smoothstep(0.,1.,falling)
	# Bend at the waist, then tuck the knees before rising under control.
	var sit=help_up if actor.down else smoothstep(.18,.72,falling)
	bracing=move_toward(bracing,sit,dt*3.1)
	if actor.rescuing: progress=move_toward(maxf(progress,actor.care-.055),actor.care,dt*.35)
	else: progress=0.
	rig.basis=Basis(Vector3.RIGHT,-fall*1.53)*base.basis
	rig.position.y=base.origin.y+fall*.205*fall
	rig.position.z=.8*sin(fall*1.53)+.205*actor.look_down*(1.-fold)*(1.-fall)-.09*fold
	if local and (fall>0 or fold>0):
		actor.head.position.y=lerpf(lerpf(actor.eye_height-actor.crouch_amount*actor.crouch_drop,1.30,fold),.56+.36*bracing,fall)
		actor.head.position.z=lerpf(actor.head.position.z,-.46,fold)
		if fold>0: actor.head.rotation.x=lerpf(actor.head.rotation.x,-1.23,fold*.42)
	if radio.visible:
		var lower=(1.-smoothstep(0.,1.,raise_radio))*.49
		if local:
			radio.global_transform=actor.camera.global_transform.translated_local(Vector3(-.19,-.245-lower,-.34))
		else: radio.position=Vector3(-.21,1.55-actor.crouch_amount*.49-lower,-.23)
		hand=radio.global_position+Vector3.UP*.078
	if actor.care>0 and actor.rescuing and is_instance_valid(patient) and patient.is_inside_tree():
		if grip.is_empty() or not is_instance_valid(grip[0]) or not grip[0].is_inside_tree() or progress<.12:
			grip=patient.treatment_arm(actor.global_position)
		if not kit: open_case()
		kit.visible=actor.care>.046 and actor.care<.932
		var t=progress
		var put=smoothstep(.05,.23,t)*(1-smoothstep(.82,.96,t))
		kit.position=Vector3(.37,.56,-.27).lerp(Vector3(.29,.187,-.49),put)
		lid.rotation.x=-1.87*smoothstep(.22,.32,t)*(1-smoothstep(.73,.83,t))
		gauze.visible=t>.28 and t<.79
		var elbow=to_local(grip[0].global_position)
		var wrist=to_local(grip[1].global_position)
		var axis=elbow.direction_to(wrist)
		if axis.is_zero_approx(): axis=Vector3.FORWARD
		var target=elbow.lerp(wrist,.50)
		var turns=smoothstep(.465,.72,t)
		var radial=Vector3.UP.slide(axis).normalized().rotated(axis,turns*TAU*2.)
		dressing.basis=Basis(Quaternion(Vector3.UP,axis))
		dressing.visible=t>.51
		dressing.position=target
		dressing.scale.y=.12+.88*turns
		var steady=elbow+Vector3(-.05,.05,0)
		support=to_global(Vector3(-.24,.41,-.49).lerp(steady,smoothstep(.32,.5,t)))
		var apply=smoothstep(.34,.48,t)*(1-smoothstep(.7,.78,t))
		var wrap_position=target+radial*.087+axis*(turns-.5)*.068
		gauze.position=(kit.position+Vector3(.03,.13,.06)).lerp(wrap_position,apply)
		gauze.basis=Basis(Quaternion(Vector3.UP,axis))
		hand=gauze.global_position if gauze.visible else kit.to_global(Vector3(0,.135,.09))
		hand=hand.lerp(to_global(wrist+Vector3.UP*.045),smoothstep(.81,.925,t))
		if t>.94: support=to_global(steady+Vector3.UP*.06)
		if last==0: v.sound("lock_latch_01.ogg",-13.,"vfx",actor.global_position)
		if t>.76 and last<=.76: v.sound("lock_latch_01.ogg",-18.,"vfx",actor.global_position)
		if t>.33 and last<=.33: v.sound("velcro_1.wav",-18.,"vfx",actor.global_position)
	elif kit:
		grip=[]
		kit.hide()
		gauze.hide()
		dressing.hide()
	last=actor.care
