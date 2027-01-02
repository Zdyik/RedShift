extends RefCounted
## Offline geometry for the Lingxiao court. Tip at y=0, crowns at y=10.
## Every material transition shares a real boundary, including the narrow
## bevel between the blued steel and the polished cutting edge.
const Forge=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
enum { SPIRIT, PEAK, SENTINEL }
enum { STEEL, RIDGE, SILVER, BRONZE, LIP, GOLD, JADE, SILK, INCISION }
const COLORS:=[Color("53617a"),Color("8196ae"),Color("e0e6ed"),
	Color("53483e"),Color("b49061"),Color("e7c07a"),Color("388276"),Color("252634"),Color("201f21")]
const FINISH:=[.29,.248,.154,.48,.308,.24,.192,.62,.51]
var f:=Forge.new()
var form:int

func build(style:int)->ArrayMesh:
	form=style
	_blade()
	_guard()
	_grip()
	_crown()
	# Use one surface per type. All seven monuments reuse the three meshes.
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},Forge.FORM)
	return result

func _paint(kind:int)->void:
	f.paint(COLORS[kind],FINISH[kind],.08 if kind==SILK else (.18 if kind==JADE else .87),0.,kind)

# Input vertices may come from either side of a mirrored section.
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,outside:Vector3)->void:
	var n:=(c-a).cross(d-b).normalized()
	var k:=f._pos.size()
	if n.dot(outside)<0.:
		n=-n
		f._idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	else:f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	for v:Vector3 in [a,b,c,d]:f._v(v,n,Vector2(v.x,v.y),Vector2.ZERO)

func _point(a:Vector2,z:float)->Vector3:
	var taper:=smoothstep(.97,[1.61,1.755,1.553][form]-.05,absf(a.x))
	return Vector3(a.x,a.y,z*(1.-.953*taper))

func _outline(coords:Array,side:float)->PackedVector2Array:
	var a:=PackedVector2Array()
	for i in range(0,coords.size(),2):a.append(Vector2(coords[i]*side,coords[i+1]))
	return a

# Chamfered castings with a darker recessed web. Offset along the corner
# bisector, limiting the mitre length on the long talons to protect the tips.
func _cast(coords:Array,side:float,depth:float,bevel:float,metal:=BRONZE,rim:=LIP,back:=0.)->void:
	var p:=_outline(coords,side)
	if Geometry2D.is_polygon_clockwise(p):p.reverse()
	var ring:=PackedVector2Array()
	var n:=p.size()
	for i in n:
		var a:=(p[i]-p[i-1]).normalized().orthogonal()
		var b:=(p[(i+1)%n]-p[i]).normalized().orthogonal()
		var m:=(a+b).normalized()
		ring.append(p[i]-m*bevel/maxf(m.dot(a),.36))
	var ids:=Geometry2D.triangulate_polygon(ring)
	assert(ids.size()==3*(n-2),"Malformed jian bevel: "+str(p))
	for sign_z:float in [-1.,1.]:
		var z:=depth*sign_z
		var lip:=(depth-bevel)*sign_z
		var inner:=back*sign_z
		_paint(metal)
		var k:=f._pos.size()
		for v in ring:
			var gradient:=(_point(v+Vector2(.002,0),z).z-_point(v-Vector2(.002,0),z).z)/.004
			f._v(_point(v,z),Vector3(-gradient*sign_z,0,sign_z).normalized(),v,Vector2.ZERO)
		for j in range(0,ids.size(),3):
			if sign_z>0:f._idx.append_array(PackedInt32Array([k+ids[j],k+ids[j+2],k+ids[j+1]]))
			else:f._idx.append_array(PackedInt32Array([k+ids[j],k+ids[j+1],k+ids[j+2]]))
		for i in n:
			var v:=(i+1)%n
			var out:=_point((p[v]-p[i]).orthogonal(),0.)
			_paint(rim)
			_quad(_point(p[i],lip),_point(p[v],lip),_point(ring[v],z),_point(ring[i],z),out)
			_paint(metal)
			_quad(_point(p[i],inner),_point(p[v],inner),_point(p[v],lip),_point(p[i],lip),out)

# Pitched wire, mitred at corners so the meander catches continuous light.
func _wire(coords:Array,side:float,z:float,r:float,metal:=GOLD)->void:
	var path:=_outline(coords,side)
	var strip:=PackedVector2Array()
	_paint(metal)
	for i in path.size():
		var a:=(path[i]-path[i-1]).normalized().orthogonal() if i>0 else Vector2.ZERO
		var b:=(path[i+1]-path[i]).normalized().orthogonal() if i+1<path.size() else a
		var m:=(a+b).normalized()
		strip.append(m*r/maxf(.45,m.dot(b)))
	for k:float in [-1.,1.]:
		for s:float in [-1.,1.]:
			for i in range(1,path.size()):
				_quad(_point(path[i-1]+strip[i-1]*s,z*k),_point(path[i]+strip[i]*s,z*k),
					_point(path[i],(z+.72*r)*k),_point(path[i-1],(z+.72*r)*k),Z*k)

