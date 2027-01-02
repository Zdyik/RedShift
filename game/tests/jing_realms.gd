extends "res://tests/jing_azure.gd"
## Fixed zoom survey. All sites share the same continuous atlas and lighting.
const PRIOR:=[
	["bronze",0,Vector3(-20,350,296),Vector3(-25,348.4,294),46.,0],
	["links",0,Vector3(12,355,276),Vector3(4,353.5,267.3),40.,0],
	["anchor",0,Vector3(-23,352,302),Vector3(-31.5,348.6,300.4),49.,0],
	["bell",0,Vector3(-6,352,286),Vector3(-9.5,347,280),48.,1],
	["span",0,Vector3(68,361,312),Vector3(4,357,267),43.,0],
	["highchain",0,Vector3(-25,410,218),Vector3(-28,407,193),48.,0],
	["nightchain",0,Vector3(-128,409,277),Vector3(-176,418,191),40.,2],
	["source",0,Vector3(-92.3,347.9,323.5),Vector3(-99,345.24,326.4),40.,0],
	["lip",0,Vector3(-84.3,338,325.7),Vector3(-95,340,331),55.,0],
	["ribbon",0,Vector3(-72,293,371),Vector3(-89,304,340),53.,0],
	["plume",0,Vector3(-112,216,378),Vector3(-79,245,351),58.,0],
	["pair",0,Vector3(-143,275,496),Vector3(-112,311,312),48.,0],
	["falls",0,Vector3(-181,424,230),Vector3(-114,407,201),56.,0],
	["afterglow",0,Vector3(-150,272,409),Vector3(-98,319,327),47.,1],
	["moonfall",0,Vector3(-180,322,412),Vector3(-124,301,332),47.,2],
	["springs",1,Vector3(849,262,-527),Vector3(790,212,-747),46.,0],
	["blossom",1,Vector3(867,244,-703),Vector3(894,231,-714),58.,0],
	["ridges",3,Vector3(122,296,430),Vector3(516,213,-745),37.,0],
	["basin",3,Vector3(684,405,-128),Vector3(-159,218,-517),29.,0],
	["scarp",3,Vector3(481,238,68),Vector3(-246,181,-504),34.,0],
	["sunset",3,Vector3(122,296,430),Vector3(516,213,-745),37.,1],
	["groves",3,Vector3(-310,205,334),Vector3(0,148,-60),32.,0],
	["pass",4,Vector3(-10,200,459),Vector3(275,163,-428),43.,0],
	["isles",0,Vector3(-282,316,422),Vector3(-118,339,285),39.,0],
	["view",0,Vector3(-139,71,526),Vector3(185,242,604),65.,0],
	["sword",0,Vector3(-136,180,33),Vector3(-811,252,-742),25.,0],
	["herb",1,Vector3(212,150,-29),Vector3(787,169,-739),27.,0],
	["stars",2,Vector3(-32,229,62),Vector3(-515,255,-748),26.,0],
]
const CENTRES:=Summits.VALES
const VISITS:=[
	["orchid",0,Vector3(2.1,2.73,13.4),Vector3(0,4,-1),52.,3],
	["petals",0,Vector3(-6,4.1,-15),Vector3(-7,4.4,1),51.,1],
	["bough",0,Vector3(3,6.52,17.1),Vector3(-9,7.3,9),48.,0],
	["calcium",1,Vector3(5.66,1.76,19.62),Vector3(1,1.45,12),41.,0],
	["silver",1,Vector3(9,10,27),Vector3(0,2,1),44.,3],
	["birdbath",1,Vector3(4.8,9,-12),Vector3(-2,2,11),44.,0],
	["lunar",2,Vector3(2.4,13,48),Vector3(0,23,-9),46.,2],
	["glory",2,Vector3(26,22,69),Vector3(0,20,-4),43.,1],
	["portal",0,Vector3(30,28,154),Vector3(0,22,0),43.,0],
	["gate",0,Vector3(-37,11,87),Vector3(1,21,-3),52.,3],
	["cavern",0,Vector3(-7,3,25),Vector3(4,8,-6),61.,0],
	["peach",0,Vector3(15,4,13),Vector3(2,5,-4),62.,0],
	["vault",0,Vector3(1,4,6),Vector3(1,29,4),73.,0],
	["hollow",0,Vector3(-12,6,-38),Vector3(1,11,2),54.,1],
	["vesper",0,Vector3(26,21,93),Vector3(1,15,1),51.,2],
	["archside",0,Vector3(104,28,82),Vector3(-4,13,-6),55.,0],
	["pools",1,Vector3(22,24,44),Vector3(-2,2,-2),47.,0],
	["rim",1,Vector3(-14,5,28),Vector3(3,3,1),54.,0],
	["terraces",1,Vector3(-24,24,-21),Vector3(3,0,1),54.,0],
	["surface",1,Vector3(3,3.3,13),Vector3(1,2,0),60.,0],
	["jade",1,Vector3(1,43,10),Vector3(0,2,1),55.,0],
	["opal",1,Vector3(27,12,19),Vector3(-5,3,-4),54.,1],
	["lotus",1,Vector3(-9,7,31),Vector3(0,3,-4),49.,2],
	["cloudlake",1,Vector3(-64,6,86),Vector3(0,0,0),43.,0],
	["orbit",2,Vector3(14,20,106),Vector3(0,19,0),47.,0],
	["meridian",2,Vector3(-23,5,52),Vector3(0,17,-5),53.,1],
	["eclipse",2,Vector3(17,7,56),Vector3(0,18,-5),52.,2],
	["starlight",2,Vector3(1,2.1,16),Vector3(0,12,-6),74.,2],
	["dial",2,Vector3(-8,6,21),Vector3(1,8,-5),52.,0],
	["tide",2,Vector3(46,31,-37),Vector3(0,11,2),55.,3],
	["zenith",2,Vector3(-7,49,16),Vector3(0,4,-4),60.,2],
	["veil",2,Vector3(80,-22,127),Vector3(0,13,0),43.,1],
]
func plates()->Array:
	var rows:=PRIOR.duplicate()
	for spec in VISITS:
		var row:Array=spec.duplicate()
		var o:Vector3=Summits.THRONES[row[1]]+CENTRES[row[1]]
		row[2]+=o
		row[3]+=o
		rows.append(row)
	return rows

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var benchmark:="bench" in args
	var folder:="before" if "before" in args else ("after" if world.photo else "base")
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_realms/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(d)
	var saved:=0
	for row in plates():
		if "pick" in args and row[0] not in args:continue
		var prev:=faults
		await shoot(folder,row)
		if prev!=faults:continue
		if benchmark:
			var times:=PackedFloat64Array()
			for i in 150:
				await RenderingServer.frame_post_draw
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			times.sort()
			print("GPU 150 frames ",row[0]," median/p90/p99 ms ",snappedf(times[74],.01)," / ",snappedf(times[134],.01)," / ",snappedf(times[148],.01))
			if not camera.current or times[74]<=0.:faults+=1
			saved+=1
			continue
		for i in 10:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		saved+=1
	world.queue_free()
	for i in 28:await process_frame
	print("REALMS ",saved,(" measured, " if benchmark else " captured, "),faults," failures")
	quit(int(faults>0 or saved==0))
