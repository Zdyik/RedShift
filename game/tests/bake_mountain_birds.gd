extends "res://tests/bake_auspice.gd"
## Release assets use the same per-vertex data contract as the crane.
## Inherit only the vertex, grid, ellipsoid and pipe construction helpers.
## All positions are in body coordinates, with flight along -Z.
const UMBER:=Color("47342b")
const HONEY:=Color("d9a35d")
const EARTH:=Color("926749")
const COAL:=Color("2c2427")
const WAX:=Color("d79936")
const NIGHT:=Color("17273d")
const TEAL:=Color("147879")
const AZURE:=Color("34638e")
const SEA:=Color("70bfae")
const PEARL_BLUE:=Color("d4e4dc")
const MANTLE:=8
const CREST:=9
const RECTRIX:=10
var blue:=false

func _initialize()->void:
	for species:String in ["bluebird","eagle"]:
		blue=species=="bluebird"
		for high:bool in [true,false]:
			fine=high
			vertex.clear()
			normal.clear()
			dyes.clear()
			st.clear()
			pose.clear()
			for l in 3: index[l]=PackedInt32Array()
			_trunk_mesh()
			_fan()
			for side:float in [-1.,1.]:
				_pinions(side)
				_face(side)
				_foot(side)
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vertex
			arrays[Mesh.ARRAY_NORMAL]=normal
			arrays[Mesh.ARRAY_COLOR]=dyes
			arrays[Mesh.ARRAY_TEX_UV]=st
			arrays[Mesh.ARRAY_TEX_UV2]=pose
			arrays[Mesh.ARRAY_INDEX]=index[0]
			var model:=ArrayMesh.new()
			model.resource_name="Mountain_"+species
			model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.012:index[1],.047:index[2]})
			var path:="res://worlds/jing/materials/mountain_"+species+("_fine.res" if fine else ".res")
			print(path," vertices ",vertex.size()," triangles ",index[0].size()/3," ",index[1].size()/3," ",index[2].size()/3," bounds ",model.get_aabb())
			if ResourceSaver.save(model,path,ResourceSaver.FLAG_COMPRESS)!=OK:
				quit(1)
				return
	quit()

# Kinds: exposed primaries (OUTER), broad secondaries (RUFF), covert
# layers (MANTLE), nape (CREST), short tail (RECTRIX), long tail (TRAIN).
func _plume(start:Vector3,tip:Vector3,width:float,up:Vector3,bend:Vector3,
		base:Color,edge:Color,kind:int,layer:int,seed:float,twist:=0.)->void:
	var offset:=vertex.size()
	var rows:int=[4,6,10][layer]
	if kind==TRAIN:rows=32
	if not fine:rows=maxi(3,rows*2/3)
	var cols:=4 if fine and layer>0 else 2
	var value:=.5+.5*cos(32.122*seed+start.z*16.7)
	for j in rows+1:
		var f:=float(j)/rows
		var axis:=tip-start+bend*(4.-8.*f)
		var p:=start.lerp(tip,f)+bend*(4.*f*(1.-f))
		var w:=width*(.48+.57*smoothstep(.0,.38,f))
		if kind==TRAIN:
			# A rigid shaft followed by a longer soft pennant. Match
			# the derivative so the cross-ridge follows its swept curve.
			var phase:=f*7.5+seed*5.
			var drag:=Vector3(.086*sin(phase),.067*cos(phase*.82),0.)
			p+=drag*f
			axis+=drag+Vector3(.645*cos(phase),-.412*sin(phase*.82),0.)*f
			w*=.91-.47*smoothstep(.17,.54,f)+.856*exp(-pow((f-.84)*8.,2.))
		if kind in [OUTER,TRAIN,CREST]:
			var cut:=.69 if blue or kind==TRAIN else .816
			if kind==OUTER and not blue:w*=1.-.3*smoothstep(.29,.61,f)
			w*=1.-.935*smoothstep(cut,1.027,f)
		else:
			w*=1.-.43*smoothstep(.795,1.013,f)
		axis=axis.normalized()
		var crossbar:=axis.cross(up).normalized().rotated(axis,twist*f)
		var n:=crossbar.cross(axis)
		for k in cols+1:
			var u:=2.*k/cols-1.
			var lateral:=w*u
			if kind==OUTER and crossbar.z*u<0.:lateral*=.56
			# The leading vane is narrow and tight. Only notch the
			# softer, wider trailing vane where the barbs can separate.
			if j>1 and j<rows and absf(u)>.96 and (kind!=OUTER or crossbar.z*u>0.):
				lateral*=1.-.31*pow(maxf(.0,sin(18.12*j+seed*174.+u*55.)),11.)
			var rim:=p+crossbar*lateral-n*(.21*w*u*u)
			rim-=axis*w*u*u*(.093+.414*smoothstep(.53,1.,f))
			var pigment:=base.lerp(edge,smoothstep(.08,.97,f)).darkened(.156*value)
			_v(rim,n+crossbar*(u*.37),pigment,kind,Vector2(u,f),seed)
	_grid(offset,rows,cols,layer)

