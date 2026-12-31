extends "res://tests/ch01_districts.gd"
## --resolution 1600x900 --fixed-fps 60 -s res://tests/ch01_type.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
const D=preload("res://scripts/relay_district.gd")
const Line=preload("res://scripts/relay_transit.gd")
var dest:String
var labels:Array[Node]
var surveyed:={}
var inspected:={}
var panels:=0

func snap(id:String):
	for j in 8:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dest+id+".png")==OK,"PHOTO "+id)

func survey():
	await process_frame
	labels=root.find_children("*","Label3D",true,false)
	for n:Label3D in labels:
		if n.text.is_empty() or not n.is_visible_in_tree():continue
		if not game.targs.has("baseline") and n.billboard==BaseMaterial3D.BILLBOARD_DISABLED:
			if n.text.begins_with("LINE 3  "):
				panels+=1
				if n.get_aabb().size.x>2.73 or n.horizontal_alignment!=HORIZONTAL_ALIGNMENT_CENTER:
					check(false,"Line board overflow: "+n.text)
			if not inspected.has(n.get_instance_id()):
				inspected[n.get_instance_id()]=true
				if "<" in n.text or ">" in n.text:
					check(false,"Unexpected angle bracket on a physical sign: "+n.text)
				if not n.has_meta(&"type_pages") or n.get_meta(&"type_pages").is_empty():
					check(false,"Missing glyph material: "+n.text)
		var title:=n.text.left(20).replace("\n"," ")
		if surveyed.has(title):continue
		surveyed[title]=1
		print("AT ",title," ",st.to_local(n.global_position)," w=",n.get_aabb().size.x," n=",st.global_basis.inverse()*n.global_basis.z)

func detail(id:String,word:String,offset:Vector3,distance:float,source:Node=null):
	var best:Label3D
	var near:=1e9
	for n:Label3D in labels:
		if not n.text.begins_with(word) or not n.is_visible_in_tree():continue
		if source and not source.is_ancestor_of(n):continue
		var d:float=p.global_position.distance_to(n.global_position)
		if d<near:best=n;near=d
	if not best:
		check(false,"Missing subject "+word)
		return
	var centre:=best.to_global(offset)
	if id=="countdown":centre=st.to_global(Vector3(30.075,-33.50,422.98))
	if id=="pub":centre=st.to_global(Vector3(-59.28,-200.05,150.))
	var camera:=centre+best.global_basis*Vector3(distance*.19,-distance*.067,distance)
	await shoot(id,st.to_local(camera),st.to_local(centre),42.)

