extends "res://tests/ch01_districts.gd"
const OUT_DIR:="res://../qa/evidence/scale/"
func snap(id:String):
	for j in 6:await RenderingServer.frame_post_draw
	var file:=ProjectSettings.globalize_path(OUT_DIR+id+".jpg")
	check(root.get_texture().get_image().save_jpg(file,.956)==OK,"PHOTO "+id)

func tour():
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	for deck in range(2,7):
		var d:Dictionary=street.landmarks[deck]
		var tr:Transform3D=d.frame
		await visit(d,Vector3(0.,0.,38.))
		await shoot("tower"+str(deck),tr*Vector3(30.,5.,75.),tr*Vector3(0.,d.n*1.4,0.),79.)
		if deck==3:
			await shoot("portico",tr*Vector3(-12.,2.,14.),tr*Vector3(-27.,9.,1.),74.)
			await shoot("avenue",tr*Vector3(-5.,1.76,38.),tr*Vector3(48.,8.,29.),73.)
		if deck==6:
			await visit(d,Vector3(-26.,d.n*H,-10.))
			await shoot("crown",tr*Vector3(-23.,d.n*H+10.,-15.),tr*Vector3(0.,d.n*H+8.,-18.),67.)
		var a:Transform3D=blocks._plate(d,0).rooms[8][0]
		await visit(d,a*Vector3(0,0,2.1))
		await shoot("exhibit"+str(deck),tr*a*Vector3(-2.36,1.68,3.08),tr*a*Vector3(.24,1.37,-.44),72.)
		if deck==2:check(not st.city.street.rain.visible,"Sheltered gallery")
	var home:Dictionary=street.landmarks[3]
	var shell=blocks._plate(home,0)
	await visit(home,Vector3(-4.,0,-12.73))
	await shoot("gallery",home.frame*Vector3(1.,1.74,-12.71),home.frame*Vector3(19.,1.57,-13.94),73.)
	var seen:={}
	for j in shell.rooms.size():
		var kind:int=blocks._suite_kind(home,0,j)
		if j<=8 or seen.has(kind):continue
		seen[kind]=true
		var t:Transform3D=shell.rooms[j][0]
		var tr:Transform3D=home.frame*t
		print("SUITE ",j," ",kind," ",t.origin)
		await visit(home,t*Vector3(0,0,2.1))
		await shoot("room"+str(kind),tr*Vector3(-1.127 if kind==4 else -2.86,1.58,3.17),tr*Vector3(.42,1.24,-.76),72.)
	var skyline_plot:Dictionary
	for plot in blocks.plots:
		if plot.deck==3 and plot.z==882. and plot.x>0. and plot.x<40.:
			skyline_plot=plot
			break
	await visit(skyline_plot,Vector3(1.,0.,17.))
	var view:Transform3D=skyline_plot.frame
	await shoot("highstreet",view*Vector3(-4.,1.79,29.),view*Vector3(-43.,7.11,2.),69.)
	await shoot("blocks",view*Vector3(-3.,47.,32.),view*Vector3(-68.,34.,5.),71.)
	var profiles_seen:={}
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z<720. or plot.z>1124. or absf(plot.x)>550. or profiles_seen.has(plot.style):continue
		profiles_seen[plot.style]=true
		var tr:Transform3D=plot.frame
		await visit(plot,Vector3(0.,0.,12.))
		await shoot("block"+str(plot.style),tr*Vector3(-9.,2.07,12.9),tr*Vector3(11.,5.64,0.),74.)
		if plot.style in [0,2]:
			await visit(plot,Vector3(0.,H*plot.n,-5.))
			await shoot("roof"+str(plot.style),tr*Vector3(17.,H*plot.n+10.7,11.),tr*Vector3(0,H*plot.n+5.,-16.),68.)
	check(profiles_seen.size()==6,"Six large-building treatments")
	var h:Dictionary=street.hubs[3]
	await visit(h,Vector3(B.ENTRY,0.,2.2))
	await shoot("street",h.frame*Vector3(-14.,1.8,13.),h.frame*Vector3(19.,5.,.3),73.)
	await visit(h,Vector3(-4.,0.,-12.65))
	await shoot("link",h.frame*Vector3(-3.71,1.69,-7.59),h.frame*Vector3(-4.,1.42,-16.),75.)
	var second:Dictionary
	for d in blocks.plots:
		if d.deck==4 and d.z==1416. and d.x==0.:second=d
	await visit(second,Vector3(0.,0.,17.))
	await shoot("skyline",second.frame*Vector3(-6.,9.,36.),second.frame*Vector3(54.,21.,0.),82.)
	await visit(second,Vector3(0.,0.,-23.))
	await shoot("spine",second.frame*Vector3(.33,1.65,-13.42),second.frame*Vector3(0.,1.42,-32.),71.)

