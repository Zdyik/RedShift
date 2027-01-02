extends SceneTree
## Probe serialized collision and the two render meshes separately.
## All coordinates are local to the sanctuary, in metres. Run with
## godot --headless --path game -s res://tests/jing_vale_contacts.gd
const HULL:=1
const ROCK:=2
const HAND:=4
const WATER:=8
const UP:=Vector3.UP
const Z:=Vector3.BACK
var faults:=0
var rays:=0
var which:=0
var bodies:Node3D
var space:PhysicsDirectSpaceState3D

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,reason:String)->void:
	if ok:return
	faults+=1
	printerr("FAIL vale ",which," ",reason)

func _layer(faces:PackedVector3Array,flag:int)->void:
	_check(not faces.is_empty() and faces.size()%3==0,"missing triangles on layer %d"%flag)
	var body:=StaticBody3D.new()
	body.collision_layer=flag
	body.collision_mask=0
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var cs:=CollisionShape3D.new()
	cs.shape=shape
	body.add_child(cs)
	bodies.add_child(body)

func _ray(start:Vector3,end:Vector3,flag:=HULL)->Vector3:
	rays+=1
	var query:=PhysicsRayQueryParameters3D.create(start,end,flag)
	query.hit_back_faces=true
	var hit:=space.intersect_ray(query)
	return hit.get("position",Vector3.INF)

func _island()->void:
	# Radial approaches, flat walkable crown, keel, and a landing approach
	# from above. Start the crown probes below the orchard's overhead arch.
	for layer in [HULL,ROCK]:
		var roof_min:=INF
		var roof_max:=-INF
		for i in 8:
			var u:=Z.rotated(UP,i*PI*.25)
			var landing:=u*8.21
			var side:=_ray(u*95.-UP*8.,-UP*8.,layer)
			_check(side.is_finite() and side.dot(u)>15.,"approach %d layer %d"%[i,layer])
			var base:=_ray(landing-UP*76.,landing-UP*.2,layer)
			_check(base.is_finite() and base.y< -11.,"keel %d layer %d"%[i,layer])
			for r in [0.,.032,.071,.094,.32,3.73,7.2,11.17,15.13,17.7]:
				if r==0. and i>0:continue
				var point:Vector3=u*r
				var surface:=_ray(point+UP*.17,point-UP*.3,layer)
				_check(absf(surface.y)<.025,"crown %d %.2f layer %d at %s"%[i,r,layer,str(surface)])
			var top:=_ray(landing+UP*83.,landing-UP*.5,layer)
			_check(top.is_finite() and top.y>=-.1,"vertical approach %d layer %d"%[i,layer])
			roof_min=minf(roof_min,top.y)
			roof_max=maxf(roof_max,top.y)
		print("Vale %d layer %d overhead %.3f to %.3f"%[which,layer,roof_min,roof_max])
	# Central front entry must stay outside any overhead rock or solid wall.
	var entry:=Vector3(0.,0.,22.)
	var pad:=_ray(entry+UP*72.,entry-UP*1.4)
	_check(pad.is_finite() and pad.y>=-.15 and pad.y<1.6,"approach pad "+str(pad))

func _grove(grove:Array)->void:
	var gaps:=0
	for i in grove.size():
		var t:Transform3D=grove[i][1]
		var p:=t.origin
		_check(t.is_finite() and t.basis.determinant()>0.,"tree %d invalid pose"%i)
		# Look through the actual trunk footprint, not the collision LOD.
		# Probe both near and full height to catch exposed roots under a
		# rock arch without mistaking the overhead lintel for the floor.
		var h:=-INF
		for j in 9:
			var foot:=p if j==0 else p+Z.rotated(UP,j*PI*.25)*maxf(.16,.17*t.basis.get_scale().x)
			var below:=_ray(foot+UP*1.75,foot-UP*61.,ROCK)
			if below.is_finite():h=maxf(h,below.y)
		if h>=p.y-.12:continue
		var upper:=_ray(p+UP*6.,p-UP*.12,ROCK)
		if upper.is_finite() and upper.y>=p.y:continue
		gaps+=1
		_check(false,"floating tree %d %s root %s gap %.3f m"%[i,grove[i][0],str(p),p.y-h])
	print("Vale ",which," tree roots ",grove.size()," gaps ",gaps)

func _orchard()->void:
	for layer in [HULL,ROCK]:
		for x:float in [-5.,0.,5.]:
			for y:float in [10.,14.]:
				var pt:=Vector3(x,y,0.)
				var gate:=_ray(pt+Z*45.,pt-Z*45.,layer)
				_check(not gate.is_finite(),"blocked arch at %s layer %d: %s"%[str(pt),layer,str(gate)])
		for p:Vector3 in [Vector3(33.,6.,0.),Vector3(-33.,6.,0.),Vector3(-4.,44.,0.)]:
			_check(_ray(p+Z*44.,p-Z*44.,layer).is_finite(),"missing arch pier "+str(p))

func _basins(checks:PackedVector3Array)->void:
	_check(checks.size()==12,"expected twelve surveyed basins")
	for i in checks.size():
		var c:=checks[i]
		var wet:=_ray(c+UP*7.,c-UP*.5,HAND)
		var bed:=_ray(c+UP*7.,c-UP*.5,HULL)
		_check(absf(wet.y-(c.y-.009))<.015,"pool %d surface %s expected %.3f"%[i,str(wet),c.y-.009])
		_check(absf(bed.y-(c.y-.183))<.019,"pool %d bed %s expected %.3f"%[i,str(bed),c.y-.183])
		for j in 8:
			var pt:=c+Z.rotated(UP,PI*.25*j)*1.3
			var floor_hit:=_ray(pt+UP*.1,pt-UP*.5,HULL)
			_check(absf(floor_hit.y-(c.y-.183))<.046,"pool %d inner bed %d %s"%[i,j,str(floor_hit)])

