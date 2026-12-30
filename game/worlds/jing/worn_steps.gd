extends RefCounted
## Sweep a worn cross section along a stone or plank. Repeated top and
## vertical vertices have separate metric UVs so grain follows the length.
const Forge = preload("res://scripts/relay_forge.gd")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GRANITE := Color("bdb5a2")
const BED := .662

static func _profile(f: Forge, rows: Array[PackedVector3Array], half: Vector3, square_back := false) -> void:
	var last := rows[0].size()-1
	# The cross section begins at the front foot and ends at the back foot.
	# Its bottom is hidden by the bedding or the lower frame.
	for band: Vector2i in [Vector2i(0,1),Vector2i(1,last-1),Vector2i(last-1,last)]:
		var width := band.y-band.x+1
		var top := band.x==1
		var limits := Vector2(half.x,half.z if top else half.y)
		for i in rows.size():
			var row := rows[i]
			for j in range(band.x,band.y+1):
				var v := row[j]
				var dx := rows[mini(i+1,rows.size()-1)][j]-rows[maxi(i-1,0)][j]
				# Weight the adjacent faces by their span. A 9 mm bevel
				# must not make the entire walking surface read as a cylinder.
				var slope := row[mini(last,j+1)]-row[maxi(0,j-1)]
				# Only the front of a stone has a dressed nose. The back
				# edge butts against the next course with a square shoulder.
				if square_back and j==last-1:
					slope = row[j]-row[j-1] if top else row[last]-row[j]
				var n := dx.cross(slope).normalized()
				var k := f._pos.size()
				f._v(v,n,Vector2(v.x,-v.z if top else v.y),limits)
				if i and j>band.x:
					var a := k-width-1
					f._idx.append_array(PackedInt32Array([a,a+1,k,a,k,k-1]))
	for side: int in [-1,1]:
		var row := rows[0 if side<0 else -1]
		var k := f._pos.size()
		var limits := Vector2(half.z,half.y)
		f._v(X*row[0].x,X*side,Vector2.ZERO,limits)
		for v in row: f._v(v,X*side,Vector2(v.z,v.y),limits)
		for j in last+1:
			var a := k+1+j
			var b := k+1+(j+1)%(last+1)
			f._idx.append_array(PackedInt32Array([k,a,b] if side>0 else [k,b,a]))

static func reference_size(style: int) -> Vector3:
	return Vector3(61.-style,.23,41.-style)

static func terrace(f: Forge, style: int) -> void:
	# Keep the near tier in metres. A unit box stretched 64 m sideways
	# and compressed to .23 m vertically distorts MultiMesh normals.
	var rng := RandomNumberGenerator.new()
	rng.seed = 95313+style*1507
	var extent := reference_size(style)
	var inner := extent-Vector3(2.*BED,0.,2.*BED)
	f.paint(GRANITE,.68,0.,0.,11)
	f.box(UP*.115,inner)
	f.paint(Color("5b564a"),.87,0.,0.,11)
	f.box(UP*.079,extent-Vector3(.136,.075,.136))
	var first_block := f._pos.size()
	for face in 4:
		var turn := Basis(UP,face*PI*.5)
		var along := extent.x if face%2==0 else inner.z
		var depth := extent.z if face%2==0 else extent.x
		var count := roundi(along/1.86)
		var prev := -along*.5
		for i in count:
			var end := along*((i+1.)/count-.5)
			if i<count-1: end += rng.randf_range(-.365,.365)
			var patch := i%9==(face+style*2)%9 and end-prev>1.83
			var split := prev+rng.randf_range(.49,.75)
			if patch:
				_stone(f,turn,depth,prev,split,rng,true)
				prev = split
			_stone(f,turn,depth,prev,end,rng,false)
			prev = end
	f.at = Transform3D.IDENTITY
	for i in range(first_block,f._pos.size()):
		# street_photo distinguishes cut blocks from the paved inner court.
		f._uv2[i].x += 8.

