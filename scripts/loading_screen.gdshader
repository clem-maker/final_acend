shader_type canvas_item;
uniform float progress : hint_range(0.0, 1.0, 0.01) = 0;
uniform float circle_size :hint_range(0.0, 1.0, 0.1)= .5
;
void vertex() {
	//VERTEX.x = (VERTEX.x + TIME*50.0);
}

void fragment() {
	
	COLOR = step(1.-circle_size,1.0 - vec4(distance(vec2(0.5,0.5),UV)));
	//COLOR = step(UV.x,progress);
}
