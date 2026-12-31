extends RefCounted
## Terminal sprays are packed from the scans. The sections between them are
## real limbs in the leader's frame, never rotated to face the camera.
const UP := Vector3.UP
const TURN := 2.39996323

static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("boughs.gdshader")
	mat.set_shader_parameter("tufts",preload("bough_atlas.res"))
	mat.set_shader_parameter("leaflet",preload("../materials/canopy_detail/LeafSet024_2K-JPG_Color.jpg"))
	mat.set_shader_parameter("leaflet_a",preload("../materials/canopy_detail/LeafSet024_2K-JPG_Opacity.jpg"))
	mat.set_shader_parameter("maple",preload("../materials/canopy_detail/LeafSet027_2K-JPG_Color.jpg"))
	mat.set_shader_parameter("maple_a",preload("../materials/canopy_detail/LeafSet027_2K-JPG_Opacity.jpg"))
	return mat

static func limb(tree,j:int,count:int,phase:float,base:Vector3,fork:Vector3,tip:Vector3,tint:Color) -> void:
	var h = tree.host
	var t := j/float(count-1)
	var middle: bool = tree.lod==1
	var pine: bool = tree.pine
	var d := Vector3(cos(phase),0.,sin(phase))
	var row := j%2 if pine else 2
	if j<count-1:
		h._stem([base,fork,tip] if middle else [base,tip],.12-.071*t,.017,3,tree.wood)
	var count_s := 8 if middle else 6
	var height := .23 if pine else .52
	for k in count_s:
		var q := k/float(count_s-1)
		var sign_x := -1. if k%2 else 1.
		var a := phase*4.37+k*1.32
		var dir := d.rotated(UP,sign_x*(.16+q*1.26+.24*sin(a+phase)))
		var root := tip.lerp(fork,q*1.26) if middle else tip.lerp(base,q*.68)
		if j==count-1:
			dir = d.rotated(UP,k*TURN)
			root = tip-UP*q*.76
		var rise := height+.44*sin(phase+k*3.71)+.24*t
		var span := (1.42 if pine else 1.24)*(1.09-.17*t)*(.96+.24*sin(j+k*1.85+tree.seed))
		var branch := span*(dir+UP*rise)
		var hue := tint.darkened(.09*sin(a)-.06*rise)
		var tip2 := root+branch*.72
		var roll := .8*sin(a*3.41)+.46*sign_x
		var index: int = (j+tree.style+k*3)%4
		if middle:
			h._stem([root,tip2],.039-.016*t,.006,3,tree.wood)
			# Keep a free-standing twig at the end of every broadleaf
			# lateral. The shared foreground builder supplies three leaves
			# with independent axes, contours and attachment points here.
			if not pine:
				var axis := branch.normalized()
				var wing := axis.cross(UP).normalized().rotated(axis,roll)
				var twig := (axis+wing*.63*sign_x+UP*.18*cos(a)).normalized()
				h._sprig(tip2,twig*(.62+.13*sin(a)),wing,hue,cos(a),.08,.94)
			for m in 3:
				var turn := (m-1)*.97+cos(a+m)*.2
				var v := dir.rotated(UP,turn)+UP*(rise+.46*sin(k+m+phase))
				var offset := root.lerp(tip2,.42 if m!=1 else .87)
				var length_m := span*(.67+.21*sin(phase+k*3.7+m))
				_spray(h,offset,v.normalized()*length_m,hue,roll+turn*.85,row,(index+m)%4,.62 if pine else .57,true)
			_spray(h,root,branch*.81,hue.darkened(.18),roll-1.47,row,index,.52,true)
		else:
			_spray(h,root,branch*1.29,hue,roll,row,index,.53,false)
			var flank := dir.rotated(UP,sign_x*.91)+UP*(rise+.43)
			_spray(h,root+branch*.27,flank*span*.78,hue.darkened(.076),roll-1.21,row,(index+1)%4,.58,false)
	if not tree.willow or j==count-1: return
	for k in (7 if middle else 4):
		var a := phase+k*TURN+.24*sin(phase*3.2+k)
		var ray := Vector3(cos(a),0.,sin(a))
		var root := tip+ray*(.81+.31*sin(k+phase*2.))+UP*(.16+.31*sin(a+tree.seed))
		if middle: h._stem([tip,root],.024,.006,3,tree.wood)
		var length_m := minf(root.y-.53,3.51+1.26*cos(phase*1.78+k))
		_spray(h,root,ray*.27-UP*length_m,tint,a,3,k%4,.14 if middle else .19,middle)

static func _spray(h,p:Vector3,v:Vector3,tint:Color,roll:float,row:int,index:int,width:float,bent:bool) -> void:
	var axis := v.normalized()
	var arm := axis.cross(UP).normalized()
	if arm.length_squared()<.2: arm = Vector3.RIGHT
	var side := arm.rotated(axis,roll)
	var length_m := v.length()
	var rows := 2 if bent else 1
	# Fold alternating sprays along their own ribs. Keep the outermost
	# tier at two triangles per spray, including the skyline forest.
	var columns := 3 if bent and index%2==0 else 2
	var whole := Vector2(index,row)
	var outward := Vector3(p.x,.0,p.z).normalized()
	var crown := (outward*.72+UP*.67+axis*.5).normalized()
	for j in rows+1:
		var f := j/float(rows)
		var wing := side.rotated(axis,(f-.5)*(.86*sin(roll+index)+.28))
		var center := p+v*f+axis.cross(wing)*sin(f*PI)*length_m*.17
		var bow := axis.cross(wing)*length_m*width*.35*sin(f*PI)
		for k in columns:
			if j<rows and k+1<columns: h._join(h._v.size(),columns)
			var x := 2.*k/(columns-1.)-1.
			var n := crown+wing*x*.58+UP*(f-.63)*.84
			var pos := center+wing*x*width*length_m*(.8+.24*f)
			if columns==3: pos-=bow*absf(x)
			var uv := (whole+Vector2(.5+.485*x,.982-.964*f))*.25
			h._point(pos,n,tint.darkened(.16*(1.-f)),uv,3.,.12+.87*f)

static func sapling(h,age:int,lod:int) -> void:
	var seed := age*1.91+.8
	var top := UP*(3.71+.36*sin(seed))+Vector3(cos(seed),0.,sin(seed))*.31
	var root := -UP*.31
	h._stem([root,top],.085,.015,3)
	for j in 15:
		var t := j/14.
		var a := seed+j*TURN+.42*sin(j*1.42+seed)
		var d := Vector3(cos(a),0.,sin(a))
		var base := root.lerp(top,.23+t*.75)
		var v := d*(1.12+.22*cos(j*3.+seed))*(1.-t*.72)+UP*(-.17+.62*t+.16*sin(a*1.83))
		var hue := Color("53643e").darkened(.24*(1.-t)+.077*sin(a*2.))
		for i in (3 if lod==1 else 1):
			var rot := (i-1)*.84 if lod==1 else 0.
			_spray(h,base,v.rotated(UP,rot)*1.34,hue,sin(a)*.97+rot,j%2,(j+i+age)%4,.58,lod==1)
