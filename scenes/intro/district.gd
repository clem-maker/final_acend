@tool
extends "res://scenes/intro/kit.gd"

const LARGE := "Building_Large_2"
const MID := "Building_Medium_2_001"
const LOW := "Building_Small_1"
const GOLD := Color("ffbf83")
const BLUE := Color("91d8ff")
const WALK := 0.045
const SIDE := PI/2


func _ready() -> void:
	section("Roadbed")
	# Continuous supporting slab, including the joints between tiles.
	solid(Vector3(0,-1,3), Vector3(108,1,138), "Foundation")
	for z in range(-63,72,6):
		for x in range(-51,54,6):
			put("Street_Asphalt_6x6",Vector3(x,0,z))
	section("Markings")
	for z in range(-33,72,6):
		if abs(z) > 6 and abs(z-36) > 6 and z > -30:
			put("Decal_DoubleYellow_Straight",Vector3(0,.009,z),SIDE)
			for side in [-1,1]:
				put("Decal_BrokenLine_Straight",Vector3(side*3,.009,z),SIDE)
	for z in [-36,0,36]:
		for x in range(-45,48,6):
			if abs(x)>6 and abs(x)<39:
				put("Decal_DoubleYellow_Straight",Vector3(x,.009,z))
		for s in [-1,1]:
			put("Decal_Crosswalk_Wide",Vector3(7.7*s,.013,z))
			if z > -36 or s == 1:
				put("Decal_Crosswalk_Wide",Vector3(0,.014,z+s*7.7),SIDE)
		put("Decal_ArrowStraight",Vector3(1.6,.015,z+12))
		put("Decal_Stop",Vector3(-12,.014,z+2.7),SIDE)
	for side in [-1,1]:
		for z in range(-63,72,6):
			if abs(z)>6 and abs(z-36)>6 and abs(z+36)>6:
				put("Decal_BrokenLine_Straight",Vector3(42*side,.01,z),SIDE)
	for z in range(-33,72,12):
		put("Prop_ManholeCover",Vector3(-1.45,.002,z))
		for s in [-1,1]:
			put("Prop_Drain",Vector3(s*5.61,-.018,z+1))
	section("Pavements")
	for s in [-1,1]:
		pave(46.5*s,3,3,138)
		for limits in [[-30,-6],[6,30],[42,72]]:
			var depth: int = limits[1]-limits[0]
			var z: float = (limits[0]+limits[1])*.5
			pave(s*7.5,z,3,depth,-s)
			pave(s*37.5,z,3,depth,s)
			for edge in [-1,1]:
				pave(s*22.5,z+edge*(depth*.5-1.5),27,3,0,edge)
	pave(0,-54,78,24)
	section("NorthCourt")
	for s in [-1,1]:
		building(LARGE, Vector2(s*26,-54),Vector2(20,17),30,0,"Warm")
		for x in [3.6,5.1,6.6,8.1,9.6,11.1]:
			bollard(s*x,-43.1,WALK)
		for x in [10,14]:
			planter(s*x,-43.8,WALK)
	section("WestBlocks")
	blocks(-1)
	section("EastBlocks")
	blocks(1)
	skyline()
	avenue()
	flush()


func pave(x: float,z: float,w: int,d: int,face_x := 0,face_z := 0) -> void:
	solid(Vector3(x,0,z),Vector3(w,WALK,d),"Pavement")
	var id := "Sidewalk_Straight_3m" if face_x or face_z else "Sidewalk_NoCurb_3m"
	var yaw := atan2(face_x,face_z) if face_x or face_z else 0.0
	for i in range(0,w,3):
		for j in range(0,d,3):
			put(id,Vector3(x-w*.5+i+1.5,-.105,z-d*.5+j+1.5),yaw,Vector3.ONE,"Stone")


func building(id: String, center: Vector2, footprint: Vector2, height: float, yaw: float, style: String, playable := true) -> void:
	var box := source(id).get_aabb()
	var dims := Vector3(footprint.x,height,footprint.y)
	if abs(sin(yaw))>.5:
		dims = Vector3(footprint.y,height,footprint.x)
	var local_size := Vector3(20,28,16) if id==LARGE else (Vector3(14,25,12) if id==MID else Vector3(12,17,12))
	var stretch := dims/local_size
	var front := Basis(Vector3.UP,yaw)*Vector3.BACK
	var base := Vector3(center.x,0,center.y)
	# The small townhouse includes a projecting two-metre stoop.
	var offset := (box.get_center().z + local_size.z*.5)*stretch.z
	put(id,base+front*offset,yaw,stretch,style)
	if playable:
		solid(base,Vector3(footprint.x+.2,height,footprint.y+.2),"Building")
	# Perimeter townhouses also project inside the boundary.
	if id==LOW:
		var stair := base+front*stretch.z+front*dims.z*.5+Basis(Vector3.UP,yaw)*Vector3.RIGHT*stretch.x
		var stair_size := Vector3(2*stretch.x,stretch.y,2*stretch.z)
		if abs(sin(yaw))>.5:
			stair_size=Vector3(stair_size.z,stair_size.y,stair_size.x)
		solid(stair,stair_size,"Stoop")