# The torso, neck and skull follow one loft with profile coordinates
# (longitudinal position, elevation, width, depth). The eagle's short,
# powerful neck meets the back at the wing shoulder. Qingluan has a much
# longer, arched throat, a small head and a light chest.
func _trunk_mesh()->void:
	part=NECK
	var profile:=[Vector4(-.545,.117,.032,.041),Vector4(-.503,.126,.087,.083),
		Vector4(-.431,.135,.107,.108),Vector4(-.348,.117,.114,.117),
		Vector4(-.265,.084,.145,.145),Vector4(-.181,.032,.172,.168),
		Vector4(-.091,-.002,.197,.176),Vector4(.011,-.019,.198,.169),
		Vector4(.128,-.026,.167,.137),Vector4(.228,-.024,.121,.118),
		Vector4(.325,-.008,.093,.077),Vector4(.421,.017,.037,.025)]
	if blue:
		profile=[Vector4(-.58,.213,.012,.016),Vector4(-.558,.227,.044,.049),
			Vector4(-.514,.235,.069,.071),Vector4(-.455,.235,.072,.078),
			Vector4(-.392,.199,.065,.072),Vector4(-.334,.144,.071,.076),
			Vector4(-.263,.086,.086,.109),Vector4(-.19,.027,.126,.136),
			Vector4(-.107,.0,.137,.142),Vector4(.022,-.018,.139,.135),
			Vector4(.121,-.024,.116,.101),Vector4(.253,.0,.062,.06),
			Vector4(.351,.018,.019,.019)]
	var offset:=vertex.size()
	var step:=2 if fine else 1
	var loops:=(profile.size()-1)*step
	var sides:=32 if fine else 20
	for j in loops+1:
		var dim:=float(j)/step
		var loc:=mini(floori(dim),profile.size()-2)
		var a:Vector4=profile[loc]
		var b:Vector4=profile[loc+1]
		var p:=a.cubic_interpolate(b,profile[maxi(loc-1,0)],profile[mini(loc+2,profile.size()-1)],dim-loc)
		for i in sides+1:
			var theta:=TAU*i/sides
			var dir:=Vector2(sin(theta),cos(theta))
			var pos:=Vector3(p.z*dir.x,p.y+p.w*dir.y,p.x)
			var slope:=Z if j==0 else pos-vertex[vertex.size()-sides-1]
			var n:=slope.cross(Vector3(p.z*dir.y,-p.w*dir.x,0.)).normalized()
			var dye:=_colour_at(pos,dir.y)
			_v(pos,n,dye,DOWN,Vector2(i/float(sides),p.x))
	_grid(offset,loops,sides)
	# Breast, scapular and flank feathers. Their roots lie under the skin
	# and their tips follow the next ring so the silhouette stays organic.
	for j in range(step*2,loops-step,step):
		for i in range((j/step)%2,sides,2):
			var k:=offset+j*(sides+1)+i
			var pos:=vertex[k]
			if pos.z<(-.426 if blue else -.38) and normal[k].y>-.53:continue
			var next:=vertex[k+(sides+1)*step]
			var seed:=.5+.5*cos(k*3.171)
			var c:=dyes[k]
			var n:=normal[k]
			var tip:=next+(next-pos).normalized()*(.031+.029*seed)+n*.007
			var end:=c.lerp(PEARL_BLUE if blue else HONEY,.061+.15*seed)
			if blue and n.y<-.27:end=c.lerp(PEARL_BLUE,.39)
			_plume(pos-n*.007,tip,.017+absf(pos.x)*.143,n,n*.012,c.darkened(.16),end,VANE,0,seed,.08-.16*seed)
	if blue:
		_bill([Vector4(-.723,.192,.0013,.001),Vector4(-.686,.206,.007,.009),
			Vector4(-.602,.216,.021,.019),Vector4(-.546,.214,.033,.024)])
	else:
		# Convex culmen folds down on a hooked tip. The mandible ends
		# behind the hook and the dark gape continues into the cheek.
		_bill([Vector4(-.659,.052,.002,.0018),Vector4(-.668,.063,.006,.006),
			Vector4(-.665,.092,.012,.018),Vector4(-.643,.114,.021,.024),
			Vector4(-.61,.131,.032,.032),Vector4(-.569,.14,.044,.039),
			Vector4(-.535,.135,.056,.04),Vector4(-.481,.127,.072,.035)])
		_bill([Vector4(-.642,.088,.006,.005),Vector4(-.603,.089,.031,.012),
			Vector4(-.541,.088,.053,.018),Vector4(-.492,.09,.067,.027)],true)

