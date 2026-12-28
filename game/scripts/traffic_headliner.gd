extends RefCounted
## Interior tooling for the occupied car. Use cabin coordinates throughout.
## Surface IDs follow traffic_cabin.Surface and traffic_trim.gdshader.
const F=preload("res://scripts/relay_forge.gd")
const Coach=preload("res://scripts/traffic_coachwork.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FELT:=9
const COVER:=10
const INK:=Color("10141a")
const LINING:=Color("535962")
const SHELL:=Color("343c47")
const RUBBER:=Color("1d2228")

# A single pressed headliner following the roof die. The under-surface of
# the occupied coach is ~13 mm below cap. Leave 6 mm for the backing foam.
static func fit(f:F,model:int,metal:Color):
	var cap:float=Coach.HEADROOM[model]+.108
	var die:Array=Coach.DIES[model]
	var width:float=die[4]-.021
	var nose:float=die[2]+.031
	var tail:float=die[3]-.05
	var xs:=[-1.,-.975,-.921,-.867,-.829,-.808,-.779,-.744,-.61,-.34,-.17,-.142,-.12,-.103,
		0.,.103,.12,.142,.17,.34,.61,.744,.779,.808,.829,.867,.921,.975,1.]
	var zs:=[0.,.046,.112,.21,.225,.247,.48,.776,.84,.96,1.]
	var first:=f._pos.size()
	var stride:=xs.size()
	f.paint(LINING,.84,.012,0.,FELT)
	for j in zs.size():
		var v:float=zs[j]
		for i in stride:
			var u:float=xs[i]
			var corner:=pow(u,4.)*.186
			var x:=u*width
			var z:=lerpf(nose+corner,tail-corner,v)
			# Shallow channel over each seating position, with a rolled
			# return into the door seals. The centre bridge carries wiring.
			var shoulder:=smoothstep(.82,1.,absf(u))
			var bridge:=1.-smoothstep(.099,.157,absf(u))
			var edge:=smoothstep(.73,.83,absf(u))
			var header:=1.-smoothstep(.208,.247,v)
			var y:=cap-.021-.010*edge-.024*shoulder-.011*bridge-.007*header-.009*absf(u)*absf(u)
			f._v(Vector3(x,y,z),-Y,Vector2(x,z),Vector2(width,999.))
			if i>0 and j>0:
				var a:=first+(j-1)*stride+i-1
				f._idx.append_array(PackedInt32Array([a,a+stride,a+1,a+1,a+stride,a+stride+1]))
	for j in zs.size():
		for i in stride:
			var a:=first+j*stride+i
			var across:=f._pos[a+mini(1,stride-1-i)]-f._pos[a-mini(i,1)]
			var along:=f._pos[a+mini(1,zs.size()-1-j)*stride]-f._pos[a-mini(j,1)*stride]
			f._nor[a]=across.cross(along).normalized()
	for s:float in [-1.,1.]:
		_visor(f,s,cap,metal)
		_handle(f,s,cap,width,metal)
	# Sunglasses compartment behind the reading lights, with a sprung catch.
	var p:=Vector3(0.,cap-.046,-.426)
	f.paint(INK,.55,.071)
	f.soft_box(p,Vector3(.155,.021,.172),.007)
	f.paint(SHELL,.52,.035)
	f.soft_box(p-Y*.006,Vector3(.145,.022,.162),.009)
	f.paint(RUBBER,.38,.14)
	f.soft_box(p-Y*.017+Z*.054,Vector3(.067,.007,.024),.003)
	f.paint(metal,.314,.78)
	f.rod(p+Vector3(-.024,-.021,.055),p+Vector3(.024,-.021,.055),.0028,-1.,10)

static func _visor(f:F,s:float,cap:float,metal:Color):
	var p:=Vector3(s*.34,cap-.03,-.637)
	# Folded visors. The mirror cover and webbing are on the inner face.
	f.paint(SHELL,.75,.02,0.,COVER)
	f.soft_box(p,Vector3(.481,.041,.182),.014)
	var c:=p-Y*.021+X*s*.029
	f.paint(RUBBER,.58,.031)
	f.soft_box(c,Vector3(.24,.008,.119),.003)
	f.paint(Color("535c67"),.57,.11)
	f.soft_box(c-Y*.004,Vector3(.229,.006,.11),.0025)
	f.paint(INK,.419,.23)
	f.soft_box(c-Y*.007+Z*.032,Vector3(.066,.004,.018),.0017)
	f.paint(metal,.28,.71)
	f.rod(c+Vector3(-.024,-.009,.031),c+Vector3(.024,-.009,.031),.0024,-1.,10)
	# Elastic loop wraps the return. Bound edges follow both bends.
	var strap:=p-X*s*.151
	f.paint(Color("252c35"),.71,.013,0.,4)
	f.soft_box(strap,Vector3(.042,.044,.186),.014)
	for t:float in [-1.,1.]:
		f.paint(Color("656869"),.72,.01)
		f.rod(strap+Vector3(.017*t,-.022,-.076),strap+Vector3(.017*t,-.022,.076),.00086,-1.,6)
		var pivot:=p+Vector3(t*.191,.004,-.092)
		f.paint(RUBBER,.49,.04)
		f.soft_box(pivot,Vector3(.043,.034,.03),.009)
		f.paint(metal,.34,.61)
		f.rod(pivot-X*.028,pivot+X*.028,.009,-1.,12)

static func _handle(f:F,s:float,cap:float,width:float,metal:Color):
	# Fold-away grab handle. The pivots sit in reinforced end brackets.
	var c:=Vector3(s*(width-.033),cap-.053,-.183)
	for side:float in [-1.,1.]:
		var pin:=c+Z*(side*.118)
		f.paint(SHELL,.62,.037)
		f.soft_box(pin,Vector3(.092,.038,.063),.012)
		f.paint(RUBBER,.48,.11)
		f.rod(pin-Z*.028,pin+Z*.028,.019,-1.,12)
		f.paint(metal,.33,.74)
		f.rod(pin-Z*.023,pin+Z*.023,.0194,-1.,16,false)
		f.paint(LINING,.53,.051)
		f.soft_box(pin-X*s*.024-Y*.013,Vector3(.071,.032,.033),.012,Basis(Z,s*.404))
	var grip:=c-X*s*.057-Y*.027
	f.paint(LINING,.62,.022)
	f.soft_box(grip,Vector3(.033,.031,.269),.014)
	f.paint(SHELL,.47,.044)
	f.soft_box(grip+X*s*.009-Y*.007,Vector3(.019,.02,.186),.007)
