extends "res://shared/scripts/sector.gd"
# Triage before theatre before quarantine. Order is printed at Security.
const PINS := {"Ward":"4","Theatre":"17","Isolation":"6"}
var digits := ""
var screen: Label3D
var keys := []

func build():
	shell(["04    PATIENTS","01    RECEPTION","05    STORES","02    THEATRE","06    ISOLATION","03    SECURITY"])
	# Reception, queue and records window
	prop("metal_desk",Vector3(1.34,0,21.6),Vector3(.82,.85,.66),PI/2)
	for x in [6,8.5,11]:
		prop("metal_desk",Vector3(x,0,13),Vector3(2.5,1.04,1.04),PI)
		prop("filing_cabinet",Vector3(x,0,9),Vector3(1,1.45,.64))
		prop("crt_monitor",Vector3(x-.57,1.04,13),Vector3(.62,.54,.52),PI)
		prop("folding_chair",Vector3(x-.2,0,11.38),Vector3(.56,1,.6),PI-.18)
	for i in 6:
		prop("folding_chair",Vector3(5+i*1.17,0,20.6),Vector3(.61,.96,.58),PI)
	for z in [12,14,18,20]:
		prop("metal_locker",Vector3(17,0,z),Vector3(1.1,2.1,.64),-PI/2)
	signboard(8.5,8.17,"ST. ORISON    /    NIGHT ADMISSIONS\nRecords transfer suspended")
	signboard(14,23.82,"04   Ward    /    02   Theatre    /    06   Isolation",PI)
	# Patient bays separated by privacy screens
	for x in [-5.3,-9.6,-15.4]:
		for z in [10.5,21.5]:
			bed(x,z,0.0 if z<16 else PI)
			prop("metal_desk",Vector3(x+1.23,0,z),Vector3(.8,.83,.68))
			if x!=-15.4: prop("medkit",Vector3(x+1.23,.83,z),Vector3(.41,.24,.28))
		for z in [10.8,21.2]:
			block(Vector3(x-1.6,1.09,z),Vector3(.085,2.18,4.35),"637f7c",true)
			block(Vector3(x-1.6,2.23,z),Vector3(.115,.1,4.5),"283637")
	evidence("Ward",Vector3(-14.17,.83,10.5),"ffbe66","01   /   ADMISSION     •     Ward 04\nPatient H. Vale     /     Tag  4")
	# Sterile supplies
	for x in [-5.3,-9.4,-15.3]:
		for z in [-5,-2.8,3.8,6]:
			prop("metal_shelf",Vector3(x,0,z),Vector3(2.17,2.24,.71),PI/2)
	for x in [-6.5,-8,-14.9]:
		prop("wooden_crate",Vector3(x,0,1.53),Vector3(1.1,1,1.12),.12)
	prop("surgery_scrubsink",Vector3(-17.54,0,-1),Vector3(2,1.18,.58),PI/2)
	# Two operating bays and wash station
	for x in [7,15]:
		prop("surgery_optable",Vector3(x,0,0),Vector3(1,1.08,2.23))
		prop("surgery_lamp",Vector3(x,2.29,0),Vector3(1.45,1.21,.97),0,false)
		prop("surgery_mayo",Vector3(x+1.2,0,.62),Vector3(.73,.95,.5))
		prop("surgery_tray",Vector3(x+1.42,.95,.62),Vector3(.19,.048,.29))
		prop("surgery_scrubsink",Vector3(x,0,-7.42),Vector3(2,1.18,.58))
		prop("propane_tank",Vector3(x-1.1,0,-1.23),Vector3(.44,1.07,.44))
		lamp(x,-2.1,Color("d4f5ff"),2.6)
	for x in [4.1,5.4,6.7,8,9.3]:
		prop("metal_locker",Vector3(x,0,7.44),Vector3(1.2,2.05,.72),PI)
	desk(15.6,5.6,PI)
	evidence("Theatre",Vector3(16,.87,5.6),"ffbe66","02   /   SURGERY     •     Theatre 02\nTransfer H. Vale     /     Tag  17")
	# Isolation has a dirty viewing port, an empty bed and a barricade
	for x in [-6.8,-10.8,-15.4]:
		bed(x,-21.5,.18)
		prop("surgery_mayo",Vector3(x+1.1,0,-21.4),Vector3(.73,.95,.5))
		prop("metal_locker",Vector3(x,0,-8.56),Vector3(1.19,2.03,.7),PI)
		block(Vector3(x,1.6,-18.5),Vector3(2.55,3.2,.12),"60868075",true)
		block(Vector3(x,.66,-18.5),Vector3(2.56,1.32,.16),deck)
		block(Vector3(x,2.94,-18.5),Vector3(2.56,.52,.16),"263331")
	prop("surgery_bed",Vector3(-8.1,0,-13.6),Vector3(1.05,1.28,2.2),1.2)
	evidence("Isolation",Vector3(-14.3,.95,-21.4),"ffbe66","03   /   QUARANTINE     •     Isolation 06\nNo discharge on record     /     Tag  6")
	# Security console
	for x in [5,8,11]:
		desk(x,-12,PI)
	for z in [-21,-19,-17,-15,-13,-11]:
		prop("server_rack",Vector3(17,0,z),Vector3(1.05,2.28,.97),-PI/2)
	signboard(8,-23.82,"TRANSFER LOCK    /    ENTER TAGS IN ORDER\n01 Admission   +   02 Surgery   +   03 Quarantine")
	dress_ward()
	keypad()
	lamp(8,-21.9,Color("ffb682"),2.7)
	for z in [-11,5,20]:
		bed(-1.35,z,.12)
		prop("security_camera",Vector3(1.86,2.87,z),Vector3(.36,.38,.43),-.62,false)
	for z in [-20,-5,9]:
		for i in 8:
			block(Vector3(.8*sin(i*2.7),.003+i*.001,z+i*.27),Vector3(.21,.003,.31),"b9b69e",false,i*.63)