func _colour_at(pos:Vector3,alt:float)->Color:
	if blue:
		var mantle:=NIGHT.lerp(TEAL,smoothstep(-.06,.81,alt))
		var throat:=smoothstep(.15,.49,-alt+.07*sin(pos.z*45.))*smoothstep(-.32,-.05,pos.z)
		var tint:=mantle.lerp(PEARL_BLUE,throat)
		if pos.z<-.38:
			tint=tint.lerp(AZURE,smoothstep(.19,.83,alt))
			tint=tint.lerp(NIGHT,1.-smoothstep(.04,.39,absf(alt-.07)))
		return tint
	var nape:=smoothstep(.036,.69,alt)*smoothstep(-.56,-.475,pos.z)*(1.-smoothstep(-.271,-.158,pos.z))
	var chest:=UMBER.lerp(EARTH,smoothstep(.17,.72,-alt)*.46)
	var cheek:=smoothstep(-.50,-.34,pos.z)*smoothstep(.04,.148,pos.y)
	return chest.lerp(HONEY,clampf(nape*.86+cheek*.41,.0,1.))

func _bill(profile:Array,lower:=false)->void:
	var offset:=vertex.size()
	var ribs:=16 if fine else 12
	for j in profile.size():
		var p:Vector4=profile[j]
		var previous:Vector4=profile[maxi(0,j-1)]
		var next:Vector4=profile[mini(j+1,profile.size()-1)]
		var keel:=Vector3(.0,next.y-previous.y,next.x-previous.x).normalized()
		var up:=keel.cross(X)
		var root:=Vector3(0.,p.y,p.x)
		for k in ribs+1:
			var theta:=k*TAU/ribs
			var tint:=Color("1b2227").lerp(Color("667479"),smoothstep(-.683,-.56,p.x))
			if not blue:
				var wax:=smoothstep(-.594,-.536,p.x)
				tint=Color("25202a").lerp(Color("776653"),smoothstep(-.67,-.576,p.x))
				tint=tint.lerp(WAX,wax)
				if lower:tint=tint.darkened(.25)
			var n:=up*cos(theta)+X*sin(theta)
			_v(root+up*p.w*cos(theta)+X*p.z*sin(theta),n,tint,HARD,Vector2(k/float(ribs),p.x))
	_grid(offset,profile.size()-1,ribs)

