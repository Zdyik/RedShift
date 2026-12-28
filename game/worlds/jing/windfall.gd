extends RefCounted
## Fallen stems catch on the downhill side of living trees. The source scan's
## local X is along the grain. Y=0 sits just above the worn lower surface.
var stem: Mesh
var caps: Mesh
var bark := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()

func _init() -> void:
	var scene := preload("materials/forest/deadwood/dead_tree_trunk_2k.gltf").instantiate()
	var instance := scene as MeshInstance3D
	if not instance: instance = scene.find_children("*","MeshInstance3D",true,false)[0]
	stem = instance.mesh
	scene.free()
	bark.shader = preload("windfall.gdshader")
	bark.set_shader_parameter("skin",preload("materials/forest/deadwood/textures/dead_tree_trunk_diff_2k.jpg"))
	bark.set_shader_parameter("vein",preload("materials/forest/deadwood/textures/dead_tree_trunk_nor_gl_2k.jpg"))
	bark.set_shader_parameter("arm",preload("materials/forest/deadwood/textures/dead_tree_trunk_arm_2k.jpg"))
	caps = _brackets()

func populate(key: Vector2i,start: Vector2,owner: Node3D,site: Dictionary,atlas,ground,
		trees: PackedVector3Array,marks: PackedVector3Array) -> void:
	rng.seed = hash(key)+237715
	var occupied := PackedVector2Array()
	# Each owner has a complete tree list only inside its own 64 m patch.
	# Allow for the flared end of the scan and a neighbouring root collar.
	var interior := Rect2(start,Vector2(64.,64.)).grow(-.56)
	var box := stem.get_aabb()
	var reach := maxf(absf(box.position.x),absf(box.end.x))
	for item in trees:
		if rng.randf()>.24 or occupied.size()>=5: continue
		var trunk := Vector2(item.x,item.y)
		var outward := Vector2.from_angle(rng.randf()*TAU)
		var p := trunk+outward*rng.randf_range(1.48,3.15)
		var q: Vector2 = (p-site.pos).abs()
		if maxf(q.x,q.y)<(572. if site.city>=0 else 91.): continue
		if site.city in [0,1] and q.x<224. and q.y<776.: continue
		if site.city==2 and Rect2(532,406,220,105).has_point(p-site.pos): continue
		if site.sacred and (p-site.pos).distance_to(atlas.TREE)<43.: continue
		var road: float = atlas.road_distance(p)
		if road<8.4 or (site.rice and atlas.field(site,p,road)>.02): continue
		var h: float = ground.height(p)
		if h<1.2 or h>287.: continue
		var run := outward.orthogonal().rotated(rng.randf_range(-.52,.52))
		var scale := rng.randf_range(.78,1.43)
		var span := run*(1.37*scale)
		var extent := run*(reach*scale)
		if not (interior.has_point(p-extent) and interior.has_point(p+extent)): continue
		var blocked := false
		for tree in trees:
			var at := Vector2(tree.x,tree.y)
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,p-extent,p+extent))<.31:
				blocked = true
				break
		for other in occupied:
			if other.distance_squared_to(p)<22.: blocked = true
		if blocked: continue
		# Fit seven contacts, rejecting highly concave or convex areas.
		var first: float = ground.height(p-span)
		var last: float = ground.height(p+span)
		var dh := last-first
		if absf(dh)>.61*scale: continue
		var above := -INF
		var below := INF
		for j in 7:
			var s := j/6.
			var lift: float = ground.height(p+span*(s*2.-1.))-lerpf(first,last,s)
			above = maxf(above,lift)
			below = minf(below,lift)
		if above-below>.104*scale: continue
		var along := Vector3(run.x,dh/(span.length()*2.),run.y).normalized()
		var crosswise := along.cross(Vector3.UP).normalized()
		var frame := Basis(along,crosswise.cross(along),crosswise)
		var thickness := rng.randf_range(.97,1.6)*scale
		var height := (first+last)*.5+above*.46+below*.54-.015*thickness
		var fallen := MeshInstance3D.new()
		fallen.name = "Windfall%d"%occupied.size()
		fallen.mesh = stem
		fallen.lod_bias = .28
		fallen.material_override = bark
		fallen.transform = Transform3D(frame.scaled_local(Vector3(scale,thickness,thickness)),
			Vector3(p.x-start.x,height,p.y-start.y))
		fallen.visibility_range_end = 40.
		owner.add_child(fallen)
		occupied.append(p)
		for j in 8:
			var pos := p+span*(-.94+.26*j)
			marks.append(Vector3(pos.x,pos.y,6.))
		if rng.randf()<.55:
			var fungus := MeshInstance3D.new()
			fungus.mesh = caps
			fungus.position = Vector3(rng.randf_range(-.51,.47),.122,.043)
			fungus.scale = Vector3.ONE*rng.randf_range(.73,1.17)
			fungus.visibility_range_end = 21.
			fungus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fallen.add_child(fungus)

# Irregular, overlapping bracket fungi, with a pale growing lip and pores
# underneath. Radii vary at each azimuth rather than scaling a flat disk.
func _brackets() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed = 471259
	var cap_centres := [Vector3(-.112,.014,.0),Vector3(-.047,-.013,.018),
			Vector3(.054,.006,.012),Vector3(.106,-.029,.022),Vector3(.037,.034,-.004)]
	for center: Vector3 in cap_centres:
		var radius := rng.randf_range(.044,.11)
		var idx := cap_centres.find(center)*105
		for i in 15:
			var phase := -1.36+i*.193
			var limb := Vector3(sin(phase),0.,cos(phase))
			var undulate := radius*(1.+.09*sin(i*2.61+idx)+.12*cos(i*.84))
			for j in 7:
				var r: float = [.0,.51,.73,.92,1.,.98,.04][j]
				var h: float = [.06,.11,.073,.045,-.005,-.06,-.13][j]
				var pos := center+limb*r*undulate
				pos.y += radius*(h+.08*sin(i*.67)*r+.13*limb.x*r)
				mesh.set_color(Color(["351e11","753d1b","4b2817","a96032","dfbb84","ba9863","5c4734"][j]).srgb_to_linear())
				mesh.set_uv(Vector2(phase+idx*.14,r))
				mesh.set_uv2(Vector2(1. if j>=5 else 0.,sin(idx*.01)))
				mesh.add_vertex(pos)
				if i>0 and j>0:
					var k := idx+i*7+j
					if j==1:
						for m in [idx,k-7,k]: mesh.add_index(m)
					else:
						for m in [k-8,k-7,k,k-8,k,k-1]: mesh.add_index(m)
	mesh.generate_normals()
	var finish := ShaderMaterial.new()
	finish.shader = preload("conk.gdshader")
	mesh.set_material(finish)
	return mesh.commit()
