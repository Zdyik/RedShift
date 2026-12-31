extends SceneTree
## godot --path game --headless --script res://tests/sign_craft.gd
## Validate the real names, including procedural variations beyond the tour.
const Type=preload("res://scripts/vesper/typecase.gd")
const Ballast=preload("res://scripts/sign_ballast.gd")
const Access=preload("res://scripts/vesper/access.gd")
const Kit=preload("res://scripts/relay_block_kit.gd")
const Blocks=preload("res://scripts/relay_metropolis.gd")
const FIT:=Vector2(4.31,.562)
const DEPTH:=.067
var host:=Node3D.new()
var faults:=0
var checked:=0
var faces:={}

func check(ok:bool,why:String)->void:
	if not ok:
		printerr("FAIL ",why)
		faults+=1

func inspect(tenant:String,face:Font)->void:
	var word:=Type.Fonts.wordmark(tenant,face)
	faces[face]=true
	for ch in word:
		check(face.has_char(ch.unicode_at(0)),word+" missing "+ch+" in "+face.resource_path)
	check(face!=Type.Fonts.SPEED or not word.contains("Z"),word+" overlapping outline")
	var row:=Type.raised(host,word,face,Vector3.ZERO,0.,FIT,DEPTH,Color.WHITE,.8,true)
	var mesh:=row.mesh
	var box:=row.transform*mesh.get_aabb()
	check(box.size.x<=FIT.x+.0001 and box.size.y<=FIT.y+.0001 and box.size.y>.04,word+" size")
	check(absf(box.position.z+.0005)<.00001 and absf(box.size.z-DEPTH)<.00001,word+" seating")
	check(mesh.get_surface_count()==2,word+" missing metal or seat")
	if mesh.get_surface_count()==2:
		var a:=mesh.surface_get_arrays(0)
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var norm:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var flipped:=0
		for i in range(0,index.size(),3):
			var x:=index[i]
			var y:=index[i+1]
			var z:=index[i+2]
			var plane:=(p[z]-p[x]).cross(p[y]-p[x])
			if plane.dot(norm[x]+norm[y]+norm[z])<-.00000001:flipped+=1
		check(flipped==0,word+" reversed triangles "+str(flipped))
	row.free()
	checked+=1

func _initialize()->void:
	root.add_child(host)
	for i in Access.TITLES.size():
		var title:String=Access.TITLES[i]
		inspect(title,Type.Fonts.building(title,i))
	check(faces.size()==Access.TITLES.size(),"Vesper district wordmarks repeat")
	for face:Font in [Type.ADDRESS,Type.ROMAN,Type.SERIAL]:
		for label in ["192-192 A","000-383 B","456-789 C","107 – 112","D0","R3-1926"]:
			inspect(label,face)
	var cyan:=Color("42efff")
	var milk:=Type.SurfaceType.pigment(cyan,"glass")
	check(milk.b-milk.r<.12 and milk.get_luminance()>.6,"Diffuser stock colour")
	for pigment:Color in [Type.BRASS,Color("332719"),Color("ff5233"),Color("64ff81")]:
		check(Type.SurfaceType.pigment(pigment,"paint")==pigment,"Safety and print colours")
	for tenant in Kit.APARTMENTS+Kit.SHOPS+["GIDO'S CURIOS","NOODLES · 24H","PARTS & SPARES","STAR CHARTS"]:
		inspect(tenant,Type.Fonts.shop(tenant))
	for bay in Blocks.STORES:
		for tenant in bay:inspect(tenant,Type.Fonts.shop(tenant))
	for i in Access.DISTRICT_WORDS.size():
		for prefix in Access.DISTRICT_WORDS[i]:
			for suffix in Access.BUILDINGS:
				var title:String=prefix+" "+suffix
				inspect(title,Type.Fonts.building(title,i))
	check(Ballast._crackle().data.size()>0,"Empty starter noise")
	print("SIGN CRAFT ",checked," names, ",faces.size()," faces, ",faults," failures")
	host.free()
	quit(int(faults>0))
