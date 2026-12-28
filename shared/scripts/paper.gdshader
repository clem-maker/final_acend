shader_type spatial;
uniform sampler2D age : source_color,repeat_enable;
varying float seed;
void vertex(){ seed=fract(MODEL_MATRIX[3].x*10.78+MODEL_MATRIX[3].z); }
void fragment(){
	vec2 p=UV;
	vec3 paper=mix(vec3(.48,.35,.21),vec3(.85,.81,.72),seed);
	float row=floor(p.y*37.);
	float width=fract(sin(row*15.3+seed)*912.3);
	float ink=step(.16,p.y)*step(p.y,.92)*step(.09,p.x)*step(p.x,.49+.4*width)*step(fract(p.y*37.),.28);
	ink+=step(.1,p.x)*step(p.x,.64)*step(.06,p.y)*step(p.y,.115);
	paper*=1.-.77*ink;
	paper*=.51+texture(age,p*.32+seed).rgb;
	ALBEDO=paper;
	ROUGHNESS=.79;
}