func _face(s:float)->void:
	part=NECK
	var eye:=Vector3(.064*s,.246,-.524) if blue else Vector3(.092*s,.152,-.48)
	var scale:=.65 if blue else .91
	_ellipsoid(eye,Vector3(.011,.026,.029)*scale,Color("111421") if blue else COAL,CERE)
	_ellipsoid(eye+s*X*.005,Vector3(.009,.018,.019)*scale,Color("559491") if blue else Color("b87638"),EYE)
	_ellipsoid(eye+s*X*.009,Vector3(.007,.013,.013)*scale,Color("0b0d11"),EYE)
	_ellipsoid(eye+s*X*(.009+.006*scale)+Vector3(0,.0034,-.003),Vector3.ONE*.00136,IVORY,EYE,0)
	if blue:
		_pipe(Vector3(.005*s,.207,-.685),Vector3(.047*s,.217,-.531),.001,.002,NIGHT,1)
		_ellipsoid(Vector3(.023*s,.221,-.585),Vector3(.002,.003,.007),INK,HARD,0)
		# Four fine swept crest feathers rise separately from the crown.
		for j in 2:
			var pin:=Vector3(s*(.011+j*.024),.282,-.525+.019*j)
			var tip:=Vector3(s*(.034+j*.047),.429+.037*s-.033*j,-.296+.04*j)
			_plume(pin,tip,.011,Y,Vector3(.001,.057,-.033),
					NIGHT,Color("22618b") if j==0 else TEAL,CREST,2,j*.41+s*.068,.82*s)
		# The broad navy cheek has just a small streak under the eye.
		_plume(eye-Y*.014,eye+Z*.079-Y*.003,.005,X*s,Y*.002,NIGHT,SEA,CREST,0,.64)
		for j in 13:
			var t:=j/12.
			var n:=Vector3(s*sin(t*1.83),cos(t*1.83),0.)
			var pin:=Vector3(.0,.235,-.516+.04*t)+n*.06
			var tip:=Vector3(.0,.191,-.361-.014*cos(j*3.82))+n*.086
			_plume(pin,tip,.014,n,n*.026,NIGHT,AZURE.lerp(TEAL,t),CREST,1,.5+.5*cos(j*3.72))
		return
	# The supraorbital ridge grows from the forehead and tapers back into
	# the nape. The eye sits in its shadow rather than above the cheek.
	var start:=vertex.size()
	var arc:=[Vector3(.024,.143,-.551),Vector3(.068,.154,-.521),
		Vector3(.091,.163,-.497),Vector3(.102,.17,-.48),
		Vector3(.106,.181,-.447),Vector3(.091,.188,-.405)]
	for j in arc.size():
		var pin:Vector3=arc[j]
		var f:=j/float(arc.size()-1)
		var fall:=.023*sin(.13+.87*f*PI)
		for k in 6:
			var h:=k/5.
			var angle:=h*2.96-1.31
			var n:=Vector3(s*cos(angle),sin(angle),-.21)
			var p:=Vector3(pin.x*s,pin.y,pin.z)+n*fall*.46-X*s*fall*.37
			p.x-=s*.037*(2.*h-1.)*(2.*h-1.)
			_v(p,n,UMBER.lerp(HONEY,h*.87),DOWN,Vector2(h*.075,pin.z))
	_grid(start,arc.size()-1,5,1)
	_ellipsoid(Vector3(.05*s,.144,-.555),Vector3(.004,.009,.016),WAX,CERE,1)
	_ellipsoid(Vector3(.055*s,.144,-.555),Vector3(.003,.005,.009),INK,HARD,1)
	var gape:=Vector3(.035*s,.101,-.606)
	var jaw:=Vector3(.056*s,.097,-.537)
	var hinge:=Vector3(.088*s,.098,-.504)
	var corner:=Vector3(.098*s,.102,-.46)
	_pipe(gape,jaw,.0019,.003,COAL,1)
	_pipe(jaw,hinge,.003,.003,COAL,1)
	_pipe(hinge,corner,.003,.002,COAL,1)
	_pipe(jaw+Y*.004,hinge+Y*.005,.002,.004,WAX,1)
	_pipe(hinge+Y*.005,corner+Y*.004,.004,.002,WAX,1)
	# Long golden nape feathers lie under two tighter cheek tiers.
	for row in 3:
		var count:=19 if fine else 12
		for j in count:
			var f:=float(j)/(count-1)
			var n:=Vector3(s*sin(f*2.28),cos(f*2.28),0.)
			var seed:=.5+.5*sin(j*7.14+row*2.67+s)
			var root:=Vector3(.0,.132,-.411-.049*row+.027*(seed-.5))+n*.083
			var end:=Vector3(.0,.071+.036*row,-.206-.073*row-.074*seed)+n*(.168-.022*row+.017*(seed-.5))
			if row==2 and f>.36: continue
			var hue:=Color("ba7c43").lerp(Color("f7d79c"),(.34+.66*seed)*(1.-f*.87))
			_plume(root,end,.0158,n,n*(.025+.003*row),EARTH,hue,CREST,2 if row==0 else 1,seed,.21*s)
	# Cheek feathers drawn back alongside the eye without covering it.
	for j in 5:
		var pin:=Vector3(.086*s,.124-.012*j,-.473+.007*j)
		_plume(pin,pin+Vector3(.029*s,.006-.012*j,.152-j*.008),.012,
			X*s,X*s*.013,UMBER,HONEY.lerp(UMBER,j*.22),CREST,1,.33*j)

