extends RefCounted
## Small fittings are baked into the room's existing Forge surfaces. Coordinates
## use metres, with the drawer front or seated person's gaze directed along +Z.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GRAPHITE:=Color("22252a")
const BRONZE:=Color("be8952")
const LEATHER:=Color("5b2f23")
const STEEL:=Color("839098")

# Upholstered shell. Sweep a pinched section around four quarter circles.
# The welt, gusset and rolled shoulders share vertices at their junctions.
static func pad(f:F,p:Vector3,size:Vector3,turn:Basis,tint:Color,corner:float,finish:=24):
	var h:=size*.5
	var r:=minf(corner,minf(h.x,h.z)*.95)
	var lip:=minf(r*.81,h.y*.73)
	var section:=[Vector2(-lip,-h.y),Vector2(-lip*.24,-h.y+lip*.31),
		Vector2(0,-h.y+lip),Vector2(-.002,-.005),Vector2(.003,0),
		Vector2(-.002,.005),Vector2(0,h.y-lip),Vector2(-lip*.24,h.y-lip*.31),Vector2(-lip,h.y)]
	var start:=f._pos.size()
	const ROW:=20
	for j in section.size():
		var profile:Vector2=section[j]
		var slope:Vector2=section[mini(j+1,section.size()-1)]-section[maxi(0,j-1)]
		var n:=Vector2(slope.y,-slope.x).normalized()
		if j==0:n=Vector2(0,-1)
		if j==section.size()-1:n=Vector2(0,1)
		var colour:=tint
		if j==4:colour=tint.lightened(.23)
		elif j in [0,1,3,5]:colour=tint.darkened(.24)
		f.paint(colour,.78,0.,0.,finish)
		for i in ROW:
			var q:=floori(i*.2)
			var a:float=(q+float(i%5)*.25)*PI*.5
			var outwards:=Vector3(cos(a),0,sin(a))
			var core:=Vector3((h.x-r)*(1. if q in [0,3] else -1.),profile.y,(h.z-r)*(1. if q<2 else -1.))
			var pt:=core+outwards*(r+profile.x)
			f._v(p+turn*pt,turn*(outwards*n.x+Y*n.y),Vector2(pt.x,pt.z),Vector2(h.x,h.z))
			var a0:=start+j*ROW+i
			var a1:=start+j*ROW+(i+1)%ROW
			if j>0:f._idx.append_array(PackedInt32Array([a0-ROW,a1-ROW,a0,a0,a1-ROW,a1]))
			if i>0 and i<ROW-1:
				if j==0:f._idx.append_array(PackedInt32Array([start,a1,a0]))
				if j==section.size()-1:f._idx.append_array(PackedInt32Array([a0-i,a0,a1]))

