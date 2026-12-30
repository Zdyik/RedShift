extends "res://tests/ch01_districts.gd"
const OUT_DIR:="res://../qa/evidence/surfaces/"
var prefix:=""
func snap(id:String):
	var rid:=root.get_viewport_rid()
	var gpu:=[]
	var tris:=[]
	var draws:=[]
	for j in 54:
		await RenderingServer.frame_post_draw
		if j<14:continue
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		tris.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	gpu.sort()
	tris.sort()
	draws.sort()
	print("SURF ",id," ",gpu[20]," ",gpu[37]," ",tris[20]," ",draws[20])
	var file:=ProjectSettings.globalize_path(_capture_dir()+prefix+id+".jpg")
	check(root.get_texture().get_image().save_jpg(file,.97)==OK,"PHOTO "+prefix+id)

# Keep a complete set of matched views (including detail shots) for each pass.
func _capture_dir() -> String:
	var tag := str(game.targs.get("capture_set", "")).validate_filename()
	if tag.is_empty() or tag in [".",".."]: return OUT_DIR
	return OUT_DIR.path_join(tag) + "/"

func tour():
	if game.targs.has("before"): prefix="before_"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	print("DEVICE ",RenderingServer.get_video_adapter_name()," ",root.size," ",game.quality)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	for v in [["bridge",Vector3(1.55,5.67,-29.45),Vector3(0,5.36,-34),70.],["cabin",Vector3(0,5.66,14),Vector3(0,5.52,-2),69.],["hold",Vector3(-1.5,1.68,23),Vector3(0,1.98,7),66.]]:
		await shoot(v[0],st.to_local(ch.vessel.to_global(v[1])),st.to_local(ch.vessel.to_global(v[2])),v[3])
	for v in [["pad",Vector3(6,-180,353),Vector3(88,-193,406),48.],["hangar",Vector3(60,-203.2,466),Vector3(55,-190,319),64.],["hall",Vector3(4,-203.25,187),Vector3(-2,-200,152),68.],["pub",Vector3(-31,-203.3,159),Vector3(-60,-202,162),73.],["street",Vector3(2,-48.1,371),Vector3(-46,-31,461),76.],["park",Vector3(4,191.8,373),Vector3(52,202,444),75.],["pond",Vector3(-21,191.75,442),Vector3(-47,191.8,467),62.]]:
		if v[0]!="pad":await place_on(st,v[1]-Vector3.UP*1.62)
		await shoot(v[0],v[1],v[2],v[3])
	var d:Dictionary=street.landmarks[3]
	var tr:Transform3D=d.frame
	await visit(d,Vector3(0.,0.,38.))
	await shoot("tower",tr*Vector3(30.,5.,75.),tr*Vector3(0.,d.n*1.4,0.),79.)
	await shoot("portico",tr*Vector3(-12.,2.,14.),tr*Vector3(-27.,9.,1.),74.)
	var shell=blocks._plate(d,0)
	for j in [8,9,11,13]:
		var t:Transform3D=shell.rooms[j][0]
		await visit(d,t*Vector3(0,0,2.1))
		await shoot("room"+str(j),tr*t*Vector3(-2.36,1.68,3.08),tr*t*Vector3(.24,1.37,-.44),72.)
	if prefix=="":
		var t:Transform3D=shell.rooms[9][0]
		await visit(d,t*Vector3(0,0,2.1))
		await shoot("lining",tr*t*Vector3(-.91,1.49,-1.16),tr*t*Vector3(1.39,1.54,4.86),72.)
		await shoot("boards",tr*t*Vector3(-2.86,1.11,3.16),tr*t*Vector3(-.83,.04,2.04),64.)
		await shoot("ceiling",tr*t*Vector3(2.38,1.67,2.19),tr*t*Vector3(-.32,3.28,-.58),74.)
		var shop:Dictionary=street.hubs[2]
		await visit(shop,Vector3(B.ENTRY,0,-2.38))
		await shoot("shop",shop.frame*Vector3(-.44,1.72,-1.07),shop.frame*Vector3(-4.,1.45,-4.89),76.)
	var h:Dictionary=street.hubs[3]
	await visit(h,Vector3(B.ENTRY,0,-2.38))
	await shoot("home",h.frame*Vector3(-3.79,1.61,-1.27),h.frame*Vector3(.54,1.43,-4.45),76.)
	for plot in blocks.plots:
		if plot.deck==3 and plot.z==882. and plot.x>0. and plot.x<40.:
			await visit(plot,Vector3(1.,0.,17.))
			var view:Transform3D=plot.frame
			await shoot("highstreet",view*Vector3(-4.,1.79,29.),view*Vector3(-43.,7.11,2.),69.)
			await shoot("blocks",view*Vector3(-3.,47.,32.),view*Vector3(-68.,34.,5.),71.)
			break
	await visit(h,Vector3(5.11,0,10.84))
	var v:Node3D=ch.shore.traffic.first_car[3]
	var car:Transform3D=st.global_transform.affine_inverse()*v.global_transform
	await shoot("taxi",car*Vector3(3.11,.94,-4.08),car*Vector3(0.,.014,-.061),54.)
	await shoot("pods",car*Vector3(2.36,.53,-2.32),car*Vector3(.96,-.22,-1.26),56.)
	await place_on(st,Vector3(-28,190.,442))
	await shoot("water",Vector3(-28,190.98,442),Vector3(-38,190.14,444),62.)
	await place_on(st,Vector3(-42.,-205.,148.))
	await shoot("lounge",Vector3(-42.,-203.57,148.),Vector3(-46.,-203.88,146.),61.)
	await shoot("bar",Vector3(-51.4,-203.47,150.),Vector3(-56.,-203.34,157.),67.)
	# Additional close-ups come after the historical 28 so the moving
	# objects in the original comparison stay on the same simulation tick.
	if game.targs.has("detail"):
		var read_room:Transform3D=blocks._plate(d,0).rooms[9][0]
		await visit(d,read_room*Vector3(0,0,2.1))
		var frame:Transform3D=tr*read_room
		await shoot("porcelain",frame*Vector3(-.94,.895,1.43),frame*Vector3(-.446,.563,.74),39.)
		await shoot("binding",frame*Vector3(-.61,1.57,-1.27),frame*Vector3(-1.11,1.35,-2.16),38.)
		await shoot("pedestal",frame*Vector3(-1.43,.348,1.86),frame*Vector3(-.51,.269,.755),39.)
		for plot in blocks.plots:
			if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
			var bays:Array=blocks.streetscape.modules[plot.id][1]
			if bays.is_empty():continue
			var bay:Transform3D=bays[0][0]
			bay.basis=bay.basis.orthonormalized()
			await visit(plot,bay*Vector3(0,0,8.))
			var store:Transform3D=plot.frame*bay
			await shoot("arcade",store*Vector3(4.88,1.62,9.8),store*Vector3(-1.78,2.46,.9),45.)
			break
		await place_on(st,Vector3(-6.,-49.9,376.3))
		await shoot("eave",Vector3(-6.,-48.49,376.3),Vector3(-10.,-48.25,381.2),61.)
		await place_on(st,Vector3(-19.,-49.9,359.2))
		await shoot("tea",Vector3(-19.,-48.12,359.2),Vector3(-20.,-47.,371.),60.)
		await place_on(st,Vector3(-31.,-49.9,391.))
		await shoot("laneway",Vector3(-31.,-48.34,391.),Vector3(-35.64,-47.8,399.42),67.)
		await place_on(st,Vector3(-4.,-49.9,432.))
		await shoot("night_row",Vector3(-4.,-48.12,432.),Vector3(-7.,-46.24,447.),61.)
		var roof:Texture2D=st.city.M["deckway"].get_shader_parameter("street_canopy")
		var chart:=roof.get_image()
		check(chart.has_mipmaps() and chart.get_size()==Vector2i(1024,512),"Market shelter chart")
		check(chart.get_pixel(474,60).g>.91 and chart.get_pixel(512,60).g<.09,"Column roof and open street")
		check(st.city.street.rain_skins.all(func(m):return m.get_shader_parameter("street_canopy")==roof),"Rain and paving share cover")
		check(not st.hangar.visible and not st.interiors.visible and not street.street_props[2].visible,"Sealed market culls dock and outer props")
		await place_on(st,Vector3(36.3,190.,857.6))
		await shoot("cycle",Vector3(36.3,191.28,857.6),Vector3(38.46,190.64,860.18),57.)
		await shoot("flag",Vector3(32.4,192.22,859.82),Vector3(36.,193.64,862.22),48.)
		await shoot("garden_bridge",Vector3(29.7,192.2,850.8),Vector3(57.,200.52,854.),59.)
		check(street.street_props[3].is_visible_in_tree(),"Outer street props restored")
		var ray:=PhysicsRayQueryParameters3D.create(st.to_global(Vector3(38.24,191.7,860.2)),st.to_global(Vector3(38.24,190.1,860.2)),1)
		check(not space.intersect_ray(ray).is_empty(),"Rental cycle has collision")
		await shoot("glass",Vector3(37.8,194.2,865.6),Vector3(21.0,199.8,882.1),42.)
		await shoot("return_dock",Vector3(60,-203.2,466),Vector3(55,-190,319),64.)
		check(st.hangar.visible and st.interiors.visible,"Dock restored after market")
	await routes()

