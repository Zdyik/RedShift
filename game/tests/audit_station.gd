extends "res://tests/ch01_surfaces.gd"
## Render each entry in the real in-game directory. Positions are in the
## station frame, except dedicated rooms where local axes follow gravity.
var captures:="res://../qa/evidence/sweep/"
var inventory:FileAccess
var collected:={}
var selection:PackedStringArray

func sweep_view(key:String,frame:Node3D,eye:Vector3,aim:Vector3,angle:float=68.):
	var pass_name:="ship" if key.begins_with("ship_") or key.begins_with("orbit_") else "station"
	var path:=ProjectSettings.globalize_path(captures+pass_name+"/"+key+".jpg")
	if not selection.is_empty() and not key in selection:return
	if game.targs.has("recheck") and FileAccess.file_exists(path) and not ("_tower_" in key or "_suite_" in key):return
	if game.targs.has("resume") and FileAccess.file_exists(path):return
	var lens:Camera3D=ch.ext_cam
	game.hud.visible=false
	p.actor.hide()
	lens.make_current()
	lens.attributes=null
	lens.near=.55 if key.begins_with("orbit_") else .065
	lens.far=200000. if key.begins_with("orbit_") else 30000.
	lens.fov=angle
	lens.global_position=frame.to_global(eye)
	lens.look_at(frame.to_global(aim),frame.global_basis.y)
	lens.reset_physics_interpolation()
	for it in 11:await RenderingServer.frame_post_draw
	check(root.get_camera_3d()==lens,"Camera "+key)
	check(root.get_texture().get_image().save_jpg(path,.94)==OK,"Save "+key)
	if key=="D1_dynamo_turbine" and game.targs.has("spin"):
		var wing=st.interiors.wing
		var was_linked:bool=wing.linked
		var speed:float=wing.speed
		# Exercise the real run-up without completing the quest or awarding credits.
		wing.linked=true
		for j in 120:
			for k in 3:await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(path.get_base_dir()+"/D1_spin_%02d.jpg"%j,.94)==OK,"Generator frame")
			if j%20==19:print("RPM ",wing.speed*60./TAU)
		wing.linked=was_linked
		wing.speed=speed
	print("SWEEP ",key," ",st.to_local(lens.global_position))
	p.cam.make_current()

func catalogue(deck:int):
	var label:String=L.DECK[deck]
	var places:Array=ch.shore.explore.places[deck]
	var plots_count:=0
	var floors:=0
	for d:Dictionary in blocks.plots:
		if d.deck==deck:
			plots_count+=1
			floors+=d.n
	print("TOTAL ",label," ",plots_count," addresses ",floors," storeys ",places.size()," stops")
	for j in places.size():
		var marker:Dictionary=places[j]
		var id:="%s_stop_%02d"%[label,j+1]
		var at:Vector3=marker.at
		var up:=Vector3.UP
		var facing:=Vector3.FORWARD
		if marker.via=="quarter":
			var d:Dictionary=street.landmarks[deck] if deck>=2 and marker.title==Q.LANDMARKS[deck-2] else street.hubs[deck]
			up=d.frame.basis.y
			facing=-d.frame.basis.z
		elif deck>=2 and marker.via!="atrium":
			up=Q.frame(deck,at.x,at.z).basis.y
		if marker.via=="atrium":facing=Vector3.BACK if deck<2 else Vector3.FORWARD
		if marker.title in ["Last Light","Echo","Outer Court","Outer Gardens"]:facing=Vector3.LEFT
		if marker.title in ["Control","Wing","East Row","East Exchange","Kessari Cross"]:facing=Vector3.RIGHT
		var across:=facing.cross(up).normalized()
		var where:=at+up*1.68
		inventory.store_line(id+"\t"+marker.title+"\t"+marker.desc+"\t"+str(at))
		inventory.flush()
		if not selection.is_empty() and not id in selection and not id+"_reverse" in selection and not id+"_wide" in selection and not id+"_normals" in selection and not id+"_grey" in selection and not id+"_bare" in selection:continue
		await place_on(st,at)
		await sweep_view(id,st,where,where+facing*6.+across*1.45+up*.64,80.)
		await sweep_view(id+"_reverse",st,where,where-facing*6.-across*1.45+up*.51,80.)
		if game.targs.has("bc") and id in ["D0_stop_06","D0_stop_07"]:
			await check_panels(id,where,where-facing*6.-across*1.45+up*.51)
		if marker.via!="atrium" and j>0:
			var angle:=where+across*3.8+up*1.13-facing*3.4
			if marker.title in ["City flight","Outer Court"]:
				angle=where-across*2.7-facing*1.2
			await sweep_view(id+"_wide",st,angle,where+facing*1.4,78.)
			if game.targs.has("bc") and id in ["M2_stop_04","M2_stop_05"]:
				var glow:bool=ch.env.glow_enabled
				ch.env.glow_enabled=false
				await sweep_view(id+"_bare",st,angle,where+facing*1.4,78.)
				ch.env.glow_enabled=glow