func _foot(s:float)->void:
	part=FEET
	var scale:=.66 if blue else 1.
	var heel:=Vector3(.066*s,-.139,.195)*scale
	var ankle:=Vector3(.078*s,-.14,.291)*scale
	var hue:=NIGHT if blue else Color("b77a2d")
	_ellipsoid(heel,Vector3(.05,.05,.107)*scale,TEAL if blue else UMBER,DOWN,2)
	_pipe(heel,ankle,.026*scale,.017*scale,hue,1)
	_ellipsoid(ankle,Vector3(.026,.021,.032)*scale,hue,HARD,1)
	for j in range(-1,2):
		var base:=ankle+Vector3(.013*j,-.006,.002)*scale
		var toe:=base+Vector3(.01*j,-.013,.044-.009*absf(j))*scale
		var claw:=toe+Vector3(.0,-.017,.01)*scale
		var hook:=claw+Vector3(.0,-.011,-.012)*scale
		_pipe(base,toe,.009*scale,.006*scale,hue,1)
		_pipe(toe,claw,.006*scale,.004*scale,INK,1)
		_pipe(claw,hook,.004*scale,.001*scale,INK,1)
		_pipe(hook,hook-Z*.016*scale+Y*.01*scale,.001*scale,.0004*scale,INK,0)

