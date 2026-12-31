extends Node3D
## Build only the openings close to the active camera. Each kit shares a
## single mesh, including arches, rolled window stops and the sloping sill.
const Forge = preload("res://scripts/relay_forge.gd")
const Surround = preload("res://scripts/vesper/facade_trim.gd")
const Corner = preload("res://scripts/vesper/corner_trim.gd")
const Trim = preload("res://shaders/vesper/window_profiles.gdshader")
const RANGE := 46.
# Left, right, head and sill in the original bay photograph. The last
# entry is the pressure cap over a single tall pane of the curtain wall.
const CUTS := [
	Vector4(.087,.92,.15,.844), Vector4(.098,.91,.105,.90),
	Vector4(.069,.927,.14,.862), Vector4(.136,.86,.13,.744),
	Vector4(.07,.92,.17,.822), Vector4(.096,.88,.201,.861),
	Vector4(.031,.969,.102,.898),
]
const THROW := [.135,.178,.121,.165,.164,.189,.105]
static var dies: Dictionary[int,ArrayMesh] = {}
static var finish: ShaderMaterial
var _faces: Array[Face] = []
var _draws: Dictionary[int,MultiMeshInstance3D] = {}
var _eye := Vector3.INF

class Face:
	var frame: Transform3D
	var width: float
	var rise: float
	var count: int
	var floors: int
	var first: int
	var kit: int
	var phase: int
	var district: int
	var feature: int
	var lobby: int
	var corner := -1
	var age: float
	var serial: int

# A single arch is a row of voussoirs sharing the same reveal. The
# rectangular outer seam joins neighbouring modules without a gap.
static func _loop(rect: Vector4,z:float,arch:float,n:int) -> PackedVector3Array:
	var ring := PackedVector3Array([Vector3(rect.x-.5,.5-rect.w,z),Vector3(rect.y-.5,.5-rect.w,z)])
	for i in n+1:
		var t:=float(i)/n
		ring.append(Vector3(lerpf(rect.y,rect.x,t)-.5,.5-rect.z-arch*pow(absf(t*2.-1.),2.35),z))
	return ring

static func _strip(f,a:PackedVector3Array,b:PackedVector3Array,stock:float) -> void:
	for i in a.size():
		var j:=(i+1)%a.size()
		var normal:=(a[j]-a[i]).cross(b[i]-a[i]).normalized()
		var k:int=f._pos.size()
		for p:Vector3 in [a[i],a[j],b[i],b[j]]:
			f._pos.append(p)
			f._nor.append(normal)
			f._uv.append(Vector2(.5+p.x,.5-p.y))
			f._uv2.append(Vector2(stock,0.))
		f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

static func _die(kit:int) -> ArrayMesh:
	if dies.has(kit):return dies[kit]
	var f:=Forge.new()
	var opening:Vector4=CUTS[kit]
	var depth:float=THROW[kit]
	var arch:=.132 if kit==5 else 0.
	var n:=32 if kit==5 else 1
	var expand:=Vector4(-1.,1.,-1.,1.)
	var face:=Vector4(.0006,.9994,.0006,.9994)
	var edge:=_loop(face,depth,0.,n)
	var bevel:=_loop(opening+expand*.016,depth,arch,n)
	var hood:=_loop(opening+expand*.014,depth+.021,arch,n)
	var stop:=_loop(opening+expand*.009,depth+.014,arch,n)
	var throat:=_loop(opening+expand*.006,depth-.022,arch,n)
	var rebate:=_loop(opening,.059,arch,n)
	var gasket:=_loop(opening-expand*.011,.046,arch,n)
	_strip(f,_loop(face,-.012,0.,n),edge,1.)
	_strip(f,edge,bevel,0.)
	_strip(f,bevel,hood,3.)
	_strip(f,hood,stop,2.)
	_strip(f,stop,throat,1.)
	_strip(f,throat,rebate,1.)
	_strip(f,rebate,gasket,3.)
	_strip(f,gasket,_loop(opening-expand*.011,-.012,arch,n),4.)
	var centre:=.5*(opening.x+opening.y)-.5
	if kit in [1,3,4,5]:
		f.pivot=Vector2(4.,0.)
		var mid:=Vector3(0. if kit in [1,5] else centre,.5-.5*(opening.z+opening.w),.036)
		f.bevel(mid,Vector3(.023 if kit!=3 else .05,opening.w-opening.z,.083),Basis.IDENTITY,.0026)
	if kit in [0,1,5]:
		# Datum in the full tile, shared with elevation.gdshaderinc.
		var transom:=.42 if kit==5 else .318
		f.pivot=Vector2(4.,0.)
		f.bevel(Vector3(centre,.5-transom,.044),Vector3(opening.y-opening.x,.017,.098),Basis.IDENTITY,.0026)
	Surround.build(f,kit,opening,depth)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=f._pos
	arrays[Mesh.ARRAY_NORMAL]=f._nor
	arrays[Mesh.ARRAY_TEX_UV]=f._uv
	arrays[Mesh.ARRAY_TEX_UV2]=f._uv2
	arrays[Mesh.ARRAY_INDEX]=f._idx
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	dies[kit]=result
	return result

