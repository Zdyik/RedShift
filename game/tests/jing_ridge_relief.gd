extends SceneTree
## Check the relief atlas, neighbouring LODs, outcrop contacts and
## directional relief on the two sides of the high pass without a GPU.
const Atlas=preload("res://worlds/jing/atlas.gd")
const Land=preload("res://worlds/jing/terrain.gd")
const Heights=preload("res://worlds/jing/ridge_light.gd")
const Ribs=preload("res://worlds/jing/ridge_crags.gd")
var faults:=0

func check(ok:bool,what:String)->void:
	if ok:return
	if faults<8:printerr("FAIL ",what)
	faults+=1

func _initialize()->void:
	run.call_deferred()

func map_check()->void:
	var cache:=Heights.new()
	var h:=PackedFloat32Array()
	h.resize((Land.STEP+2)*(Land.STEP+2))
	var longest:=0
	var probes:=0
	for width in [64,128,256,512,1024,2048]:
		for s in [-1,1]:
			var key:=Vector3i(s*width-24576,-s*width-12288,width)
			var side:int=width/Heights.PITCH
			for j in range(-1,Land.STEP+1):
				for i in range(-1,Land.STEP+1):
					h[(j+1)*(Land.STEP+2)+i+1]=203.+float(i-3*j)*width/Land.N
			var start:=Time.get_ticks_usec()
			cache.record(key,h,Land.N)
			longest=maxi(longest,Time.get_ticks_usec()-start)
			for z in side:
				for x in side:
					var value:=cache.field.get_pixel(posmod(key.x/Heights.PITCH+x,Heights.SIDE),posmod(key.y/Heights.PITCH+z,Heights.SIDE)).r
					check(is_equal_approx(value,203.+(x-3*z)*Heights.PITCH),"lattice phase or tile seam")
					probes+=1
	check(cache.dirty,"cache never dirtied")
	cache.publish()
	check(not cache.dirty,"unpublished page")
	print("Terrain horizon samples ",probes," max page cost ",longest," us")

# The outer 2048 m patch and the two 1024 m patches touching its
# western edge have the same pitch. Compare the actual uploaded vertices,
# contact heights and interpolation used for the outermost tree sectors.
func horizon_grid(terrain:Land)->void:
	var stand:=preload("res://worlds/jing/ridgeline.gd").new()
	var start:=Vector2(-20480,-12288)
	var adjacent:=PackedFloat32Array()
	var crest:=PackedFloat32Array()
	var count:=0
	for key:Vector3i in [Vector3i(-20480,-12288,2048),Vector3i(-21504,-12288,1024),Vector3i(-21504,-11264,1024)]:
		terrain._build(key)
		var tile:MeshInstance3D=terrain.tiles[key]
		var data:=tile.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var n:=Land.resolution(key.z)
		var h:PackedFloat32Array=tile.get_meta("h")
		check(key.z/n==32,"lost outer crest sampling")
		check(vertices.size()==(n+1)*(n+1)+4*n,"skirt count")
		check(indices.size()==6*(n*n+4*n),"terrain index count")
		for j in n+1:
			if key.z==2048:crest.append(vertices[j*(n+1)].y)
			elif j<n or key.y==-11264:adjacent.append(vertices[j*(n+1)+n].y)
		var base:=Vector2(key.x,key.y)
		for z in range(0,n,3):
			for x in range(0,n,3):
				var p:=base+Vector2(x*32+17,z*32+6)
				var expected:=stand._slope(p,base,key.z,h)
				check(absf(terrain.height(p)-expected.y)<.0005,"tree and render heights disagree")
				count+=1
	check(crest==adjacent,"height discontinuity between outer and middle grid")
	check(terrain.height(start)==crest[0],"wrong root origin")
	stand.free()
	print("Outer ridge shared edge ",crest.size()," samples; root probes ",count)

func fronts(terrain:Land)->void:
	var atlas:=terrain.atlas
	var center:Vector2=atlas.sites[Atlas.CITIES[2]].pos
	for side in [1,-1]:
		var height:=-1.
		var wide:=0
		var site:=Vector2.ZERO
		for step in range(-760,761,25):
			var highest:=0.
			for cross_step in range(-410,411,15):
				var along:=Vector2(.948,-.318) if side==1 else Vector2(.221,.975)
				var pivot:=Vector2(1217.,-786.) if side==1 else Vector2(-1245.,896.)
				var p:=center+pivot+along*step+along.orthogonal()*cross_step
				var h:=atlas.sample(p).x
				highest=maxf(highest,h)
				if h>height:
					site=p
					height=h
			if highest>320.:wide+=1
		print("Divide ",side," crest ",site," peak ",height," above 320m in transects ",wide)
		check(height>410. and height<780. and wide>14,"no sustained ridge")
		var square:=(site/64.).floor()*64.
		terrain.rebase(square)
		var total:=0
		for j in range(-1,2):
			for i in range(-1,2):
				var k:=Vector3i(int(square.x)+i*64,int(square.y)+j*64,64)
				terrain._build(k)
				var tile:MeshInstance3D=terrain.tiles[k]
				var stand:=tile.get_node_or_null("GraniteRibs") as MultiMeshInstance3D
				if not stand:continue
				var body:=tile.get_node("GraniteContact") as StaticBody3D
				var solid:=body.get_child(0) as CollisionShape3D
				var detail:=stand.multimesh.mesh
				var points:=detail.get_faces()
				var raw:PackedVector3Array=solid.shape.get_faces()
				total+=stand.multimesh.instance_count
				check(points.size()*stand.multimesh.instance_count==raw.size(),"collision mismatch")
				check(stand.material_override==terrain.surface,"detached terrain projection")
				for v in raw:
					check(v.is_finite(),"invalid granite")
				for u in range(0,raw.size(),points.size()):
					# Every finger shares a buried bottom and a sealed crown.
					# A hull must rise above and descend below the surrounding grid.
					var upper:=false
					var lower:=false
					for ix in range(u,u+points.size(),131):
						var q:=raw[ix]
						var xy:=Vector2(k.x+q.x,k.y+q.z)
						check(atlas.road_distance(xy)>30.,"blocked pass")
						var floor_h:=terrain.height(xy)
						if q.y>floor_h:upper=true
						if q.y<floor_h:lower=true
					check(upper and lower,"unseated formation")
		check(total>9,"barren ridge")
		print("Formation contact sets ",total)

func run()->void:
	map_check()
	var atlas:=Atlas.new()
	atlas.photo=true
	var land:=Land.new()
	land.setup(atlas)
	root.add_child(land)
	fronts(land)
	horizon_grid(land)
	land.free()
	print("RIDGE RELIEF ",faults," failures")
	quit(int(faults>0))
