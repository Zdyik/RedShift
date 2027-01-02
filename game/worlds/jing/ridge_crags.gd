extends RefCounted
## Interlocking outcrops pinned to the actual elevation grid. The root of
## every formation is a terrain vertex carried between successive LODs.
## No geometry is spawned along the routes, farms or summit settlements.
const Sites=preload("peak_sites.gd")
const PITCH:=16
const SIDES:=16
const LEVELS:=[-4.38,-3.21,-2.12,-1.53,-1.06,-.74,-.41,-.19,-.07,.08,.17,.28,.43,.51,.62,.71,.87,.94,1.]
var models:Dictionary={}
var faces:Dictionary={}

func _loft(seed_value:int)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value*785+4880
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var masks:=PackedVector2Array()
	var colors:=PackedColorArray()
	var near:=PackedInt32Array()
	var mid:=PackedInt32Array()
	var far:=PackedInt32Array()
	# Each finger has its own fracture plane, dip, vertical grooves and
	# crown. Centre and outriggers overlap below their eroded notches.
	for finger in 3:
		var side:=float([0,1,-1][finger])
		var offset:=Vector3(.53*side,0.,rng.randf_range(-.43,.43)*absf(side))
		var scale:=Vector3.ONE if finger==0 else Vector3(
			rng.randf_range(.41,.68),rng.randf_range(.47,.96),rng.randf_range(.54,.81))
		var dip:=rng.randf_range(-.48,.52)
		var tilt:=rng.randf_range(-.36,.31)
		var lean:=rng.randf_range(-.22,.23)
		var shelf:=rng.randf_range(.17,.38)
		var raw:=PackedVector2Array()
		for k in SIDES:
			var angle:=TAU*(k+rng.randf_range(-.24,.24))/SIDES
			var v:=Vector2.from_angle(angle)
			# A slightly flattened cross section gives an array of broad
			# planes with a few sharp fissures running their entire height.
			var gain:=rng.randf_range(.72,.96) if k%5!=2 else rng.randf_range(.39,.72)
			raw.append(v*gain/pow(pow(v.x,4.)+pow(v.y,4.),.25))
		var start:=verts.size()
		for b in LEVELS.size():
			var t:float=LEVELS[b]
			# A long taper buried in the hillside removes the flat underside
			# that an upright slab would show when approaching from the valley.
			var shrink:=.08+.91*smoothstep(-4.9,-.52,t)-.19*smoothstep(.02,.29,t)-shelf*smoothstep(.87,1.,t)
			var gutter:=rng.randf_range(.073,.19) if b in [4,7,10,13,16] else .0
			# Tower granite decays along the crown and widens into
			# a broken skirt. Keep all levels at the heel watertight.
			var width:=shrink-gutter+.23*smoothstep(-3.8,-.88,t)*(1.-smoothstep(-.45,.58,t))
			for k in SIDES:
				var radius:=raw[k]*(width+rng.randf_range(-.069,.091))
				var x:=radius.x+lean*clampf(t,-.87,1.)
				var z:=radius.y+.1*clampf(t,-1.,1.)
				var y:=t+dip*x+tilt*z+rng.randf_range(-.028,.028)
				if b>0:y=maxf(y,verts[verts.size()-SIDES].y/scale.y+.026)
				verts.append(offset+scale*Vector3(x,y,z))
				normals.append(Vector3.ZERO)
				masks.append(Vector2(226.,0.))
				colors.append(Color(.31,.05,.39+gutter*2.3,0.))
		for b in LEVELS.size():
			var row:=start+b*SIDES
			var lo:=maxi(start,row-SIDES)
			var hi:=mini(verts.size()-SIDES,row+SIDES)
			for k in SIDES:
				var edge:=verts[row+(k+1)%SIDES]-verts[row+posmod(k-1,SIDES)]
				var axis:=verts[hi+k]-verts[lo+k]
				normals[row+k]=axis.cross(edge).normalized()
		for end in 2:
			verts.append(offset+scale*Vector3(lean,1.04+lean*dip+.1*tilt,.1) if end else offset+scale*Vector3(-.87*lean,-4.5,-.1))
			normals.append(Vector3.UP if end else Vector3.DOWN)
			masks.append(Vector2(226.,0.))
			colors.append(Color(.51,.05,.24,0.))
		_indices(near,start,1,1)
		_indices(mid,start,2,1)
		_indices(far,start,4,2)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=masks
	arrays[Mesh.ARRAY_INDEX]=near
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.049:mid,.124:far})
	return mesh

