shader_type spatial;
render_mode cull_disabled;
varying float film;
uniform float surge = 1.;
void vertex(){
	vec3 p = VERTEX;
	float wave = sin(TIME*3.+p.x*6.+p.y*3.)*cos(p.z*7.-TIME*1.7);
	VERTEX += NORMAL*(wave*.042+.022*sin(TIME*3.1))*surge;
	VERTEX.xz *= 1.+.065*sin(p.y*8.+TIME*2.7);
	film = wave*.5+.5;
}
void fragment(){
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	ALBEDO = mix(vec3(.002,.006,.003),vec3(.017,.098,.039),film);
	ROUGHNESS = .14;
	METALLIC = .32;
	SPECULAR = .85;
	EMISSION = vec3(.037,.48,.111)*(pow(film,5.)+.28*rim);
}
