extends RefCounted
## Stock for the five striped-canopy markets along the M2 street.
## One local +Z counter per trade, all four share a single instance mesh.
const S=preload("res://scripts/street_goods.gd")
const F=S.F
const P=S.Print
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("172334")
const STEEL:=Color("a3b0ae")
const GOLD:=Color("c08d50")
const WOOD:=Color("9b5731")
const PAPER:=Color("ebd4a2")

static func pendant(f:F,at:Vector3,r:float,c:Color,power:float):
	f.paint(INK,.54,.21)
	f.rod(at+Y*r,at+Y*(r+.52),.009,-1.,5,false)
	f.paint(c,.62,.02,power*.56,F.LAMP)
	var profile:=[]
	for j in 11:
		var y:float=j/5.-1.
		profile.append(Vector2((.52+.46*sqrt(1.-y*y))*r,y*r))
	f.turned(at,profile,16)
	for j in 7:
		var y:float=j/3.-1.
		f.paint(Color("663921") if j in [0,6] else c.darkened(.42),.55,.12,.12)
		f.rod(at+Y*r*(y-.032),at+Y*r*(y+.032),r*(.552+.46*sqrt(1.-y*y)),-1.,16,false)
	f.paint(INK,.34,.61)
	for s:float in [-1.,1.]:
		f.rod(at+Y*s*r,at+Y*s*r*1.114,r*.57,r*.435,14)

const TEXTILE:=Vector2(999.,996.)
const LEATHER:=Vector2(999.,995.)
const FROST:=Vector2(999.,994.)

# The fish lie on the +Z cheek. The exposed flank is -Z. Each station
# gives distance along the spine, half-depth and half-width.
const FORM:=[Vector3(-.306,.018,.009),Vector3(-.269,.028,.018),
	Vector3(-.212,.035,.022),Vector3(-.115,.067,.042),
	Vector3(-.007,.102,.066),Vector3(.087,.127,.082),Vector3(.173,.135,.089),
	Vector3(.248,.13,.088),Vector3(.306,.115,.079),Vector3(.364,.096,.068),
	Vector3(.411,.074,.053),Vector3(.453,.047,.037),Vector3(.485,.026,.023),
	Vector3(.497,.014,.015),Vector3(.505,.004,.003)]
const HEIGHT:=[.91,1.047,.854]

static func _flank(x:float,a:float,height:float)->Vector3:
	var j:=1
	while j<FORM.size()-1 and x>FORM[j].x:j+=1
	var u:Vector3=FORM[j-1]
	var v:Vector3=FORM[j]
	var q:=u.lerp(v,(x-u.x)/(v.x-u.x))
	return Vector3(x,q.y*height*cos(a)-.012*smoothstep(.34,.505,x),-q.z*sin(a))

# A swept fan of rays with a bowed, scalloped membrane between them.
# Duplicate the underside only on the free fins.
static func _fan(f:F,root:Array,edge:Array,shade:Color,bow:float,free:=true):
	var count:=root.size()
	for side in (2 if free else 1):
		var start:=f._pos.size()
		for i in count:
			var base:Vector3=root[i]
			var end:Vector3=edge[i]
			var tangent:Vector3=edge[mini(count-1,i+1)]-edge[maxi(0,i-1)]
			var n:=tangent.cross(end-base).normalized()
			var flip:=n.z>0.
			if flip:n=-n
			for j in 3:
				var t:=j*.5
				var p:=base.lerp(end,t)+n*(bow*sin(PI*t)+(.001 if i%2 else 0.)*t)
				f.paint(shade.lightened(.063*j+.09*(i%2)).darkened(.26*(1.-t)),.34,.1)
				f._v(p,(n+X*.114*(1.-j)).normalized()*(1.-2.*side),Vector2(p.x,p.y),Vector2.ONE*999.)
				if j and i:
					var k:=start+i*3+j
					var back:=flip!=(side>0)
					f._idx.append_array(PackedInt32Array([k-4,k-1,k-3,k-3,k-1,k] if back else [k-4,k-3,k-1,k-3,k,k-1]))

# Taper the crease into the flank at both ends. A round tube here reads
# like a piece of wire when viewed along the fish from the tail.
static func _crease(f:F,skin:Color,height:float,jaw:bool):
	var start:=f._pos.size()
	for i in 13:
		var t:=i/12.
		var x:=.413+.087*t if jaw else .324-.041*sin(PI*t)-.013*t
		var a:=1.81+.057*sin(PI*t) if jaw else .714+1.62*t
		var w:=.001+.004*sin(PI*t)
		var n:=Vector3(.51 if jaw else .21,cos(a),-1.48*sin(a)).normalized()
		for j in 4:
			var offset:=(j-1.5)*w*.78
			var q:=_flank(x,a-offset/.065,height) if jaw else _flank(x+offset,a,height)
			var tint:=skin.darkened(.61) if j in [0,1] else skin.lightened(.31)
			f.paint(tint.lerp(skin,.47*(1.-sin(PI*t))),.32,.19)
			f._v(q+n*(.0019 if j==2 else .001),n,Vector2(q.x,q.y),Vector2.ONE*999.)
			if i and j:
				var k:=start+i*4+j
				f._idx.append_array(PackedInt32Array([k-5,k-1,k-4,k-4,k-1,k]))

