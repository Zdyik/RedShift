extends RefCounted
## Components made on the same jigs as the station express. The city line
## runs sealed, with lit passenger silhouettes behind the recessed seals.
const F = preload("res://scripts/relay_forge.gd")
const Shell = preload("res://scripts/relay_train_shell.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GUN := Color("45566b")
const DARK := Color("192332")
const IRON := Color("a6b2b9")
const BRASS := Color("bc8952")
const HOT := Color("ffad56")
const COOL := Color("86efff")
var arch: Mesh
var rail: Mesh

func coach(length: float) -> Mesh:
	var f := F.new()
	var windows := F.new()
	# Each bellows extends 15 cm from the end panel. No gap remains when
	# the bogies are spaced at exactly the centre-to-centre pitch.
	var end := length*.5-.15
	Shell.new().build(f,windows,-end,end,[-3.66,3.66],0)
	# Fold the rounded panes into the same opaque pass. Normalize the
	# winding because the source glass uses double-sided transparency.
	var start := f._pos.size()
	f.paint(Color("ffd295"),.19,.13,2.12,F.WINDOWS)
	for i in windows._pos.size():
		var pos := windows._pos[i]
		var sliding := absf(pos.z) > 1.48
		var dims := Vector2(.37,.57) if sliding else Vector2(1.12,.76)
		f._v(pos,windows._nor[i],windows._uv[i],dims)
	for i in range(0,windows._idx.size(),3):
		var a := windows._idx[i]
		var b := windows._idx[i+1]
		var c := windows._idx[i+2]
		if windows._nor[a].z < 0:
			f._idx.append_array(PackedInt32Array([a+start,c+start,b+start]))
		else:
			f._idx.append_array(PackedInt32Array([a+start,b+start,c+start]))
	return f.mesh()

func cab() -> Mesh:
	var die := Shell.new()
	die.f = F.new()
	die.glass = F.new()
	die._cab(true)
	# One cap mesh serves both ends. Its optical carriers receive the
	# direction-specific tint from the MultiMesh at submission.
	for j in die.f._pos.size():
		var tint := die.f._col[j]
		if (tint.is_equal_approx(Shell.ICE) or tint.is_equal_approx(Shell.WHITE)) and die.f._pay[j*4+2] > 0:
			die.f._pay[j*4+3] = roundi(F.TINT*255./F.KINDS)
	return die.f.mesh()


func structure(parent: Node3D, material: ShaderMaterial, supports: Array, length: float) -> void:
	if not arch:
		arch = _pier()
		rail = _span()
	var sockets := []
	for x: float in supports:
		for yaw: float in [0.,PI]:
			sockets.append(Transform3D(Basis(Y,yaw),X*x))
	var sections := []
	for i in int(length/8.):
		sections.append(Transform3D(Basis.IDENTITY,X*(i*8.+4.)))
	# One call for every pier in the block and one for the guideway.
	for pair in [[arch,sockets],[rail,sections]]:
		var group := Kit.multi(parent,pair[0],material,pair[1],false)
		group.visibility_range_end = 248.
		group.visibility_range_end_margin = 12.


func _pier() -> Mesh:
	var f := F.new()
	var p := Z*8.95
	# Sleeve, inspection hatch and the two drain risers. The original
	# load-bearing core and stone foot own all pedestrian collisions.
	f.paint(DARK,.42,.52)
	f.bevel(p+Y*.86,Vector3(1.65,1.17,1.51),Basis.IDENTITY,.098)
	for side: float in [-1.,1.]:
		var panel := p+Vector3(.828*side,.814,0)
		f.paint(IRON,.33,.71)
		f.bevel(panel,Vector3(.038,.781,1.121))
		f.paint(DARK,.4,.46)
		f.bevel(panel+X*.022*side,Vector3(.022,.727,1.061))
		for j in 9:
			f.paint(GUN,.3,.55)
			f.box(panel+Vector3(.048*side,-.27+j*.066,0),Vector3(.037,.038,.821),Basis(Z,-side*.52))
		for edge: float in [-1.,1.]:
			for h: float in [-.34,.34]:
				var bolt := panel+Vector3(.033*side,h,.476*edge)
				f.paint(IRON,.26,.69)
				f.rod(bolt,bolt+X*.018*side,.029,-1.,6)
		var pipe := p+Vector3(side*.433,0,-.582)
		f.paint(BRASS,.29,.72)
		f.rod(pipe+Y*1.52,pipe+Y*6.64,.064,-1.,12)
		for j in 5:
			f.paint(DARK,.34,.34)
			f.rod(pipe+Y*(1.56+j*1.18),pipe+Y*(1.648+j*1.18),.086,-1.,12)
		# Rail girder cheek with cutouts, an articulated return and a light.
		var elbow := Vector3(side*.497,6.63,8.86)
		var top := Vector3(side*.497,10.76,4.1)
		f.paint(GUN,.33,.64)
		f.rod(elbow,top,.136,-1.,8)
		f.paint(BRASS,.3,.74)
		f.rod(elbow+Z*.32,top+Z*.32,.056,-1.,8)
		f.paint(HOT,.27,.11,1.53)
		f.rod(elbow.lerp(top,.24)-Z*.32,elbow.lerp(top,.86)-Z*.32,.026,-1.,7)
		for j in 6:
			var foot := elbow.lerp(top,.16+j*.141)
			f.paint(DARK,.36,.48)
			f.rod(foot,foot+X*.181*side,.137,-1.,10)
			f.paint(IRON,.31,.76)
			f.rod(foot+X*.181*side,foot+X*.217*side,.091,-1.,6)
		f.paint(IRON,.28,.68)
		f.rod(p+Vector3(side*.369,1.55,.556),p+Vector3(side*.369,6.67,.556),.043,-1.,8)
	f.paint(GUN,.36,.62)
	f.bevel(p+Vector3(0,3.02,.651),Vector3(.56,1.86,.153),Basis.IDENTITY,.052)
	f.paint(DARK,.32,.22)
	f.bevel(p+Vector3(0,3.02,.747),Vector3(.51,1.711,.07))
	for j in 7:
		f.paint(COOL if j==0 else BRASS,.3,.53,1.59 if j==0 else 0.)
		f.box(p+Vector3(0,2.39+j*.209,.796),Vector3(.429,.073,.036),Basis(Z,-.33))
	return f.mesh()


func _span() -> Mesh:
	var f := F.new()
	for s: float in [-1.,1.]:
		# The wheel housings run at 12.47 m. The upper cover hides the
		# induction bars, leaving the polished strips and brackets exposed.
		f.paint(DARK,.36,.53)
		f.box(Vector3(0,12.343,.87*s),Vector3(7.962,.048,.612))
		f.paint(IRON,.24,.81)
		f.box(Vector3(0,12.38,1.071*s),Vector3(8.,.053,.102))
		f.paint(BRASS,.29,.72)
		f.box(Vector3(0,12.37,.641*s),Vector3(7.949,.031,.057))
		for clip in 6:
			f.paint(GUN,.37,.51)
			f.box(Vector3((clip-2.5)*1.323,12.379,.844*s),Vector3(.173,.045,.31))
			f.paint(HOT,.23,.14,.74)
			f.box(Vector3((clip-2.5)*1.323,12.406,.844*s),Vector3(.035,.011,.255))
		f.paint(DARK,.43,.51)
		f.bevel(Vector3(0,11.79,1.504*s),Vector3(7.902,.397,.102))
		f.paint(GUN,.34,.63)
		f.bevel(Vector3(0,11.66,1.583*s),Vector3(7.65,.128,.063))
		f.paint(IRON,.29,.68)
		f.rod(Vector3(-4,11.987,s*1.601),Vector3(4,11.987,s*1.601),.052,-1.,8,false)
		for line in 2:
			var track := Vector3(0,11.219,s*(.493+line*.184))
			f.paint(BRASS if line else IRON,.31,.69)
			f.rod(track-X*4.,track+X*4.,.058,-1.,8,false)
		for i in 5:
			var at := Vector3(-3.2+i*1.6,11.792,1.586*s)
			f.paint(IRON,.28,.61)
			f.box(at,Vector3(.17,.493,.114),Basis(Z,.46 if i%2 else -.46))
			f.paint(DARK,.39,.42)
			f.rod(at,at+Z*.089*s,.053,-1.,6)
		for x: float in [-2.4,2.4]:
			f.paint(GUN,.33,.57)
			f.box(Vector3(x,11.23,s*.634),Vector3(.156,.266,.646))
			f.paint(COOL,.23,.14,2.07)
			f.box(Vector3(x,11.092,s*.634),Vector3(.108,.039,.459))
		f.paint(GUN,.38,.53)
		f.bevel(Vector3(0,11.191,s*1.258),Vector3(1.55,.183,.416))
		f.paint(HOT,.21,.16,2.35)
		for j in 6:
			f.box(Vector3((j-2.5)*.224,11.082,s*1.258),Vector3(.188,.036,.29))
	f.paint(DARK,.4,.36)
	f.box(Vector3(0,11.282,0),Vector3(7.98,.105,.728))
	f.paint(GUN,.38,.54)
	for slot in 12:
		f.box(Vector3((slot-5.5)*.613,11.202,0),Vector3(.439,.076,.566),Basis(Y,.147))
	return f.mesh()