func _blade()->void:
	# (lateral position / half width, depth / half width). The light
	# breaks twice between the central spine and the sunken fullers.
	var section:=[Vector2(0,.375),Vector2(.056,.352),Vector2(.168,.268),
		Vector2(.231,.26),Vector2(.256,.29),Vector2(.284,.29),
		Vector2(.326,.249),Vector2(.78,.102),Vector2(.861,.081),Vector2(1.,0)]
	var bands:=[RIDGE,STEEL,INCISION,LIP,GOLD,RIDGE,STEEL,RIDGE,SILVER]
	var profile:=[Vector2(.0009,0.),Vector2(.245,1.07),Vector2(.304,1.56),Vector2(.376,5.86),Vector2(.415,7.35)]
	if form!=SPIRIT:profile=[Vector2(.337,0.),Vector2(.348,1.56),Vector2(.402,5.86),Vector2(.426,7.35)]
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			for j in bands.size():
				_paint(bands[j])
				for i in range(1,profile.size()):
					var a:Vector2=profile[i-1]
					var b:Vector2=profile[i]
					var u:Vector2=section[j]*Vector2(x,z)
					var v:Vector2=section[j+1]*Vector2(x,z)
					var l:=Vector3(u.x,0,u.y)
					var r:=Vector3(v.x,0,v.y)
					_quad(Y*a.y+l*a.x,Y*a.y+r*a.x,Y*b.y+r*b.x,Y*b.y+l*b.x,Z*z)
		# A small stepped ruyi follows the shoulder of the blade.
		for k:float in [-1.,1.]:
			var path:=[]
			for xy in _outline([.27,7.11,.52,6.86,.52,6.67,.41,6.61,.41,6.48,.57,6.53,.57,6.37,.27,6.11],x):
				var w:=lerpf(profile[-2].x,profile[-1].x,(xy.y-5.86)/1.49)
				path.append(Vector3(xy.x*w,xy.y,(.352-.324*absf(xy.x))*w*k))
			_paint(GOLD)
			# Mitre both sides into one unbroken V-shaped inlay.
			var offset:=[]
			for j in path.size():
				var u:Vector3=path[j]-path[j-1] if j else Vector3.ZERO
				var v:Vector3=path[j+1]-path[j] if j<path.size()-1 else u
				var m:=(u.normalized()+v.normalized()).normalized().cross(Z).normalized()
				offset.append(m*.0058/maxf(.45,m.dot(v.cross(Z).normalized())))
			for s:float in [1.,-1.]:
				for j in range(1,path.size()):
					_quad(path[j-1]+s*offset[j-1]-Z*k*.003,path[j]+s*offset[j]-Z*k*.003,
						path[j]+Z*k*.004,path[j-1]+Z*k*.004,Z*k)
	# Seven lozenge studs set flush to the axial ridge.
	for i in 7:
		var y:=6.34-i*.209
		var w:float=lerpf(profile[-2].x,profile[-1].x,(y-5.86)/1.49) if y>=5.86 else lerpf(profile[-3].x,profile[-2].x,(y-1.56)/4.3)
		var r:=.024 if i in [0,3,6] else .017
		_cast([0,y+.058,r,y,0,y-.058,-r,y],1.,w*.375+.008,.005,GOLD,LIP,w*.32)