func tour():
	var series:="lettering/final" if game.targs.has("lettering") else "type"
	dest=ProjectSettings.globalize_path("res://../qa/evidence/"+series+"/station/"+("before/" if game.targs.has("baseline") else "after/"))
	DirAccess.make_dir_recursive_absolute(dest)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await survey()
	await shoot("dock",Vector3(9,-145,279),Vector3(0,-139,222),43.)
	await shoot("hall",Vector3(-11,-192,273),Vector3(0,-187.65,222.5),46.)
	await shoot("port",Vector3(-119,-143,386),Vector3(-148.1,-140,395),42.)
	await detail("exit","EXIT",Vector3.ZERO,2.6,ch.vessel)
	await detail("caution","RELEASE",Vector3(0,-.06,0),.276,ch.vessel)
	await shoot("bridge",st.to_local(ch.vessel.to_global(Vector3(.62,5.56,-30.14))),st.to_local(ch.vessel.to_global(Vector3(.03,5.11,-33.46))),57.)
	await place_on(st,Vector3(-42.,-205.,148.))
	await survey()
	if game.targs.has("baseline"):
		await detail("pub","LAST LIGHT",Vector3.ZERO,4.)
	else:
		var brass:=st.find_child("BackBarLetteringNorth",true,false) as MeshInstance3D
		check(brass!=null and brass.is_visible_in_tree() and brass.mesh!=null,"Raised brass script")
		check(st.find_child("RoseGlass",true,false)!=null,"Bent neon marquee")
		# Retain the previous label camera in metres, independent of how
		# the text mesh is scaled to fit the teak panel.
		await shoot("pub",Vector3(-55.28,-200.318,149.24),Vector3(-59.28,-200.05,150.),42.)
		await shoot("cantina",Vector3(-17.4,-198.1,162.8),Vector3(-27.65,-196.6,162.),42.)
		await shoot("curios",Vector3(39.2,-203.,137.8),Vector3(45.25,-200.2,140.),38.)
		await shoot("noodles",Vector3(39.2,-202.1,152.7),Vector3(45.25,-200.2,155.),38.)
		await shoot("spares",Vector3(39.2,-202.1,167.7),Vector3(45.25,-200.2,170.),38.)
		await shoot("charts",Vector3(39.2,-202.1,182.7),Vector3(45.25,-200.2,185.),38.)
		await shoot("customs",Vector3(19.2,-202.6,208.),Vector3(24.,-199.8,197.2),41.)
		if game.targs.has("lettering"):
			await shoot("wing",Vector3(-31.8,-202.83,128.5),Vector3(-32.5,-201.56,118.),43.)
	await shoot("folio",Vector3(-44.95,-203.644,145.711),Vector3(-45.243,-204.147,145.486),48.)
	await shoot("poster",Vector3(-45.78,-202.47,143.374),Vector3(-46.21,-201.68,136.974),52.)
	await detail("arrivals","ARRIVALS",Vector3(5.61,-1.65,0),11.)
	await detail("depart","DEPARTURES",Vector3(3.,0,0),5.7)
	await place_on(st,Vector3(109.,-205.,198.))
	await shoot("atrium",Vector3(110.4,-201.6,196.18),Vector3(109.,-199.75,191.6),40.)
	await shoot("plaque",Vector3(124.78,-203.54,131.29),Vector3(124.,-203.32,129.41),46.)
	await shoot("transfer",Vector3(60.4,-201.87,198.),Vector3(63.8,-201.34,199.),47.)
	var station:=D.street(Line.STOPS[1],430.)
	var ad:=Vector3(4.5,Line.DECK+1.85,-Line.TRACK-1.62-4.4+.42)
	await place_on(st,station*Vector3(ad.x,Line.DECK,ad.z+2.7))
	await survey()
	await shoot("platform",station*(ad+Vector3(-.28,-.09,3.56)),station*ad,39.)
	await detail("countdown","LINE 3 ",Vector3.ZERO,3.13)
	var d:Dictionary=street.landmarks[3]
	var tr:Transform3D=d.frame
	await visit(d,Vector3(B.ENTRY,0.,-.8))
	await survey()
	await shoot("address",tr*Vector3(-2.94,1.73,1.963),tr*Vector3(-3.5,1.95,.18),39.)
	await shoot("lift",tr*Vector3(B.ENTRY+.55,2.63,-2.92),tr*Vector3(B.ENTRY,3.06,-5.455),40.)
	await shoot("storeys",tr*Vector3(5.79,1.64,2.13),tr*Vector3(6.21,1.8,.36),47.)
	if not game.targs.has("baseline"):
		await shoot("stair",tr*Vector3(4.01,1.72,-1.78),tr*Vector3(4.24,1.66,-.17),46.)
	if game.targs.has("decks"):
		for deck in 7:
			var hub:Dictionary=street.hubs[deck]
			await visit(hub,Vector3(B.ENTRY,0.,2.19))
			await survey()
			var face:Transform3D=hub.frame
			await shoot("deck"+str(deck),face*Vector3(-2.27,2.12,3.88),face*Vector3(-3.5,1.98,.18),37.)
			var unit:Dictionary=room()
			if unit.has("kit") and deck in [0,3]:
				var desk:Vector3=unit.kit.desk
				await shoot("desk"+str(deck),face*(desk+Vector3(-.41,-.34,1.292)),face*(desk+Vector3(-.29,-.495,.579)),40.)
	print("Surveyed different legends ",surveyed.size())
	if not game.targs.has("baseline"):
		print("Inspected ",inspected.size()," physical labels, checked ",panels," train board samples")
		check(inspected.size()>150 and panels>0,"Material coverage")
