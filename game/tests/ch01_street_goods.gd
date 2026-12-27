extends "res://tests/ch01_districts.gd"
## Use the real interaction targets and let test mode pick the first dialogue option.
## --headless --fixed-fps 60 --script res://tests/ch01_street_goods.gd -- test=vendors ch=1 q=2 docked=1
const District=preload("res://scripts/relay_district.gd")
const Labels=preload("res://assets/ui/prints/market.png")

func skins(mesh:Mesh):
	var data:=mesh.surface_get_arrays(0)
	var tex:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var tag:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var fruit:=0
	var fish:=0
	var overflow:=0
	for k in tag.size():
		if tag[k].x!=-10.:continue
		var xy:=tex[k]*8.
		if not xy.is_finite() or xy.y<7.01 or xy.y>7.99 or xy.x<.01 or xy.x>7.99:overflow+=1
		if xy.x<4.:fruit+=1
		else:fish+=1
	check(overflow==0 and fruit>0 and fish>0,"All peel and scale UVs stay within the pigment row")

func counter(id:String,frame:Transform3D,side:float):
	var shore=ch.shore
	basis_node.transform=frame*Transform3D(Basis(Vector3.UP,PI if side<0. else 0.),Vector3.ZERO)
	await place_on(basis_node,Vector3(0,0,2.08))
	await create_timer(.6).timeout
	var target:Dictionary=shore.npcs[id].it
	check(target.on and game.cur_interact==target,"Face "+id+" at counter / "+game.hud.prompt_txt)
	await key(KEY_F)
	await shore._idle()
	await create_timer(.65).timeout

func routes():
	var shore=ch.shore
	for id in ["Pell","Charcoal","Ines"]:
		var mi:=shore.find_child(id,true,false) as MeshInstance3D
		check(mi!=null,"Vendor batch "+id)
		if mi==null:continue
		check(mi.mesh.get_surface_count()==1 and mi.mesh.get_aabb().has_volume(),id+" solid geometry in one surface")
		check(mi.material_override.get_shader_parameter("print_sheet")==Labels,id+" stall stock sheet")
		print(id," triangles ",mi.mesh.surface_get_array_index_len(0)/3)
	var copies:=0
	var shared:Mesh
	for node in st.find_children("Stalls*","MultiMeshInstance3D",true,false):
		if node.material_override is not ShaderMaterial:continue
		if node.material_override.get_shader_parameter("print_sheet")!=Labels:continue
		if not shared:shared=node.multimesh.mesh
		check(node.multimesh.mesh==shared,"Market mesh shared")
		copies+=node.multimesh.instance_count
	check(copies==District.PLAN.stalls.size(),"Street market instances "+str(copies))
	if shared:
		print("4 counters / mesh triangles ",shared.surface_get_array_index_len(0)/3)
		skins(shared)
	var deck:=RingCity.TF-RingCity.PAVING
	var flower:=RingCity.Tf(3.5,RingCity.LF,442.)
	var before:int=shore.credits
	await counter("ines",flower,-1.)
	check(shore.jobs.has("seeds"),"Order seeds")
	await counter("pell",RingCity.Tf(4.,RingCity.deck_r(4.,deck),455.),-1.)
	check(shore.flags.has("seeds_got") and shore.credits==before-30,"Buy seeds")
	await counter("hawker",RingCity.Tf(-3.,RingCity.deck_r(-3.,deck),405.),1.)
	check(shore.flags.has("skewer") and shore.credits==before-38,"Buy skewer")
	await counter("ines",flower,-1.)
	check(shore.jobs.get("seeds",{}).get("done",false),"Deliver seeds")