func check_panels(id:String,eye:Vector3,aim:Vector3):
	var originals:={}
	var normals:=ShaderMaterial.new()
	normals.shader=Shader.new()
	normals.shader.code="shader_type spatial; render_mode unshaded; varying vec3 n; void vertex(){n=NORMAL;} void fragment(){ALBEDO=.5+.5*normalize(n);}"
	var neutral:=StandardMaterial3D.new()
	neutral.albedo_color=Color(.5,.5,.5)
	neutral.roughness=1.
	for panel:MeshInstance3D in get_nodes_in_group("concourse_returns"):
		originals[panel]=panel.material_override
		panel.material_override=normals
	check(not originals.is_empty(),"D0 return walls")
	await sweep_view(id+"_normals",st,eye,aim,80.)
	for panel in originals:panel.material_override=neutral
	await sweep_view(id+"_grey",st,eye,aim,80.)
	for panel in originals:panel.material_override=originals[panel]

func public_views():
	if game.targs.has("eg"):
		await place_on(st,Vector3(-42.,-205.,148.))
		await sweep_view("D0_supper",st,Vector3(-35.24,-203.41,172.6),Vector3(-37.,-204.12,172.),48.)
		await sweep_view("D0_reset",st,Vector3(-44.31,-203.37,172.59),Vector3(-46.,-204.13,172.),47.)
		await sweep_view("D0_clear",st,Vector3(-35.24,-203.41,146.6),Vector3(-37.,-204.12,146.),48.)
		var dock:Node3D=st.interiors.wing.rooms[1]
		await place_on(dock,Vector3(0.,0.,-3.03))
		await sweep_view("D0_fan",st.interiors.wing.model,Vector3(3.52,3.53,2.81),Vector3(2.47,1.5,1.15),54.)
		await place_on(st,Vector3(71.,-205.,457.))
		await sweep_view("D0_pad_fan",ch.shore.ops.shuttle,Vector3(3.52,3.53,2.81),Vector3(2.47,1.5,1.15),54.)
		var plant:Node3D=st.interiors.wing.rooms[4]
		await place_on(plant,Vector3(0.,0.,-3.03))
		await sweep_view("D1_dynamo_side",plant,Vector3(4.12,4.44,-11.4),Vector3(0,4.06,-13.06),62.)
	var rooms:=[
		["D0_hangar",Vector3(60.,-203.2,466.),Vector3(55.,-190.,319.)],
		["D0_pad",Vector3(6.,-180.,353.),Vector3(88.,-193.,406.)],
		["D0_concourse",Vector3(4.,-203.25,187.),Vector3(-2.,-200.,152.)],
		["D0_jobs",Vector3(31.4,-203.3,125.03),Vector3(30.,-201.57,118.4)],
		["D0_pub",Vector3(-31.,-203.3,159.),Vector3(-60.,-202.,162.)],
		["D0_coffee",Vector3(-54.28,-203.38,156.55),Vector3(-55.93,-203.56,156.28)],
		["D0_booth",Vector3(-44.31,-203.37,146.59),Vector3(-46.,-204.13,146.)],
		["D1_gallery",Vector3(48.,-148.,201.1),Vector3(72.,-149.,202.6)],
		["D1_echo",Vector3(-79.,-147.7,205.),Vector3(-89.,-147.1,201.)],
		["D1_wing",Vector3(81.,-146.,196.4),Vector3(90.,-147.,201.)],
		["D1_control",Vector3(16.53,-153.27,207.27),Vector3(16.,-153.55,204.5)],
		["M2_market",Vector3(19.,-46.1,349.),Vector3(30.,-45.,369.)],
		["M2_strip",Vector3(2.,-48.1,371.),Vector3(-46.,-31.,461.)],
		["M2_tea",Vector3(-6.,-48.49,376.3),Vector3(-10.,-46.65,381.2)],
		["R3_bench",Vector3(40.27,191.06,858.46),Vector3(40.84,190.68,859.95)]]
	for v in rooms:
		if v[0]!="D0_pad":await place_on(st,v[1]-Vector3.UP*1.58)
		await sweep_view(v[0],st,v[1],v[2],62.)

