extends "res://scripts/relay_forge.gd"
## Belford clock tower. Keep the four paired, pierced upper stages open to
## the sky. The tapered cap and its cast finial still use the station stock.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const ASH := Color("82796a")
const DRIP := Color("595d55")
const BELL := Color("333d3d")
const EDGE := Color("6c776b")
const GILT := Color("a48756")
const INNER := Color("1d2526")
const SETOUT := 2.02
const SEAT := 17.36
const VENT := 2.66

func _finish(c:Color) -> void:
	paint(c.srgb_to_linear())

# One open cusped head, on the plane spanned by side and the vertical.
func _arch(p:Vector3,side:Vector3,r:float,rise:float,gauge:float,steps:int) -> void:
	for s:float in BOTH:
		var last:=p+side*(s*r)
		for j in range(1,steps+1):
			var a:=j*PI/(steps*3.)
			var q:=p+side*(s*r*(2.*cos(a)-1.))+Y*(rise*sin(a)*1.1547)
			rod(last,q,gauge,gauge,5,false)
			last=q

func spur(fine:bool) -> ArrayMesh:
	# Clock centre is the vertical datum. +Z is the diagonal out through
	# a corner of the bell chamber. The corbel bears on the clock cornice.
	_finish(ASH)
	for i in 5:
		var reach:=1.49+.321*i
		box(Z*(reach*.5)+Y*(7.36+i*.433),Vector3(1.273+.123*i,.438,reach))
	_finish(DRIP)
	box(Y*9.367+Z*1.38,Vector3(1.895,.224,2.891))
	box(Y*9.57+Z*1.39,Vector3(2.031,.26,3.231))
	var p:=Z*SETOUT
	_finish(ASH)
	turned(p,[Vector2(.92,9.65),Vector2(.944,9.87),Vector2(.788,9.99),
		Vector2(.788,10.98),Vector2(.891,11.12),Vector2(.891,11.35),Vector2(.01,11.35)],8)
	for i in 4:
		var face:=Basis(Y,i*PI*.5)
		var foot:=p+(face.x+face.z)*.462
		_finish(ASH)
		rod(foot+Y*11.3,foot+Y*16.89,.137,.114,7,false)
		_finish(DRIP)
		for h:float in [11.45,14.97]:
			rod(foot+Y*(h-.092),foot+Y*(h+.087),.203,.18,8)
		var sill:=p+face.z*.462
		_arch(sill+Y*15.,face.x,.462,1.23,.103,4 if fine else 2)
		if fine:
			_finish(EDGE)
			var outer:=sill+face.z*.076
			rod(outer+Y*11.34,outer+Y*14.91,.047,.047,5,false)
			for s:float in BOTH:
				_arch(outer+Y*14.58+face.x*.231*s,face.x,.231,.496,.048,3)
			ring(outer+Y*15.353,face.z,.241,.043,10,5)
	_finish(ASH)
	turned(p,[Vector2(.013,16.163),Vector2(.55,16.163),Vector2(.793,16.61),
		Vector2(.773,16.893),Vector2(1.062,17.081),Vector2(1.087,SEAT),Vector2(.012,SEAT)],8)
	_finish(EDGE)
	# Flying iron stays spring out of the upper casting and land on a
	# raised diagonal hip. Leave a narrow shaft of sky between the two.
	var shoulder:=p+Y*13.3-Z*.47
	var bend:=Vector3(0,15.29,1.147)
	var end:=Vector3(0,18.64,-2.242)
	rod(shoulder-X*.484,shoulder+X*.484,.154,.154,6)
	rod(shoulder,bend,.19,.126,7,false)
	rod(bend,end,.134,.097,7,false)
	rod(p+Y*16.95-Z*.491,end,.135,.119,7,false)
	if fine:
		for centre:Vector3 in [Vector3(.653,16.481,.849),Vector3(.426,17.314,-.326)]:
			ring(Vector3(0,centre.y,centre.z),X,centre.x,.06,12,5)
		# An open scupper and its paired cheek plates throw water clear
		# of the gilded corner. The outlet is cut back under the lip.
		_finish(INNER)
		var drain:=Vector3(0,9.596,3.611)
		box(drain-Y*.103,Vector3(.389,.124,1.857),Basis(X,.104))
		for s:float in BOTH:
			_finish(EDGE)
			var cheek:=drain+X*(s*.215)
			box(cheek,Vector3(.083,.312,1.91),Basis(X,.104))
			rod(cheek-Z*1.129-Y*.706,cheek+Z*.512-Y*.113,.151,.071,6)
			_finish(GILT)
			rod(cheek-X*.068,cheek+X*.068,.093,.093,7)
	return mesh()

func vent() -> ArrayMesh:
	# The upper iron louvre stage sits inside the open roof crest.
	_finish(INNER)
	turned(Vector3.ZERO,[Vector2(1.39,0.),Vector2(1.39,.23),
		Vector2(.959,.52),Vector2(.883,1.78),Vector2(.89,1.936),
		Vector2(1.532,1.977),Vector2(1.554,2.091),Vector2(.355,2.561),
		Vector2(.325,VENT),Vector2(.01,VENT)],8)
	_finish(EDGE)
	for i in 5:
		var h:=.54+.281*i
		rod(Y*h,Y*(h+.184),1.149,1.022,8,false)
	for i in 8:
		var axis:=Z.rotated(Y,TAU*i/8.)
		_finish(BELL)
		rod(axis*1.244+Y*.126,axis*1.207+Y*2.063,.103,.083,7,false)
		_finish(EDGE)
		rod(axis*1.542+Y*2.077,axis*.272+Y*2.577,.062,.048,6,false)
		rod(axis*1.244+Y*1.79,axis*1.344+Y*2.732,.112,.012,6)
	_finish(GILT)
	ring(Y*2.536,Y,.436,.067,12,5)
	return mesh()

# A moulded stone surround shared by all twenty lower openings. These deep
# vertical bays run down to the roof line. Only the inboard edges touch glass.
func reveal(fine:bool) -> ArrayMesh:
	_finish(ASH)
	box(Y*.11,Vector3(2.096,.32,.688))
	for s:float in BOTH:
		var foot:=X*(s*.873)
		box(foot+Y*6.293,Vector3(.217,12.45,.45))
		if fine:
			_finish(DRIP)
			rod(foot+Y*.303+Z*.244,foot+Y*12.49+Z*.244,.086,.079,6,false)
			_finish(ASH)
			box(foot+Y*12.163,Vector3(.37,.266,.621))
	_arch(Y*12.243+Z*.156,X,.87,1.451,.144,6 if fine else 3)
	_finish(BELL)
	box(Y*4.05,Vector3(1.71,.151,.392))
	box(Y*10.62,Vector3(1.71,.151,.392))
	if fine:
		_finish(EDGE)
		for s:float in BOTH:
			_arch(Y*11.526+Z*.191+X*(.399*s),X,.399,.9,.071,3)
		ring(Y*12.717+Z*.19,Z,.346,.066,14,5)
	return mesh()