# Shadow plate, two turned bosses, projecting supports and a clear finger gap.
static func pull(f:F,p:Vector3,span:float,metal:Color,axis:=Basis.IDENTITY):
	f.paint(GRAPHITE,.55,.26,0.,32)
	f.soft_box(p+axis.z*.002,Vector3(span+.038,.048,.006),.0023,axis)
	var grip:=p+axis.z*.045
	var cap:=span*.5-.027
	for s in [-1.,1.]:
		var base:Vector3=p+axis.x*s*(span*.5-.015)
		var along:Vector3=axis.x*s
		# A countersunk fastener beyond each mounting foot. Turn the slots
		# independently so neighbouring backplates are not exact clones.
		var screw:Vector3=p+along*(span*.5+.011)+axis.z*.005
		var tilt:=fposmod(p.x*27.36+p.z*19.74+p.y*5.12+float(s)*1.726,PI)
		f.paint(GRAPHITE,.53,.42,0.,32)
		f.rod(screw,screw+axis.z*.0007,.00498,.0045,12,false)
		f.paint(metal.darkened(.18),.29,.82,0.,32)
		f.rod(screw+axis.z*.00065,screw+axis.z*.00148,.00439,.00408,12)
		f.paint(Color("271e1a"),.64,.23,0.,32)
		f.box(screw+axis.z*.00154,Vector3(.0067,.00087,.00024),axis*Basis(Z,tilt))
		f.paint(metal.darkened(.47),.46,.65,0.,32)
		f.rod(base+axis.z*.005,base+axis.z*.007,.020,.019,20,false)
		f.paint(metal,.32,.72,0.,32)
		f.rod(base+axis.z*.007,base+axis.z*.013,.018,.012,20)
		f.rod(base+axis.z*.013,base+axis.z*.043,.01,.008,16,false)
		# Stepped ferrules crimp the wrap. The screw sits at the end of the bar.
		f.rod(grip+along*(cap-.002),grip+along*(cap+.004),.0135,.013,20)
		var end:Vector3=grip+along*(span*.5-.002)
		f.rod(end-along*.023,end,.0105,-1.,20,false)
		f.rod(end,end+along*.002,.0105,.008,20)
		f.paint(GRAPHITE,.48,.57,0.,32)
		f.rod(end+along*.0021,end+along*.0026,.004,-1.,6)
		# Allow for the leather's largest bulge and close the inner shoulder.
		f.rod(grip+along*(cap-.004),grip+along*(cap-.0017),.0132,-1.,20)
	# One grip surface. The leather grain, seam and polished high spots
	# follow the rod UVs, never the direction of the wall behind it.
	f.paint(LEATHER,.54,.05,0.,7)
	var first:=f._pos.size()
	const SEG:=20
	var shape:=[Vector2(-1.,.0119),Vector2(-.82,.0126),Vector2(-.32,.0114),
		Vector2(.17,.0109),Vector2(.73,.0123),Vector2(1.,.0119)]
	for j in shape.size():
		var section:Vector2=shape[j]
		for i in SEG+1:
			var a:=TAU*i/SEG
			var n:=axis.y*cos(a)+axis.z*sin(a)
			var radius:=section.y+.00018*sin(a*3.+section.x*9.+p.x*11.)
			f._v(grip+axis.x*section.x*cap+n*radius,n,Vector2(a*.012,section.x*cap),Vector2(1e3,cap))
			if j>0 and i>0:
				var k:=first+(j-1)*(SEG+1)+i-1
				f._idx.append_array(PackedInt32Array([k,k+SEG+1,k+1,k+1,k+SEG+1,k+SEG+2]))

# Same display rails in the shops and flats. The diagonal brackets are below
# the open shelves and the tiny inventory cards sit on the outward-facing lip.
static func display_rails(f:F,row:Vector3,metal:Color):
	f.paint(GRAPHITE,.48,.45,0.,32)
	f.box(row+Z*.3,Vector3(2.679,.063,.014))
	f.paint(metal,.39,.69,0.,32)
	f.box(row+Vector3(0,.026,.309),Vector3(2.67,.009,.006))
	for s in [-1.,1.]:
		var p:Vector3=row+X*1.25*s-Y*.051
		f.box(p+Z*.081,Vector3(.046,.032,.33))
		f.box(p-Vector3(0,.068,.072),Vector3(.046,.158,.028))
		f.rod(p-Vector3(0,.144,.069),p+Z*.173,.013,-1.,6,false)
	f.paint(Color("e2d8c1"),.69,0.,0.,13)
	for i in 3:
		var label:=row+Vector3((i-1)*.825,-.004,.309)
		f.panel(label,Vector2(.123,.037))
		f.paint(GRAPHITE,.57,0.,0.,13)
		f.panel(label+Vector3(-.022,.005,.002),Vector2(.061,.005))
		f.panel(label+Vector3(-.031,-.005,.002),Vector2(.041,.004))
		f.panel(label+Vector3(.04,0,.002),Vector2(.022,.021))
		f.paint(Color("e2d8c1"),.69,0.,0.,13)

