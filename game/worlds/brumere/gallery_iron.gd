extends "res://scripts/relay_forge.gd"
## Wrought balcony assembly. +X runs along the street, +Z faces out.
## The end returns use the same joinery in a two-panel half length.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const BED:=Vector2(14.,0.)
const BAR:=Vector2(15.,0.)
const CURL:=Vector2(16.,0.)
const CROWN:=Vector2(17.,0.)
const RIVET:=Vector2(18.,0.)
const FILLET:=Vector2(19.,0.)
const SHOE:=Vector2(20.,0.)
const SILL:=.678
const HIGH:=1.587
const HEART:=(SILL+HIGH)*.5
const FRONT:=1.314
var middle:=PackedInt32Array()
var far:=PackedInt32Array()

# One shared vertex stream. The reductions drop the small hardware
# before substituting plain stays for the tightly returned scrolls.
func _retain(start:int,all_ranges:=false)->void:
	var section:=_idx.slice(start)
	middle.append_array(section)
	if all_ranges:far.append_array(section)

# A sheared rectangular section following a bent flat. The edge normals
# turn towards the rolled side of the strip, keeping the highlights narrow.
func _scroll(c:Vector3,s:float,t:float,variant:float)->void:
	var path:=[Vector2(.007,.009),Vector2(.10,.073),Vector2(.162,.192),
		Vector2(.216,.262),Vector2(.297,.261),Vector2(.354,.197),
		Vector2(.356,.123),Vector2(.316,.072),Vector2(.258,.078),
		Vector2(.227,.124),Vector2(.248,.166),Vector2(.276,.17)]
	var knots:=PackedVector3Array()
	for i in path.size():
		var p:Vector2=path[i]
		var bend:=sin(i*1.49+variant)
		knots.append(c+Vector3(p.x*s+.0024*bend,p.y*t+.0047*sin(i*.75+variant),
			.0021*bend+.012*t))
	# Only close views need the intermediate sweep sections. The next
	# level joins the original control knots and keeps both ends fixed.
	const STEPS:=3
	var points:=PackedVector3Array()
	for i in knots.size()-1:
		for step in STEPS:
			points.append(knots[i].cubic_interpolate(knots[i+1],knots[maxi(0,i-1)],
				knots[mini(i+2,knots.size()-1)],float(step)/STEPS))
	points.append(knots[-1])
	pivot=CURL
	var first:=_pos.size()
	var distance:=0.
	var offset:=Vector2(variant*.354,variant*.239+t*.143)
	for i in points.size():
		var u:=points[i]
		var dir:=(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		var side:=Z.cross(dir).normalized()
		var half_width:=.014+.0011*cos(i*.43+variant)+.004*smoothstep(8.,11.,float(i)/STEPS)
		if i:distance+=points[i-1].distance_to(u)
		for j in 4:
			var a:float=-1. if j==0 or j==3 else 1.
			var b:float=-1. if j<2 else 1.
			_v(u+side*(a*half_width)+Z*(b*.018),
				(side*(a*.55)+Z*b).normalized(),offset+Vector2(distance,j*.032),pivot)
		if i==0:continue
		for j in 4:
			var a:=first+4*(i-1)+j
			var b:=first+4*(i-1)+(j+1)%4
			_idx.append_array([a,a+4,b,b,a+4,b+4])
			if i%STEPS==0:
				var skip:=4*(STEPS-1)
				middle.append_array([a-skip,a+4,b-skip,b-skip,a+4,b+4])
	var end:=first+4*(points.size()-1)
	var cap:=_pos.size()
	var n:=points[-2].direction_to(points[-1])
	for i in 4:_v(_pos[end+i],n,_uv[end+i],pivot)
	_idx.append_array([cap,cap+2,cap+1,cap,cap+3,cap+2])
	middle.append_array(_idx.slice(_idx.size()-6))

# The rounded palm rail has an asymmetric rolled lip over an iron flat.
# Break the long stock into short sections so the set changes per address.
func _palm(o:Vector3,width:float,cells:int)->void:
	pivot=CROWN
	var first:=_pos.size()
	var shoulder:=PackedVector2Array([Vector2(-.04,-.041),Vector2(-.04,.042),
		Vector2(-.012,.055),Vector2(.014,.049),Vector2(.029,.026),
		Vector2(.032,-.019),Vector2(.017,-.049),Vector2(-.008,-.056)])
	var count:=shoulder.size()
	for i in cells*4+1:
		var u:=width*(float(i)/(cells*4)-.5)
		for j in count:
			var p:=shoulder[j]
			var a:=shoulder[(j+1)%count]-shoulder[posmod(j-1,count)]
			_v(o+Vector3(u,p.x,p.y),Vector3(0.,-a.y,a.x).normalized(),Vector2(u,j*.031),pivot)
		if i==0:continue
		for j in count:
			var a:=first+count*(i-1)+j
			var b:=first+count*(i-1)+(j+1)%count
			_idx.append_array([a,b,a+count,b,b+count,a+count])

# A small raised bead at the iron shoe. Individual ripples change radius
# and height along the fillet, even on the shaded underside of the rail.
func _fillet(centre:Vector3,phase:float)->void:
	pivot=FILLET
	var first:=_pos.size()
	const STEPS:=17
	for i in STEPS+1:
		var a:=TAU*i/STEPS
		var d:=Z.rotated(Y,a)
		var slag:=.0016*sin(8.*a+phase)+.0008*cos(5.*a+phase)
		var seam:=centre+d*(.038+slag)+Y*slag
		for j in 4:
			var t:=PI*(j/3.-.23)
			var n:=d*cos(t)+Y*sin(t)
			_v(seam+n*(.0071+slag*.41),n,Vector2(a*.038,.007*t),pivot)
			if i==0 or j==0:continue
			var k:=first+(i-1)*4+j-1
			_idx.append_array([k,k+1,k+4,k+1,k+5,k+4])

func _brace(q:Vector3)->void:
	# Bracket shoe and forward lip. Leave the pier signs below it visible.
	var start:=_idx.size()
	pivot=SHOE
	box(q+Y*.31+Z*.726,Vector3(.144,.226,1.261))
	box(q+Y*.046+Z*.195,Vector3(.188,.558,.421))
	rod(q-Y*.179+Z*.292,q+Y*.254+Z*1.24,.063,.054,6,false)
	_retain(start,true)
	# A cast saddle takes the deck load down to the stay. The two
	# stepped edges on its cheek catch light from the shops underneath.
	start=_idx.size()
	bevel(q+Y*.399+Z*.708,Vector3(.207,.068,1.128),Basis.IDENTITY,.009)
	bevel(q+Y*.171+Z*1.153,Vector3(.193,.067,.306),Basis.IDENTITY,.009)
	bevel(q-Y*.174+Z*.284,Vector3(.226,.088,.285),Basis.IDENTITY,.011)
	_retain(start)
	pivot=BAR
	ring(q+Y*.052+Z*.582,X,.127,.029,14,5)
	for s:float in BOTH:
		var cheek:=q+X*.073*s
		pivot=BAR
		rod(cheek+Y*.277+Z*.418,cheek+Y*.277+Z*1.274,.017,-1.,5,false)
		pivot=RIVET
		for depth:float in [.459,.746,1.181]:
			var end:=cheek+Y*.32+Z*depth
			rod(end-X*.003*s,end+X*.022*s,.031,.026,6)
	var heel:=q+Y*.164+Z*1.251
	rod(heel,heel-Y*.05,.068,.042,8)
	rod(heel-Y*.05,heel-Y*.092,.047,.009,8)

func _stanchion(head:Vector3,index:int,boundary:bool)->void:
	# At the ends of a bay, two narrower back-to-back straps leave a
	# hairline joint between neighbouring lengths without coincident faces.
	var start:=_idx.size()
	pivot=BAR
	var radius:=.023 if boundary else .034
	rod(head+Y*.589,head+Y*HIGH,radius,radius,6,false)
	_retain(start,true)
	start=_idx.size()
	pivot=SHOE
	for s:float in BOTH:
		var q:=head+Y*(HEART+s*.414)
		rod(q-Y*.061*s,q+Y*.026*s,radius+.004,radius*1.53,7,false)
		rod(q-Y*.067*s,q-Y*.045*s,radius*1.47,radius*1.38,7,false)
	_retain(start)
	if boundary:return
	for s:float in BOTH:
		_fillet(head+Y*(HEART+s*.343),index*2.86+s)
	# Small exposed peen through the mounting flat.
	pivot=RIVET
	for h:float in [HIGH,SILL]:
		rod(head+Y*h+Z*.031,head+Y*h+Z*.052,.021,.017,7)
	pivot=BAR
	turned(head,[Vector2(.037,1.661),Vector2(.049,1.683),Vector2(.046,1.695),
		Vector2(.028,1.702),Vector2(.034,1.723),Vector2(.021,1.746),Vector2(.002,1.759)],9)

func _panel(c:Vector3,index:int)->void:
	var start:=_idx.size()
	pivot=BAR
	rod(c-Y*.46,c+Y*.46,.022,-1.,5,false)
	for s:float in BOTH:
		var foot:=c+Y*.342*s
		rod(foot,foot+Y*.093*s,.027,.038,5,false)
	pivot=SHOE
	rod(c-Z*.042,c+Z*.042,.074,-1.,8)
	_retain(start,true)
	for s:float in BOTH:
		for t:float in BOTH:
			_scroll(c,s,t,index*1.39+s+t*.61)
	# Crimp the curled stock to the post at the tangent, alternating
	# high and low ties across the run. Rivets face the street.
	if index>0:
		var tie:=c-X*.4+Y*(.153 if index%2 else -.153)
		pivot=SHOE
		bevel(tie,Vector3(.139,.044,.095),Basis.IDENTITY,.008)
		pivot=RIVET
		rod(tie+Z*.046,tie+Z*.057,.014,.009,6)
	# At street-block distances retain the four diagonals of the fan.
	var tip:=_idx.size()
	pivot=BAR
	for s:float in BOTH:
		rod(c-X*.38-Y*.263*s,c+X*.38+Y*.263*s,.019,-1.,4,false)
	far.append_array(_idx.slice(tip))
	_idx.resize(tip)
	# Bronze eye and washer clinch the four scroll roots at the spindle.
	pivot=RIVET
	ring(c+Z*.042,Z,.057,.009,14,5)
	rod(c+Z*.041,c+Z*.057,.042,.037,10)
	rod(c+Z*.054,c+Z*.069,.027,.024,6)
	rod(c+Z*.068,c+Z*.073,.018,.012,8)
	for s:float in BOTH:
		pivot=BAR
		var band:=c+Y*.313*s
		rod(band-Y*.02,band+Y*.02,.038,-1.,7)
		rod(band-Y*.042,band+Y*.048,.023,-1.,6,false)

# Front and return dies meet beneath this single cast cap. The foot
# wraps the exposed end of the deck, meeting the two apron mouldings.
func _elbow(width:float)->void:
	var corner:=X*(width*.5-.024)
	pivot=SHOE
	turned(corner,[Vector2(.045,1.532),Vector2(.091,1.554),Vector2(.094,1.671),
		Vector2(.083,1.707),Vector2(.037,1.729),Vector2(.002,1.76)],10)
	rod(corner+Y*.601,corner+Y*.725,.086,.051,8)
	box(Y*.394,Vector3(width-.067,.085,.123))
	box(Y*.588,Vector3(width-.067,.069,.139))

func assemble(wing:bool)->ArrayMesh:
	var cells:=2 if wing else 4
	var width:=cells*.8
	var face:=Vector3.ZERO if wing else Z*FRONT
	var start:=_idx.size()
	if wing:_elbow(width)
	else:
		pivot=BED
		box(Vector3(0.,.512,.667),Vector3(3.2,.186,1.416))
		pivot=SHOE
		box(face+Y*.38,Vector3(3.2,.076,.136))
		box(face+Y*.593,Vector3(3.2,.063,.144))
	pivot=BAR
	box(face+Y*SILL,Vector3(width,.063,.082))
	# Keep a station at every upright even after dropping the cap, so
	# that the backing strap takes the same set in all three tiers.
	for j in cells:
		box(face+Y*HIGH+X*((j+.5)*.8-width*.5),Vector3(.8,.063,.082))
	_retain(start,true)
	start=_idx.size()
	_palm(face+Y*1.647,width,cells)
	_retain(start)
	for i in cells+1:
		var x:=i*.8-width*.5
		var boundary:=i==0 or i==cells
		var post:=face+X*(x-signf(x)*.036 if boundary else x)
		_stanchion(post,i,boundary)
		if i<cells:_panel(face+X*(x+.4)+Y*HEART,i)
	if not wing:
		# A rolled drip edge breaks the front face below the stone nosing.
		pivot=SHOE
		var lip:=_idx.size()
		bevel(face+Y*.416+Z*.055,Vector3(width,.028,.064),Basis.IDENTITY,.005)
		_retain(lip)
		for s:float in BOTH:_brace(X*s*1.188)
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=_pos
	arr[Mesh.ARRAY_NORMAL]=_nor
	arr[Mesh.ARRAY_TEX_UV]=_uv
	arr[Mesh.ARRAY_TEX_UV2]=_uv2
	arr[Mesh.ARRAY_INDEX]=_idx
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.023:middle,.077:far})
	return result
