extends RefCounted
## Secondary sprays graft onto the surveyed elbows, not a shell around the
## trunk. One indexed branch is instanced at different angles and lengths.
const Forge=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLOOM:=1
const SEPALS:=2
const LOOSE:=3
const ROSY:=Color("d87682")
const SHELL:=Color("fff2e0")
const MAUVE:=Color("b86475")
var mat:=ShaderMaterial.new()
var stems:Array[Transform3D]=[]
var flower: ArrayMesh
var windfall:ArrayMesh
var rng:=RandomNumberGenerator.new()

func _init()->void:
	mat.shader=preload("shrine_blossoms.gdshader")
	rng.seed=39727

func pin(graft:Vector3, turn:Basis, size:float, count:int) -> void:
	for j in count:
		var yaw:=rng.randf_range(-1.62,1.62)+j*2.38
		var bend:=rng.randf_range(-.48,.14)
		var span:=rng.randf_range(.76,1.32)*size
		var fall:=clampf(rng.randf_range(.66,1.18)*size,.44,(graft.y-4.23)/2.23)
		var rot:=turn*Basis(Y,yaw)*Basis(X,bend)
		stems.append(Transform3D(rot.scaled_local(Vector3(span,fall,span)),graft))

func _petal(f:Forge, bud:Vector3, n:Vector3, radial:Vector3, shade:Color, loose:=false)->void:
	var k:=f._pos.size()
	var side:=n.cross(radial)*.58
	var high:=n*radial.length()*.43
	var wing:=side.normalized()
	var axis:=radial.normalized()
	f.paint(shade,.72,0.,0.,LOOSE if loose else BLOOM)
	for p in [Vector2(0.,0.),Vector2(-.78,.35),Vector2(-1.,.76),Vector2(-.49,1.03),Vector2(.0,.922),Vector2(.68,.98),Vector2(1.,.69),Vector2(.7,.32),Vector2(.0,.526)]:
		var w:=absf(p.x)
		var offset:Vector3=high*(p.y*p.y+.29*w)
		f._v(bud+radial*p.y+side*p.x+offset,n-axis*.52*p.y-wing*.43*p.x,p,Vector2.ZERO)
	for j in 8: f._idx.append_array(PackedInt32Array([k+j,k+(j+1)%8,k+8]))

func _flower(f:Forge,bud:Vector3,n:Vector3,span:float)->void:
	var initial:=n.cross(Y).normalized()
	var shade:=ROSY.lerp(SHELL,rng.randf_range(.17,1.))
	for i in 5:
		var leaf:=initial.rotated(n,TAU*i*.2+.12*sin(bud.x*3.+i*.95))
		_petal(f,bud,n,leaf*span*rng.randf_range(.91,1.06),shade.lerp(MAUVE,rng.randf()*.076))
	f.paint(Color("e9af58"),.61,0.,0.,SEPALS)
	f.ball(bud+n*(.08*span),Vector3.ONE*(.19*span),4,2)

func _sprig(photo:bool) -> ArrayMesh:
	var f:=Forge.new()
	var p:=Vector3.ZERO
	var cap:=9 if photo else 7
	for i in cap:
		var w:=float(i+1)/cap
		var q:=Vector3(.3*sin(w*5.+.6)*w,-1.87*w*w+w*.37,1.84*w+.32*sin(w*3.94))
		f.paint(Color("64342a"),.93)
		f.rod(p,q,.052-.044*w+.006,.052-.044*w,6,false)
		p=q
		var spur:=q
		var direction:=Vector3(1. if i%2 else -1.,.53*cos(i*3.41)-.39,.79).normalized()
		for j in (3 if photo else 2):
			var tip:=spur+direction*rng.randf_range(.193,.384)-Y*.059*j
			f.paint(Color("673e32"),.91)
			f.rod(spur,tip,.021-.004*j,.017-.004*j,5,false)
			spur=tip
			for k in 2:
				var u:=rng.randf()*TAU
				var n:=(Vector3(cos(u),rng.randf_range(-1.91,.6),sin(u))).normalized()
				var end:=spur+n*rng.randf_range(.073,.158)
				f.paint(Color("922d43"),.76)
				f.rod(spur,end,.009,.014,4,false)
				_flower(f,end,n,rng.randf_range(.091,.174))
	return f.mesh()

func _fall(photo:bool)->ArrayMesh:
	var f:=Forge.new()
	for i in (468 if photo else 188):
		var start:=f._pos.size()
		var radial:=Basis(Y,rng.randf()*TAU).x
		var origin:=radial*rng.randf_range(4.4,12.5)
		var n:=radial.rotated(radial.cross(Y),rng.randf_range(-1.27,1.27))
		_petal(f,origin,n,n.cross(Y).normalized()*rng.randf_range(.063,.169),ROSY.lerp(SHELL,rng.randf()),true)
		for j in range(start,f._pos.size()):f._uv2[j]=Vector2(origin.x,origin.z)
	return f.mesh()

func place(parent:Node3D,photo:bool)->void:
	if not flower:
		flower=_sprig(photo)
		windfall=_fall(photo)
	var bunches:=MultiMesh.new()
	bunches.mesh=flower
	bunches.transform_format=MultiMesh.TRANSFORM_3D
	bunches.use_custom_data=true
	bunches.instance_count=stems.size()
	for i in stems.size():
		bunches.set_instance_transform(i,stems[i])
		bunches.set_instance_custom_data(i,Color(.5+.47*sin(i*6.33),.5+.5*cos(i*3.74),.5+.4*sin(i*2.77),1.))
	var draw:=MultiMeshInstance3D.new()
	draw.name="VotiveBlossoms"
	draw.multimesh=bunches
	draw.material_override=mat
	draw.extra_cull_margin=.79
	draw.visibility_range_end=238.
	draw.visibility_range_end_margin=48.
	draw.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	draw.lod_bias=.31
	parent.add_child(draw)
	var drop:=MeshInstance3D.new()
	drop.name="RisingPetals"
	drop.mesh=windfall
	drop.material_override=mat
	drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.custom_aabb=AABB(Vector3(-16.,-.2,-16.),Vector3(32.,12.,32.))
	drop.visibility_range_end=131.
	parent.add_child(drop)