func _guard()->void:
	# Socket, spine cap and pierced double wings. The outer sweep rises
	# above the grip on the peaks, with a shorter notch at the gate.
	var tip_x:float=[1.61,1.755,1.553][form]
	var tip_y:float=[8.076,8.267,8.018][form]
	_cast([-.48,7.36,-.392,7.08,-.18,7.03,0,6.825,.18,7.03,.392,7.08,.48,7.36],1.,.171,.029)
	for s:float in [-1.,1.]:
		_cast([.048,7.623,.35,7.623,.35,7.545,.484,7.545,.535,7.718,.955,7.731,
			1.178,7.763,1.34,7.82,lerpf(1.34,tip_x,.51),lerpf(7.82,tip_y,.37),tip_x,tip_y,
			lerpf(1.28,tip_x,.61),lerpf(7.638,tip_y,.35),1.28,7.638,1.112,7.57,.816,7.508,.763,7.343,
			.644,7.345,.69,7.5,.407,7.457,.338,7.29,.092,7.244],s,.125,.016)
		_cast([.181,7.303,.483,7.318,.527,7.236,.838,7.25,.905,7.428,1.125,7.465,
			1.255,7.532,tip_x-.117,tip_y-.342,1.272,7.395,1.086,7.286,.997,7.274,
			.925,7.123,.533,7.106,.438,6.984,.324,7.154,.154,7.152],s,.103,.016)
		# Fine key pattern on each face and the cheek of the ferrule.
		_wire([.19,7.428,.283,7.558,.303,7.558,.303,7.522,.265,7.522],s,.124,.009)
		_wire([.398,7.495,.518,7.508,.571,7.678,.746,7.682,.722,7.604,.633,7.601,
			.644,7.629,.691,7.63],s,.124,.009)
		_wire([.572,7.566,.772,7.579,.807,7.681,.986,7.693,.963,7.619,.858,7.61,.871,7.642,.913,7.647],s,.124,.009)
		_wire([.998,7.631,1.038,7.692,1.193,7.719,1.319,7.764],s,.124,.008)
		_wire([.359,7.244,.461,7.25,.518,7.145,.754,7.155,.781,7.207,.646,7.202],s,.102,.009)
		_wire([.812,7.16,.89,7.165,.948,7.353,1.13,7.395],s,.102,.011)
		_wire([.352,7.234,.304,7.149,.215,7.127,.156,7.077],s,.17,.009)
		# Set back the web linking the two prongs. Leave the middle open.
		_cast([1.064,7.595,1.165,7.623,1.136,7.439,1.033,7.417],s,.057,.013)
	_cast([0,7.865,.245,7.479,.188,7.231,0,6.907,-.188,7.231,-.245,7.479],1.,.199,.033)
	_cast([0,7.813,.173,7.441,0,7.034,-.173,7.441],1.,.222,.016,INCISION,GOLD,.17)
	_cast([0,7.748,.134,7.441,0,7.112,-.134,7.441],1.,.258,.029,JADE,JADE,.204)
	for s:float in [-1.,1.]:
		_wire([.172,7.297,.14,7.221,.153,7.275],s,.198,.007)

func _grip()->void:
	_paint(SILK)
	f.rod(Y*7.57,Y*9.324,.163,.137,32)
	# Cross-wrapped silk bands, with a raised seam along each rolled edge.
	for s:float in [-1.,1.]:
		for i in 144:
			var rows:=[]
			for j:int in [i,i+1]:
				var t:=j/144.
				var a:=s*t*TAU*4.+.56
				var radial:=Vector3(sin(a),0,cos(a))
				var r:=lerpf(.171,.152,t)+.006*s*sin(2.*(a-.56))
				var o:=Y*(7.862+t*1.218)+radial*r
				rows.append([o-Y*.072-radial*.009,o-Y*.06,o+Y*.044,o+Y*.061+radial*.004,o+Y*.073-radial*.009])
			_paint(SILK)
			for j in 4:
				var dir:Vector3=rows[0][0]
				dir.y=0.
				_quad(rows[0][j],rows[1][j],rows[1][j+1],rows[0][j+1],dir)
	for y:float in [7.777,9.192]:
		var r:=.211 if y<8. else .183
		_paint(BRONZE)
		f.rod(Y*(y-.137),Y*(y+.127),r,r*.96,24)
		for h:float in [-.122,-.078,.061,.106]:
			_paint(GOLD if absf(h)>.08 else LIP)
			f.ring(Y*(y+h),Y,r-(h+.122)*.032,.014 if absf(h)>.08 else .007,32,6)
		_paint(LIP)
		for j in 18:
			var t:=Basis(Y,TAU*j/18.)
			var a:=Y*(y-.012)+t.z*(r-.002)
			f.bevel(a,Vector3(.043,.05,.014),t*Basis(Z,PI*.25),.004)

func _crown()->void:
	# An open spearhead with a suspended stone. No emissive disc.
	for s:float in [-1.,1.]:
		var x:=.241 if form==SENTINEL else .318
		_cast([0,9.203,.128,9.235,x,9.516,.139,9.742,0,10.,0,9.781,
			(x-.15),9.53,.018,9.36,0,9.344],s,.091,.016)
		_wire([.085,9.302,x-.057,9.519,.059,9.762],s,.09,.011)
	_paint(LIP)
	f.rod(Y*9.314,Y*9.779,.012,.009,8)
	_cast([0,9.696,.087,9.531,0,9.38,-.087,9.531],1.,.07,.031,JADE,JADE)
