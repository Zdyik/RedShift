extends SceneTree
## godot --headless --path game -s res://tests/jing_banyan.gd
## Append -- bake to update the three foreground resources.
const Banyan = preload("res://worlds/jing/trees/banyan.gd")
var failures := 0

func verify(ok: bool,reason: String) -> void:
	if ok: return
	if failures<8: printerr("FAIL ",reason)
	failures+=1

func _initialize() -> void:
	var nursery := Banyan.new()
	var bake := "bake" in OS.get_cmdline_user_args()
	var fresh := {}
	for style in 3:
		var sockets := nursery.sockets(style)
		verify(sockets.size()==5,"epiphyte sockets")
		for socket in sockets:
			verify(absf(socket.basis.determinant()-1.)<.001,"invalid basis")
			verify(socket.origin.y>=1.6 and socket.origin.y<=5.,"epiphyte height")
		var count := 1000000
		for lod in 3:
			var start := Time.get_ticks_msec()
			var tree := nursery.build(style,lod)
			var elapsed := Time.get_ticks_msec()-start
			if bake and lod==0:
				verify(ResourceSaver.save(tree,Banyan.path(style),ResourceSaver.FLAG_COMPRESS)==OK,"save")
			var cached := nursery.mesh(style,lod)
			verify(cached==nursery.mesh(style,lod),"cache")
			verify(cached.get_surface_count()==2,"missing material")
			var triangles := 0
			for surface in 2:
				var a := cached.surface_get_arrays(surface)
				var b := tree.surface_get_arrays(surface)
				var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				triangles+=ix.size()/3
				for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
					verify(a[channel]==b[channel],"stale mesh")
				for p in pos: verify(p.is_finite(),"vertex")
				for n in norms: verify(n.is_normalized(),"normal")
				for index in ix: verify(index>=0 and index<pos.size(),"index")
				verify(cached.surface_get_material(surface) is ShaderMaterial,"material")
			var size := cached.get_aabb().size
			verify(size.y>12. and size.y<21.,"height")
			verify(triangles<count,"incorrect detail ordering")
			verify(not fresh.has(size),"duplicated layout")
			fresh[size]=true
			count=triangles
			print("Banyan ",style," / ",lod,"   triangles ",triangles,"   bounds ",size,"   build ms ",elapsed)
	print("Banyan checks ",failures," failures")
	quit(1 if failures>0 else 0)
