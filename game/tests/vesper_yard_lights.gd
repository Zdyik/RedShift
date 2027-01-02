extends SceneTree
## Check the reflection records against installed fixtures across a block
## change, including the three rows of contact data for an empty neighbour.
const Stage=preload("res://scripts/vesper/streetscape.gd")
const Plan=Stage.Plan
func _initialize():
	var scene:=Stage.new()
	var failed:=check_casting()
	for district in Plan.STOPS.size():
		var c:Vector2i=Plan.STOPS[district]
		var b:=Stage.Batch.new(scene.palette)
		b.ground=Stage.Batch.GroundContacts.new()
		for face in 4:
			scene.shops.build(b,c,district,0,face,1)
		scene.avenue.build(b,c,district,0)
		var blocks:={c:b.root}
		for offset in [Vector2i.ZERO,Vector2i.ONE,Vector2i.LEFT]:
			var centre:Vector2i=c+offset
			scene.reflect_signs(blocks,centre,c)
			var index:int=3*(4-offset.x-3*offset.y)
			var lights:=scene.yard_lights
			if lights.get_pixel(16,index).a!=34.:failed+=1
			var lamp:Color=scene.shops.GOLD if district==1 or district==5 else scene.shops.PALE
			if not near_color(lights.get_pixel(16,index+2),lamp.srgb_to_linear()):failed+=1
			for j in 16:
				var slot:=lights.get_pixel(j,index)
				var extra:=lights.get_pixel(j,index+2)
				if slot.a<=.5 or absf(absf(extra.a-slot.r)-5.45)>.08 or absf(slot.b-.5*(slot.r+slot.g))>.065:
					failed+=1
				var position:=Plan.CENTRE+Basis(Vector3.UP,(j>>2)*PI*.5)*Vector3(extra.a,3.02,-4.33)
				var matched:=false
				for n in b.root.get_children():
					if n is OmniLight3D and n.position.distance_to(position)<.066 and near_color(n.light_color.srgb_to_linear(),extra):
						matched=true
						break
				if not matched:failed+=1
			for row in 9:
				if row*3==index:continue
				if lights.get_pixel(16,row*3).a!=.0 or lights.get_pixel(0,row*3).a!=.0:failed+=1
		b.root.free()
	print("YARD 6 districts, 3 streaming positions, 288 slots, failures ",failed)
	quit(int(failed>0))
func near_color(a:Color,b:Color)->bool:
	return maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))<.003

# All five openings must pass through a single closed shell. A change of
# sampling step in the baker can otherwise introduce a pinched quad.
func check_casting()->int:
	var source=preload("res://assets/vesper/pressure_kit.res")
	var ar:=source.surface_get_arrays(0)
	var idx:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
	var surface:PackedByteArray=ar[Mesh.ARRAY_CUSTOM0]
	var points:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=ar[Mesh.ARRAY_NORMAL]
	var visibility:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV2]
	var edges:={}
	var wheel:={}
	var faces:=0
	var errors:=0
	var blocked:=0
	var clear:=0
	for uv in visibility:
		if not uv.is_finite() or uv.x<0. or uv.y<0. or uv.x>1.001 or uv.y>1.001:errors+=1
		if uv.y<.25:blocked+=1
		if uv.y>.75:clear+=1
	if not clear or not blocked:errors+=1
	for i in range(0,idx.size(),3):
		var a:=idx[i]
		var b:=idx[i+1]
		var c:=idx[i+2]
		var cross:=(points[c]-points[a]).cross(points[b]-points[a])
		if not cross.is_finite() or cross.length_squared()<1.e-21:errors+=1
		if cross.dot(normals[a]+normals[b]+normals[c]) < -1.e-9:errors+=1
		if roundi(surface[a*4+3]*32./255.)!=8:continue
		faces+=1
		for n in 3:
			var v:=idx[i+n]
			var w:=idx[i+(n+1)%3]
			wheel[v]=true
			var key:=Vector2i(mini(v,w),maxi(v,w))
			edges[key]=edges.get(key,0)+1
	for key in edges:
		if edges[key]!=2:errors+=1
	if wheel.size()-edges.size()+faces!=2-2*5:errors+=1
	print("Kit triangles ",idx.size()/3,", wheel faces ",faces,", wheel edges ",edges.size(),", failures ",errors)
	return errors
