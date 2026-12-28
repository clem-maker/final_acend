shader_type spatial;
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
uniform float pitch = 3.0;
uniform float sheen = 0.62;
varying vec3 world;
varying vec3 face;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec2 plane = face.y > .5 ? world.xz : vec2(face.x > .5 ? world.z : world.x, -world.y);
	vec2 uv = plane / pitch;
	float grime = texture(grain, plane*vec2(.31,.09)).r;
	float patch = texture(skin,plane*.085).r;
	float stain = smoothstep(.31,.79,patch*grime);
	float base = face.y > .5 ? 1. : smoothstep(0.,.75,world.y);
	ALBEDO = texture(skin,uv).rgb*tint*(.55+.45*base)*(1.-.56*stain);
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .48;
	ROUGHNESS = clamp(texture(grain,uv).r*sheen + .15 - stain*.13,.19,.92);
	// Mottled damp patches near the floor and below the chair rail.
	float wear = texture(grain,plane*.17+texture(skin,plane*.5).rg*.044).g;
	float damp = smoothstep(.49,.85,wear*(.69+.66*patch));
	float fade = (1.-smoothstep(.0,1.15,world.y)) + .16;
	ALBEDO *= 1.-.56*damp*fade;
	ROUGHNESS = mix(ROUGHNESS,.14,damp*clamp(fade,0.,1.));
	float leak=texture(grain,plane*vec2(.17,.032)+texture(skin,plane*.082).gb*.05).r;
	float edge=face.y>.5?0.:1.-smoothstep(.0,.32,abs(world.y-1.31));
	float dirt=smoothstep(.43,.88,leak*(.75+patch))*(.36+.44*edge);
	ALBEDO *= mix(vec3(1.),vec3(.39,.29,.21),dirt);
	ROUGHNESS = mix(ROUGHNESS,.35,dirt);
	SPECULAR = .38;
}
