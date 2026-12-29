extends Control
var t=0.
var motes=[]
var cue=0
var comms
var smoke:NoiseTexture2D
var font=SystemFont.new()
var flashes=false

func _ready():
	comms=get_node("/root/Coop").voice
	flashes=not comms.prefs["Reduce flashes"]
	font.font_names=["Segoe UI","Arial"]
	font.font_weight=700
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var metal=Shader.new()
	metal.code="""shader_type canvas_item;
	void fragment(){
		float row=(SCREEN_UV.y-.5)/max(SCREEN_PIXEL_SIZE.y,0.00001);
		float k=min(1./(520.*SCREEN_PIXEL_SIZE.x),1./(265.*SCREEN_PIXEL_SIZE.y));
		float y=row/k;
		if (y>-17. && y<17. && COLOR.b>.37 && COLOR.r-COLOR.b<.13){
			float edge=smoothstep(-13.,14.,y);
			COLOR.rgb*=1.33-edge*.68+.21*exp(-abs(y-4.)*.52);
		}
	}"""
	material=ShaderMaterial.new()
	material.shader=metal
	var mist=FastNoiseLite.new()
	mist.frequency=.014
	mist.fractal_octaves=5
	smoke=NoiseTexture2D.new()
	smoke.width=512
	smoke.height=256
	smoke.noise=mist
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color.TRANSPARENT,Color.WHITE])
	gradient.offsets=PackedFloat32Array([.31,.86])
	smoke.color_ramp=gradient
	for i in 310:
		var side=1 if i%2 else -1
		var birth=randf_range(.45,1.52) if i<240 else randf_range(2.31,2.77)
		var origin=Vector2(160+side*(1.55-birth)*99,52) if i<240 else Vector2(160,17)
		motes.append([birth,origin,Vector2(side*randf_range(4,108),randf_range(-48,47)),randf_range(.25,1.6)])
	get_parent().panel.hide()

func _input(e):
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()

func finish():
	get_parent().panel.show()
	get_parent().panel.modulate.a=1.
	queue_free()

func _process(dt):
	t+=dt
	if t>5.96:
		get_parent().panel.show()
		get_parent().panel.modulate.a=smoothstep(5.96,6.4,t)
	if t>=6.4:
		finish()
		return
	if cue<3 and t>=[.43,1.42,2.45][cue]:
		comms.sound(["light_flicker_buzz.ogg","metal_hit_1.wav","sci_fi_click_1.wav"][cue],-17.)
		cue+=1
	queue_redraw()

func _draw():
	var fade=1.-smoothstep(5.2,5.98,t)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,1-smoothstep(5.96,6.4,t)))
	var k=minf(size.x/520.,size.y/265.)
	draw_set_transform(size*.5-Vector2(160,50)*k,0,Vector2.ONE*k)
	var glow=fade*smoothstep(.35,1.4,t)
	if t>.3:
		draw_texture_rect(smoke,Rect2(-100+t*3,-105-t*2,512,256),false,Color(.25,.19,.15,glow*.19))
	for m in motes:
		var age=t-m[0]
		if age<0 or age>m[3]: continue
		var p=m[1]+m[2]*age+Vector2.DOWN*40*age*age
		var a=(1-age/m[3])*fade
		draw_circle(p,1.8,Color(1,.24,.02,.08*a))
		draw_line(p,p-(m[2]+Vector2.DOWN*80*age)*.025,Color(1,.39+.36*a,.12,a),.55,true)
	var reveal=fade*smoothstep(.85,2.02,t)
	for i in 6:
		var x=160+(i-2.5)*36
		var lit=exp(-pow((x-((t-1)*197+23))/33.,2)) if flashes else 0.
		var glyph="ASCEND"[i]
		for y in [1.1,0.]:
			draw_string(font,Vector2(x-18,65+y),glyph,HORIZONTAL_ALIGNMENT_CENTER,36,39,Color(.22,.2,.19,reveal) if y else Color(.77+lit,.76+lit,.73+lit,reveal))
	var red=fade*smoothstep(2.35,2.93,t)
	for j in 18: draw_circle(Vector2(160,17),30-j*1.5,Color(1,.08,.01,.014*red))
	draw_colored_polygon(PackedVector2Array([Vector2(160,4),Vector2(171,18),Vector2(165,18),Vector2(165,27),Vector2(155,27),Vector2(155,18),Vector2(149,18)]),Color(.89,.14,.12,red))
	var r=127*smoothstep(2.5,3.54,t)
	draw_line(Vector2(160-r,76),Vector2(160+r,76),Color(.45,.44,.43,red),.6,true)
	var tag="THE ONLY WAY OUT IS UP."
	for i in tag.length():
		draw_string(ThemeDB.fallback_font,Vector2(156+(i-11)*8,93),tag[i],HORIZONTAL_ALIGNMENT_CENTER,8,8,Color(.84,.84,.83,fade*smoothstep(3.1+i*.019,4.0+i*.019,t)))