func _bi()->void:
	var orient:=Basis(Vector3.RIGHT,-.184)*Basis(UP,-.132)
	var centre:=Vector3(0,22.6,-8.5)
	for layer in [HULL,HAND]:
		var axis:=orient.z*19.
		for i in 9:
			var p:=centre
			if i>0:p+=orient*Vector3(cos(PI*.25*i),sin(PI*.25*i),0.)*8.6
			var hole:=_ray(p+axis,p-axis,layer)
			_check(not hole.is_finite(),"bi opening %d layer %d blocked at %s"%[i,layer,str(hole)])
		for a:float in [1.,1.5,2.1,3.,3.8,4.4,5.1,5.9]:
			var p:=centre+orient*Vector3(cos(a),sin(a),0.)*16.
			var face:=_ray(p+axis,p-axis,layer)
			var back:=_ray(p-axis,p+axis,layer)
			_check(face.is_finite() and back.is_finite() and absf((face-back).dot(orient.z)-3.04)<.08,"bi %.2f layer %d slab thickness, faces %s / %s"%[a,layer,str(face),str(back)])
		var gap:=centre+orient*Vector3(cos(.46),sin(.46),0.)*16.
		_check(not _ray(gap+axis,gap-axis,layer).is_finite(),"broken segment should be open")
		var dais:=_ray(Z*7.+UP*4.,Z*7.-UP,layer)
		_check(absf(dais.y-.355)<.02,"observatory floor "+str(dais))

func _terraces(shrines:Array)->void:
	for entry in shrines:
		var centre:Vector3=entry[1]
		var high:=-INF
		var low:=INF
		var peak:=Vector3.ZERO
		for i in 49:
			var p:=centre+Z.rotated(UP,i*PI*.125)*(float(ceili(i/16.))*1.13)
			var floor_hit:=_ray(p+UP*2.,p-UP*.43)
			var surface:=_ray(p+UP*2.,p-UP*.43,ROCK|HAND)
			if maxf(surface.y,floor_hit.y)>high:
				high=maxf(surface.y,floor_hit.y)
				peak=p
			low=minf(low,minf(surface.y,floor_hit.y))
		_check(high-centre.y<.19 and centre.y-low<.19,"shrine floor %.3f, range %.3f..%.3f, peak %s"%[centre.y,low,high,str(peak)])

func _pool_faces(craft:ArrayMesh)->PackedVector3Array:
	var arrays:=craft.surface_get_arrays(0)
	var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var payload:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM0]
	var faces:=PackedVector3Array()
	for i in range(0,idx.size(),3):
		if roundi(float(payload[idx[i]*4+3])*32./255.)!=3:continue
		for j in 3:faces.append(pos[idx[i+j]])
	_check(not faces.is_empty(),"missing pool surfaces")
	return faces

func _overlap()->void:
	# Neighboring mineral lips intentionally overlap. Inspect the highest
	# visible surface at each XZ, not a buried terrace hidden below it.
	var samples:=0
	var dry:=0
	var deep:=0
	var above:=0
	var worst:=0.
	var spot:=Vector3.ZERO
	for x in 37:
		for z in 38:
			var c:=Vector3(x-17.87,0,z-14.73)
			var top:=_ray(c+UP*6.,c-UP*.1,HAND)
			if not top.is_finite():continue
			var wet:=_ray(c+UP*6.,c-UP*.1,WATER)
			if not wet.is_finite() or top.y-wet.y>.015:continue
			var ground:=_ray(c+UP*13.,c-UP*.2,ROCK)
			if ground.is_finite() and ground.y>top.y:continue
			samples+=1
			var hit:=_ray(c+UP*8.,c-UP*.1)
			if not hit.is_finite():
				dry+=1
				continue
			if hit.y>top.y+.17:above+=1
			var depth:=top.y-hit.y
			if depth>.43:deep+=1
			if depth>worst:
				worst=depth
				spot=top
	print("Pool grid sampled ",samples," missing ",dry," raised ",above," deep ",deep," max ",worst," at ",spot)
	_check(samples>240 and dry==0 and deep==0 and above==0,"mismatched pool bed")

func _run()->void:
	space=root.world_3d.direct_space_state
	for i in 3:
		which=i
		var mesh:=load("res://worlds/jing/materials/vale%d.res"%i) as ArrayMesh
		_check(mesh!=null,"missing resource")
		if not mesh:continue
		var craft:ArrayMesh=mesh.get_meta("carving")
		var hull:PackedVector3Array=mesh.get_meta("collision")
		var aabb:=mesh.get_aabb()
		_check(aabb.is_finite() and aabb.size.y>=48. and aabb.size.y<148. and aabb.size.x<190. and aabb.size.z<162.,"abnormal bounds "+str(aabb))
		for v in hull:
			if not v.is_finite():
				_check(false,"invalid hull vertex")
				break
		bodies=Node3D.new()
		root.add_child(bodies)
		_layer(hull,HULL)
		_layer(mesh.get_faces(),ROCK)
		_layer(craft.get_faces(),HAND)
		if i==1:_layer(_pool_faces(craft),WATER)
		await physics_frame
		await physics_frame
		_island()
		_grove(mesh.get_meta("grove"))
		_terraces(mesh.get_meta("shrines"))
		match i:
			0:_orchard()
			1:
				_basins(mesh.get_meta("checks"))
				_overlap()
			2:_bi()
		bodies.free()
	print("VALE CONTACTS ",rays," rays, ",faults," failures")
	quit(int(faults>0))
