extends RefCounted
## Close-up reinforcements for the left combat glove. Measurements are in
## millimetres along each phalanx. Build once, then skin the whole insert
## to the existing hand rather than updating separate rigid pieces.

enum { LEATHER, SUEDE, CERAMIC, OXIDE, TITANIUM, GRIP, DIFFUSER }
const LENGTHS := [[46.,36.,27.],[45.,28.,24.],[49.,32.,25.],[45.,30.,24.],[36.,23.,21.]]
const RADII := [[15.,11.8,10.6,8.8],[11.8,10.4,9.6,8.],[12.,10.6,9.8,8.2],
		[11.6,10.2,9.4,7.9],[10.6,9.2,8.4,7.2]]
static var reinforcement: ArrayMesh
var surface := SurfaceTool.new()
var count := 0
var frame := Transform3D.IDENTITY

func fit(rig: Skeleton3D):
	if not reinforcement:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for finger in 5: _finger(rig,finger)
		_palm()
		_cuff()
		surface.generate_normals()
		reinforcement = surface.commit()
	var panel := MeshInstance3D.new()
	panel.name = "Reinforcements"
	panel.mesh = reinforcement
	panel.skin = rig.get_node("Glove").skin
	panel.skeleton = NodePath("..")
	panel.extra_cull_margin = 1.
	panel.material_override = Mats.sm("cargo_glove",{"overlays":true})
	rig.add_child(panel)

func _finger(rig: Skeleton3D,finger: int):
	var radius: Array = RADII[finger]
	for j in 3:
		var id := 2+3*finger+j
		var along := rig.get_bone_rest(id+1 if j < 2 else id).origin.normalized()
		var across := along.cross(Vector3.UP).normalized()
		frame = Transform3D(Basis(along,across.cross(along),across),rig.get_bone_global_rest(id).origin*1000.)
		var length: float = LENGTHS[finger][j]
		var start: float = radius[j]
		var end: float = radius[j+1]
		if j == 2:
			# A rounded, sealed fingertip also closes the short thumb of the
			# weapon-view mesh, whose extreme end is outside its sculpt grid.
			var r := end+1.
			_band(id,LEATHER,[[-4.,start-.2],[-1.,start+1.],[3.,start+1.35],
				[length*.56,r+.5],[length*.77,r],[length*.9,r*.89],[length+.5,r*.57],
				[length+2.,r*.28],[length+2.3,.05]])
			_pad(id,GRIP,2.,length*.81,start+1.3,r+.23,-68.,68.,1.15)
			if finger in [0,4]:
				_pad(id,TITANIUM,2.,length*.69,start+1.,r+.16,78.,138.,.92)
		else:
			if finger == 0 and j == 0: continue
			var margin := 8. if j == 0 else 3.
			_pad(id,LEATHER,margin,length-2.,start-.16,end+.1,-101.,99.,1.48)
			_pad(id,GRIP,margin+1.7,length-4.,start+1.15,end+1.5,-49.,47.,.87)
			if finger == 4:
				_pad(id,CERAMIC,margin+1.6,length-4.,start+1.2,end+1.6,61.,129.,1.39)
			if finger == 0:
				_pad(id,SUEDE,2.,length-3.,start+1.,end+1.3,-48.,34.,1.4)

func _palm():
	# Radial section along the outside heel of the hand, below the little finger.
	frame = Transform3D(Basis(Vector3.UP,.162),Vector3(0.,-5.7,-19.4))
	_pad(0,LEATHER,4.,86.,17.35,14.7,15.,150.,2.05)
	_pad(0,SUEDE,11.,53.,19.4,18.1,23.,126.,2.15)
	_pad(0,TITANIUM,51.,84.,18.4,16.65,21.,140.,1.82)
	_pad(0,CERAMIC,55.,81.,20.35,18.9,27.,133.,1.75)

func _cuff():
	frame = Transform3D.IDENTITY
	_band(1,LEATHER,[[-102.,40.],[-100.,43.],[-83.,41.],[-63.,39.],[-59.,35.]],-180.,180.,0.,.92)
	_pad(1,TITANIUM,-87.,-63.,41.,38.5,-146.,128.,1.72,.92)
	_pad(1,OXIDE,-80.,-67.,42.85,40.63,-138.,118.,1.3,.92)
	_pad(1,LEATHER,-54.,-17.,34.4,31.6,-128.,147.,2.,.88)
	_pad(1,CERAMIC,-48.,-24.,36.5,34.2,-52.,113.,2.05,.88)
	_pad(1,TITANIUM,-42.,-29.,38.5,37.35,-6.,98.,.91,.88)
	for i in 3:
		_pad(1,DIFFUSER,-41.,-31.,39.72,39.1,11.+i*10.,15.+i*10.,.52,.88)

func _pad(bone: int,material: int,x0: float,x1: float,r0: float,r1: float,
		a0: float,a1: float,depth: float,squash := 1.):
	var bevel := minf(depth,(x1-x0)*.22)
	_band(bone,material,[[x0,r0-1.7],[x0,r0+depth*.38],[x0+bevel,r0+depth],
		[x1-bevel,r1+depth],[x1,r1+depth*.38],[x1,r1-1.7]],a0,a1,bevel,squash)

func _band(bone: int,material: int,profile: Array,a0 := -180.,a1 := 180.,bevel := 0.,squash := 1.):
	if bone == 0:
		for ratio in [.75,.50,.25]:
			profile.insert(3,[lerpf(profile[2][0],profile[-3][0],ratio),lerpf(profile[2][1],profile[-3][1],ratio)])
	var steps := maxi(6,ceili((a1-a0)/8.))
	var stride := steps+1
	var bones := PackedInt32Array([bone,0,0,0])
	var weights := PackedFloat32Array([1.,0.,0.,0.])
	for row in profile.size():
		var x: float = profile[row][0]
		var r: float = profile[row][1]
		for j in stride:
			var a := deg_to_rad(lerpf(a0,a1,float(j)/steps))
			var border := float(mini(j,steps-j))*deg_to_rad(a1-a0)*r/steps
			var cut := bevel*2.6*(1.-smoothstep(0.,bevel*3.+.0001,border))
			var edge := r-(bevel+1.7 if (j == 0 or j == steps) and bevel > 0. else 0.)
			var t := x+cut*clampf((profile[-1][0]+profile[0][0]-2.*x)/maxf(.1,profile[-1][0]-profile[0][0]),-1.,1.)
			if bone == 0:
				t += 2.4*cos(a+.41)*(1.-smoothstep(70.,88.,x))
				edge += 1.96*sin((x-4.)*.039)
			surface.set_bones(bones)
			surface.set_weights(weights)
			surface.set_uv(Vector2(x,a*r))
			surface.set_uv2(Vector2(material,border))
			surface.add_vertex((frame*Vector3(t,-cos(a)*edge*squash,-sin(a)*edge))*.001)
			if j < steps and row < profile.size()-1:
				for k in [0,stride,1,1,stride,stride+1]: surface.add_index(count+k)
			count += 1
