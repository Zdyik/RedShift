extends SceneTree
## Independent of a save. Exercises both the catalogue and the fixed assets
## which never go through CargoHold. Run with --headless --script.
const C=preload("res://scripts/cargo_list.gd")
const Models=preload("res://scripts/cargo_models.gd")
const Print=preload("res://scripts/prop_print.gd")
const F=preload("res://scripts/relay_forge.gd")
const District=preload("res://scripts/relay_district.gd")
const Bakery=preload("res://scripts/meridian_bakery.gd")
var errors:=0

func expect(ok:bool,context:String):
	if not ok:
		errors+=1
		push_error(context)

func count_print_vertices(mesh:Mesh)->int:
	var arrays:=mesh.surface_get_arrays(0)
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var count:=0
	for i in tags.size():
		if tags[i]!=Print.TAG:continue
		var p:=uv[i]
		expect(p.is_finite() and p.x>0. and p.y>0. and p.x<1. and p.y<1.,"Atlas UV outside sheet")
		count+=1
	return count

func shop_detail(mesh:Mesh,expected:Array,source:String):
	var arrays:=mesh.surface_get_arrays(0)
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var seen:={}
	for j in tags.size():
		if tags[j].x!=-11.:continue
		var texel:=uv[j]*4.
		if tags[j]==Print.TRANSFER:continue # Cell boundary shared by flat signs.
		expect(texel.is_finite() and texel.x>=0. and texel.x<4. and texel.y>=0. and texel.y<4.,"Transfer UV")
		seen[floori(texel.x)+4*floori(texel.y)]=true
	for id in expected:expect(seen.has(id),source+" missing porcelain design "+str(id))
	expect(Print.TRANSFER in tags,source+" missing signage")
	print(source," triangles ",mesh.surface_get_array_index_len(0)/3)

func _initialize():
	var models:=Models.new()
	var count:=0
	var decorated:=0
	var triangles:=0
	for id in C.STOCK.size():
		if C.group(id)==6:continue
		var mesh:=models.get_mesh(id)
		var title:=C.title(id)
		expect(mesh==models.get_mesh(id),title+" lost mesh reuse")
		expect(mesh.get_surface_count()==1,title+" has extra material passes")
		expect(mesh.get_aabb().has_volume() and mesh.get_aabb().is_finite(),title+" invalid bounds")
		triangles+=mesh.surface_get_array_index_len(0)/3
		var marks:=count_print_vertices(mesh)
		if marks>0:decorated+=1
		if id in [C.BOTTLE,C.TONIC,C.TEA,C.BOOK,C.MAP,C.TIN,C.GEL,C.TABLET] or (id>=C.COFFEE and id<=C.NUTS) or (id>=C.LETTER and id<=C.SKETCH):
			expect(marks>=4,title+" missing world-space print")
		count+=1
	print("Catalogue ",count,"  printed ",decorated,"  triangles at full detail ",triangles)
	var cases:=[0,0,0]
	for bay in District.night_bays():cases[bay[4]]+=1
	print("Night window placements ",cases)
	for style in 3:
		var f:=F.new()
		District.NightRow.window(f,style)
		var window_mesh:=f.mesh()
		expect(window_mesh.get_surface_count()==1,"Unbatched window")
		var panels:=0
		for j in f._uv2.size():
			if f._uv2[j].x!=-12.:continue
			expect(f._uv2[j].y==style and f._uv[j].clamp(Vector2.ZERO,Vector2.ONE)==f._uv[j],"Valance UV")
			panels+=1
		expect(panels==4*17*2,"Four complete valance drops")
		shop_detail(window_mesh,range(9,15) if style==0 else [],"Window "+str(style))
		if style>0:expect(count_print_vertices(window_mesh)>=27*4,"Missing case labels")
	var bakery:=F.new()
	Bakery.oven(bakery)
	Bakery.counter(bakery)
	expect(bakery.pivot==Vector2.INF and bakery.at==Transform3D.IDENTITY,"Bakery leaked transform or finish")
	for finish in [Bakery.LINEN,Bakery.CLAY,Bakery.GLAZE,Bakery.CRUST]:
		expect(finish in bakery._uv2,"Missing bakery finish "+str(finish))
	var counter:=bakery.mesh()
	var tiles:={}
	for j in bakery._uv2.size():
		if bakery._uv2[j]!=Print.TRANSFER:continue
		var uv:Vector2=bakery._uv[j]
		if uv.x>=.25 and uv.x<=.5 and uv.y>=0. and uv.y<=.25:
			tiles[uv]=true
	expect(tiles.size()==9,"All four backsplash quadrants")
	expect(counter.get_surface_count()==1 and counter.get_aabb().is_finite(),"Invalid bakery batch")
	shop_detail(counter,[],"Oven and counter")
	var machine:Array=District.vending()
	expect(count_print_vertices(machine[0])>=5*20*4,"Vending goods missing")
	for shader in ["cargo_finish","relay_prop","relay_clad"]:
		var mat:=Mats.sm(shader)
		expect(mat.get_shader_parameter("print_sheet") is Texture2D,shader+" missing print sheet")
		if shader=="relay_prop":
			expect(mat.get_shader_parameter("panel_faces") is Texture2D,"Missing station instruments")
			for scan in ["rough_linen","fabric_leather_01"]:
				for channel in ["_d","_r","_n"]:
					expect(mat.get_shader_parameter(scan+channel) is Texture2D,"Missing scan "+scan+channel)
	print("SMALL PROPS OK" if errors==0 else "SMALL PROPS FAIL")
	quit(0 if errors==0 else 1)