func _fan()->void:
	part=TAIL
	for j in range(-6,7):
		var s:=j/6.
		var p:=Vector3(.067*s,.023-.017*absf(s),.194)
		var tip:=Vector3(.271*s,.006-.055*absf(s),.857-.13*s*s+.009*sin(4.72*j))
		if blue:tip=Vector3(.18*s,-.028-.081*absf(s),1.45-.53*absf(s))
		_plume(p,tip,.053 if blue else .057,Y,Vector3(.029*s,.019+.018*sin(j),0.),
				TEAL if blue else Color("c89f6f"),AZURE if blue else UMBER,RECTRIX,2,s*.5+.5,.26*s)
	for s:float in [-1.,1.]:
		for j in 8:
			var u:=j/7.-.5
			var start:=Vector3(.132*u,.053*s,.198)
			_plume(start,Vector3(.271*u,.033*s,.56-.168*absf(u)),.042,Y*s,Y*s*.031,
					NIGHT if blue else UMBER,TEAL if blue else Color("d2b588"),VANE,1,j*.22)
	if not blue:return
	# Uneven hand-shaped tail vanes. Each pair follows the same root
	# trajectory as the short fan before the twist opens near its tip.
	for j in 8:
		var s:=-1. if j%2==0 else 1.
		var spread:=j/7.
		var seed:=.5+.5*cos(j*4.03)
		var start:=Vector3(s*(.018+spread*.042),.042-.058*spread,.226+.041*spread)
		var end:=Vector3(s*(.14+.278*spread),.31*cos(j*4.17)-.108,2.845-.861*spread+.025*s)
		var bend:=Vector3(-s*.032,.104*sin(5.12*j),0.)
		var tint:=TEAL.lerp(AZURE,.5+.5*sin(j*2.22))
		var tip:=SEA if j<4 else Color("418fa4")
		_plume(start,end,.052 if j<5 else .023,Y,bend,tint,tip,TRAIN,2,seed,s*(.773+.65*seed))

# Leading edge, span station, centre height and half-thickness.
func _spar(t:float,s:float)->Vector4:
	var wrist:=smoothstep(.63,1.,t)
	if blue:
		return Vector4(-.173-.096*sin(2.49*t)+.096*wrist,
			s*(.036+.753*t),.024+.057*sin(2.17*t),.077-.061*t)
	return Vector4(-.202-.081*t+.063*wrist,
		s*(.059+.906*t),.042+.054*sin(2.72*t),.092-.074*t)

func _bone(t:float,s:float)->Vector3:
	var v:=_spar(t,s)
	return Vector3(v.y,v.z,v.x)

