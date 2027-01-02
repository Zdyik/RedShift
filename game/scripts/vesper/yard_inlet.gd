extends RefCounted
## The wet slab is the bottom of the recess. All dimensions are in metres.
## Each through alley has two 77 m runs on each side of its central crossing.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const PITCH=.07
const LENGTH=11.*PITCH
const BAY=20.*LENGTH
const HALF=.143
const TOP=.014
static var casting:MultiMesh
static var iron:ShaderMaterial

static func _offset(j:int)->Vector3:
	return Vector3((j%20-9.5)*LENGTH,.12,3.52 if j<20 else -3.52)

static func install(root:Node3D):
	if not casting:
		iron=ShaderMaterial.new()
		iron.shader=preload("res://shaders/vesper/yard_inlet.gdshader")
		iron.set_shader_parameter("scale_map",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
		iron.set_shader_parameter("pits",preload("res://assets/vesper/wear/rusty_metal_03_nor_gl_2k.jpg"))
		iron.set_shader_parameter("rough_map",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		casting=MultiMesh.new()
		casting.transform_format=MultiMesh.TRANSFORM_3D
		casting.mesh=_plate()
		casting.instance_count=40
		for j in 40:
			casting.set_instance_transform(j,Transform3D(Basis.IDENTITY,_offset(j)))
	# Share the two rows between every block. An 8.55 m half diagonal
	# plus a 10 m fade keeps the last visible vertex inside the cull radius.
	for i in 4:
		var axes:=Basis(Y,i*PI*.5)
		for j in 5:
			var pair:=MultiMeshInstance3D.new()
			pair.multimesh=casting
			pair.material_override=iron
			pair.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pair.visibility_range_end=19.
			pair.transform=Transform3D(axes,Plan.CENTRE+axes.x*(5.+(j+.5)*BAY))
			root.add_child(pair)

static func _plate()->ArrayMesh:
	var f:=F.new()
	f.paint(Color("67615a"),.52,.57)
	for k in 11:
		_opening(f,k)
	for side:float in [-1.,1.]:
		# Stock angles stand 2 mm higher than the crown, with a soot gap
		# between them and the removable casting. Narrow returns line the cut.
		f.paint(Color("56534f"),.53,.61)
		f.bevel(Z*side*.164+Y*.006,Vector3(LENGTH-.001,.02,.034),Basis.IDENTITY,.003)
		f.paint(Color("3e3430"),.67,.36)
		f.box(Z*side*.141+Y*.006,Vector3(LENGTH-.006,.012,.004))
		f.box(X*side*.38+Y*.006,Vector3(.004,.012,.285))
		for d:float in [-1.,1.]:
			var at:=Z*side*.1275+X*d*.355
			f.paint(Color("988675"),.34,.73,0.,1)
			f.rod(at+Y*.013,at+Y*.0158,.0107,.0098,12)
	# Small chips of broken paving and lodged, curled leaves sit in the
	# rail rebate. Thin them independently per plate in the vertex shader.
	var rng:=RandomNumberGenerator.new()
	rng.seed=791
	for j in 19:
		var side:=1. if j%2 else -1.
		var x:=rng.randf_range(-.359,.359)
		var r:=rng.randf_range(.002,.0095)
		var p:=Vector3(x,.0,side*(.18+r+rng.randf_range(.0,.018)))
		f.paint(Color("90846e").lerp(Color("4f4539"),rng.randf()),.78,.05,0.,2+j%15)
		var k:=f._pos.size()
		f._v(p+Y*r*.51+X*r*.28,Y,Vector2.ZERO,Vector2.ONE)
		for i in 5:
			var ray:=Basis(Y,-i*TAU/5.)*X
			f._v(p+ray*r*rng.randf_range(.75,1.57)-Y*.0006,(Y+ray).normalized(),Vector2.ZERO,Vector2.ONE)
			f._idx.append_array([k,k+1+i,k+1+(i+1)%5])
	for j in 6:
		var p:=Vector3([-.167,-.334,.231,.072,-.104,.321][j],.016,.142 if j%2 else -.146)
		var rot:=Basis(Y,rng.randf_range(-.88,.88))
		var length:=rng.randf_range(.046,.091)
		var leaf:=Color("a06930").lerp(Color("533619"),rng.randf())
		for s:float in [-1.,1.]:
			f.paint(leaf,.45,.02,0.,18+j)
			for m in 7:
				var t:=m/6.
				var w:=(.015+.154*sin(t*PI))*(.75+rng.randf()*.48)
				var bend:=.014+.19*pow(t-.31,2.)
				var h:=bend+sin(t*PI)*(.035+.03*s)+rng.randf()*.027
				var q:=p+rot.x*((t-.5)*length)
				var k:=f._pos.size()
				f._v(q+Y*length*bend,Y,Vector2(t,0.),Vector2.ONE)
				f._v(q+length*(Y*h+rot.z*w*s),(Y-rot.z*.41*s).normalized(),Vector2(t,1.),Vector2.ONE)
				if m>0:
					f._idx.append_array([k-2,k-1,k,k,k-1,k+1] if s<0. else [k-2,k,k-1,k,k+1,k-1])
	return Batch.near_mesh(f)

# Link an outer rectangular cell to a rounded oblong core. The three inner
# loops are the flat land, the radiused rollover and the vertical throat.
static func _opening(f:F,k:int):
	var start:=f._pos.size()
	var along:=(k-5)*PITCH
	for side:float in [1.,-1.]:
		for j in 7:
			var angle:=j*PI/6.
			var n:=(X*cos(angle)+Z*sin(angle))*side
			var outer:=clampf(1.5-j*.5,-1.,1.)*side
			var x:=outer*PITCH*.5
			if (k==0 and x<0.) or (k==10 and x>0.):x*=.9142857
			var z:=side*(HALF if j>0 and j<6 else .092)
			var axis:=X*along+Z*side*.092
			f._v(Vector3(along+x,TOP,z),Y,Vector2.ZERO,Vector2.ONE)
			f._v(axis+n*.023+Y*TOP,(Y-n*.08).normalized(),Vector2.ZERO,Vector2.ONE)
			f._v(axis+n*.019+Y*.012,(Y-n*.93).normalized(),Vector2.ZERO,Vector2.ONE)
			f._v(axis+n*.0175+Y*.009,-n,Vector2.ZERO,Vector2.ONE)
			f._v(axis+n*.0175-Y*.002,-n,Vector2.ZERO,Vector2.ONE)
	for j in 14:
		for ring in 4:
			var a:=start+5*j+ring
			var b:=start+5*((j+1)%14)+ring
			f._idx.append_array([a,b,a+1,a+1,b,b+1])
