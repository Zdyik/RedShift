extends RefCounted
## Load transfer details in the same material pass as the viaduct. The
## working datum is the bottom of the two runners, above each bearing.
const F=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const S:=[-1.,1.]
const DARK:=Color("26323d")
const ZINC:=Color("919da1")
const RED:=Color("ac573b")
const CLAY:=Color("875343")
const BLUE:=Color("526877")
const CAST:=Color("adaca2")
const STEEL:=8
const PYLON:=7

static func bearing(f:F,at:Vector3,basis:Basis,seat:float,lod:int):
	# An upper slide plate meets the runners. A captive piston in the
	# lower pot bears directly on the concrete or welded steel crosshead.
	f.paint(DARK,.56,.34,0.,STEEL)
	if lod==2:
		f.box(at-Y*(seat*.5-.04),Vector3(1.23,seat+.17,1.68),basis)
		return
	f.rod(at-Y*seat,at-Y*.011,.536,.519,12)
	f.paint(BLUE,.45,.52,0.,STEEL)
	f.box(at+Y*.011,Vector3(1.53,.112,1.955),basis)
	f.box(at-Y*(seat-.024),Vector3(1.65,.088,2.021),basis)
	if lod>0:return
	f.paint(ZINC,.38,.66,0.,STEEL)
	f.rod(at-Y*.107,at-Y*.038,.551,.554,14,false)
	for s:float in S:
		var edge:=at+basis.x*(s*.618)
		f.paint(CLAY,.46,.48,0.,STEEL)
		f.box(edge-Y*.06,Vector3(.086,.191,1.447),basis)
		for k:float in S:
			var pin:=edge+basis.z*(k*.856)-Y*(seat-.064)
			f.paint(ZINC,.42,.62,0.,STEEL)
			f.rod(pin,pin+Y*.078,.066,.061,6)

static func portal_jackets(f:F,foot:Vector3,neck:Vector3,across:Vector3,basis:Basis,lod:int):
	if lod==2:return
	# The splice straps are staggered around the leg. Their exposed
	# ends face along the street, clear of the adjacent collector lane.
	var high:=neck.y-6.58
	var lift:=(high-1.65)/3.
	for i in 3:
		var at:=foot+Y*(1.65+lift*(i+1))
		f.paint(DARK,.47,.46,0.,STEEL)
		f.bevel(at,Vector3(1.541,.226 if i!=2 else .793,3.196),basis,.059)
		if lod==0:
			f.paint(Color("806e5a"),.47,.52,0.,STEEL)
			f.box(at+Y*(.063 if i!=2 else .318),Vector3(1.56,.053,3.215),basis)
	for end:float in S:
		var out:=basis.z*end
		var spine:=foot+out*1.553
		# Jacketed jamb, flanged returns and a replaceable foot panel.
		f.paint(BLUE,.46,.53,0.,STEEL)
		for d:float in S:
			f.box(spine+Y*(neck.y*.5)+across*(d*.316),Vector3(.078,neck.y,.166),basis)
		var jacket:=spine+out*.155+Y*.886
		f.paint(Color("46525a"),.46,.56,0.,STEEL)
		f.bevel(jacket,Vector3(1.371,1.344,.109),basis,.038)
		if lod>0:continue
		for i in 3:
			var plate:=spine+out*.077+Y*(1.65+lift*(i+1))
			f.paint(BLUE if i!=2 else CLAY,.47,.53,0.,STEEL)
			f.box(plate,Vector3(.621,.667,.085),basis)
			f.paint(ZINC,.43,.58,0.,STEEL)
			for h:float in S:
				for k:float in S:
					var nut:=plate+across*(h*.196)+Y*(k*.206)+out*.038
					f.rod(nut,nut+out*.06,.046,.045,6)
		# Side stiffeners on the head beam, behind the inspection rail.
		var edge:=neck+out*1.562
		f.paint(DARK,.51,.43,0.,STEEL)
		for i in 5:
			f.box(edge-across*(.998+i*1.79),Vector3(.131,1.681,.216),basis)
		f.paint(BLUE,.45,.52,0.,STEEL)
		f.box(edge-across*4.78+Y*.806,Vector3(8.227,.116,.203),basis)

