shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
uniform sampler2D distress : source_color, repeat_enable, filter_linear_mipmap;
void vertex() {
	local = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - MODEL_MATRIX[3].xyz;
}
void fragment() {
	vec3 pos = local;
	vec3 grain = texture(distress, UV*2.7).rgb;
	float dirt = texture(distress, UV*0.77+vec2(.31,.22)).g;
	float edge = pos.y + .048*sin(pos.x*12.) + .085*dirt;
	vec3 skin = vec3(.174,.15,.111);
	vec3 cloth = vec3(.026,.046,.048);
	vec3 dress = mix(vec3(.017,.021,.027),cloth,smoothstep(.94,1.02,edge));
	vec3 base = mix(dress,skin,smoothstep(1.59,1.65,edge));
	base = mix(base,vec3(.11,.017,.009),(1.-smoothstep(.09,.38,dirt))*.83);
	ALBEDO = base*(grain*.93+.27);
	ROUGHNESS = .65+.19*grain.g;
}
