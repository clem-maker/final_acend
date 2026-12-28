shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D flecks: repeat_enable,filter_linear_mipmap;
uniform sampler2D corrosion: source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 pigment: source_color;
uniform bool liquid=false;
uniform bool wall=false;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=UV*2.-1.;
	vec2 sample_at=wall?vec2(world.x+world.z,world.y*.31):world.xz;
	float grain=texture(flecks,sample_at*.41).r;
	vec3 wear=texture(corrosion,sample_at*.44).rgb;
	float veins=texture(flecks,sample_at*vec2(.085,.17)).r;
	float edge=length(p)+.37*(grain-.5)+.72*(veins-.52)+.18*(wear.r-.3);
	float mask=1.-smoothstep(.59,.98,edge);
	float broken=smoothstep(.15,.83,grain*.6+veins*.55);
	ALBEDO=pigment*(.4+wear*1.35);
	ROUGHNESS=liquid?.115+.13*grain:.79;
	SPECULAR=liquid?.78:.31;
	ALPHA=mask*mix(.24,1.,broken)*(liquid?.96:.81);
}