# The bevel and the sharp box share their full extents. Check every cut
# (including winding and watertightness), not just the visible planes.
func routes():
	var f:=B.Forge.new()
	f.bevel(Vector3.ZERO,Vector3(1.2,.12,.41))
	var edges:={}
	var broken:=0
	var scale:=100000.
	for i in range(0,f._idx.size(),3):
		var a:=f._pos[f._idx[i]]
		var b:=f._pos[f._idx[i+1]]
		var c:=f._pos[f._idx[i+2]]
		if (c-a).cross(b-a).dot(a)<=.0000001:broken+=1
		var pts:=[a,b,c]
		for j in 3:
			var v:=Vector3i((pts[j]*scale).round())
			var w:=Vector3i((pts[(j+1)%3]*scale).round())
			var edge:=[v,w] if v<w else [w,v]
			edges[edge]=edges.get(edge,0)+1
	check(f._idx.size()==132 and f.mesh().get_aabb().size.is_equal_approx(Vector3(1.2,.12,.41)),"Casing size and topology")
	check(broken==0 and edges.values().all(func(v):return v==2),"No inverted triangles or holes")
	var bad:=[]
	var unique:={}
	for shader in Mats.SCANS:
		var m:=Mats.sm(shader)
		var listed:={}
		for item in m.shader.get_shader_uniform_list():listed[item.name]=true
		for key in Mats.SCANS[shader]:
			for channel in (["_n","_r","_d"] if key in Mats.DIFFUSE else ["_n","_r"]):
				var tex=m.get_shader_parameter(key+channel)
				if not listed.has(key+channel) or not tex is Texture2D or tex.get_width()!=1024 or (DisplayServer.get_name()!="headless" and not tex.get_image().has_mipmaps()):bad.append(shader+" "+key+channel)
				else:unique[tex]=true
	check(bad.is_empty() and unique.size()==50,"Material bindings "+str(unique.size())+" textures, bad "+str(bad))
	var unbound:=[]
	for shader in Mats.RELIEF:
		var m:=Mats.sm(shader)
		var listed:={}
		for item in m.shader.get_shader_uniform_list():listed[item.name]=true
		for key in ["relief_n","relief_m"]:
			var tiles=m.get_shader_parameter(key)
			if listed.has(key) and (not tiles is TextureLayered or tiles.get_layers()!=20):unbound.append(shader+" "+key)
	check(unbound.is_empty(),"Relief tiles "+str(unbound))
	for target in ["relay_prop","relay_joinery","relay_concourse"]:
		var material:=Mats.sm(target)
		for channel in (["wood_table_001_d","wool_boucle_d"] if target=="relay_joinery" else ["wood_table_001_d"]):
			var diffuse=material.get_shader_parameter(channel)
			check(diffuse is Texture2D and diffuse.get_width()==1024 and (DisplayServer.get_name()=="headless" or diffuse.get_image().has_mipmaps()),target+" "+channel)
	# The bar uses the existing furniture maps. Verify the trim variants
	# didn't overwrite the master paints shared by other switches.
	var paints:Dictionary=ch.pit.M
	var deck_ao = ch.station.landing_plate.get_shader_parameter("berth_ao")
	var panel_ao = paints.DialPlate.get_shader_parameter("fitting_ao")
	for texture in [deck_ao,panel_ao]:
		check(texture is Texture2D and texture.get_size()==Vector2(1024,2048) and (DisplayServer.get_name()=="headless" or texture.get_image().has_mipmaps()),"Mipmapped contact atlas")
	for slot in Cockpit.CONTACT_TILES:
		var uv = paints[slot].get_shader_parameter("fitting_uv")
		check(uv is Vector4 and uv.z>0. and uv.w>0. and paints[slot].get_shader_parameter("fitting_ao")==panel_ao,"Occlusion on "+slot)
	check(paints.key.get_shader_parameter("keycap")==true and paints.dark.get_shader_parameter("keycap")!=true,"Distinct key top")
	check(paints.recess.get_shader_parameter("milled")==true and paints.panel.get_shader_parameter("milled")!=true,"Milled insert and enamel")
	for fastener in [["screw",.0045],["bezel_screw",.007],["selector",.012]]:
		var radius=paints[fastener[0]].get_shader_parameter("turned_radius")
		check(radius is float and is_equal_approx(radius,fastener[1]),"Turned hardware "+fastener[0])
	var atlas:=preload("res://assets/ui/prints/campaign.png")
	check(atlas.get_size()==Vector2(1536,1024) and (DisplayServer.get_name()=="headless" or atlas.get_image().has_mipmaps()),"Campaign atlas 3 x 4 with mipmaps")
	var textile:=preload("res://assets/ui/signs/festival.png")
	check(textile.get_size()==Vector2(1536,1024) and (DisplayServer.get_name()=="headless" or textile.get_image().has_mipmaps()),"Street banner triptych with mipmaps")
	var traffic:=preload("res://scripts/traffic_models.gd").new()
	for k in traffic.NAMES.size():
		var near_model:Mesh=traffic.build(k,0)[0]
		var far_model:Mesh=traffic.build(k,0,true)[0]
		check(near_model.get_faces().size()>far_model.get_faces().size() and near_model.get_aabb().size.z<4.47,"Traffic variant "+str(k))
	var invalid:=0
	for d in blocks.plots:
		if d.offset<0 or d.offset+d.n>d.mm.instance_count:invalid+=1
	check(invalid==0,"Valid storey batch indices "+str(blocks.plots.size()))
	for deck in range(2,7):
		var plot:Dictionary=street.landmarks[deck]
		var t:Transform3D=blocks._plate(plot,0).rooms[9][0]
		await visit(plot,t*Vector3(0,0,1.5))
		var plate=blocks._plate(plot,0)
		check(plate.details.size()==plate.rooms.size() and plate.details.all(func(mesh):return mesh.get_surface_count()==1),"Trim batches "+str(deck))
		var unit:StaticBody3D=room().suites[9]
		var lamp=unit.find_children("*","SpotLight3D",false,false)
		check(lamp.size()==(0 if game.quality<1 else 1),"Suite light count "+str(deck))
		if not lamp.is_empty():check(lamp[0].shadow_enabled==(game.quality==2),"Shadow quality "+str(deck))
		check(blocks.live.has(Vector2i(plot.id,0)) and not blocks.live.has(Vector2i(plot.id,plot.n-1)),"Live storey selection "+str(deck))
		if DisplayServer.get_name()=="headless":continue
		var slab:Transform3D=plot.mm.get_instance_transform(plot.offset)
		print("PROXY ",deck," ",slab.basis.x.length()," ",plot.mm.get_instance_transform(plot.offset+plot.n-1).basis.x.length())
		check(slab.basis.x.length()<.01 and plot.mm.get_instance_transform(plot.offset+plot.n-1).basis.x.length()>1.,"Live storey stays open "+str(deck))