static func _fish(f:F,origin:Vector3,orient:Basis,length:float,species:int,seed:int):
	var prev:=f.at
	f.at*=Transform3D(orient.scaled(Vector3.ONE*length),origin)
	var skin:Color=[Color("526b80"),Color("ad482f"),Color("356963")][species]
	var height:float=HEIGHT[species]
	var k:=f._pos.size()
	const N:=16
	for j in FORM.size():
		var part:Vector3=FORM[j]
		var slope:Vector3=FORM[mini(j+1,FORM.size()-1)]-FORM[maxi(0,j-1)]
		for i in N+1:
			var a:=TAU*i/N
			var u:=clampf((part.x+.306)/.811,0.,1.)
			var t:=float(i)/N
			var n:=Vector3(-slope.y*height*cos(a)*cos(a)-slope.z*1.48*sin(a)*sin(a),
				slope.x*cos(a),slope.x*1.48*sin(a)).normalized()
			var point:=Vector3(part.x,part.y*height*cos(a)-.012*smoothstep(.34,.505,part.x),part.z*sin(a))
			var uv:=Vector2(4.+species+.034+.932*u,7.034+.932*t)*.125
			f.paint(skin,.278+.03*cos(a),.22)
			f._v(point,n,uv,Vector2(-10.,.84+.142*sin(a*3.+seed*.3)+.093*u))
			if i and j:
				var m:=k+j*(N+1)+i
				f._idx.append_array(PackedInt32Array([m-N-2,m-1,m-N-1,m-1,m,m-N-1]))
	# Forked caudal fin and separate dorsals follow the meat of the tail.
	var root:=[]
	var edge:=[]
	for i in 19:
		var t:=i/9.-1.
		var lobe:=pow(absf(t),1.6)
		root.append(Vector3(-.255,.023*t*height,0))
		edge.append(Vector3(-.397-lobe*(.124-.017*species)+.031*pow(absf(t),10.)+.004*(i%2),
			.129*t*height,.012*sin(t*2.+seed)))
	_fan(f,root,edge,skin,.008)
	for pair in 2:
		root.clear()
		edge.clear()
		for i in 13:
			var t:=i/12.
			var x:=lerpf(-.169,.205,t) if pair==0 else lerpf(-.126,.038,t)
			var p:=_flank(x,PI if pair else 0.,height)
			var sail:=sin(PI*t)*(.044+.035*t+.007*cos(13.*t))*(1.-.38*pair)
			var d:=Y*(1.-2.*pair)
			root.append(p-d*.012)
			edge.append(p+d*(sail+.004*(i%2))-X*.041*sin(PI*t))
		_fan(f,root,edge,skin,.009)
	# Tapered pectoral laid back across the scales.
	root.clear()
	edge.clear()
	for i in 11:
		var t:=i/10.
		root.append(_flank(.262-.038*t,1.49+.34*t,height)-Z*.003)
		edge.append(_flank(.224-.159*sin(t*PI*.91),1.501+t*.62,height)-Z*.007)
	_fan(f,root,edge,skin,.009,false)
	# Recessed gill edge, lower jaw and the small crease at the mouth.
	_crease(f,skin,height,false)
	_crease(f,skin,height,true)
	# The iris is inset in the orbital ridge, with a domed vitreous lens.
	var eye:=_flank(.392,1.194,height)
	var normal:=Vector3(.258,.269,-1).normalized()
	var turn:=Basis.looking_at(-normal,Y)
	f.paint(skin.darkened(.48),.28,.14)
	f.ball(eye,Vector3(.034,.031,.009),14,6,turn)
	f.paint(Color("c39c53"),.26,.31)
	f.ball(eye+normal*.006,Vector3(.026,.026,.009),14,5,turn)
	f.paint(Color("0e1822"),.11,.13)
	f.ball(eye+normal*.012,Vector3(.018,.018,.007),14,5,turn)
	f.paint(Color("d2eee8"),.21,.05,.46)
	f.ball(eye+normal*.018+turn*Vector3(.006,.007,0),Vector3(.005,.003,.0015),7,4,turn)
	f.at=prev

# Crushed ice has no parallel sides. The low fracture bed closes every
# gap under the fish. Triangular chips lie at different heights above it.
static func _facet(f:F,a:Vector3,b:Vector3,c:Vector3):
	var n:=(c-a).cross(b-a).normalized()
	var i:=f._pos.size()
	for p:Vector3 in [a,b,c]:f._v(p,n,Vector2(p.x+.27*p.y,p.z+.51*p.y),FROST)
	f._idx.append_array(PackedInt32Array([i,i+1,i+2]))

