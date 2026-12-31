extends RefCounted
## Local axis +Y. Blades have a closed, cambered section and a swept tip.
## Build into the existing rotating batch. Motor supports stay on the case.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SPANS:=6
const SECTION:=14

static func _point(t:float,a:float,pitch:float,hand:float)->Vector3:
	var r:=.286+.714*t
	var chord:=pitch*(.42+.71*t-.24*pow(t,4.))
	var u:=cos(a)
	var twist:=-hand*(.77-.54*t)
	var span:=.5*chord*u
	var thickness:=chord*(.067*sin(a)*(1.-.47*u)+.061*(1.-u*u))
	var offset:=span*cos(twist)-thickness*sin(twist)
	var h:=span*sin(twist)+thickness*cos(twist)+.024*t*t
	var sweep:=hand*(.19*t*t-.061*t)+offset/r
	return Vector3(r*cos(sweep),h,r*sin(sweep))

static func blades(f:F,o:Vector3,b:Basis,r:float,count:int,hand:float,dark:=false):
	if f._cached:return
	var step:=TAU/count
	# Cross-section and normals are common to all blades on a given stage.
	var profile:=PackedVector3Array()
	var normals:=PackedVector3Array()
	for i in SPANS+1:
		var t:=float(i)/SPANS
		for j in SECTION:
			var a:=TAU*j/SECTION
			var p:=_point(t,a,step,hand)
			var tangent:=_point(t,a+.001,step,hand)-_point(t,a-.001,step,hand)
			var radial:=_point(t+.001,a,step,hand)-_point(t-.001,a,step,hand)
			profile.append(p*r)
			normals.append(radial.cross(tangent).normalized())
	var sentinel:=Vector2(1e3,1e3)
	for blade in count:
		var turn:=b*Basis(Y,step*blade)
		var start:=f._pos.size()
		for i in SPANS+1:
			for j in SECTION:
				var index:=i*SECTION+j
				var p:=profile[index]
				var edge:=j==6 or j==7 or j==8
				var alloy:=Color("b7c4c8") if edge else Color("788a99")
				f.paint(alloy.darkened(.51 if dark else (.21 if i==0 else .028*(blade%3))),.25 if edge else .38,.69)
				f._v(o+turn*p,turn*normals[index],Vector2(p.x,p.z),sentinel)
				if i==SPANS:continue
				var k:=start+index
				var l:=start+i*SECTION+(j+1)%SECTION
				f._idx.append_array(PackedInt32Array([k,l,k+SECTION,l,l+SECTION,k+SECTION]))
		# Cap the outboard edge. The root ends inside the socket.
		var tip:=f._pos.size()
		var normal:=turn*Basis(Y,-hand*.129)*X
		for j in SECTION:
			var p:=profile[SPANS*SECTION+j]
			f._v(o+turn*p,normal,Vector2(p.z,p.y),sentinel)
		for j in range(1,SECTION-1):
			f._idx.append_array(PackedInt32Array([tip,tip+j,tip+j+1]))

static func hub(f:F,o:Vector3,b:Basis,r:float,paint:Color):
	var axis:=b.y
	f.paint(Color("213240"),.37,.64)
	f.rod(o-axis*.16*r,o+axis*.107*r,.312*r,.31*r,40)
	f.paint(Color("99a7ad"),.31,.77)
	f.ring(o+axis*.096*r,axis,.305*r,.013*r,44,6)
	f.ring(o+axis*.12*r,axis,.207*r,.014*r,36,6)
	f.paint(paint,.29,.46)
	f.turned(o,[Vector2(.22,.098)*r,Vector2(.193,.16)*r,Vector2(.135,.213)*r,Vector2(.083,.23)*r,Vector2(.01,.236)*r],40,b)
	f.paint(Color("23323d"),.33,.56)
	f.rod(o+axis*.232*r,o+axis*.239*r,.054*r,.05*r,20)
	f.paint(Color("c0c6c9"),.31,.77)
	for i in 12:
		var p:=o+b*(X.rotated(Y,TAU*i/12.)*.26+Y*.107)*r
		f.rod(p,p+axis*.016*r,.016*r,.014*r,6)
