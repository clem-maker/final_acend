@tool
extends "res://levels/ASCEND_Intro/scripts/kit.gd"

# Origin is the centre of the street-facing threshold. Model extends into -Z.
func _ready() -> void:
	section("Arcade")
	for x in range(-13,14,2):
		if abs(x)>2:
			put("Metal_FirstFloor_Window",Vector3(x,0,-.12),0,Vector3(1,1.5,1),"Foyer" if abs(x)<8 else "Ice")
	for x in [-2,2]:
		for z in [-1,-3,-5]:
			put("Trim_FirstFloor_Window_001",Vector3(x,0,z),-sign(x)*PI/2,Vector3(1,1.5,1),"Foyer")
	for x in [-1,1]:
		put("Metal_FirstFloor_Wall",Vector3(x,0,-6),0,Vector3(1,1.5,1),"Iron")
		put("DoorFrame_Metal_Single",Vector3(x,0,-5.78))
		put("Door_2",Vector3(x-.5,0,-5.72))
		put("Door_2",Vector3(x+.5,0,-5.72),PI)
	for x in range(-13,14,2):
		put("Metal_FirstFloor_Wall",Vector3(x,0,-17.88),PI,Vector3(1,1.5,1),"Iron")
	for x in [-12,-8,-4,0,4,8,12]:
		put("Floor_4x4",Vector3(x,4.4,-1.96))
		put("Floor_4x4",Vector3(x,4.4,-5.96))
	for s in [-1,1]:
		for z in range(-17,0,2):
			put("Metal_FirstFloor_Wall",Vector3(s*13.88,0,z),s*PI/2,Vector3(1,1.5,1))
		for x in [2.4,6,10,13.7]:
			put("Trim_Column_Bottom",Vector3(x*s,0,.03),0,Vector3(1,1.5,1),"Bronze")
			solid(Vector3(x*s,0,.03),Vector3(.72,4.5,.82),"Pilaster")
		put("Metal_Column_Small_Center",Vector3(2.4*s,0.28,.4),0,Vector3(.32,1.18,.32),"GlowAmber")
	# The canopy is suspended above a clear four-metre passage.
	for x in [-4,0,4]:
		put("Floor_4x4",Vector3(x,3.98,2),0,Vector3(1,3,1),"Iron")
		put("Metal_FirstFloor_Wall_1",Vector3(x,3.98,3.94),0,Vector3(2,.52,1),"Bronze")
		put("Metal_Column_Small_Center",Vector3(x+2,3.94,4.08),0,Vector3(.36,1.334,.36),"GlowAmber",PI/2)
	for x in [-3.6,3.6]:
		put("Metal_Column_Bottom",Vector3(x,0,3.42),0,Vector3(1,1.33,1),"Bronze")
	for x in [-1,1]:
		for z in [-5,-3,-1,1,3]:
			put("Floor_2x2",Vector3(x,-.088,z),0,Vector3.ONE,"Iron")
	section("Podium")
	tier(28,18,4.5,4,0)
	section("Offices")
	tier(20,14,16.5,13,-2)
	section("Lantern")
	tier(16,12,55.5,3,-3)
	tier(10,8,64.5,2,-5)
	flush()


func tier(w: int,d: int,y: float,levels: int,front: float) -> void:
	var center := Vector3(0,y,front-d*.5)
	for side in 4:
		var yaw := side*PI*.5
		var side_basis := Basis(Vector3.UP,yaw)
		var width := w if side%2==0 else d
		var depth := d if side%2==0 else w
		var origin := center+side_basis*Vector3(0,0,depth*.5-.11)
		var half := width >> 1
		for x in range(-half+1,half,2):
			for floor_index in levels:
				var light := "Iron"
				if (floor_index*17+x*x+side*2+x*floor_index+40)%13<3:
					light="Ice"
				if (floor_index*3+x+side+20)%19==0 or (y>55 and abs(x)<4):
					light="Warm"
				put("Metal_FullWindow",origin+side_basis*Vector3(x,3*floor_index,0),yaw,Vector3.ONE,light)
			put("Cornice_Metal_Center",origin+side_basis*Vector3(x,levels*3-.38,.09),yaw,Vector3(1,.38,1),"Bronze")
		for x in range(-half,half+1,2):
			var accent: bool = abs(x)==half-2 or (x==0 and y>55)
			put("Metal_Column_Center",origin+side_basis*Vector3(x,0,.04),yaw,Vector3(.8,levels,.85),"Bronze" if accent else "Iron")
			if accent:
				put("Metal_Column_Small_Center",origin+side_basis*Vector3(x,.1,.30),yaw,Vector3(1.2,levels-.07,.55),"GlowAmber")
	for x in range(1-(w >> 1),w >> 1,2):
		for z in range(1-(d >> 1),d >> 1,2):
			put("Roof_2x2",center+Vector3(x,levels*3-.02,z))