# Consume the same transforms, UV directions and construction tags as
# tower.gdshader. Public upper floors follow the visibility of Crown.
func install(batch,surface:Material,pitch:Array) -> void:
	if not batch.buffers.has(surface):
		free()
		return
	var data:PackedFloat32Array=batch.buffers[surface]
	for i in range(0,data.size(),16):
		var tag:=data[i+15]*32.
		var kind:=roundi(tag)
		if kind!=22 and (kind<1 or kind>6):continue
		var packed:=roundi((tag-kind)*524288.)
		var kit:=((packed>>9)/10)%6
		var ward:=(packed>>9)/60
		var x:=Vector3(data[i],data[i+4],data[i+8])
		var z:=Vector3(data[i+2],data[i+6],data[i+10])
		var h:=data[i+5]
		var start:=Vector3(data[i+3],data[i+7]-.5*h,data[i+11])
		if h<3.9:continue
		# The rotunda consists of six overlapping boxes, not right-angle
		# returns. Each is 0.536 radii wide and two radii deep.
		var mitred:=minf(x.length(),z.length())>=5. and absf(x.length()/z.length()-.268)>.0001
		for side in 4:
			var forward:=([z,x,-z,-x][side] as Vector3)
			var span:=x.length() if side%2==0 else z.length()
			if span<5.:continue
			var normal:=forward.normalized()
			var face:=Face.new()
			var right:=Vector3.UP.cross(normal)
			face.frame=Transform3D(Basis(right,Vector3.UP,normal),start+forward*.5-right*(span*.5))
			face.width=span
			face.kit=kit
			face.district=ward
			face.phase=packed%512+ward*519+kit*13
			face.feature=(packed>>9)%10 if span>=10. else 0
			face.first=roundi((start.y-9.)*.25)
			face.floors=maxi(1,roundi(h*.25))
			face.rise=h/face.floors
			if kind==22:
				face.rise=4.
				face.floors-=8
			face.count=maxi(1,roundi(span/pitch[kit]))
			face.lobby=2*posmod(-floori((packed%512)*123./511.),2) if face.feature==5 else 2
			if mitred:
				face.corner=kit
				face.age=(packed%512)/511.
				face.serial=face.phase*4+side
				# Leave the lamp on the wider ground-level metal pier visible.
				if face.first==0 and span>75.:
					face.corner=8 if kind in [2,6] else 7
			_faces.append(face)
	if _faces.is_empty():
		free()
		return
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=Trim
		finish.set_shader_parameter("facade_print",preload("res://assets/vesper/facades/bays.png"))
		finish.set_shader_parameter("scuffs",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		finish.set_shader_parameter("anodised",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		finish.set_shader_parameter("brick_face",preload("res://assets/botanical/red_brick_03_diff_1k.jpg"))
		finish.set_shader_parameter("brick_n",preload("res://assets/surfaces/red_brick_03_nor_gl_1k.jpg"))
		finish.set_shader_parameter("cast_face",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
		finish.set_shader_parameter("cast_n",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
		finish.set_shader_parameter("enamel_n",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	name="WindowProfiles"
	batch.root.add_child(self)

func _process(_delta:float) -> void:
	var camera:=get_viewport().get_camera_3d()
	if not camera or not is_visible_in_tree():return
	var eye:=to_local(camera.global_position)
	if eye.distance_squared_to(_eye)<9.:return
	_eye=eye
	if eye.x< -RANGE or eye.z< -RANGE or eye.x>192.+RANGE or eye.z>192.+RANGE:
		for node in _draws.values():node.hide()
		return
	var groups:={}
	for wall in _faces:
		var q:=wall.frame.affine_inverse()*eye
		if absf(q.z)>RANGE or q.x< -RANGE or q.x>wall.width+RANGE:continue
		# Only the right end owns the joint, even when looking past the
		# left face at a grazing angle. Include it from either side.
		var end_distance:=Vector2(q.x-wall.width,q.z).length_squared()
		var corner:=wall.corner>=0 and end_distance<RANGE*RANGE
		if q.z<.0 and not corner:continue
		var radius:=sqrt(maxf(0.,RANGE*RANGE-q.z*q.z))
		var low:=maxi(0,floori((q.y-radius)/wall.rise))
		var high:=mini(wall.floors,ceili((q.y+radius)/wall.rise))
		for row in range(low,high):
			var feature:=wall.feature
			var amenity:=feature>0 and wall.first==0 and row>=wall.lobby and row<wall.lobby+(2 if feature>=5 else 1)
			var wide:=feature in [1,4] or amenity
			var double:=amenity and feature>=5
			if double and row!=wall.lobby:continue
			var kit:=6 if wide else wall.kit
			var rise:=2.*wall.rise if double else wall.rise
			var mid:=row*wall.rise+.5*rise
			if corner and end_distance+(mid-q.y)*(mid-q.y)<RANGE*RANGE:
				var style:=wall.corner if wall.corner>=7 else kit
				var depth:float=.618 if style>=7 else Corner.PROJECTION[style]
				var basis:=wall.frame.basis
				var point:=wall.frame.origin+basis.x*wall.width+Vector3.UP*(row*wall.rise)
				if not groups.has(Corner.GROUP):groups[Corner.GROUP]=PackedFloat32Array()
				var trim:PackedFloat32Array=groups[Corner.GROUP]
				for step in (2 if double else 1):
					trim.append_array(PackedFloat32Array([
						basis.x.x*depth,0.,basis.z.x*depth,point.x,
						0.,wall.rise*.25,0.,point.y+step*wall.rise,
						basis.x.z*depth,0.,basis.z.z*depth,point.z,
						style,wall.serial,row+wall.first+step,wall.age]))
			if q.z<.0:continue
			var count:=10*maxi(1,roundi(wall.width/15.6)) if wide else wall.count
			var width:=wall.width/count
			var half_span:=sqrt(maxf(.0,radius*radius-(mid-q.y)*(mid-q.y)))
			var first:=maxi(0,floori((q.x-half_span)/width))
			var end:=mini(count,ceili((q.x+half_span)/width))
			if first>=end:continue
			if not groups.has(kit):groups[kit]=PackedFloat32Array()
			var out:PackedFloat32Array=groups[kit]
			var right:=wall.frame.basis.x*width
			var normal:=wall.frame.basis.z
			var origin:=wall.frame.origin+Vector3.UP*mid
			# Integer family plus an exact three-bit ward in the fractional part.
			var family:float=kit+wall.district*.125
			for col in range(first,end):
				var at:=origin+right*(col+.5)
				out.append_array(PackedFloat32Array([right.x,0.,normal.x,at.x,0.,rise,0.,at.y,
						right.z,0.,normal.z,at.z,family,col,row+wall.first,wall.phase]))
	for key in _draws:
		if not groups.has(key):_draws[key].hide()
	for key in groups:
		if not _draws.has(key):
			var node:=MultiMeshInstance3D.new()
			node.name="Reveal"+str(key)
			var mesh:=MultiMesh.new()
			mesh.transform_format=MultiMesh.TRANSFORM_3D
			mesh.use_custom_data=true
			mesh.mesh=Corner.mesh() if key==Corner.GROUP else _die(key)
			node.multimesh=mesh
			node.material_override=Corner.finish(finish) if key==Corner.GROUP else finish
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_draws[key]=node
			add_child(node)
		var draw:=_draws[key]
		var buffer:PackedFloat32Array=groups[key]
		if draw.multimesh.instance_count!=(buffer.size()>>4):
			draw.multimesh.instance_count=buffer.size()>>4
		draw.multimesh.buffer=buffer
		draw.show()
