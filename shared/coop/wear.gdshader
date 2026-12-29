shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin:source_color,filter_linear_mipmap;
uniform sampler2D grime:filter_linear_mipmap,repeat_enable;
uniform sampler2D pits:filter_linear_mipmap,repeat_enable;
uniform vec4 tint:source_color=vec4(1.);
uniform bool textured=false;
uniform float density=1.;
varying vec3 local;
void vertex(){local=VERTEX*density;}
void fragment(){
 vec2 uv=local.xy+local.yz*.63;
 vec3 paper=texture(grime,uv*.68).rgb;
 float dust=texture(pits,uv*.18).r;
 float marks=texture(pits,uv*vec2(.72,4.2)).r;
 float scar=smoothstep(.20,.64,dust+paper.r*.21+marks*.38);
 float stains=smoothstep(.20,.6,texture(grime,uv*.29+vec2(.38,.51)).g);
 vec3 base=textured?texture(skin,UV).rgb:tint.rgb;
 ALBEDO=mix(base*vec3(.86,.78,.62)*(.24+paper.r*.65+stains*.13),vec3(.19,.084,.033),scar*.84);
 ROUGHNESS=clamp(.44+paper.r*.34+scar*.2,.36,.95);
 NORMAL_MAP=vec3(.48+paper.r*.08,.47+dust*.07,1.);
 EMISSION=base*.028;
}
