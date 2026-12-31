extends SceneTree
## Inspect production geometry with no renderer or lighting.
const Bridge=preload("res://worlds/jing/bridge.gd")
const Walls=preload("res://worlds/jing/architecture.gd")
const Casements=preload("res://worlds/jing/casements.gd")
var errors:=0
var meshes:=0
var triangles:=0
func check(condition:bool,why:String)->void:
	if condition:return
	if errors<6:printerr("FAIL ",why)
	errors+=1

func sample(label:String,mesh:Mesh,bridge:bool,lap_test:=false)->void:
	check(mesh.get_surface_count()==1,label+" batch")
	var arrays:=mesh.surface_get_arrays(0)
	var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var ix:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var sloped_vertices:=0
	var long_edges:=0
	var arch_blocks:=0
	var invalid:=0
	var clay_laps:=0
	meshes+=1
	triangles+=ix.size()/3
	check(p.size()==uv.size() and n.size()==p.size() and c.size()==p.size(),label+" attribute count")
	for j in p.size():
		var m:=roundi(c[j].a*255.)%32
		if not (p[j].is_finite() and uv[j].is_finite() and n[j].is_finite()):
			check(false,label+" attribute")
		if bridge:
			if m in [Bridge.MARBLE,Bridge.VOUSSOIR] and absf(uv[j].x)>.001:arch_blocks+=1
			if p[j].y>2.5 and absf(p[j].x)>5.8 and m in [Bridge.MARBLE,Bridge.TRIM] and absf(n[j].x)>.16 and absf(n[j].x)<.96:sloped_vertices+=1
		elif m==Walls.RIDGE and uv[j].y>=7.99:clay_laps+=1
	for j in range(0,ix.size(),3):
		var a:=p[ix[j]]
		var b:=p[ix[j+1]]
		var d:=p[ix[j+2]]
		if (b-a).cross(d-a).length_squared()<1.e-16:invalid+=1
		if bridge and absf(a.x)>5.8 and a.y>2.45 and a.distance_squared_to(d)>7.29:long_edges+=1
	if invalid or bridge or label.ends_with("_0_0"):
		print(label," tris=",ix.size()/3," invalid=",invalid," sloped=",sloped_vertices," long=",long_edges," stones=",arch_blocks/4," laps=",clay_laps/4)
	check(invalid==0,label+" degenerate triangles")
	if bridge:
		# Count the long directed edge on each triangle above the deck,
		# including the intentionally long lantern shafts. The previous
		# single-block handrails gave 844 such samples above 2.7 m.
		check(long_edges<260 and sloped_vertices>30000,"unbroken rails or missing bevels")
		check(arch_blocks==4*318,"wedge joint registration")
		check(ix.size()/3<165000,"bridge triangle budget")
	if lap_test:check(clay_laps>0,label+" no raised clay laps")

func vault_clearance()->void:
	var rig:=Bridge.new()
	rig._photo=true
	rig._paint.resize(Bridge.TONES.size())
	for i in Bridge.TONES.size():rig._paint[i]=Color(0.,0.,0.,i/255.)
	for pair:Vector2 in [Vector2(0,12),Vector2(24.5,9.5),Vector2(-24.5,9.5),Vector2(44,7),Vector2(-44,7)]:
		var z:=pair.x
		var r:=pair.y
		var rise:=Bridge.rise(z)-1.38-Bridge.SPRING
		var first:=rig._v.size()
		rig._arch(z,r)
		var clear:=1.
		var lowest:=Vector3.ZERO
		var course_faces:=0
		for i in range(first,rig._v.size(),4):
			var inside:=true
			for j in 4:
				var p:=rig._v[i+j]
				if absf(p.x)>Bridge.EDGE+.0001:
					inside=false
					continue
				var radii:=Vector2((p.z-z)/r,(p.y-Bridge.SPRING)/rise)
				if radii.length_squared()<clear:
					clear=radii.length_squared()
					lowest=p
			if inside and roundi(rig._colors[i].a*255.) in [Bridge.MARBLE,Bridge.VOUSSOIR]:
				check(rig._n[i].y<0.,"reversed intrados face")
				course_faces+=1
		# The original 23 chords reach cos(pi/46) at their midpoint.
		check(clear>=pow(cos(PI/46.),2.)-.0001,"clearance at span "+str(z)+" at "+str(lowest)+" min "+str(clear))
		check(course_faces==7*(2*roundi(r*1.71)+1),"missing masonry returns at "+str(z))
	rig.free()

func _initialize()->void:
	vault_clearance()
	var bridge:=Bridge.new()
	bridge.build(1,true)
	var mesh:Mesh=bridge.get_child(0).mesh
	sample("bridge",mesh,true)
	var body:=bridge.get_child(-1) as StaticBody3D
	var path:PackedVector3Array=body.get_child(0).shape.get_faces()
	bridge.free()
	var base:=Bridge.new()
	base.build(1,false)
	check(base.get_child(-1).get_child(0).shape.get_faces()==path,"walking and navigation surfaces")
	base.free()
	var walls:=Walls.new()
	walls.set_photo(true)
	for kind in ["gate","shop","house","pagoda","hall","arch","pavilion","tower"]:
		for style in (9 if kind in ["shop","house"] else 3):
			var previous:=0
			for lod in 3:
				var lot:=walls.mesh(kind,style,lod) as ArrayMesh
				var count:=lot.surface_get_array_index_len(0)
				sample("%s_%d_%d"%[kind,style,lod],lot,false,lod==0)
				if lod:check(count<previous,kind+" LOD reduction")
				previous=count
		walls._cache.clear()
	sample("windows",Casements.prototype(),false)
	print("JING ARCH PROFILES ",meshes," meshes, ",triangles," triangles, ",errors," failures")
	quit(1 if errors else 0)
