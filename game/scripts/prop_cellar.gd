extends RefCounted
## One neck/shoulder profile per drink, plus a pressed base and closures.
## Measurements in metres. The same profiles fit the static display cases.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GLASS:=25
const TONES:=[Color("993a10"),Color("107589"),Color("522313"),Color("bd4a11"),
	Color("e4d7bb"),Color("174c32"),Color("227496"),Color("642134")]
const CAP:=[Color("9d592f"),Color("bac2bd"),Color("46352f"),Color("b57830"),
	Color("477263"),Color("c88743"),Color("b5d3d4"),Color("ab694a")]

static func bottle(f:F,p:Vector3,i:int,r:float,h:float,display:=false,yaw:=0.):
	var old:=f.at
	f.at=old*Transform3D(Basis(Y,yaw),p)
	var steps:=28 if display else 48
	var shoulder:float=h*[.55,.59,.67,.56,.65,.515,.60,.67][i]
	var neck:float=r*[.337,.39,.63,.47,.58,.37,.443,.76][i]
	var lip:=h-r*.42
	var taper:=lip-shoulder
	var glass:Color=TONES[i]
	var tag:=F.GLASS if display else GLASS
	# Preserve the radius in millimetres and the liquid level in metres
	# through the static batch. Only the citrus pressure flask is fizzy.
	# Forge.turned writes angle * .2 and height in its first UV channel.
	var previous:=f.pivot
	var fill:=shoulder+taper*(.56 if i==3 else .68)
	f.pivot=Vector2((983. if i==3 else 982.)+fill,r*1000.)
	f.paint(glass.darkened(.43),.18,0.,0.,tag)
	f.turned(Vector3.ZERO,[Vector2(0.,r*.096),Vector2(r*.68,r*.017),Vector2(r*.845,0.),
		Vector2(r*.929,r*.025),Vector2(r*.99,r*.105),Vector2(r,r*.217)],steps)
	f.paint(glass,.13,0.,0.,tag)
	f.turned(Vector3.ZERO,[Vector2(r,r*.217),Vector2(r,shoulder-r*.11),Vector2(r*.986,shoulder),
		Vector2(r*.926,shoulder+taper*.143),Vector2(lerpf(r,neck,.39),shoulder+taper*.307),
		Vector2(lerpf(r,neck,.82),shoulder+taper*.478),Vector2(neck+r*.025,shoulder+taper*.597),
		Vector2(neck,shoulder+taper*.698),Vector2(neck,lip)],steps)
	f.pivot=previous
	# Recessed fill line and a raised glass bead under the tamper ring.
	f.paint(glass.lightened(.165),.153,0.,0.,tag)
	f.rod(Y*(lip-r*.15),Y*(lip-r*.12),neck+r*.039,-1.,steps,false)
	f.rod(Y*r*.217,Y*r*.244,r*1.006,-1.,steps,false)
	var cap:=neck+r*.094
	f.paint(Color("211817"),.49,.04)
	f.rod(Y*(lip-.0005),Y*(h-r*.08),neck*1.05,-1.,steps)
	f.paint(CAP[i],.29,.76)
	if display:f.pivot=Vector2(999,988)
	f.turned(Vector3.ZERO,[Vector2(cap*.94,lip-r*.024),Vector2(cap,lip),
		Vector2(cap,lip+r*.084),Vector2(cap*.959,lip+r*.101),Vector2(cap,lip+r*.127),
		Vector2(cap,h-r*.052),Vector2(cap*.92,h),Vector2(cap*.78,h),
		Vector2(cap*.73,h-r*.015),Vector2(0.,h-r*.015)],steps)
	if display:
		f.pivot=Vector2.INF
		# Cap bead, recessed score, neck foil and the small tax strip
		# bridging the two. Keep the fluting in the shader on stocked rows.
		f.paint(Color("422921"),.41,.14)
		f.rod(Y*(lip+r*.081),Y*(lip+r*.116),cap*1.002,-1.,steps,false)
		f.paint(Print.GILT,.33,.73)
		f.rod(Y*(lip-r*.102),Y*(lip-r*.04),neck+r*.022,-1.,steps,false)
		f.rod(Y*(h-r*.066),Y*(h-r*.039),cap*1.004,-1.,steps,false)
		if i in [0,2,4,5,7]:
			f.paint(Color("eee2bc") if i%2==0 else Color("912d22"),.56)
			var axis:=Basis(Y,-.18)
			f.box(axis*Z*(cap+.0004)+Y*(h-r*.26),Vector3(r*.173,r*.52,.0014),axis)
			f.box(axis*Z*cap*.63+Y*(h+.0004),Vector3(r*.173,.0014,cap*.77),axis)
			f.paint(Print.GILT,.33,.68)
			for j in 3:
				f.panel(axis*Z*(cap+.00135)+Y*(lip+r*(.051*j+.09)),Vector2(r*.143,.00185),axis)
	else:
		f.paint(CAP[i].lightened(.17),.33,.68)
		for j in 44:
			var turn:=Basis(Y,j*TAU/44.)
			f.box(turn*Z*cap+Y*(h-r*.163),Vector3(cap*.049,r*.204,r*.014),turn)
		f.paint(Color("e7bc6c"),.32,.77)
		f.ring(Y*(h-r*.013),Y,cap*.53,r*.009,32,4)
		f.panel(Y*(h-r*.01),Vector2(.49,.49)*cap,Basis(Vector3.RIGHT,-PI*.5)*Basis(Z,.785))
	# Wrapped paper stock. Make the front conform to the bottle, even at
	# the sides, and turn a different batch panel towards the rear.
	var base:=r*.39
	var height:=shoulder-base-r*.23
	var label_r:=r*(1.019 if display else 1.005)
	var paper:=Color("c8b588") if i in [0,3,4,6] else glass.darkened(.48)
	f.paint(paper,.71,0.,0.,0 if display else 18)
	f.rod(Y*base,Y*(base+height),label_r,-1.,steps,false)
	var reach:=label_r+r*(.016 if display else .004)
	Print.wrap(f,i,Y*base,reach,height,clampf(height/r*1.07,1.68,2.61),-1.,12 if display else 28)
	if not display:
		f.at=f.at*Transform3D(Basis(Y,PI),Vector3.ZERO)
		Print.wrap(f,59,Y*(base+height*.105),reach,height*.79,1.43)
		f.at=f.at*Transform3D(Basis(Y,PI),Vector3.ZERO)
	f.paint(Print.GILT,.315,.77)
	for edge in [base,base+height]:
		f.rod(Y*(edge-.00071),Y*(edge+.00071),reach+.00025,-1.,steps,false)
	for j in (2 if display else 3):
		f.rod(Y*r*(.264+.044*j),Y*r*(.282+.044*j),r*1.006,-1.,steps,false)
	f.at=old