static func _stone(f: Forge, turn: Basis, depth: float, start: float, end: float,
		rng: RandomNumberGenerator, patch: bool) -> void:
	var mid := (start+end)*.5
	var half := Vector3((end-start-.012)*.5,.115,BED*.5)
	var wear := exp(-mid*mid*.075)
	var sink := rng.randf_range(.0005,.006)
	var chip := -1 if rng.randf()<.46 else 1
	var damage := 0. if patch or rng.randf()>.38 else rng.randf_range(.023,.067)
	var pigment := Color("aba99d") if patch else GRANITE.darkened(rng.randf_range(.0,.1))
	f.paint(pigment,.77-.11*wear,0.,0.,11)
	f.at = Transform3D(turn,turn*Vector3(mid,.115,(depth-BED)*.5))
	var rows: Array[PackedVector3Array] = []
	var span: Array[float] = [-half.x,half.x]
	if damage>0.: span.insert(1,chip*(half.x-damage*1.8))
	if wear>.08 or damage==0.: span.insert(1 if chip>=0 else span.size()-1,0.)
	# A missing flake on the nose should not round over the entire tread.
	# Give old slabs a second local cut away from the split corner. The
	# foot of the riser and the square rear bearing remain undisturbed.
	var scar := sin(mid*19.46+start*8.13+depth*2.51)
	var centre := -chip*half.x*(.34+.32*absf(scar))
	var width := .041+.073*absf(scar)
	var split := not patch and half.x>.61 and scar<-.23
	if split:
		span.append_array([centre-width,centre,centre+width*.74])
		span.sort()
	for x in span:
		var foot := exp(-pow((mid+x)*.26,2.))
		var hollow := foot*(.008+.014*(1.-absf(x)/half.x))
		var bite := damage if x==chip*half.x else 0.
		if split and x==centre: bite = width*.43
		var cut := (.008 if patch else rng.randf_range(.012,.024))+.021*foot
		var z := half.z-hollow*.68-rng.randf_range(.001,.009)
		var y := half.y-sink-hollow-.004*(.5+.5*sin(x*5.71+mid))
		rows.append(PackedVector3Array([
			Vector3(x,-half.y,z), Vector3(x,y-cut-bite,z),
			Vector3(x,y-.26*cut-.55*bite,z-.28*cut-.29*bite),
			Vector3(x,y-.085*bite,z-cut-bite),Vector3(x,half.y-sink-.19*hollow,-half.z),
			Vector3(x,-half.y,-half.z)]))
	_profile(f,rows,half,true)

static func plank(f: Forge, centre: Vector3, length: float, breadth: float,
		oak: Color, index: int, repair: bool) -> void:
	# A short replacement terminates on a joint, held with a butterfly key.
	if repair:
		var join := -length*.5+1.06+.28*sin(index*7.7)
		var a := length*.5+join-.005
		var b := length*.5-join-.005
		_board(f,centre-X*(length-a)*.5,a,breadth,oak.lightened(.17),index+47,1)
		_board(f,centre+X*(length-b)*.5,b,breadth,oak,index,-1)
		_key(f,centre+X*join+UP*.073)
	else:
		_board(f,centre,length,breadth,oak,index,0)
	f.at = Transform3D.IDENTITY

static func _board(f: Forge, centre: Vector3, length: float, breadth: float,
		oak: Color, index: int, splice: int) -> void:
	var half := Vector3(length*.5,.073,breadth*.5)
	f.at = Transform3D(Basis.IDENTITY,centre)
	f.paint(oak,.74,0.,0.,1)
	var rows: Array[PackedVector3Array] = []
	var cup := .0037+.0025*sin(3.43*index)
	var twist := .0037*sin(4.74*index)
	var rise := .0039*cos(index*1.21)
	var dip := .0025+.002*sin(index*1.66)
	var shape := [-1.,-.42,.38,1.] if length>2. else [-1.,0.,1.]
	var check := -1.+.27/half.x if index%5==2 and length>2.2 and splice!=-1 else -2.
	if check>-1.: shape.insert(1,check)
	for t: float in shape:
		var x := half.x*t
		var z := half.z-.0028*(.5+.5*sin(4.*t+index*5.32))
		var y := half.y+rise*t-dip*(1.-t*t)
		var bevel := .006+.003*(1.+sin(index*1.73+t))
		var left := y+cup-twist*t
		var right := y+cup+twist*t
		if splice and t==splice:
			left = half.y+cup
			right = left
			y = half.y
		var nick := .021 if index%5==2 and t==1. else .0
		if t==check:
			right -= .006
			z -= .008
			nick = .013
		rows.append(PackedVector3Array([
			Vector3(x,-half.y,z),Vector3(x,right-bevel-nick,z),
			Vector3(x,right,z-bevel-nick),Vector3(x,y,0.),
			Vector3(x,left,-z+bevel),Vector3(x,left-bevel,-z),
			Vector3(x,-half.y,-z)]))
	_profile(f,rows,half)
	# Put the pegs on the walking surface, following each end's actual bow.
	# A square iron cap and a tapered oak dowel replace stacked hidden rods.
	for side: int in [-1,1]:
		var x := (half.x-.154+.027*sin(index*2.4+side))*side
		var t := x/half.x
		var y := half.y+rise*t-dip*(1.-t*t)
		if side==splice: y = half.y
		var p := Vector3(x,y,.24*half.z*sin(index*3.8+side))
		if (index+side)%3==0 or side==splice:
			f.paint(Color("644128"),.84,0.,0.,1)
			f.rod(p-UP*.013,p+UP*.0025,.031,.027,5)
		else:
			f.paint(Color("44392e"),.73,.42)
			f.rod(p-UP*.013,p+UP*.001,.034,.029,4)
			f.paint(Color("504f44"),.59,.69)
			f.panel(p+UP*.003,Vector2(.032,.032),Basis(X,-.5*PI))

static func _key(f: Forge, p: Vector3) -> void:
	f.at = Transform3D(Basis.IDENTITY,p)
	f.paint(Color("563520"),.68,0.,0.,1)
	for side: int in [-1,1]:
		var k := f._pos.size()
		for x: float in [0.,.116]:
			for z: float in [-1.,1.]:
				var v := Vector3(side*x,.002,z*(.021+.24*x))
				f._v(v,UP,Vector2(v.x,v.z),Vector2(.116,.049))
		if side>0: f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
		else: f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
