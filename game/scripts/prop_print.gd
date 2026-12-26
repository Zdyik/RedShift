extends RefCounted
## Original print sheet. UV is atlas space. A reserved pair in UV2 keeps
## paper distinct from the metric UVs of the surrounding Forge geometry.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const TAG:=Vector2(-9.,-9.)
const TRANSFER:=Vector2(-11.,-11.)
const GILT:=Color("c89a57")
const INK:=Color("14242b")

# The cafe and evening rows use a second sheet for ceramics and menus.
static func transfer(f:F,cell:int,p:Vector3,w:float,h:float,b:=Basis.IDENTITY):
	var pivot:=f.pivot
	f.paint(Color.WHITE,.67)
	f.pivot=TRANSFER
	f.panel(p,Vector2(w,h),b,cell,Vector2(4,4))
	f.pivot=pivot

# A working display shares the original mesh, with the live sweep supplied
# by relay_prop. Preserve the paint selected for adjacent bezels and lights.
static func display(f:F,id:int,p:Vector3,w:float,h:float,turn:=Basis.IDENTITY):
	var saved:=f._c
	var pay:=f._p
	var pivot:=f.pivot
	f.pivot=Vector2(777.,777.)
	f.paint(Color.WHITE,.23,0.,1.,F.SCREEN)
	f.panel(p,Vector2(w,h),turn,id,Vector2(4,4))
	f.pivot=pivot
	f._c=saved
	f._p=pay

static func _point(f:F,p:Vector3,n:Vector3,cell:int,u:float,v:float):
	var xy:=Vector2(cell%8,cell/8)+Vector2(.018+u*.964,.984-v*.968)
	f._v(p,n,xy*.125,TAG)

static func face(f:F,cell:int,p:Vector3,w:float,h:float,b:=Basis.IDENTITY):
	f.paint(Color.WHITE,.65)
	var k:=f._pos.size()
	for u in [0.,1.]:
		for v in [0.,1.]:
			_point(f,p+b*Vector3(w*(u-.5),h*(v-.5),0),b.z,cell,u,v)
	f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))

# Printed on a tapered wrap, centred towards +Z. The return stops short
# of the back seam to leave room for a lot number on a separate stock.
static func wrap(f:F,cell:int,p:Vector3,r:float,h:float,angle:float,top:=-1.,n:=24):
	f.paint(Color.WHITE,.6)
	if top<0.:top=r
	var k:=f._pos.size()
	for i in n+1:
		var u:=float(i)/n
		var a:=(u-.5)*angle
		var axis:=Vector3(sin(a),0,cos(a))
		var normal:=(axis+Y*((r-top)/h)).normalized()
		_point(f,p+axis*r,normal,cell,u,0.)
		_point(f,p+Y*h+axis*top,normal,cell,u,1.)
		if i>0:
			var j:=k+2*i
			f._idx.append_array(PackedInt32Array([j-2,j-1,j,j,j-1,j+1]))

# Row of cloth-bound volumes. Width is across the spine, +Z faces the reader.
static func volume(f:F,at:Vector3,width:float,h:float,depth:float,col:Color,index:int,rot:=Basis.IDENTITY):
	var old:=f.at
	f.at=old*Transform3D(rot,at)
	var z:=depth*.5
	var x:=width*.5
	var t:=width*.061
	f.paint(Color("cfba93"),.84,0.,0.,13)
	f.box(-Z*.003,Vector3(width-2.*t,h-.016,depth-.019))
	f.paint(col,.66,0.,0.,15)
	for side in [-1.,1.]:
		f.box(X*side*(x-t*.5)-Z*.006,Vector3(t,h,depth-.012))
	f.bevel(Z*(z-.01),Vector3(width,h,.02),Basis.IDENTITY,.0045)
	f.paint(GILT,.37,.67,0.,32)
	for y in [-.405,-.37,.402]:
		f.box(Vector3(0,h*y,z+.0005),Vector3(width-.008,.0032,.0013))
	face(f,29+index%5,Z*(z+.0017),h*.613,width*.784,Basis(Z,PI*.5))
	f.at=old

