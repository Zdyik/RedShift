extends SceneTree
## Verify the actual baked granite, including streamed low-detail indices,
## the planted sockets on each rotated deck and the trunk collision count.
const Walls=preload("res://worlds/jing/taixu_cliffs.gd")
const Relics=preload("res://worlds/jing/relics.gd")
const Contacts=preload("res://worlds/jing/rock_contacts.gd")
const Garden=preload("res://worlds/jing/flora.gd")
const Heights=preload("res://worlds/jing/taixu_heights.gd")
const Trunks=preload("res://worlds/jing/trees/trunk_contacts.gd")
var faults:=0

func _expect(test:bool,label:String)->void:
	if test:return
	if faults<8:push_error(label)
	faults+=1

func _verify(m:ArrayMesh,form:int)->void:
	var data:=m.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var mask:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var edges:={}
	var occluded:=0
	var low:=0
	for k in v.size():
		_expect(v[k].is_finite() and n[k].is_normalized(),"Invalid vertex")
		_expect(v[k].y<0. and v[k].y> -58.,"Landing interference")
		if mask[k].x<.71:occluded+=1
		if v[k].y< -24. and v[k].slide(Vector3.UP).length()>10.:low+=1
	for k in range(0,indices.size(),3):
		for j in 3:
			var a:=indices[k+j]
			var b:=indices[k+(j+1)%3]
			var pair:=Vector2i(mini(a,b),maxi(a,b))
			edges[pair]=edges.get(pair,0)+(1 if a<b else 3)
	for count in edges.values():
		_expect(count==4,"Nonmanifold or open fissure")
	var faces:=Contacts._surface(m,13200)
	_expect(faces.size()<=39600 and faces.size()>12000,"Contact budget")
	_expect(occluded>500 and low>200,"Missing occlusion or broad undercut")
	_expect(m.get_meta("sockets").size()>12,"Too few planting sites")
	print("Undercliff ",form,"  solid faces ",indices.size()/3,"  contact ",faces.size()/3,"  exposed toes ",low,"  sheltered ",occluded)

func _initialize()->void:
	var cliffs:=Walls.new()
	var kit:=Relics.new()
	var garden:=Garden.new()
	var trunks:=Trunks.new()
	for form in 3:_verify(Walls.SCARPS[form],form)
	for photo:bool in [false,true]:
		garden.set_photo(photo)
		for x:float in [-112.,-68.,68.,-144.,10.,148.]:
			var form:=0 if x==-112. or x==10. else (1 if x<0. else 2)
			var group:=Node3D.new()
			group.position.x=x
			var isle:=kit.make("bench%d"%form)
			group.add_child(isle)
			isle.scale=Vector3.ONE*(1. if x==-112. else (1.13 if x==10. else (.72 if absf(x)==68. else (.64 if x== -144. else .59))))
			isle.rotation.y=x*.071
			cliffs.mount(group,isle,form,{"garden":garden,"trunks":trunks},photo)
			var planted:=0
			for item in group.get_children():
				if item is MultiMeshInstance3D:
					planted+=item.multimesh.instance_count
			var body:=group.get_node("LedgePines")
			_expect(planted>=6 and planted==body.get_child_count(),"Pine sockets or contact count")
			var mass:MeshInstance3D=group.get_node("PendantCliffs")
			var lowest:float=float(Heights.DECK.y)+mass.get_aabb().position.y*isle.scale.y
			_expect(lowest>280. and mass.get_aabb().end.y<0.,"Underhang clearance")
			var hanging:MeshInstance3D=mass.get_node("ClingingRoots")
			_expect(hanging.get_aabb().end.y<0.,"Hanging roots rising above deck")
			var blocked:=false
			for trunk:CollisionShape3D in body.get_children():
				for contact:Vector3 in trunk.shape.get_faces():
					var p:=trunk.transform*contact
					if p.y<-.25:continue
					if p.slide(Vector3.UP).length()<21.*isle.scale.x:blocked=true
					if (x== -112. or absf(x)==68.) and absf(p.z)<2.3:blocked=true
			_expect(not blocked,"Trunk obstructs bridge or landing")
			_expect(mass.transform==isle.transform,"Crag alignment")
			_expect(mass.get_node("ClingingRoots").mesh==Walls.ROOTS[form],"Roots detached")
			group.free()
	print("TAIXU GRANITE ",faults," failures")
	quit(int(faults>0))