static func chair(f:F,p:Vector3,turn:Basis,seat:Color,back:Color,wood:Color,compact:=false):
	var saved:=f.at
	f.at=saved*Transform3D(turn,p)
	var width:=.418 if compact else .618
	var depth:=.418 if compact else .59
	var y:=.424 if compact else .489
	var thick:=.082 if compact else .144
	var joint:=y-thick*.5
	var rail:=width*.37
	var rear:=-depth*.388
	var high:=.742 if compact else .824
	var h:=.357 if compact else .488
	var back_at:=Vector3(0,high,rear-.026)
	var back_turn:=Basis(X,-.135)
	f.paint(wood,.47,.02,0.,23)
	f.bevel(Y*(joint-.016),Vector3(width-.046,.04,depth-.042),Basis.IDENTITY,.008)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var top:=Vector3(s*rail,joint-.016,t*-rear)
			var bottom:=Vector3(s*(rail+.027),0,t*(-rear+.021))
			f.paint(wood,.43,.035,0.,23)
			f.rod(bottom.lerp(top,.064),top,.016,.029,9,false)
			f.paint(GRAPHITE,.72,.04,0.,32)
			f.rod(bottom,bottom+Y*.024,.018,-1.,8)
			f.paint(BRONZE,.33,.66,0.,32)
			f.rod(bottom.lerp(top,.057),bottom.lerp(top,.124),.0185,.019,9,false)
			f.rod(top-Y*.051,top,.029,.034,9,false)
		# Stiles meet the bent back and rear seat rail at a visible tenon.
		var tenon:=back_at+back_turn*Vector3(s*rail,h*.25,-.056)
		f.paint(wood,.46,0.,0.,23)
		f.rod(Vector3(s*rail,joint-.025,rear+.007),tenon,.023,.019,9)
		f.paint(BRONZE,.36,.68,0.,32)
		f.rod(tenon-back_turn.z*.024,tenon+back_turn.z*.019,.011,-1.,9)
		f.paint(GRAPHITE,.37,.56,0.,32)
		f.rod(Vector3(s*rail,.207,rear),Vector3(s*rail,.207,-rear),.011,-1.,7,false)
	f.paint(wood,.48,.03,0.,23)
	f.bevel(back_at-back_turn.z*.044,Vector3(width-.019,h-.022,.029),back_turn,.009)
	pad(f,Y*y,Vector3(width,thick,depth),Basis.IDENTITY,seat,.071)
	pad(f,back_at,Vector3(width,.094,h),back_turn*Basis(X,PI*.5),back,.086)
	f.at=saved

# Cast foot, recessed toe, neck collars and under-table flange.
static func pedestal(f:F,p:Vector3,h:float,r:float,metal:Color):
	f.paint(GRAPHITE,.62,.12,0.,32)
	f.rod(p,p+Y*.023,r*.948,-1.,24)
	f.paint(GRAPHITE,.4,.58,0.,32)
	f.turned(p,[Vector2(r*.946,.017),Vector2(r,.026),Vector2(r,.038),
		Vector2(r*.94,.05),Vector2(r*.44,.069),Vector2(.074,.103),Vector2(.051,.145),
		Vector2(.042,h-.092),Vector2(.066,h-.06),Vector2(r*.67,h-.028),Vector2(r*.76,h-.009),
		Vector2(r*.76,h+.002)],28)
	f.paint(metal,.34,.72,0.,32)
	f.rod(p+Y*.128,p+Y*.151,.061,.055,22)
	f.rod(p+Y*(h-.106),p+Y*(h-.083),.047,.053,22)
	f.rod(p+Y*.029,p+Y*.036,r+.002,-1.,28,false)

# The glass, rubber gasket and controls fit within 36 mm of the jamb.
# Uses the prop surface, so the small status lamps also work on moving leaves.
static func reader(f:F,p:Vector3,turn:Basis,tint:Color,call_station:=false):
	var saved:=f.at
	f.at=saved*Transform3D(turn,p)
	f.paint(STEEL,.34,.77)
	f.bevel(Z*.009,Vector3(.157,.331,.026),Basis.IDENTITY,.005)
	f.paint(GRAPHITE,.4,.21)
	f.bevel(Z*.021,Vector3(.138,.316,.017),Basis.IDENTITY,.003)
	f.paint(tint,.28,.08,1.13)
	f.box(Vector3(0,.12,.031),Vector3(.094,.009,.004))
	if call_station:
		for s in [-1.,1.]:
			var centre:=Vector3(0,.059*s-.017,.03)
			f.paint(STEEL,.36,.66)
			f.rod(centre,centre+Z*.004,.043,.04,14)
			f.paint(GRAPHITE,.54,.19)
			f.rod(centre+Z*.004,centre+Z*.006,.034,-1.,14)
			f.paint(tint,.38,.1,.87)
			for side in [-1.,1.]:
				f.panel(centre+Vector3(.009*side,0,.007),Vector2(.026,.005),Basis(Z,-.84*s*side))
	else:
		f.paint(tint,.31,.18,.63)
		for i in 3:
			f.ring(Vector3(-.013,.054,.031),Z,.011+i*.012,.0025,9,4,PI-.9,PI+.9)
		for i in 12:
			f.paint(STEEL if i<11 else tint,.47,.48,.0 if i<11 else .67)
			f.box(Vector3((i%3-1)*.034,-.014-floori(i/3.)*.032,.032),Vector3(.025,.021,.007))
	f.at=saved