static func _ice(f:F,seed:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=27338+seed*79
	var field:=[]
	for z in 13:
		for x in 15:
			var p:=Vector3((x-7)*.078,.088+rng.randf_range(-.016,.016),(z-6)*.083)
			if x>0 and x<14:p.x+=rng.randf_range(-.031,.031)
			if z>0 and z<12:p.z+=rng.randf_range(-.034,.034)
			var i:=field.size()
			field.append(p)
			if z and x:
				f.paint(Color("92aebc").lightened(.31*rng.randf()),.38,.02)
				_facet(f,field[i-16],field[i-15],p)
				_facet(f,field[i-16],p,field[i-1])
	for i in 153:
		var p:=Vector3(rng.randf_range(-.501,.501),.083,rng.randf_range(-.454,.454))
		var r:=rng.randf_range(.027,.068)
		var top:=p+Vector3(r*.23,r*rng.randf_range(.45,.921),-.13*r)
		var axis:=Basis(Y,TAU*rng.randf())
		var rim:=[]
		var count:=4+i%3
		for j in count:
			var a:=TAU*(j+rng.randf_range(-.23,.23))/count
			rim.append(p+axis*Vector3(cos(a),rng.randf_range(-.25,.32),.73*sin(a))*r)
		f.paint(Color("9bbeca").lightened(.41*rng.randf()),.27+rng.randf()*.12,.03)
		for j in count:_facet(f,top,rim[j],rim[(j+1)%count])

static func _catch(f:F):
	for i in 3:
		var c:=Vector3(1.178*(i-1),.989,-.471)
		var old:=f.at
		f.at*=Transform3D(Basis(X,.143),c)
		f.paint(INK,.4,.33)
		f.bevel(Vector3.ZERO,Vector3(1.154,.105,1.04))
		var contacts:=[]
		var count:=3 if i==1 else 4
		for j in count:
			var a:=i*3.76+j*2.5
			var length:=(.901 if i==1 else .787)+.046*sin(a+.5)
			var z:=(j-(count-1)*.5)*(.308 if i==1 else .232)
			var q:=Vector3(.064*sin(a),.089+length*.088,z+.017*cos(a))
			var heading:=.088*cos(a)+PI*int((i==1)!=(j==3))
			var body:=Basis(Y,heading).scaled(Vector3.ONE*length)
			contacts.append(Transform3D(body,q+body.x*.123).affine_inverse())
			_fish(f,q,Basis(Y,heading)*Basis(X,1.5+.146*cos(a*1.7)),length,i,j*5+i)
		# Shade the ice under each flank directly on its existing vertices.
		var local:=f.at.affine_inverse()
		var first:=f._pos.size()
		_ice(f,i)
		for v in range(first,f._pos.size()):
			var point:Vector3=local*f._pos[v]
			var d:=2.
			for inv:Transform3D in contacts:
				var p:=inv*point
				d=minf(d,Vector2(p.x/.443,p.z/.146).length_squared())
			f._col[v]=f._col[v].darkened(.48*(1.-smoothstep(.26,1.61,d)))
		for s:float in [-1.,1.]:
			f.paint(STEEL,.3,.69)
			f.box(Vector3(0,.105,s*.508),Vector3(1.138,.143,.026))
			f.box(Vector3(s*.557,.105,0),Vector3(.026,.143,1.016))
			f.rod(Vector3(-.567,.177,s*.508),Vector3(.567,.177,s*.508),.017,-1.,9)
			f.rod(Vector3(s*.557,.177,-.508),Vector3(s*.557,.177,.508),.017,-1.,9)
		S.tag(f,Vector3(.312,.182,.524),20+i,.203,.133,Basis(X,-.45))
		f.at=old
		f.paint(INK,.47,.48)
		f.box(c+Vector3(0,-.013,-.36),Vector3(1.07,.151,.138))
	f.paint(INK,.38,.67)
	f.bevel(Vector3(-1.08,1.46,-2.38),Vector3(1.21,.461,.37))
	P.display(f,11,Vector3(-1.08,1.45,-2.189),1.105,.393)
	for j in 7:
		var tin:=Vector3(.172+j*.23,1.23,-2.34)
		f.paint(STEEL,.28,.68)
		f.rod(tin,tin+Y*.216,.095,-1.,16)
		P.wrap(f,20+j%4,tin+Y*.02,.097,.175,2.18,-1.,8)

# Around the stem both apple and mandarin turn down into a well.
const OUTLINES:=[
	[Vector2(.007,.002),Vector2(.036,.004),Vector2(.063,.021),Vector2(.078,.05),
		Vector2(.08,.078),Vector2(.072,.106),Vector2(.051,.128),Vector2(.025,.136),Vector2(0,.13)],
	[Vector2(0,.014),Vector2(.028,.002),Vector2(.051,.016),Vector2(.066,.044),Vector2(.079,.097),
		Vector2(.077,.129),Vector2(.064,.151),Vector2(.042,.162),Vector2(.023,.16),Vector2(0,.142)],
	[Vector2(.006,.002),Vector2(.043,.005),Vector2(.066,.022),Vector2(.079,.056),Vector2(.076,.083),
		Vector2(.058,.121),Vector2(.039,.15),Vector2(.031,.18),Vector2(.023,.2),Vector2(0,.205)],
	[Vector2(.004,.002),Vector2(.016,.011),Vector2(.025,.03),Vector2(.057,.053),Vector2(.072,.088),
		Vector2(.071,.115),Vector2(.054,.151),Vector2(.03,.174),Vector2(.016,.182),Vector2(.009,.196),Vector2(0,.199)]]
const FRUIT:=[Color("e88327"),Color("b93622"),Color("aab54a"),Color("f1c73a")]
const RADII:=[.079,.081,.091,.088]
const MID:=[.067,.084,.079,.098]

# A compact scatter on the floor of the crate. Keep centres apart, then
# nest a second layer in the hollows instead of translating an entire row.
static func _packs(kind:int)->Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=173912+kind*37
	var centres:=[]
	var radii:=[]
	var count:int=[24,23,18,20][kind]
	for i in count:
		var r:float=RADII[kind]*rng.randf_range(.903,1.091)
		var best:=Vector2.ZERO
		var score:=-INF
		for j in 37:
			var candidate:=Vector2((.411-r)*rng.randf_range(-1.,1.),(.486-r)*rng.randf_range(-1.,1.))
			var freedom:=.208
			for n in i:
				freedom=minf(freedom,candidate.distance_to(centres[n])-r-radii[n])
			freedom+=.034*candidate.y
			if freedom>score:
				score=freedom
				best=candidate
		centres.append(best)
		radii.append(r)
	for pass_id in 8:
		for i in count:
			var q:Vector2=centres[i]
			var r:float=radii[i]
			q.y+=.006
			for j in count:
				if i==j:continue
				var gap:Vector2=q-centres[j]
				var overlap:float=r+radii[j]-gap.length()
				if overlap>0.:q+=gap.normalized()*(overlap*.69)
			centres[i]=q.clamp(Vector2(-.414+r,-.483+r),Vector2(.414-r,.483-r))
	var result:=[]
	for i in count:
		var pt:Vector2=centres[i]
		var r:float=radii[i]
		result.append(Vector4(pt.x,r+.024,pt.y,r))
	# Drop each top fruit onto its neighbours. Of the viable positions,
	# prefer saddles where the two closest support heights almost agree.
	for j in 7-kind%3:
		var r:float=RADII[kind]*rng.randf_range(.925,1.041)
		var score:=INF
		var best:=Vector4.ZERO
		for attempt in 45:
			var x:=rng.randf_range(-.258,.258)
			var z:=rng.randf_range(-.288,.295)
			var high:=0.
			var next:=0.
			for other:Vector4 in result:
				var touch:=pow(other.w+r,2.)-pow(x-other.x,2.)-pow(z-other.z,2.)
				if touch<=0.:continue
				var hit:=other.y+sqrt(touch)
				next=maxf(next,minf(hit,high))
				high=maxf(high,hit)
			if high<.024+r*2.1 or high>.024+r*3.25:continue
			var trial:=high-next+.26*high
			if trial<score:
				score=trial
				best=Vector4(x,high,z,r)
		if best.w>0.:result.append(best)
	return result

static func _fruit(f:F,kind:int,ball:Vector4,index:int):
	var seed:=5.831*kind+2.519*index
	var scale_:float=ball.w/RADII[kind]
	var angle:=.167+absf(.749*sin(7.35*seed))
	if kind>=2 and index%3!=0:angle+=.58
	var turn:=Basis(Y,seed)*Basis(Z,angle)
	var profile:Array=OUTLINES[kind]
	var floor_y:=INF
	var h:=0.
	for pt:Vector2 in profile:
		floor_y=minf(floor_y,pt.y*cos(angle)-pt.x*sin(angle))
		h=maxf(h,pt.y)
	var p:Vector3=Vector3(ball.x,ball.y,ball.z)-turn.y*MID[kind]*scale_
	if ball.y<.151:p.y=.024-floor_y*scale_
	f.paint(FRUIT[kind],.448+.035*sin(seed))
	var first:=f._pos.size()
	f.turned(p,profile,16 if ball.y<.151 else 20,turn)
	var centre:=f.at*p
	for k in range(first,f._pos.size()):
		var uv:=f._uv[k]
		var t:=clampf(uv.y/h,0.,1.)
		var u:=clampf(uv.x/(TAU*.2),0.,1.)
		f._uv[k]=(Vector2(kind,7.)+Vector2(.028+u*.944,.973-.946*t))*.125
		f._uv2[k]=Vector2(-10.,(.58+.51*t)*(.948+.184*sin(seed)))
		var lobe:=.028*sin(5.*TAU*u+seed)*sin(PI*t)
		f._pos[k]=centre+(f._pos[k]-centre)*scale_*(1.+lobe)
	var stem:Vector3=p+turn.y*(profile[-1].y*scale_-.004)
	var tilt:=turn.x*(.009+.008*cos(seed))
	var end:=stem+tilt+turn.y*(.028 if kind==1 or kind==2 else .014)
	f.paint(Color("644b28"),.61)
	f.rod(stem,end,.005,.003,6)
	if (kind+index)%3==0 and end.y>.119:
		var base:=stem.lerp(end,.84)
		var tip:=base+turn.x*.081-turn.y*.006
		S.Plant._frond(f,Color("50713a").lightened(.08*cos(seed)),base,tip,turn.z*.018,.014)

static func _orchard(f:F):
	for i in 4:
		var c:=Vector3(-1.39+i*.927,1.028,-.48)
		var old:=f.at
		f.at*=Transform3D(Basis(X,.213),c)
		S.tray(f,Vector3.ZERO,.885,1.024,.176,WOOD)
		var fruit:=_packs(i)
		for j in fruit.size():_fruit(f,i,fruit[j],j)
		f.paint(STEEL,.43,.62)
		for s:float in [-1.,1.]:
			for y:float in [.037,.146]:
				var pin:=Vector3(s*.414,y,.514)
				f.rod(pin,pin+Z*.004,.008,.006,7)
		f.paint(INK,.46,.46)
		f.box(Vector3(.125,.114,.521),Vector3(.156,.062,.023))
		S.tag(f,Vector3(.125,.113,.542),16+i,.198,.127,Basis(X,-.21))
		f.at=old
		S.board(f,c+Vector3(0,-.023,-.417),Vector3(.811,.209,.072),WOOD.darkened(.37))
		for j in 3:S.pot(f,Vector3(c.x+(j-1)*.336,1.23,-2.387),.18+.045*(j%2),i+j)

# Rolls are coaxial with Z. The cut end has a spiral selvedge around a
# recessed hollow tube. The seam is underneath, resting on the counter.
static func _roll(f:F,end:Vector3,r:float,pattern:int,seed:int):
	var old:=f.at
	f.at*=Transform3D(Basis.IDENTITY,end)
	var c:Color=[Color("346959"),Color("994d3d"),Color("34566a"),Color("b25e32"),
		Color("474979"),Color("984251"),Color("aa723c"),Color("387176")][pattern]
	var length:=.816+.078*sin(seed*3.71)
	var start:=f._pos.size()
	f.paint(PAPER,.78)
	for i in 25:
		var angle:=TAU*i/24.-PI*.5
		var ray:=Vector3(cos(angle),sin(angle),0)
		for j in 6:
			var depth:=length*j/5.
			var radius:=r+.0015*cos(angle*3.+seed*.43+j*.854)
			var q:=ray*radius-Z*depth
			P._point(f,q,ray,48+pattern,float(i)/24.,float(j)/5.)
			if i and j:
				var k:=start+i*6+j
				f._idx.append_array(PackedInt32Array([k-7,k-1,k-6,k-1,k,k-6]))
	f.at=old*Transform3D(Basis(-X,Z,Y),end-Z*(length*.55+.086))
	P.wrap(f,40+pattern,Vector3.ZERO,r+.005,.172,1.39,-1.,9)
	f.at=old*Transform3D(Basis.IDENTITY,end)
	var turn:=Basis(X,PI*.5)
	f.paint(Color("b89061"),.74)
	f.turned(Vector3.ZERO,[Vector2(.038,-length),Vector2(.038,.021),Vector2(.036,.025),
		Vector2(.031,.025)],16,turn)
	f.paint(Color("65513e"),.78)
	f.turned(Vector3.ZERO,[Vector2(.031,-.128),Vector2(.031,.026)],16,turn,true)
	f.paint(INK,.86)
	f.rod(-Z*.132,-Z*.123,.032,-1.,14)
	f.pivot=TEXTILE
	f.paint(c,.88)
	for s:float in [-1.,1.]:
		var stem:=-Z*(length if s<0. else 0.)
		var b:=Basis(X,s*PI*.5)
		f.turned(stem,[Vector2(r,-.003),Vector2(r,.002),Vector2(r-.004,.005),
			Vector2(r-.008,.007),Vector2(.037,.007)],24,b)
	# One continuous wavering edge, pulled sideways a few millimetres.
	start=f._pos.size()
	for j in 123:
		var t:=j/122.
		var a:=t*TAU*4.46+seed
		var ray:=Vector3(cos(a),sin(a),0)
		var radius:=lerpf(.04,r-.009,t)+.0016*sin(a*3.2)
		var q:=ray*radius+Z*(.007+.001*cos(3.84*a))
		f.paint(c.darkened(.19),.9)
		f._v(q-ray*.004,Z,Vector2(q.x,q.y),TEXTILE)
		f.paint(c.lightened(.26),.82)
		f._v(q+ray*.002+Z*.0027,(Z-ray*.28).normalized(),Vector2(q.x,q.y),TEXTILE)
		if j:
			var k:=start+j*2
			f._idx.append_array(PackedInt32Array([k-2,k,k-1,k-1,k,k+1]))
	f.pivot=Vector2.INF
	f.at=old

static func _sample(f:F,x:float):
	# The shopkeeper has unrolled a length over the edge. The weave bends
	# round the lip, then opens out into flutes and a weighted hem.
	# The counter's steel lip reaches .594 m in this local frame.
	var path:=[Vector2(-.427,.009),Vector2(.137,.009),Vector2(.426,.012),
		Vector2(.542,.011),Vector2(.585,.006),Vector2(.605,-.022),
		Vector2(.612,-.083),Vector2(.614,-.238),Vector2(.618,-.331)]
	var start:=f._pos.size()
	var count:=path.size()
	f.paint(PAPER,.85)
	for i in 25:
		var u:=float(i)/24.
		var angle:=TAU*u*3.15
		for j in count:
			var d:Vector2=path[mini(j+1,count-1)]-path[maxi(j-1,0)]
			var v:Vector2=path[j]
			var bow:=.004+.019*smoothstep(4.,8.,j)
			var n:=Vector3(.31*sin(angle),d.x/d.length(),-d.y/d.length()).normalized()
			var q:=Vector3(x+(u-.5)*.618,v.y-.008*u,v.x)+n*bow*(1.+cos(angle))
			P._point(f,q,n,51,u,1.-clampf((v.x+.427-v.y)/1.38,0.,1.))
			if i and j:
				var k:=start+i*count+j
				f._idx.append_array(PackedInt32Array([k-count-1,k-1,k-count,k-count,k-1,k]))
	f.pivot=TEXTILE
	for j in 4:
		var pos:=Vector3(x,.045+j*.055,-.129)
		var turn:=Basis(Y,.067*sin(j*4.31))
		var tint:Color=[Color("445e60"),Color("af6147"),Color("d0a974"),Color("285966")][j]
		f.paint(tint,.85)
		f.bevel(pos,Vector3(.491,.054,.484),turn,.017)
		f.paint(tint.darkened(.34),.91)
		f.box(pos+turn.z*.242,Vector3(.447,.005,.003),turn)
	f.pivot=Vector2.INF
	f.paint(PAPER,.76)
	f.box(Vector3(x-.041,.134,-.129),Vector3(.105,.229,.518))
	P.face(f,46,Vector3(x-.041,.135,.131),.09,.138)

static func _tailor(f:F):
	# Three groups with their upper bolts nestled between the lower pair.
	for group in 3:
		var r:float=[.144,.139,.149][group]
		var x:float=[-1.413,-.465,.483][group]
		var count:=2 if group==2 else 3
		for i in count:
			var at:=Vector3(x+(i-1)*r*2.,r,.379+.057*sin(group*1.512+i*1.839))
			_roll(f,at,r,(group*3+i)%8,group*3+i)
		var r2:=r*(.871+.064*group)
		var u:=Vector3(x+r*(.5 if group==1 else -.5),r+sqrt(r2*r2+2.*r*r2),.314+.044*cos(group))
		_roll(f,u,r2,(group*3+4)%8,group+8)
	_sample(f,1.258)
	f.paint(GOLD,.3,.65)
	f.rod(Vector3(-1.87,1.687,-1.82),Vector3(1.87,1.687,-1.82),.023,-1.,10)
	for j in 7:
		var x:float=(j-3)*.508
		var length:=1.278-.057*(j%3)
		f.paint(GOLD,.36,.62)
		for s:float in [-1.,1.]:f.ring(Vector3(x+s*.149,1.656,-1.82),X,.045,.008,10,4)
		var start:=f._pos.size()
		f.paint(PAPER,.85)
		for i in 25:
			var u:=i/24.
			for r in 6:
				var v:=r/5.
				var angle:=u*PI*6.+.21*sin(4.*v+j)
				var fall:=(1.-v)*(.013*sin(angle)+.037*(u-.5))
				var q:=Vector3(x+.478*(u-.5),1.637-length*(1.-v)+fall,-1.82+(.046-.031*v)*cos(angle)+.031*(1.-v))
				P._point(f,q,Vector3((1.81-1.21*v)*sin(angle),0,1).normalized(),48+(j*3)%8,u,v)
				if i and r:
					var k:=start+i*6+r
					f._idx.append_array(PackedInt32Array([k-7,k-6,k-1,k-1,k-6,k]))

static func _camera(f:F,p:Vector3,index:int):
	var body:Color=[Color("272728"),Color("50332c"),Color("243633")][index%3]
	var trim:=STEEL if index%2 else Color("82725d")
	f.pivot=LEATHER
	f.paint(body,.63,.06)
	f.bevel(p+Y*.119,Vector3(.371,.209,.168),Basis.IDENTITY,.025)
	f.bevel(p+Vector3(.145,.119,.087),Vector3(.082,.166,.071),Basis.IDENTITY,.018)
	f.pivot=Vector2.INF
	f.paint(trim,.32,.74)
	for y:float in [.018,.219]:f.bevel(p+Y*y,Vector3(.38,.036,.17),Basis.IDENTITY,.011)
	f.bevel(p+Vector3(-.043,.246,0),Vector3(.128,.064,.143))
	f.paint(INK,.24,.47)
	f.bevel(p+Vector3(-.043,.253,.072),Vector3(.078,.035,.013),Basis.IDENTITY,.005)
	f.paint(Color("3e787f"),.17,.3)
	f.panel(p+Vector3(-.043,.253,.08),Vector2(.061,.021))
	for s:float in [-1.,1.]:
		var button:=p+X*.144*s+Y*.232
		f.paint(trim,.32,.71)
		f.rod(button,button+Y*.034,.032,-1.,16)
		f.rod(button+Y*.034,button+Y*.04,.026,.024,16)
		f.paint(INK,.44)
		f.rod(button+Y*.011,button+Y*.023,.033,-1.,16,false)
		for j in 12:
			var t:=Basis(Y,j*PI/6.)
			f.box(button+t.z*.033+Y*.017,Vector3(.004,.015,.003),t)
		f.paint(GOLD,.33,.68)
		f.rod(button+Y*.04,button+Y*.045,.013,-1.,11)
		f.rod(button+X*.042*s-Y*.047,button+X*.061*s-Y*.047,.011,-1.,7)
	f.paint(INK,.43,.48)
	f.box(p+Vector3(.059,.243,-.019),Vector3(.053,.013,.079))
	f.paint(trim,.34,.71)
	for s:float in [-1.,1.]:
		f.box(p+Vector3(.059+s*.025,.252,-.019),Vector3(.006,.012,.081))
	var optic:=p+Vector3(-.038,.121,.078)
	var length:=.124+.022*sin(index*1.78)
	f.paint(INK,.28,.54)
	f.rod(optic,optic+Z*length,.096,.091,28)
	for i in 4:
		f.paint(GOLD if i==2 else trim.darkened(.48),.39,.69)
		var d:float=length*[.09,.24,.85,.99][i]
		f.rod(optic+Z*d,optic+Z*(d+.007),.095,.095,26,false)
	f.paint(Color("393c3b"),.52,.2)
	for j in 32:
		var b:=Basis(Z,TAU*j/32.)
		f.box(optic+b.y*.094+Z*length*.541,Vector3(.012,.009,length*.427),b)
	var front:=optic+Z*length
	f.paint(INK,.33,.36)
	f.ring(front+Z*.009,Z,.082,.011,28,6)
	f.paint(Color("17404f"),.16,.31)
	f.ball(front+Z*.002,Vector3(.074,.074,.017),24,7)
	f.paint(Color("142027"),.14,.28)
	f.ball(front+Z*.011,Vector3(.046,.046,.011),16,6)
	f.paint(Color("417e85"),.21,.3)
	f.ring(front+Z*.017,Z,.039,.002,20,4)
	f.paint(Color("a9dbea"),.16,.13,.39)
	f.ball(front+Vector3(.021,.026,.019),Vector3(.014,.004,.002),9,4,Basis(Z,-.42))
	for j in 19:
		var b:=Basis(Z,TAU*j/19.)
		f.paint(PAPER,.45,.12)
		f.panel(front+b.y*.083+Z*.0204,Vector2(.002,.008 if j%3 else .011),b)
	f.paint(Color("d35039"),.47,.14)
	f.rod(p+Vector3(-.148,.171,.083),p+Vector3(-.148,.171,.091),.013,-1.,11)
	P.face(f,32,p+Vector3(.147,.158,.124),.071,.052)
	# A soft wrist loop drops from the strap lug onto the display pad.
	f.pivot=LEATHER
	f.paint(Color("603d2b"),.61)
	var last:=p+Vector3(.201,.188,0)
	for j in 16:
		var a:=j*TAU/16.
		var pt:=p+Vector3(.204+.052*sin(a*.5),.011+.177*pow((1.+cos(a))*.5,2.),.089*sin(a))
		if j:f.rod(last,pt,.007,-1.,6,false)
		last=pt
	f.rod(last,p+Vector3(.201,.188,0),.007,-1.,6,false)
	f.pivot=Vector2.INF

static func _audio(f:F,p:Vector3,i:int):
	S.board(f,p+Y*.133,Vector3(.384,.266,.219),WOOD)
	f.paint(INK,.41,.39)
	f.bevel(p+Vector3(0,.131,.106),Vector3(.366,.238,.037))
	f.paint(GOLD,.38,.71)
	f.pipe([p+Vector3(-.142,.259,0),p+Vector3(-.142,.323,0),p+Vector3(.142,.323,0),p+Vector3(.142,.259,0)],.011,8)
	f.paint(INK,.65)
	f.rod(p+Vector3(-.106,.323,0),p+Vector3(.106,.323,0),.019,-1.,10)
	if i%2==0:
		P.display(f,3,p+Vector3(0,.19,.126),.329,.077)
		f.paint(STEEL,.42,.63)
		for j in 10:f.box(p+Vector3(-.142+j*.017,.086,.129),Vector3(.008,.076,.006))
		for j in 3:f.box(p+Vector3(-.066,.062+j*.022,.135),Vector3(.17,.003,.006))
	else:
		for s:float in [-1.,1.]:
			var reel:=p+Vector3(s*.082,.17,.127)
			f.paint(STEEL,.38,.7)
			f.rod(reel,reel+Z*.016,.073,-1.,22)
			f.paint(GOLD,.37,.73)
			f.rod(reel+Z*.016,reel+Z*.024,.016,.013,9)
			f.paint(INK,.42,.12)
			f.ring(reel+Z*.017,Z,.07,.004,20,4)
			f.paint(INK,.37,.48)
			for j in 5:
				var pt:=reel+Basis(Z,.3+j*TAU/5)*Y*.047
				f.rod(pt+Z*.016,pt+Z*.018,.017,-1.,8)
		f.paint(PAPER,.55)
		for n in 5:f.box(p+Vector3(-.127+.032*n,.059,.135),Vector3(.026,.041,.021))
	for j in 2:
		var knob:=p+Vector3(.06+.073*j,.064,.124)
		f.paint(GOLD,.34,.76)
		f.rod(knob,knob+Z*.035,.027,-1.,13)
		f.paint(PAPER,.49)
		f.box(knob+Vector3(0,.013,.036),Vector3(.004,.019,.003))

static func _resale(f:F):
	for j in 12:
		var old:=f.at
		var pos:=Vector3((j%6-2.5)*.606,.9,-.779+j/6*.607)
		if j<6:
			S.board(f,pos+Y*.08,Vector3(.592,.16,.503),WOOD.darkened(.39))
			pos+=Y*.16
		f.pivot=LEATHER
		f.paint(Color("55372b") if j%3 else Color("37504f"),.65)
		f.bevel(pos+Y*.009,Vector3(.539,.018,.438),Basis.IDENTITY,.005)
		f.pivot=Vector2.INF
		f.paint(GOLD,.37,.56)
		for s:float in [-1.,1.]:
			f.box(pos+Vector3(0,.013,.215*s),Vector3(.512,.011,.008))
		f.at*=Transform3D(Basis(Y,.141*sin(1.97*j)),pos+Y*.018)
		f.paint(INK,.63)
		for s:float in [-1.,1.]:
			f.box(X*.134*s+Y*.006,Vector3(.036,.012,.148))
		f.at=f.at.translated_local(Y*.012)
		match (j+j/6)%3:
			0:_camera(f,Vector3.ZERO,j/3)
			1:_audio(f,Vector3.ZERO,j)
			_:
				f.paint(INK,.44,.36)
				f.bevel(Y*.152,Vector3(.323,.304,.32))
				f.paint(STEEL,.32,.65)
				f.bevel(Y*.151+Z*.161,Vector3(.316,.293,.031))
				f.paint(INK,.37,.22)
				f.bevel(Y*.178+Z*.179,Vector3(.291,.207,.016),Basis.IDENTITY,.004)
				P.display(f,j%8,Y*.178+Z*.188,.269,.186)
				f.paint(STEEL,.43,.51)
				for s:float in [-1.,1.]:
					for i in 8:
						f.box(Vector3(.162*s,.083+i*.021,-.026),Vector3(.006,.008,.176))
				for k in 4:
					f.paint(GOLD,.32,.72)
					var button:=Vector3(k*.065-.098,.045,.176)
					f.rod(button,button+Z*.027,.016,-1.,10)
		f.at=old
		if j>=6:
			f.paint(GOLD,.41,.67)
			f.box(Vector3(pos.x+.133,.846,.137),Vector3(.094,.073,.029))
			S.tag(f,Vector3(pos.x+.133,.834,.154),32+(j+1)%3,.134,.103)
	f.paint(INK,.51,.37)
	f.bevel(Vector3(1.1,1.49,-2.387),Vector3(.849,.52,.366))
	P.display(f,5,Vector3(1.1,1.49,-2.201),.78,.44)
	for j in 4:
		var pt:=Vector3(-1.48+j*.496,1.23,-2.421)
		if j==0 or j==3:_camera(f,pt,j)
		else:_audio(f,pt,j)

static func stock(f:F,x:float,k:int):
	var old:=f.at
	f.at*=Transform3D(Basis.IDENTITY,X*x)
	match k:
		0:_catch(f)
		1:_orchard(f)
		2:
			f.at*=Transform3D(Basis.IDENTITY,Vector3(0,.9,-.46))
			_tailor(f)
		3:_resale(f)
	f.at=old

