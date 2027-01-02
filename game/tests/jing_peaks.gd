extends "res://tests/jing_sanctums.gd"
const Summits=preload("res://worlds/jing/peak_sites.gd")
const SKY:=[
	["woods",3,Vector3(-310,154,334),Vector3(0,59,-60),63.,0],
	["pine",3,Vector3(-310,154,334),Vector3(-252,142,-535),24.,0],
	["sunward",3,Vector3(684,405,-128),Vector3(-159,218,-517),29.,0],
	["slope",3,Vector3(481,238,68),Vector3(-246,181,-504),34.,0],
	["ridge",2,Vector3(122,296,430),Vector3(516,213,-745),37.,0],
	["long",1,Vector3(27,316,218),Vector3(-701,183,-896),33.,0],
	["wild",4,Vector3(-10,200,459),Vector3(275,163,-428),43.,0],
	["summits",0,Vector3(90,257,230),Vector3(610,200,-811),33.,0],
	["city",0,Vector3(6,6.9,795),Vector3(-110,208,304),59.,0],
	["quay",0,Vector3(-81,3.2,730),Vector3(-112,245,296),63.,1],
	["roof",0,Vector3(112,78,858),Vector3(-104,236,286),53.,0],
	["up",0,Vector3(-100,20,518),Vector3(-112,343,300),56.,0],
	["horizon",0,Vector3(247,246,1110),Vector3(-105,195,298),49.,1],
	["river",0,Vector3(-31,73,918),Vector3(-89,272,309),54.,2],
	["cliff",0,Vector3(-265,394,522),Vector3(-111,356,275),51.,0],
	["moon",0,Vector3(-38,375,480),Vector3(-112,359,262),52.,2],
	["dusk",0,Vector3(-43,383,510),Vector3(-111,359,263),49.,1],
	["spire",0,Vector3(-113,346.83,328),Vector3(-112,353,304),63.,0],
	["distance",0,Vector3(210,72,500),Vector3(-112,310,300),47.,1],
	["gate",0,Vector3(30,51,643),Vector3(-603,321,-411),39.,0],
]
func locations()->Array:
	var rows:=SKY.duplicate()
	for i in 3:
		var p:Vector3=Summits.THRONES[i]
		var id:String=["sword","herb","stars"][i]
		if i==1:rows.append(["garden",1,p+Vector3(10.,2.24,21.),p+Vector3(26.,2.38,9.),54.,0])
		for a in [
			["",Vector3(173,104,261),Vector3(0,1,1),50.,0 if i!=2 else 1],
			["_mounts",Vector3(-327,-63,463),Vector3(0,-71,0),48.,0],
			["_valley",Vector3(84,-145,435),Vector3(-10,-101,-15),48.,1],
			["_approach",Vector3(1,-13.2,126),Vector3(0,-4.3,71),57.,0],
			["_bridge",Vector3(1,-5.2,65),Vector3(0,3.4,12),58.,0],
			["_court",Vector3(6.,1.85,25.9 if i==2 else 21.7),Vector3(0.,10. if i==2 else 6.,-7.),64.,0],
			["_night",Vector3(41,31,93),Vector3(0,10.,0),55.,2],
			["_light",Vector3(-77,43,123),Vector3(0,7.,0),52.,1],
			["_sun",Vector3(86,17.,152),Vector3(0,13.,0),41.,0],
			["_view",Vector3(-14,10.42,49),Vector3(0,10.,-7.),49.,1],
			["_side",Vector3(-46,15,52),Vector3(0,8.,-10),61.,0],
			["_far",Vector3(55,32,210),Vector3(-5,9,14),42.,3],
		]:
			rows.append([id+a[0],i,p+a[1],p+a[2],a[3],a[4]])
	return rows

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var old:="before" in args
	var folder:="before" if old else ("after" if world.photo else "base")
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_peaks/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(d)
	for row in locations():
		if "pick" in args and row[0] not in args:continue
		if old and row[0] in ["garden","sunward","slope","distance","spire","cliff","dusk","moon"]: continue
		if old and "_" in row[0] and not row[0].ends_with("_mounts") and not row[0].ends_with("_valley"):continue
		var prior:=faults
		await shoot(folder,row)
		if faults!=prior:continue
		for i in 12:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		print("Captured ",row[0])
	world.queue_free()
	for i in 28:await process_frame
	print("PEAKS ",faults," failures")
	quit(int(faults>0))