func routes():
	var sizes:={}
	var counts:={}
	var templates:={}
	var extra:=0
	var added:=0
	var previously:=0.
	var now:=0.
	var old_dims:=[104.,80.,165.,99.,108.,165.,128.,154.,120.]
	var bad:=0
	for d in blocks.plots:
		var a:float=d.size.x*d.size.y
		if d.z<1200.:
			var old:float=old_dims[d.theme] if d.style<0 else 15.2*11.4
			previously+=old
			if a<=old:bad+=1
		else:added+=1
		now+=a
		sizes[d.size]=sizes.get(d.size,0)+1
		if d.style<0:continue
		var base=blocks._plate(d,0)
		templates[base]=true
		if d.link>=0:templates[blocks._plate(d,d.link)]=true
		extra+=base.rooms.size()*d.n
		counts[d.deck]=counts.get(d.deck,0)+d.n
	print("CENSUS ",sizes," floors ",counts," new rooms ",extra," total m2 ",now," previously ",previously)
	check(added==482 and blocks.plots.size()-added==9639 and bad==0,"Every retained address larger, 482 additions")
	for kit in templates:
		var valid:=true
		for part in kit.shapes+kit.roof_shapes:
			if part[0].size.min_axis_index()<0 or part[0].size[part[0].size.min_axis_index()]<=0.:valid=false
		for section in kit.rooms:
			var dim:Vector2=section[1]
			if dim.x<6.96 or dim.y<5.49:valid=false
			var z:float=dim.y*.5
			var t:Transform3D=section[0]
			for off in [-.75,0.,.79]:
				if obstructed(kit,t*Vector3(0,.92,z+off)):valid=false
		for z in kit.lanes:
			for x in range(-int(kit.wide)+1,int(kit.wide)):
				if obstructed(kit,Vector3(x,.92,-z)):valid=false
		for z in range(13,int(kit.spine_end)+1):
			if obstructed(kit,Vector3(0,.92,-z)):valid=false
		check(valid,"Shell "+str(kit.wide*2.)+" x "+str(kit.depth)+" bays "+str(kit.rooms.size()))
	for deck in range(2,7):
		var d:Dictionary=street.landmarks[deck]
		var name_:String=Q.LANDMARKS[deck-2]
		var found:=false
		for entry in ch.shore.explore.places[deck]:
			if entry.title==name_:found=true
		check(found and d.size==Vector2(80.,80.),"Map "+name_)
		await visit(d,Vector3(B.ENTRY,0,1.46))
		if room().door<.05:await press("Main entry",1.45)
		check(room().door>.94,"Public entrance "+name_)
		await walk_to(basis_node,Vector3(B.ENTRY,0,-6.97),"f",name_+" through lobby",true)
		await walk_to(basis_node,Vector3(-4.,0,-6.97),"l",name_+" turn")
		await walk_to(basis_node,Vector3(-4.,0,-12.8),"f",name_+" through arch")
		check(ch.shore.explore.floor_id(point())==deck and game.hud.location_text.contains(name_.to_upper()),"Location "+name_)
		if deck!=3:continue
		var plate=room().plate
		await walk_to(basis_node,Vector3(0,0,-12.8),"r","to spine")
		for j in range(1,plate.lanes.size()):
			await walk_to(basis_node,Vector3(0,0,-plate.lanes[j]),"f","along spine",true)
		var last:int=plate.rooms.size()-1
		var destination:Vector3=plate.rooms[last][0].origin
		for x in [12.,24.,destination.x]:
			await walk_to(basis_node,Vector3(x,0,-plate.spine_end),"r","cross gallery",true)
		await walk_to(basis_node,destination+Vector3.BACK*2.33,"f","rear suite")
		check(room().suites.has(last) and p.is_on_floor(),"Furnished at rear corner")
		var unit:Node3D=room().suites[last]
		var key:=str(unit.name)
		check(ch.shore.cargo.groups.has(key),"Rear stock")
		await visit(street.hubs[3],Vector3(B.ENTRY,0,2.))
		check(not ch.shore.cargo.groups.has(key),"Unload suite stock")
	await place_on(st,Q.frame(3,9.4,705.).origin)
	await drive(2,990.,"b","Skyline Row")
	await drive(2,1199.,"b","Grand Avenue")
	await place_on(st,Q.frame(4,45.,1181.).origin)
	await drive(2,1458.,"b","Beyond second superblock")
	check(st.city.visible,"Outermost deck rendered")
	print("PLATES ",blocks.plates.size()," FURNITURE ",blocks.furniture.size())

func obstructed(kit,centre:Vector3)->bool:
	for part in kit.shapes:
		var v:Vector3=(part[1].inverse()*centre).abs()
		var limit:Vector3=part[0].size*.5+Vector3(.32,.87,.32)
		if v.x<limit.x and v.y<limit.y and v.z<limit.z:
			print("OBSTRUCTION ",centre," at ",part[1].origin)
			return true
	return false