func _pinions(s:float)->void:
	part=WING
	var offset:=vertex.size()
	var loops:=24 if fine else 14
	var sides:=20 if fine else 12
	for i in loops+1:
		var t:=float(i)/loops
		var section:=_spar(t,s)
		var pin:=_bone(t,s)
		var radius:=section.w+.06*(1.-t)+.036
		for j in sides+1:
			var a:=TAU*j/sides
			var n:=Vector3(.067*s,cos(a),sin(a)*section.w/radius)
			var hull:=pin+Vector3(0.,cos(a)*section.w,radius*(1.+sin(a)))
			_v(hull,n,NIGHT if blue else UMBER,DOWN,Vector2(t,j/float(sides)))
	_grid(offset,loops,sides)
	# Golden eagle hand: distinctly slotted, progressively scalloped
	# tips. Qingluan has a swept wrist with a long narrow outer finger.
	var tips:=[Vector2(1.241,-.359),Vector2(1.392,-.306),Vector2(1.471,-.212),
		Vector2(1.502,-.096),Vector2(1.489,.026),Vector2(1.431,.15),Vector2(1.368,.241),
		Vector2(1.286,.316),Vector2(1.201,.349),Vector2(1.105,.378),Vector2(1.014,.389)]
	if blue:
		tips=[Vector2(1.244,-.18),Vector2(1.236,-.097),Vector2(1.183,-.012),
			Vector2(1.119,.073),Vector2(1.081,.149),Vector2(1.008,.223),Vector2(.953,.249),
			Vector2(.908,.281),Vector2(.837,.302),Vector2(.776,.31)]
	for j in tips.size():
		var t:=float(j)/(tips.size()-1)
		var v:Vector2=tips[j]
		var f:=.974-.248*t
		var root:=_bone(f,s)+Z*(.036+.047*t)
		var reach:=.127-.169*t if blue else .126-.191*t
		var tip:=Vector3(v.x*s,reach+.015*sin(j*1.638+s),v.y)
		var seed:=t+.093*s
		var base:=Color("296299") if blue else Color("ac9378")
		var edge:=Color("2a435f") if blue else Color("392f2e")
		var twist:=(-.29+.16*t)*s
		var bow:=Vector3(.039*s*(t+.28),-.067*(1.-t),-.039 if blue else .027)
		_plume(root,tip,(.042 if blue else .061)+.018*t,Y,bow,
			base,edge,OUTER if j<(4 if blue else 7) else RUFF,2,seed,twist)
	var secondaries:=14 if blue else 17
	for j in secondaries:
		var t:=j/float(secondaries-1)
		var root:=_bone(.041+.695*t,s)+Z*.122
		var x:=(.077+.659*t) if blue else (.09+.855*t)
		var edge:=(.259+.052*sin(PI*.69*t)) if blue else (.393+.041*sin(PI*t)-.016*t)
		var tip:=Vector3(x*s,-.014-.025*t+.006*sin(3.83*j),edge+.013*cos(2.371*j+s))
		_plume(root,tip,.049 if blue else .066,Y,Vector3(.023*s,.025,.0),
			AZURE if blue else Color("957859"),NIGHT if blue else UMBER,RUFF,2,t+.07*s,-.118*s)
	# The coverts lie in alternating ranks along the hand and the arm.
	# Each rank begins under the next one and bends over the spar.
	for face:float in [-1.,1.]:
		for row in (3 if fine else 2):
			var count:=23 if fine else 15
			for j in count:
				var f:=(j+.35*(row%2))/float(count)
				var t:=.041+.947*f
				var seed:=.5+.5*sin(j*13.7+row*1.476+face*2.8+s)
				var v:=_spar(t,s)
				var root:=_bone(t,s)+Y*face*v.w*.44+Z*(.054-.017*row)
				var length:=.31-.114*t-.056*row+.024*(seed-.5)
				if blue:length*=.813
				var reach:=.034+t*t*(.201-.034*row)
				var tip:=root+Vector3(reach*s,face*(v.w*.29+.014+.004*row)-.009,length)
				var base:=AZURE if blue else UMBER
				var edge:=Color("235f8e").lerp(TEAL,.581*seed+.164*row) if blue else EARTH.lerp(COAL,.16+.43*seed)
				var bow:=Vector3(.006*s,face*(v.w*.62+.009*row),0.)
				var width:=(.046 if fine else .052)*(.87 if blue else 1.)
				_plume(root,tip,width,Y*face,bow,base,edge,MANTLE,1 if row else 2,seed,-.105*s)
		# Wrap a last row across the sharp front of the wing. The ribs
		# nearly meet at the stagnation line and follow the hollow spar.
		var n:=(28 if fine else 18)
		for j in n:
			var seed:=.5+.5*sin(3.71*j+s+face*.88)
			var loc:=(j+.25)/n
			var start:=vertex.size()
			var rows:=5 if fine else 4
			for k in rows+1:
				var f:=k/float(rows)
				for col in 3:
					var u:=col-1.
					var t:=clampf(.04+.898*loc+.04*f+u*.721/n,.0,1.02)
					var v:=_spar(t,s)
					var radius:=v.w+.06*(1.-t)+.036
					var a:=face*(f*(1.62+.27*seed-.21*u*u)-.111)
					var pin:=_bone(t,s)+Vector3(.0,v.w*sin(a),radius*(1.-cos(a)))
					var dir:=Vector3(.07*s+.11*u,sin(a),-v.w/radius*cos(a)).normalized()
					var tint:=TEAL.lerp(AZURE,.5*seed) if blue else UMBER.lerp(EARTH,.53*seed)
					_v(pin+dir*(.007+.005*f-.003*u*u),dir,tint,VANE,Vector2(u,f),seed)
			_grid(start,rows,2,1)
	for i in 4:
		var pin:=_bone(.791,s)+Y*.022
		var end:=_bone(1.,s)+Vector3(s*(.112-.018*i),.024-i*.007,-.034+.033*i)
		_plume(pin,end,.03,Y,Y*.021,TEAL if blue else EARTH,NIGHT if blue else UMBER,OUTER,1,i*.22)