static func knee(f:F,sill:Vector3,basis:Basis,side:float,radius:float,ns:bool,lod:int):
	# Deep folded haunches between the tower extension and the steel cap.
	# Everything below the cap leans inward from the existing column face.
	var sx:=basis.x*side
	var run:=3.44 if ns else 2.39
	var drop:=2.54 if ns else 1.42
	var a:=sill+sx*(radius-.48)-Y*drop
	var b:=sill+sx*(radius-.48-run)-Y*.283
	var y:=(b-a).normalized()
	var skew:=Basis(y.cross(basis.z),y,basis.z)
	var mid:=(a+b)*.5
	var length:=a.distance_to(b)
	f.paint(BLUE,.48,.51,0.,STEEL)
	f.box(mid,Vector3(.437,length+.158,2.047),skew)
	if lod==2:return
	for d:float in S:
		f.paint(DARK,.45,.56,0.,STEEL)
		f.box(mid+skew.x*(d*.191),Vector3(.094,length+.287,2.38),skew)
		var wall:=mid+basis.z*(d*1.049)
		f.paint(CLAY,.49,.51,0.,STEEL)
		f.box(wall,Vector3(.271,length,.096),skew)
		if lod>0:continue
		for q:float in [.21,.51,.81]:
			var rib:=wall+y*((q-.5)*length)
			f.paint(ZINC,.44,.51,0.,STEEL)
			f.box(rib,Vector3(.387,.067,.251),skew)
		var join:=sill+sx*(radius-1.47)+basis.z*(d*1.371)
		f.paint(CLAY,.49,.52,0.,STEEL)
		f.box(join,Vector3(.639,.971 if ns else .558,.141),basis)
		f.paint(ZINC,.42,.62,0.,STEEL)
		for dx:float in S:
			for dy:float in S:
				var nut:=join+sx*(dx*.209)+Y*dy*(.36 if ns else .161)+basis.z*(d*.063)
				f.rod(nut,nut+basis.z*(d*.071),.052,.049,6)

static func corbel(f:F,top:Vector3,basis:Basis,depth:float,lod:int):
	# Pressed saddle and two bearings under the actual longitudinal ribs.
	# Keep the underside inside the original cone on a double helix.
	var scale:=minf(1.,(top.y-.115)/6.)
	var width:=1.12 if depth<2.06 else .712
	var base:=top-Y*(.393*scale)
	f.paint(BLUE,.47,.54,0.,STEEL)
	f.bevel(base,Vector3(3.78,.518*scale,2.379),basis,.127)
	for d:float in S:
		var slide:=top+basis.x*(width*d)
		f.paint(DARK,.53,.37,0.,STEEL)
		f.rod(slide-Y*(.188*scale),slide+Y*.009,.458,.423,10,false)
		f.paint(ZINC,.43,.59,0.,STEEL)
		f.box(slide,Vector3(1.079,.107,1.639),basis)
		if lod>0:continue
		var side:=basis.x*d
		for k:float in S:
			var cheek:=base+side*1.719+basis.z*(k*.812)
			f.paint(CLAY,.45,.49,0.,STEEL)
			f.box(cheek,Vector3(.166,.56*scale,.201),basis)
			f.paint(ZINC,.38,.56,0.,STEEL)
			f.rod(cheek+Y*.168*scale,cheek+Y*.341*scale,.083,.074,6)

static func drum(f:F,foot:Vector3,top:Vector3,radial:Vector3,plinth:float,lod:int):
	if lod!=0:return
	# Casting lifts align with the formwork joint rows. Include service
	# collars only where the two longitudinal risers actually pass.
	var height:=top.y-foot.y
	var tangent:=radial.cross(Y)
	for j in range(6,int(height-5.3),6):
		var collar:=foot+Y*(j+.125)
		var r:=lerpf(1.088,1.006,(j+.125)/height)
		f.paint(Color("5b5e59"),.74,.13,0.,PYLON)
		f.rod(collar-Y*.032,collar+Y*.032,r+.018,r+.018,18,false)
		f.paint(BLUE,.49,.49,0.,STEEL)
		for s:float in S:
			var off:=radial*.932+tangent*(s*.648)
			f.box(collar+off*.901,Vector3(.338,.109,.339),Basis(radial,Y,tangent))
	if height<7.:return
	var root:=foot+Y*.27
	f.paint(BLUE,.46,.54,0.,STEEL)
	f.rod(root-Y*.109,root,1.241,1.204,22,false)
	for i in 10:
		var out:=radial.rotated(Y,i*TAU/10.)
		var at:=root+out*1.172+Y*(plinth*.26)
		f.paint(CLAY if i%4==0 else DARK,.46,.49,0.,STEEL)
		f.box(at,Vector3(.084,plinth*.63,.218),Basis(out,Y,out.cross(Y)))
		f.paint(ZINC,.41,.53,0.,STEEL)
		f.rod(at+out*.039,at+out*.093,.057,.051,6)

# Parallel-transport frame for the two bent steel arch ribs. Neighbouring
# sections share vertices, preventing daylight at oblique welds.
static func rib(f:F,points:PackedVector3Array,radius:float,sides:int):
	var normal:=Y
	var stride:=sides+1
	var distance:=0.
	for i in points.size():
		var axis:=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var side:=axis.cross(normal).normalized()
		normal=side.cross(axis)
		if i>0:distance+=points[i-1].distance_to(points[i])
		var start:=f._pos.size()
		for j in stride:
			var a:=TAU*j/sides
			var r:=normal*cos(a)+side*sin(a)
			f._v(points[i]+r*radius,r,Vector2(a*radius,distance),Vector2(1000.,1000.))
		if i==0:continue
		for j in sides:
			var q:=start+j
			f._idx.append_array([q-stride,q,q-stride+1,q-stride+1,q,q+1])
