extends Control
var comms
var peer=0
var heights=PackedFloat32Array()

func _ready():
	custom_minimum_size=Vector2(82,28)
	heights.resize(14)
	mouse_filter=MOUSE_FILTER_IGNORE

func _process(dt):
	var values=comms.meters.get(peer)
	for i in 14:
		var amp=minf(1.,sqrt(values[1][i])*1.65) if values else 0.
		heights[i]=lerpf(heights[i],amp,1-exp(-dt*(24 if amp>heights[i] else 11)))
	queue_redraw()

func _draw():
	for i in 14:
		var h=heights[i]*10+.65
		var p=Vector2(3+i*5.7,size.y*.5)
		draw_line(p-Vector2.UP*h,p+Vector2.UP*h,Color("586263").lerp(Color("acdbab"),heights[i]),3,true)