func blocks(s: int) -> void:
	# Two rows per block, divided by a continuous 3 m service lane.
	var west := [MID,LOW,LARGE,MID,LOW,LARGE]
	var east := [LARGE,MID,LOW,LARGE,MID,LOW]
	var depths := [15,15,12,12,12,12]
	var heights := [24,16,30,22,18,33] if s<0 else [31,23,16,27,26,17]
	var centers := [64.5,49.5,24,12,-12,-24]
	for i in 6:
		var z: float = centers[i]
		var width: float = depths[i]-2.0
		var id: String = west[i] if s<0 else east[i]
		building(id,Vector2(16.5*s,z),Vector2(15,width),heights[i],-s*SIDE,"Warm" if i%3==0 else "Ice")
		var outer: String = [LOW,LARGE,MID][(i+s+3)%3]
		building(outer,Vector2(31.5*s,z),Vector2(9,width),[15,33,24][(i+s+3)%3],s*SIDE,"Ice" if i%2 else "Warm")
		for j in 3:
			put("Prop_ACUnit",Vector3(16*s+j*1.6,heights[i]-.24,z+1),0,Vector3(1.6,2,3))
		for y in [3.8,7.2]:
			put("Prop_ACUnit",Vector3(24.18*s,y,z-2),s*SIDE)
		if i%2==0:
			pool(Vector3(25.5*s,3.8,z),BLUE,2.0,6)
		# Side-facing bay windows on blind party walls by the intersections.
		if id!=LARGE:
			var face := 1 if i%2==0 else -1
			for floor_index in range(1,int((heights[i]-1)/3)):
				for bay in [-4,0,4]:
					put("Brick_Window_CurvedDouble",Vector3(16.5*s+bay,3*floor_index,z+face*(width*.5+.09)),0.0 if face>0 else PI,Vector3.ONE,"Warm" if (floor_index+bay)%5==0 else "Stone")


func skyline() -> void:
	section("Perimeter")
	for s in [-1,1]:
		solid(Vector3(48.4*s,0,3),Vector3(.8,14,138),"Edge")
		for i in 9:
			var k: int = (i*5+s+3)%3
			building([MID,LARGE,LOW][k],Vector2(s*56,-58+i*15.3),Vector2(16,15.3),[28,38,19][k]+(i*7)%11,-s*SIDE,"Ice" if i%3 else "Warm",false)
		solid(Vector3(0,0,3+s*69.4),Vector3(99,16,.8),"Edge")
		for i in 6:
			building(LARGE if i%2==0 else MID,Vector2(-40+i*16,3+s*77),Vector2(16,16),21+(i*17+2*s)%19,0.0 if s<0 else PI,"Warm",false)
	section("DistantSkyline")
	for i in 12:
		for s in [-1,1]:
			var h: int = 34+(i*19+5*s)%27
			building(LARGE,Vector2(s*(80+i%3*3),-105+i*19),Vector2(22,18),h,SIDE,"Distant",false)
		building(LARGE,Vector2(-110+i*20,-98),Vector2(19,20),26+(i*13)%26,0,"Distant",false)


func bollard(x: float,z: float,y := 0.0) -> void:
	put("Prop_Bollard",Vector3(x,y,z),0,Vector3.ONE,"Iron")
	solid(Vector3(x,y,z),Vector3(.23,.89,.23),"Post")


func planter(x: float,z: float,y := 0.0) -> void:
	put("Prop_Planter_Single",Vector3(x,y,z))
	solid(Vector3(x,y,z),Vector3(2,.6,2),"Planter")


func lamp(x: float,z: float,s: int,warm: bool,shadow := false) -> void:
	var p := Vector3(x,WALK,z)
	var style := "GlowAmber" if warm else "GlowBlue"
	put("Metal_Column_Small_Bottom",p,0,Vector3(1,1.38,1),"Iron")
	put("Prop_Bollard",p,0,Vector3(1.65,1.18,1.65),"Iron")
	put("Metal_Column_Small_Top",p+Vector3.UP*4.12,0,Vector3(1.6,.085,1.6),"Bronze")
	put("Prop_Bollard",p+Vector3.UP*4.36,0,Vector3(2,.64,2),style)
	for dx in [-.17,.17]:
		for dz in [-.17,.17]:
			put("Metal_Column_Small_Center",p+Vector3(dx,4.35,dz),0,Vector3(.14,.20,.14),"Iron")
	put("Metal_Column_Top",p+Vector3.UP*4.92,0,Vector3(1,.052,1),"Iron")
	put("Prop_Bollard",p+Vector3.UP*5.07,0,Vector3(.9,.26,.9),"Iron")
	solid(p,Vector3(.34,5.3,.34),"Lamp")
	pool(p+Vector3(-s*.45,4.52,0),GOLD if warm else BLUE,10.5,12.0,shadow)


func avenue() -> void:
	section("StreetFurniture")
	for side in [-1,1]:
		for z in [-26,-11,10,26,44,56,70]:
			lamp(6.65*side,z,side,z in [56,26,-11],side==-1 and z in [56,26,-11])
		for z in [58,59.7,61.4,47.5,49.2,28,21,15,8,-9,-14,-21,-28]:
			bollard(side*6.38,z,WALK)
		for z in [52,22,-23]:
			planter(side*5.0,z)
		for z in [36,0,-36]:
			for x in [12,33]:
				lamp(x*side,z+7.0,side,x==33)
				lamp(x*side,z-7.0,side,x==12)
			for dz in [-7,7]:
				bollard(side*7.5,z+dz,WALK)
		for z in [54,18,-18]:
			lamp(36.8*side,z,side,false)
			lamp(45.75*side,z+6,-side,true)
			planter(37.4*side,z+4,WALK)
		lamp(side*7.5,-44,side,true,true)
		lamp(side*19,-43,side,false)
	# Staggered traffic filters leave alternating escape gaps and clear pavements.
	for s in [-1,1]:
		var z := 18 if s<0 else -17
		for i in 4:
			planter(s*(4.9-2.0*i),z)
		for x in [-2.55,5.65]:
			bollard(x*s,z+1.5)
		for i in 3:
			put("Stairs_Rails_Metal_Straight_1",Vector3(s*(4.9-2*i),.6,z))
			solid(Vector3(s*(4.9-2*i),.59,z),Vector3(1.95,1.04,1),"Barrier")
