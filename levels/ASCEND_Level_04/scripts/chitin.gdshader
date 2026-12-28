shader_type spatial;
render_mode cull_disabled;
instance uniform float phase;
instance uniform float stride;
varying vec3 local;
void vertex() {
	local = VERTEX;
	float feet = 1.0-smoothstep(.04,1.04,VERTEX.y);
	float arm = smoothstep(.16,.42,abs(VERTEX.z))*smoothstep(.85,1.38,VERTEX.y);
	float gait = sin(phase+smoothstep(-.095,.095,VERTEX.z)*3.14159);
	VERTEX.x += stride*gait*(.24*feet-.14*arm);
	VERTEX.y += stride*feet*max(gait,0.)*.16;
	VERTEX.z += sin(phase*.65+VERTEX.x*3.)*.085*smoothstep(.5,1.36,VERTEX.x);
}
void fragment() {
	float shell=sin(local.y*66.+sin(local.x*32.)+cos(local.z*17.));
	ALBEDO=mix(vec3(.065,.032,.029),vec3(.245,.211,.162),shell*.29+.47);
	ROUGHNESS=.32+.17*shell;
	RIM=.45;
	RIM_TINT=.36;
}