func _indices(dst:PackedInt32Array,start:int,step:int,across:int)->void:
	var top:=start+SIDES*(LEVELS.size()-1)
	for k in range(0,SIDES,across):
		var next:=(k+across)%SIDES
		for a in range(start,top,step*SIDES):
			var b:=mini(top,a+SIDES*step)
			dst.append_array(PackedInt32Array([a+k,a+next,b+k,b+k,a+next,b+next]))
		dst.append_array(PackedInt32Array([top+k,top+next,top+SIDES+1,start+next,start+k,top+SIDES]))

func scatter(tile:MeshInstance3D,key:Vector3i,surface:ShaderMaterial,atlas,heights:PackedFloat32Array,segments:int,collider:bool)->void:
	var pitch:=maxi(PITCH,key.z/segments)
	if pitch>32:return
	var grid:=segments+3
	var jump:=pitch*segments/key.z
	var transforms:Array[Transform3D]=[]
	for z in range(0,segments,jump):
		for x in range(0,segments,jump):
			var idx:=(1+z)*grid+1+x
			var altitude:=heights[idx]
			if altitude<125.:continue
			var u:=x*key.z/segments
			var v:=z*key.z/segments
			var sample_point:=Vector2(key.x+u,key.y+v)
			var code:=hash(Vector2i(sample_point))&0x7fffffff
			var crest:=smoothstep(125.,295.,altitude)
			var chance:=float(code&1023)/1024.
			if chance>.34*crest:continue
			# Resistant seams form coherent groups of buttresses instead
			# of a regular comb of identical isolated spires.
			var strike:=.87*sample_point.x+.49*sample_point.y
			var dip:=.87*sample_point.y-.49*sample_point.x
			var band:float=atlas.buttress.get_noise_2d(strike*.62,dip*1.49)
			var rib:=smoothstep(-.21,.42,band)
			if chance>(.152+.188*rib)*crest:continue
			var site:Dictionary=atlas.sites[atlas.cell(sample_point)]
			var local:Vector2=sample_point-site.pos
			var city:int=site.city
			if maxf(absf(local.x),absf(local.y))<(641. if city>=0 else 129.):continue
			if site.rice and local.length()<526.:continue
			if site.sacred and local.distance_to(atlas.TREE)<116.:continue
			if city>=0:
				var seat:Vector3=Sites.THRONES[city]
				if local.distance_to(Vector2(seat.x,seat.z))<304.:continue
			if atlas.road_distance(sample_point)<63.:continue
			# Pin the long axis to the average strike, then vary it around the
			# joint. Dimensions and orientation stay fixed across tile changes.
			var angle:=.26+.61*band+float((code>>10)&255)*.0037
			var age:=float((code>>18)&255)/255.
			var span:=.64+.74*crest+.38*age
			var spread:=float((code>>26)&31)/31.
			# A few resistant bands make pinnacles. Elsewhere expose
			# squat granite teeth, not a picket line on every crest.
			var shoulder:=smoothstep(-.16,.59,atlas.uplift.get_noise_2d(strike*3.24,dip*5.4)+.38*band)
			var height:=(3.27+age*6.5+rib*4.4+shoulder*(5.3+age*4.91))*span
			var scale:=Vector3((8.8+5.*spread)*span,height,(5.26+2.2*age+rib)*span)
			var frame:=Basis(Vector3.UP,-angle).scaled_local(scale)
			transforms.append(Transform3D(frame,Vector3(u,altitude,v)))
	if transforms.is_empty():return
	var form:=posmod(hash(Vector2i(key.x>>10,key.y>>10)),7)
	if not models.has(form):
		models[form]=_loft(form)
		faces[form]=models[form].get_faces()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=models[form]
	mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var stand:=MultiMeshInstance3D.new()
	stand.name="GraniteRibs"
	stand.multimesh=mm
	stand.material_override=surface
	tile.add_child(stand)
	if collider:
		var triangles:=PackedVector3Array()
		var local_faces:PackedVector3Array=faces[form]
		for t in transforms:triangles.append_array(t*local_faces)
		var solid:=ConcavePolygonShape3D.new()
		solid.set_faces(triangles)
		var hull:=CollisionShape3D.new()
		hull.shape=solid
		var body:=StaticBody3D.new()
		body.name="GraniteContact"
		body.add_child(hull)
		tile.add_child(body)
