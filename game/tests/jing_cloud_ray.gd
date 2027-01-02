extends SceneTree
const Ray = preload("res://worlds/jing/cloud_ray.gd")
var misses:=0

func _expect(ok:bool,message:String)->void:
	if ok:return
	misses+=1
	if misses<7: push_error(message)

func _initialize()->void:
	for photo:bool in [true,false]:
		var mesh:=Ray.build(photo)
		_expect(mesh.get_surface_count()==1,"flight batch")
		var a:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var tags:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var faces:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var hits:={}
		var shell:=AABB()
		var gill_pairs:=[0,0]
		var previous_side:=0
		var tail_root:=0
		var tail_tip:=0
		for i in points.size():
			_expect(normals[i].is_normalized() and points[i].is_finite(),"normal or position")
			hits[tags[i].x]=true
			if tags[i].x==Ray.MANTLE:
				shell=shell.expand(points[i])
				if absf(points[i].x)<.13 and absf(points[i].z)<.21:
					_expect(normals[i].y*points[i].y>0.,"inverted skin")
			if tags[i].x==Ray.GILL:
				_expect(points[i].y<0.,"gill above the belly")
				var side:=int(points[i].x>0.)
				if i==0 or tags[i-1].x!=Ray.GILL or side!=previous_side or absf(points[i-1].x)-absf(points[i].x)>.15:
					gill_pairs[side]+=1
				previous_side=side
			if tags[i].x==Ray.WHIP:
				if tags[i].y<.001:tail_root+=1
				if tags[i].y>.999:tail_tip+=1
		_expect(gill_pairs==[5,5],"gill placement")
		_expect(tail_root>=8 and tail_root==tail_tip,"tail motion chart")
		_expect(hits.size()==7,"detail loss")
		_expect(absf(shell.size.x/shell.size.z-2.2)<.12,"disc proportions")
		for i in range(0,faces.size(),3):
			var b:=points[faces[i]]
			var c:=points[faces[i+1]]
			var d:=points[faces[i+2]]
			_expect((b-c).cross(c-d).length_squared()>1.e-22,"collapsed face")
		print("Ray photo ",photo," ",points.size()," vertices, disc ",shell," failures ",misses)
	quit(int(misses!=0))