func district(deck:int):
	var id:String=L.DECK[deck]
	var y:float=L.LANDINGS[deck]
	await place_on(st,Vector3(110.,y,181.))
	await sweep_view(id+"_stairs",st,Vector3(106.5,y+1.9,184.4),Vector3(125.,y+7.,182.))
	await sweep_view(id+"_taxi",st,Vector3(112.,y+2.2,142.),Vector3(120.,y+1.6,137.))
	var h:Dictionary=street.hubs[deck]
	await visit(h,Vector3(B.ENTRY,0.,2.3))
	if game.targs.has("ad"):
		check(clear_paths(blocks._storey(h,0),true,h.openings if h.link==0 else 0),"Ground access "+id)
	await sweep_view(id+"_entrance",basis_node,Vector3(8.4,2.08,12.),Vector3(-4.1,6.78,0.),76.)
	if game.targs.has("ad") and deck in [2,3]:
		await sweep_view(id+"_sill",basis_node,Vector3(-.52,1.28,2.14),Vector3(-1.12,.13,.48),58.)
	await visit(h,Vector3(-4.,0.,-2.5))
	await sweep_view(id+"_unit",basis_node,Vector3(-2.58,1.58,-1.17),Vector3(-5.93,1.43,-3.77))
	if deck<2:
		for x:float in [-127.,-222.,-317.,-412.,-477.]:
			await place_on(st,Vector3(x,y,199.))
			await sweep_view(id+"_west"+str(int(-x)),st,Vector3(x,y+2.,199.),Vector3(x-31.,y+6.,186.))
		await sweep_view(id+"_end",st,Vector3(-458.,y+1.6,200.),Vector3(-491.,y+3.,218.))
		await sweep_view(id+"_return",st,Vector3(-471.,y+1.6,197.),Vector3(-438.,y+2.,190.))
		return
	var d:Dictionary=street.landmarks[deck]
	await visit(d,Vector3(0.,0.,38.))
	await sweep_view(id+"_landmark",basis_node,Vector3(30.,5.,75.),Vector3(0.,d.n*1.4,0.),79.)
	await sweep_view(id+"_porch",basis_node,Vector3(-12.,2.,14.),Vector3(-27.,9.,1.),74.)
	# Sample every storey of the named landmarks from inside the first room.
	for i in d.n:
		var k:="%s_tower_%02d"%[id,i+1]
		if not selection.is_empty() and not k in selection:continue
		var floor_plate=blocks._plate(d,i)
		var bay:Transform3D=floor_plate.rooms[0][0]
		bay.origin.y+=H*i
		await visit(d,bay*Vector3(0.,0.,1.9))
		await sweep_view(k,basis_node,bay*Vector3(.33,1.65,2.25),bay*Vector3(-.61,1.37,-1.1),78.)
	for plot:Dictionary in blocks.plots:
		if plot.deck!=deck or plot.get("link",-1)<0 or (plot.openings&2)==0:continue
		var entry:=Vector3(plot.size.x*.5,plot.link*H,-6.95)
		await visit(plot,entry)
		await sweep_view(id+"_skywalk",basis_node,entry+Vector3(-1.,1.67,.43),entry+Vector3(5.,1.61,0.),74.)
		break
	await visit(d,Vector3(1.,d.n*H,-4.1))
	await sweep_view(id+"_roof",basis_node,Vector3(1.,d.n*H+2.,-4.1),Vector3(-21.,d.n*H+1.1,-13.))
	var plate=blocks._plate(d,0)
	if deck==3 and game.targs.has("eg"):
		for plot in blocks.plots:
			if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
			await visit(plot,Vector3(1.,0.,9.))
			await sweep_view("R3_levels",basis_node,Vector3(11.,23.,15.),Vector3(-9.,29.,-.4),48.)
			await sweep_view("R3_blocks",basis_node,Vector3(-3.,47.,32.),Vector3(-68.,34.,5.),71.)
			await sweep_view("R3_avenue",basis_node,Vector3(-4.,1.79,29.),Vector3(-43.,7.11,2.),69.)
			break
		for bay in plate.rooms.size():
			if blocks._suite_kind(d,0,bay)!=6:continue
			var unit:Transform3D=plate.rooms[bay][0]
			await visit(d,unit*Vector3(0,0,2.1))
			await sweep_view("R3_drawing",basis_node,unit*Vector3(-2.41,1.37,.53),unit*Vector3(-1.90,1.005,-.24),55.)
			break
	if deck==3 and game.targs.has("bc"):
		for kind in [0,2]:
			for bay in plate.rooms.size():
				if kind==2 and bay!=9:continue
				if blocks._suite_kind(d,0,bay)!=kind:continue
				var unit:Transform3D=plate.rooms[bay][0]
				await visit(d,unit*Vector3(0,0,2.1))
				if kind==0:
					await sweep_view("sleep",basis_node,unit*Vector3(-2.24,1.48,2.16),unit*Vector3(.41,.694,-.677),58.)
					await sweep_view("sleep_side",basis_node,unit*Vector3(-.48,1.53,1.94),unit*Vector3(2.52,1.49,-.37),59.)
				else:
					await sweep_view("room9",basis_node,unit*Vector3(-2.36,1.68,3.08),unit*Vector3(.24,1.37,-.44),72.)
				break
	for j in plate.rooms.size():
		var kind:int=blocks._suite_kind(d,0,j)
		if collected.has(kind) and j!=0:continue
		collected[kind]=true
		var t:Transform3D=plate.rooms[j][0]
		await visit(d,t*Vector3(0.,0.,2.1))
		await sweep_view(id+"_suite_%02d"%kind,basis_node,t*Vector3(-1.25,1.68,2.18),t*Vector3(.24,1.37,-.44),74.)
		var reverse:=Vector3(-.24,1.72,-1.82) if kind==6 else Vector3(1.8,1.52,-.69)
		await sweep_view(id+"_suite_%02d_b"%kind,basis_node,t*reverse,t*Vector3(-1.3,1.27,3.66),76.)
	if deck>=3:
		var floor_y:=190.+L.shift(deck).y
		if game.targs.has("bc") and deck==6:
			await place_on(st,Vector3(8.,floor_y,393.))
			for j in 3:
				await sweep_view("R6_ice"+str(j),st,Vector3(6.+j*2.,floor_y+.84,394.),Vector3(7.7,floor_y+.09,397.),61.)
		if game.targs.has("ad") and deck==4:
			await place_on(st,Vector3(29.,floor_y+.2,401.))
			await sweep_view("R4_waterline",st,Vector3(24.7,floor_y+.49,401.4),Vector3(26.2,floor_y+.21,398.6),61.)
		if game.targs.has("ad") and deck==6:
			await place_on(st,Vector3(-12.,floor_y+.04,711.))
			await sweep_view("R6_verge",st,Vector3(-13.,floor_y+.67,709.5),Vector3(-17.,floor_y+.24,708.32),60.)
		for pos in [[7.,367.,-13.,429.],[8.,393.,-5.,408.],[1.,464.,28.,477.],[-21.,442.,-47.,467.]]:
			var centre:=Vector3(pos[0],floor_y,pos[1])
			await place_on(st,centre)
			await sweep_view(id+"_garden"+str(int(pos[1])),st,centre+Vector3.UP*1.69,Vector3(pos[2],floor_y+2.56,pos[3]),73.)
	for z:float in [579.,640.,711.,853.,1003.,1166.,1312.,1442.]:
		var tr:=Q.frame(deck,4.,z)
		basis_node.transform=tr
		await place_on(basis_node,Vector3.ZERO)
		await sweep_view(id+"_street"+str(int(z)),basis_node,Vector3(.0,2.1,.0),Vector3(-38.,6.78,-13.),74.)
		await sweep_view(id+"_aerial"+str(int(z)),basis_node,Vector3(1.,42.,-1.),Vector3(65.,11.,35.),70.)
	for x:float in [-2010.,-1340.,-670.,670.,1340.,2010.]:
		var tr:=Q.frame(deck,x,640.)
		basis_node.transform=tr
		await place_on(basis_node,Vector3.ZERO)
		await sweep_view(id+"_ring"+str(int(x)),basis_node,Vector3(0.,2.,0.),Vector3(-50.,7.,-8.),73.)

func tour():
	if game.targs.has("eg"):
		captures="res://../qa/evidence/eg/"+("before/" if game.targs.has("before") else "")
	if game.targs.has("bc"):
		captures="res://../qa/evidence/bc/"+("before/" if game.targs.has("before") else "")
	if game.targs.has("ad"):
		captures=captures.replace("/sweep/","/ad/")
		for scan in ["worn_rock_natural_01","snow_02"]:
			for channel in ["diff","nor_gl","rough"]:
				var image:Texture2D=load("res://assets/surfaces/%s_%s_1k.jpg"%[scan,channel])
				check(image.get_size()==Vector2(1024,1024) and image.get_image().has_mipmaps(),scan+" "+channel+" mipmaps")
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	game.hud.visible=false
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	if game.targs.has("only"):selection=str(game.targs.only).split(",")
	for folder in ["ship","station"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(captures+folder))
	if not game.targs.has("noboat"):await preload("res://tests/sweep_ship.gd").survey(self)
	await public_views()
	inventory=FileAccess.open(ProjectSettings.globalize_path(captures+"stops.tsv"),FileAccess.WRITE)
	for deck in 7:
		await catalogue(deck)
		await district(deck)
	inventory.close()
	print("SURVEY DONE suite types ",collected.keys())
