extends "res://tests/jing_azure.gd"
## Metres relative to the original temple plaza, the ravine, and the river.
const FLY:=Vector3(-84,12,630)
const ORDER:=[
	["court",Vector3(2,4.82,9.85),Vector3(0,5.29,0),34.,0],
	["dawn",Vector3(-2,3.26,8.2),Vector3(0,5.1,0),41.,3],
	["moon",Vector3(.8,4.67,9.18),Vector3(0,5.29,0),37.,2],
	["watch",Vector3(-1.8,5.05,8.44),Vector3(0,5.18,0),40.,1],
	["guard",Vector3(1.03,6.71,2.44),Vector3(0,6.51,0),31.,0],
	["wing",Vector3(-.56,6.3,1.22),Vector3(-.16,6.54,0),35.,0],
	["edge",Vector3(-.55,4.69,1.24),Vector3(0,4.53,0),44.,0],
	["glint",Vector3(.46,3.11,2.39),Vector3(0,3.45,0),47.,2],
	["tang",Vector3(-.68,7.75,1.84),Vector3(0,7.24,0),40.,0],
	["reverse",Vector3(2.1,5.7,-8.95),Vector3(0,5.3,0),38.,0],
	["vow",Vector3(.44,1.78,5.6),Vector3(0,4.82,0),62.,0],
	["shrine",Vector3(6,1.85,21.7),Vector3(0,6.,-7.),58.,0],
	["procession",Vector3(1.,2.2,49.),Vector3(0,7.,5.),43.,0],
	["bronze",Vector3(20,10.4,44),Vector3(15,10.7,28),56.,0],
	["pedestal",Vector3(18,1.72,31.5),Vector3(15,.98,28),52.,0],
	["portico",Vector3(-3,-12.21,137.),Vector3(0,-9,115),39.,0],
	["warden",Vector3(-6,-7,126.),Vector3(-10.7,-7.4,115.),45.,1],
	["pillars",Vector3(-9,-5.68,118.),Vector3(-10.7,-5.67,115.),41.,0],
	["rise",Vector3(-6,19.,-36),Vector3(-20,63,-91),49.,0],
	["crown",Vector3(-10,80,-69),Vector3(-20,79,-91),34.,0],
	["west",Vector3(-118,49,47),Vector3(-90,50,-7),51.,0],
	["east",Vector3(96,36,18),Vector3(92,32,-27),49.,1],
	["trinity",Vector3(51.,51.,235.),Vector3(0,43,-21),39.,0],
	["vista",Vector3(-41.,49.,237.),Vector3(0,43,-21),39.,1],
	["peaks",Vector3(46.,12.,168.),Vector3(0,33,-24),46.,2],
]
const PASS:=[
	["seal",Vector3(680,138,403),Vector3(714,149,227),49.,0],
	["lock",Vector3(699,173,282),Vector3(714,173,227),41.,0],
	["fret",Vector3(696,168,250),Vector3(700,175,227),41.,0],
	["spine",Vector3(724,122,245),Vector3(714,119,227),51.,0],
	["oath",Vector3(710,86,253),Vector3(714,126,227),75.,0],
	["gold",Vector3(753,133,350),Vector3(714,153,227),58.,1],
	["dark",Vector3(704,128,331),Vector3(714,150,227),66.,2],
	["silk",Vector3(707,194,252),Vector3(714,194,227),52.,0],
	["host",Vector3(666,114,315),Vector3(715,114,224),66.,0],
	["avenue",Vector3(714,87,277),Vector3(714,109,216),63.,0],
]
const MOUNT:=[
	["ride",Vector3(3.95,3.12,.84),Vector3(0,-.07,-.23),38.,0],
	["ride_guard",Vector3(.68,.96,1.30),Vector3(0,0,.97),36.,0],
	["ride_tip",Vector3(.67,.75,-1.84),Vector3(0,-.04,-1.12),43.,0],
	["ride_dusk",Vector3(-4.8,1.81,.63),Vector3(0,-.07,-.23),36.,1],
	["ride_night",Vector3(4.61,1.95,1.32),Vector3(0,-.07,-.23),36.,2],
	["trail",Vector3(4.,3.35,4.2),Vector3(0,0,.65),49.,0],
	["trail_night",Vector3(6.,2.9,3.3),Vector3(0,0,2.),55.,2],
]
var fly_point:=Vector3.ZERO
func plates()->Array:
	var list:=[]
	for group in [MOUNT,PASS,ORDER]:
		for row:Array in group:
			var offset:Vector3=FLY if group==MOUNT else (Summits.THRONES[0] if group==ORDER else Vector3.ZERO)
			list.append([row[0],2 if group==PASS else 0,row[1]+offset,row[2]+offset,row[3],row[4]])
	return list

func pose(row:Array)->void:
	world.mounts.effects.reset()
	if row[0].begins_with("ride") or row[0].begins_with("trail"):
		fly_point=camera.position-row[2]+FLY
		if row[0].begins_with("trail"):
			for i in 34:
				world.mounts.effects.flight(Transform3D(Basis.IDENTITY,fly_point+Vector3.BACK*(33-i)*.72),21.6,i/30.,1./30.)
		else:
			world.mounts.effects.flight(Transform3D(Basis.IDENTITY,fly_point),0.,1.,1./30.)

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var folder:="before" if "before" in args else ("after" if world.photo else "base")
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_blades/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(d)
	var saved:=0
	for row in plates():
		if "pick" in args and not row[0] in args:continue
		var prev:=faults
		await shoot(folder,row)
		if prev!=faults:continue
		pose(row)
		for i in 12:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		saved+=1
	world.queue_free()
	for i in 22:await process_frame
	print("JIAN ",saved," stills, ",faults," failures")
	quit(int(faults>0 or saved==0))
