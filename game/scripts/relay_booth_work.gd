extends RefCounted
## Curved, channel-sewn banquet seats and slab tables. Coordinates stay
## local to Service so the station's motion cannot move the upholstery.
const F=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const HALF:=Vector2(.1305,.277)
const CUT:=[-1.,-.956,-.836,-.52,-.224,0.,.224,.52,.836,.956,1.]
const ROWS:=[-1.,-.98,-.903,-.648,-.26,-.107,0.,.107,.26,.648,.903,.98,1.]
var fabric:=F.new()

func top(o:Vector3):
	# The top datum is unchanged. Two breadboard ends hide the end grain.
	var seed:=fposmod(o.x*.171+o.z*.297,1.)
	fabric.paint(Color("875233"),.4,seed)
	fabric.soft_box(o-Y*.035,Vector3(2.175,.071,2.385),.002)
	for s:float in [-1.,1.]:
		fabric.paint(Color("815035"),.4,seed)
		fabric.soft_box(o+Vector3(1.14*s,-.035,0.),Vector3(.105,.071,2.385),.0035)

func back(hardware:F,o:Vector3,side:float):
	var facing:=Basis(Vector3.LEFT*side,Y,-Z*side)
	for i in 9:
		var p:=o+Vector3((i-4)*.26,-.034,side*1.941)
		var seed:=fposmod(.581*i+.419*side+o.x*.113+o.z*.16,1.)
		fabric.paint(Color("833e30").lerp(Color("692b23"),seed),.69,seed)
		var height:=.098+.008*seed
		var crease:=.028+.004*seed
		var first:=fabric._pos.size()
		var points:=PackedVector3Array()
		# A narrow stitched valley meets the old bench backing. Draw in the
		# filling around the central stud, with a slight bias from use.
		for v:float in ROWS:
			for u:float in CUT:
				var s:=sqrt(maxf(0.,(1.-u*u)*(1.-v*v)))
				var d:=height*s-crease*exp(-14.*u*u-48.*v*v)
				d-=.011*(.51+seed)*exp(-3.*u*u-10.*(v+.45)*(v+.45))
				d+=.0026*sin(4.*u+13.*v+11.*seed)*s
				points.append(Vector3(u*HALF.x,v*HALF.y,d))
		var cols:=CUT.size()
		for j in ROWS.size():
			for k in cols:
				var n:=j*cols+k
				var q:=points[n]
				var dx:=points[n+int(k+1<cols)]-points[n-int(k>0)]
				var dy:=points[n+cols*int(j+1<ROWS.size())]-points[n-cols*int(j>0)]
				fabric._v(p+facing*q,facing*dx.cross(dy).normalized(),Vector2(q.x,q.y),HALF)
				if j+1==ROWS.size() or k+1==cols:continue
				var start:=first+n
				fabric._idx.append_array(PackedInt32Array([start,start+cols,start+1,start+1,start+cols,start+1+cols]))
		var centre:=p+facing*points[6*cols+5]
		var axis:=facing.z
		hardware.paint(Color("3f1b16"),.49,.13,0.,32)
		hardware.rod(centre-axis*.002,centre+axis*.009,.017,-1.,12)
		hardware.paint(Color("c2925c"),.36,.65,0.,32)
		hardware.ball(centre+axis*.009,Vector3(.013,.013,.008),10,5)
	# A continuous welt hides the staples along the cap.
	hardware.paint(Color("542721"),.62,0.,0.,23)
	var rail:=o+Vector3(0,.231,side*1.916)
	hardware.rod(rail-Vector3.RIGHT*1.17,rail+Vector3.RIGHT*1.17,.009,-1.,8)

func place(room:Node3D):
	var mat:=Mats.sm("relay_booth_work",{
		"grain_d":preload("res://assets/surfaces/wood_table_worn_diff_1k.jpg"),
		"grain_n":preload("res://assets/surfaces/wood_table_worn_nor_gl_1k.jpg"),
		"grain_r":preload("res://assets/surfaces/wood_table_worn_rough_1k.jpg"),
		"hide_d":preload("res://assets/surfaces/fabric_leather_01_diff_1k.jpg"),
		"hide_n":preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg"),
		"hide_r":preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg")})
	fabric.place(room,"BoothTopsAndChannels",mat,94.,true)
