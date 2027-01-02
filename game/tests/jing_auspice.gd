extends SceneTree
## Ensure both budget levels retain the primary gaps, keratin and tail.
const Birds=preload("res://worlds/jing/auspice_birds.gd")
var failed:=0

func _expect(ok:bool,why:String)->void:
	if ok:return
	if failed<4:push_error(why)
	failed+=1

func _initialize()->void:
	for kind:String in ["phoenix","crane"]:
		for high:bool in [false,true]:
			var mesh:=Birds.build(kind,high)
			_expect(mesh.get_surface_count()==1,"draw count")
			_expect(mesh.surface_get_material(0) is ShaderMaterial,"plumage missing")
			var arrays:=mesh.surface_get_arrays(0)
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			var pigment:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			var whites:=0
			var blacks:=0
			var crown:=0
			var eyes:=0
			var left:=0
			var right:=0
			var train:=0
			var legs:=0
			for i in verts.size():
				var code:=roundi(pigment[i].a*255.)
				var arm:=roundi(uvs[i].x)
				_expect(verts[i].is_finite() and normals[i].is_normalized(),"non-unit normal")
				if kind=="crane":
					# The dark panel sits behind the forearm. A black tip
					# here would be a different species.
					if arm==1 and code==2 and absf(verts[i].x)>1.35 and pigment[i].v>.61:whites+=1
					if arm==1 and code==1 and verts[i].z>.38 and absf(verts[i].x)<.78 and pigment[i].v<.3:blacks+=1
					if code==0 and verts[i].z<-.88 and pigment[i].r>.49 and pigment[i].g<.16:crown+=1
				if code==6:eyes+=1
				if arm==4:legs+=1
				if code==4:train+=1
				if arm==1 and code==2:
					if verts[i].x<0.:left+=1
					else:right+=1
			if kind=="crane":
				_expect(whites>20 and blacks>20 and crown>0,"crane crown or primary/secondary partition")
			_expect(eyes>0 and left==right and right>50,"incomplete primaries or eyes")
			_expect((legs>0)==(kind=="crane") and (train>0)==(kind=="phoenix"),"tail or legs")
			var lods:Array=mesh.get("_surfaces")[0]["lods"]
			_expect(lods.size()==4,"two additional levels required")
			var count:int=arrays[Mesh.ARRAY_INDEX].size()
			for l in range(1,lods.size(),2):
				var bytes:PackedByteArray=lods[l]
				_expect(bytes.size()/2<count,"LOD did not simplify")
				count=bytes.size()/2
				var reach:=Vector3.ZERO
				for q in count:
					var idx:=bytes.decode_u16(q*2)
					_expect(idx<verts.size(),"index out of range")
					reach=reach.max(verts[idx].abs())
				_expect(reach.x>1.57 and reach.z>(2.9 if kind=="phoenix" else 1.2),"silhouette loss")
			print(kind," high ",high," vertices ",verts.size()," hand ",right," train ",train)
	print("Avian ",failed," failures")
	quit(int(failed>0))