func dress_ward():
	# Follow the amber transfer line. Only the security end has two stripes.
	for s in [-1,1]:
		for z in [-20,-12,-4,4,12,20]:
			block(Vector3(s*1.72,.003,z),Vector3(.044,.005,7.89),"947f4a")
			if z==-20: block(Vector3(s*1.61,.003,z),Vector3(.035,.005,7.89),"947f4a")
			var facing: float = -s*PI/2.
			block(Vector3(s*2.048,2.13,z),Vector3(.042,1.01,.76),"41483f")
			block(Vector3(s*2.019,2.13,z),Vector3(.016,.91,.67),"b1ad8c")
			var text := "  +  " if z==-12 else "ST. O" if z==20 else "%02d"%int((24-z)/4.)
			lettering(Vector3(s*2.,2.25,z),text,facing,4.7,"273338")
			for i in 4:
				block(Vector3(s*2.004,2.-i*.054,z),Vector3(.009,.013,.43 if i<3 else .22),"38443c")
	for z in [-19,-10,5,12]:
		block(Vector3(1.46,3.28,z),Vector3(.115,.13,7.8),"50554c")
		block(Vector3(1.2,3.3,z),Vector3(.08,.084,7.8),"494941")
	for x in [-5.3,-9.6,-15.4]:
		for z in [10.5,21.5]:
			var s := 1 if z<16 else -1
			block(Vector3(x,.75,z-.67*s),Vector3(.71,.12,.34),"bfbca5")
			block(Vector3(x,.735,z+.22*s),Vector3(.89,.095,1.12),"536964")
			block(Vector3(x-.44,.61,z+.22*s),Vector3(.038,.29,1.12),"536964")
			block(Vector3(x,1.68,8.17 if z<16 else 23.83),Vector3(1.16,.22,.07),"849087")
	for x in [7,15]:
		block(Vector3(x,2.354,.08),Vector3(.62,.03,.38),"+c1e4df")
		prop("surgery_mayo",Vector3(x-1.6,0,1.21),Vector3(.71,.95,.46),-.27)
		prop("medkit",Vector3(x-1.6,.95,1.21),Vector3(.41,.24,.28),-.27)
		prop("crt_monitor",Vector3(x+1.09,.95,.61),Vector3(.44,.4,.36),-.32)
		prop("folding_chair",Vector3(x-1.66,0,-.2),Vector3(.55,.93,.56),1.2)
	for x in [4.5,9.5,11]:
		prop("filing_cabinet",Vector3(x,0,-7.42),Vector3(1.35,1.8,.69))
	for z in [-4.6,-2.5,1.72,4.8]:
		block(Vector3(10.98,1.23,z),Vector3(.055,2.46,1.62),"4b6664",true)
		block(Vector3(10.98,2.54,z),Vector3(.1,.11,1.67),"283637")
	signboard(8.7,-7.8,"THEATRE   /   02     •     STERILE ZONE")
	for z in [11.4,-5.7,-20.4]:
		prop("surgery_mayo",Vector3(1.58,0,z),Vector3(.72,.93,.51),.31)
		prop("surgery_tray",Vector3(1.58,.93,z),Vector3(.4,.075,.29),.31)

func bed(x: float,z: float,angle: float):
	prop("surgery_bed",Vector3(x,0,z),Vector3(.99,1.2,2.1),angle)

func signboard(x: float,z: float,words: String,angle := 0.0):
	block(Vector3(x,2.52,z),Vector3(4.4,.78,.08),"183130")
	lettering(Vector3(x,2.52,z+.05*cos(angle)),words,angle,2.65)

func keypad():
	block(Vector3(8,1.21,-23.73),Vector3(1.53,1.76,.18),"253034",true)
	prop("lock",Vector3(9.03,1.09,-23.8),Vector3(.37,.56,.14))
	screen = lettering(Vector3(8,1.91,-23.6),"—    —    —    —",0,3.95,"8ffad7")
	for i in 12:
		var digit: String = "123456789C0>"[i]
		var at := Vector3(8+(i%3-1)*.383,1.57-floorf(i/3.0)*.318,-23.56)
		block(at,Vector3(.33,.264,.098),"56696b" if i<9 else "685549")
		lettering(at+Vector3.BACK*.056,digit,0,3.66)
		var a = station("Key"+str(i),at,Vector3(.36,.29,.12),"Clear" if digit=="C" else "Confirm" if digit==">" else "Enter  "+digit)
		keys.append(a)
		a.requested.connect(press.bind(digit))

func press(digit: String):
	if cleared: return
	feedback_at(Vector3(8,1.4,-23.53))
	if collected.size()!=3:
		notify("Three matching patient files required")
		return
	if digit=="C": digits = ""
	elif digit==">":
		if digits==PINS.Ward+PINS.Theatre+PINS.Isolation:
			for a in keys: a.enabled = false
			unlock()
		else:
			digits = ""
			notify("Rejected    /    Use the tags in transfer order")
	elif digits.length()<4: digits += digit
	if screen: screen.text = "OPEN" if cleared else digits.rpad(4,"_")
	refresh_hud()

func objective() -> String:
	if cleared: return "02    /    Transfer released    •    North elevator"
	var missing := PackedStringArray()
	for id in PINS:
		if not collected.has(id): missing.append(id)
	return "02    /    Patient files   %d / 3     •     "%collected.size()+("   ·   ".join(missing) if missing else "Security    /    Enter tags in order, then >")
