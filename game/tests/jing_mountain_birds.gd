extends SceneTree
const Birds=preload("res://worlds/jing/mountain_birds.gd")
var misses:=0

func _expect(ok:bool,message:String)->void:
	if ok:return
	if misses<6:push_error(message)
	misses+=1

func _initialize()->void:
	for kind:String in ["eagle","bluebird"]:
		for high:bool in [true,false]:
			var bird:=Birds.build(kind,high)
			_expect(Birds.build(kind,high)==bird and bird.get_surface_count()==1,"mesh cache and batch")
			var mat:=bird.surface_get_material(0) as ShaderMaterial
			var blue:=kind=="bluebird"
			_expect(mat.shader!=null and mat.get_shader_parameter("bluebird")==blue and mat.get_shader_parameter("fine")==high,"missing shader profile")
			var arrays:=bird.surface_get_arrays(0)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			var pigment:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var joins:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
			var tips:=[0,0]
			var tail:=0
			var crest:=0
			var pupil:=0
			var talon:=0
			var cover:=0
			var fingers:={}
			for i in points.size():
				var p:=points[i]
				var kind_id:=roundi(pigment[i].a*255.)
				var bone:=roundi(joins[i].x)
				_expect(p.is_finite() and normals[i].is_normalized() and uvs[i].is_finite(),"vertex defect")
				if kind_id==6:pupil+=1
				if bone==4:talon+=1
				if bone==2 and kind_id==4:tail+=1
				if bone==3 and kind_id==9 and p.y>.33:crest+=1
				if bone==1 and kind_id==8:cover+=1
				if bone==1 and kind_id==2:
					tips[int(p.x>0.)]+=1
					if p.x>1. and uvs[i].y>.99:fingers[joins[i].y]=true
			_expect(tips[0]>80 and tips[0]==tips[1] and fingers.size()>=4,"asymmetric or missing primaries")
			_expect(pupil>0 and talon>0 and cover>400,"missing eyes, feet or covert feathers")
			_expect((tail>0)==blue and (crest>0)==blue,"species-specific silhouette")
			var levels:Array=bird.get("_surfaces")[0]["lods"]
			_expect(levels.size()==4,"missing index levels")
			var count:int=arrays[Mesh.ARRAY_INDEX].size()
			for l in range(1,levels.size(),2):
				var bytes:PackedByteArray=levels[l]
				_expect(bytes.size()/2<count,"simplification missing")
				count=bytes.size()/2
				var reach:=Vector3.ZERO
				for q in count:
					var idx:=bytes.decode_u16(2*q)
					_expect(idx<points.size(),"index out of range")
					reach=reach.max(points[idx].abs())
				_expect(reach.x>(1.22 if blue else 1.48) and reach.z>(2.74 if blue else .82),"outer feather dropped")
			print(kind," high ",high,", vertices ",points.size(),", slotted feathers ",fingers.size(),", covers ",cover,", pennants ",tail)
	print("MOUNTAIN BIRDS ",misses," failures")
	quit(int(misses>0))
