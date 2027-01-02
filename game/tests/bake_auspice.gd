extends SceneTree
## Bake using --headless --path game -s res://tests/bake_auspice.gd.
## Both species face -Z. Each mesh keeps one surface and three sets of indices.
## Distance can simplify the vane cross-sections but not remove flight feathers.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const IVORY:=Color("f8f4ea")
const PEARL:=Color("dbd9cf")
const INK:=Color("232125")
const OCHRE:=Color("e9a449")
const CINNABAR:=Color("a53824")
const CHESTNUT:=Color("662218")
const HORN:=Color("52463c")
const SLATE:=Color("354750")
enum {DOWN,VANE,OUTER,RUFF,TRAIN,CERE,EYE,HARD}
enum {REST,WING,TAIL,NECK,FEET}
var vertex:=PackedVector3Array()
var normal:=PackedVector3Array()
var dyes:=PackedColorArray()
var st:=PackedVector2Array()
var pose:=PackedVector2Array()
var index:=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
var part:=REST
var phoenix:=false
var fine:=true

func _initialize()->void:
	for name:String in ["crane","phoenix"]:
		phoenix=name=="phoenix"
		for quality:bool in [false,true]:
			fine=quality
			vertex.clear()
			normal.clear()
			dyes.clear()
			st.clear()
			pose.clear()
			for l in 3: index[l]=PackedInt32Array()
			_body()
			_tail()
			for s:float in [-1.,1.]:
				_wing(s)
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vertex
			arrays[Mesh.ARRAY_NORMAL]=normal
			arrays[Mesh.ARRAY_COLOR]=dyes
			arrays[Mesh.ARRAY_TEX_UV]=st
			arrays[Mesh.ARRAY_TEX_UV2]=pose
			arrays[Mesh.ARRAY_INDEX]=index[0]
			var model:=ArrayMesh.new()
			model.resource_name="Auspice_"+name
			model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.013:index[1],.049:index[2]})
			var path:="res://worlds/jing/materials/auspice_"+name+("_fine.res" if fine else ".res")
			print(path," vertices ",vertex.size()," triangles ",index[0].size()/3," ",index[1].size()/3," ",index[2].size()/3," bounds ",model.get_aabb())
			if ResourceSaver.save(model,path,ResourceSaver.FLAG_COMPRESS)!=OK:
				quit(1)
				return
	quit()

func _v(p:Vector3,n:Vector3,dye:Color,finish:int,uv:Vector2,seed:=0.) -> void:
	vertex.append(p)
	normal.append(n.normalized())
	dye.a=finish/255.
	dyes.append(dye)
	st.append(uv)
	pose.append(Vector2(part,seed))

func _grid(base:int,length:int,width:int,tier:=2) -> void:
	for l in tier+1:
		var indices:PackedInt32Array=index[l]
		var dr:=1 if l==0 or length<=2 else (2 if l==1 or length<12 else 4)
		var dc:=1 if l==0 or width<=2 else (2 if l==1 or width<12 else 4)
		for j in range(0,length,dr):
			for k in range(0,width,dc):
				var a:=base+j*(width+1)+k
				var b:=base+j*(width+1)+mini(k+dc,width)
				var c:=a+mini(length-j,dr)*(width+1)
				indices.append_array(PackedInt32Array([a,c,b,b,c,c+b-a]))

func _pipe(a:Vector3,b:Vector3,r:float,q:float,c:Color,tier:=2)->void:
	var start:=vertex.size()
	var axis:=(b-a).normalized()
	var side:=axis.cross(Y if absf(axis.y)<.94 else Z).normalized()
	var steps:=8 if fine else 6
	for j in 2:
		for i in steps+1:
			var n:=side.rotated(axis,TAU*i/steps)
			_v(a+n*r if j==0 else b+n*q,n,c,HARD,Vector2(i/float(steps),j))
	_grid(start,1,steps,tier)

func _ellipsoid(p:Vector3,r:Vector3,c:Color,kind:=HARD,tier:=1)->void:
	var start:=vertex.size()
	var n:=12 if fine else 8
	for j in n/2+1:
		var a:=lerpf(-1.558,1.558,2.*j/n)
		for k in n+1:
			var b:=TAU*k/n
			var d:=Vector3(cos(a)*cos(b),sin(a),cos(a)*sin(b))
			_v(p+r*d,d/r,c,kind,Vector2(k/float(n),.5+sin(a)*.5))
	_grid(start,n/2,n,tier)

# Feather orientation comes from its curved rachis. Two unequal webs wrap
# around it, with weaker support at the broad trailing vane. The winglet
# opens at its tip. Secondary feathers stay wide almost to the end.
func _feather(a:Vector3,b:Vector3,w:float,up:Vector3,c:Color,e:Color,bow:=Vector3.ZERO,
		kind:=VANE,level:=1,id:=.0,twist:=.0)->void:
	var start:=vertex.size()
	var rows:=8 if level==2 else 5
	if kind==TRAIN:rows=30
	if not fine:rows=maxi(3,rows*2/3)
	var cols:=4 if fine and level>0 else 2
	var across:=(b-a).cross(up).normalized()
	var die:=.78+.23*absf(cos(33.17*id+a.z*43.))
	for j in rows+1:
		var f:=float(j)/rows
		var ridge:=a.lerp(b,f)+bow*(4.*f*(1.-f))
		var d:=b-a+bow*(4.-8.*f)
		var width:=w*pow(maxf(.008,sin(f*2.32+.29)),.43)*(.91+.17*f)
		if kind==OUTER:
			width*=1.-.84*smoothstep(.55,1.047,f)
			ridge.y+=.062*f*f*f*f
			d.y+=.248*f*f*f
		elif kind==TRAIN:
			var omega:=f*8.9+id*7.
			var undulation:=Vector3(.061*sin(omega*.81),.103*cos(omega),.0)
			ridge+=undulation*f
			d+=undulation+Vector3(.44*cos(omega*.81),-.916*sin(omega),0.)*f
			width=w*(.69+.26*sin(f*TAU)+.84*exp(-pow((f-.812)*10.,2.)))*(1.-.94*smoothstep(.855,1.,f))
		d=d.normalized()
		var cross_axis:=d.cross(up).normalized().rotated(d,twist*f)
		var n:=cross_axis.cross(d).normalized()
		for i in cols+1:
			var v:=2.*i/cols-1.
			var u:=v*width
			if kind==OUTER and across.z*v<.0: u*=.57
			var nick:=1.
			if j>1 and j<rows and absf(v)>.99:
				nick-=.34*pow(maxf(.0,cos(j*14.72+id*167.+v*41.)),12.)
			var point:=ridge+cross_axis*u*nick-n*width*(.227*v*v)
			point-=d*v*v*width*(.019+.073*f+.456*smoothstep(.75,1.,f))
			var tint:=c.lerp(e,smoothstep(.03,.88,f)).darkened((1.-die)*.76)
			_v(point,n+cross_axis*.32*v,tint,kind,Vector2(v,f),id)
	_grid(start,rows,cols,level)

func _coat(z:float,h:float,top:float)->Color:
	if phoenix:
		var tone:=CINNABAR.lerp(CHESTNUT,smoothstep(-.57,-.09,z)*.55)
		tone=tone.lerp(OCHRE,smoothstep(.47,.85,top)*(.93-.62*smoothstep(-.32,-.2,z)))
		return tone.lerp(SLATE,smoothstep(-.26,-.08,z)*smoothstep(.56,1.,top))
	# The black throat extends under a long white patch behind the eye.
	var nape:=smoothstep(-.096,.273,top+.099*sin(z*43.))*smoothstep(-.982,-.953,z)*(1.-smoothstep(-.855,-.63,z))
	var ivory:=smoothstep(-.556,-.455,z+.03*top)
	var coat:=INK.lerp(IVORY,maxf(ivory,nape))
	var red:=smoothstep(.117,.128,h)*smoothstep(-1.049,-1.011,z)*(1.-smoothstep(-.932,-.889,z))
	return coat.lerp(Color("b21112"),red)

func _trunk(profile: Array, bill:=false)->void:
	var start:=vertex.size()
	var rings:=(profile.size()-1)*(2 if fine else 1)
	var sides:=32 if fine else 20
	if bill:sides=16
	var prev:=Vector4.ZERO
	for j in rings+1:
		var t:=float(j)*(profile.size()-1)/rings
		var k:=mini(floori(t),profile.size()-2)
		var a:Vector4=profile[k]
		var b:Vector4=profile[k+1]
		var p:=a.cubic_interpolate(b,profile[maxi(k-1,0)],profile[mini(k+2,profile.size()-1)],t-k)
		if j==0:prev=p-(b-a)*.5
		for i in sides+1:
			var theta:=TAU*i/sides
			var dir:=Vector2(sin(theta),cos(theta))
			var q:=Vector3(p.z*dir.x,p.y+p.w*dir.y,p.x)
			var prior:=Vector3(prev.z*dir.x,prev.y+prev.w*dir.y,prev.x)
			var n:=(q-prior).cross(Vector3(p.z*dir.y,-p.w*dir.x,0.)).normalized()
			var tint:=_coat(q.z,q.y,dir.y)
			if bill:
				tint=Color("847467" if phoenix else "7c806d").lerp(Color("33302e"),1.-smoothstep(.0,.6,t/(profile.size()-1)))
				tint=tint.darkened(.34*(1.-absf(dir.y)))
			_v(q,n,tint,HARD if bill else DOWN,Vector2(i/float(sides),q.z))
		prev=p
	_grid(start,rings,sides)
	if bill:return
	# Follow the hull and its local tangent. An arm of flat colour between
	# adjacent coverts looks like a visible spar at glancing angles.
	var spacing:=2 if fine else 1
	for j in range(2,rings-3,spacing):
		for i in range((j/spacing)%2,sides,2):
			var k:=start+j*(sides+1)+i
			var pos:=vertex[k]
			if pos.z<(-.47 if phoenix else -.72) or pos.z>.26:continue
			var n:=normal[k]
			if phoenix and pos.z<-.248 and n.y>-.14:continue
			var tip:=vertex[k+(sides+1)*spacing]
			var bend:=(tip-pos).normalized()
			var c:=dyes[k]
			c.a=1.
			var seed:=.5+.5*sin(k*2.618)
			var fuzz:=.023+seed*.016
			var contrast:=.19 if phoenix else .063
			var colour:=c.darkened(.107+contrast*seed)
			var edge:=c.lerp(OCHRE if phoenix else PEARL,.042+.13*seed)
			if pos.z<-.4:edge=c.darkened(.039)
			if not phoenix and pos.z<-.51: fuzz*=.25
			_feather(pos-n*.007,tip+n*(.003+.006*seed)+bend*fuzz,
				clampf(absf(pos.x)*.18+.012,.015,.041),n,colour,edge,n*.009,VANE,0,seed,.11-seed*.24)

func _body()->void:
	part=NECK
	# Flight profile from forecrown to rump. Sections encode Z, Y, half
	# breadth and half depth. The neck shares vertices with the breast.
	var profile:=[]
	if phoenix:
		profile=[Vector4(-.696,.217,.009,.012),Vector4(-.665,.229,.073,.065),
			Vector4(-.591,.244,.101,.098),Vector4(-.514,.237,.104,.106),
			Vector4(-.443,.203,.091,.101),Vector4(-.351,.136,.114,.137),
			Vector4(-.256,.059,.153,.169),Vector4(-.154,.003,.188,.191)]
		_trunk([Vector4(-.764,.166,.002,.002),Vector4(-.757,.198,.011,.021),
			Vector4(-.735,.216,.022,.028),Vector4(-.697,.226,.04,.031),
			Vector4(-.664,.224,.054,.04),Vector4(-.606,.224,.046,.028)],true)
	else:
		profile=[Vector4(-1.067,.055,.022,.022),Vector4(-1.026,.071,.054,.047),
			Vector4(-.965,.083,.075,.075),Vector4(-.894,.081,.069,.07),
			Vector4(-.825,.071,.051,.047),Vector4(-.724,.052,.042,.043),
			Vector4(-.573,.047,.045,.045),Vector4(-.465,.055,.061,.058),
			Vector4(-.349,.057,.087,.086),Vector4(-.248,.035,.129,.132),
			Vector4(-.154,.012,.168,.165)]
		_trunk([Vector4(-1.298,.019,.002,.003),Vector4(-1.263,.025,.006,.009),
			Vector4(-1.123,.044,.019,.024),Vector4(-1.045,.061,.032,.035),
			Vector4(-1.012,.063,.034,.029)],true)
	profile.append_array([Vector4(-.042,-.004,.183,.17),Vector4(.076,-.012,.166,.152),
		Vector4(.203,-.004,.119,.118),Vector4(.337,.004,.068,.073),Vector4(.421,.008,.009,.012)])
	_trunk(profile)
	for s:float in [-1.,1.]:
		var eye:=Vector3(.095*s,.25,-.597) if phoenix else Vector3(.07*s,.097,-.978)
		var scale:=.87 if phoenix else .64
		_ellipsoid(eye,Vector3(.01,.024,.027)*scale,Color("41201c") if phoenix else Color("19171a"),CERE)
		_ellipsoid(eye+X*s*.006,Vector3(.01,.017,.019)*scale,Color("ad621a") if phoenix else Color("623c24"),EYE)
		_ellipsoid(eye+X*s*.0115,Vector3(.0073,.013,.013)*scale,Color("0d0c0e"),EYE)
		_ellipsoid(eye+X*s*.017+Vector3(0,.005,-.005),Vector3.ONE*.00158,IVORY,EYE,0)
		if phoenix:
			_pipe(Vector3(.009*s,.197,-.757),Vector3(.045*s,.217,-.643),.002,.003,INK,1)
			_ellipsoid(Vector3(.041*s,.242,-.691),Vector3(.005,.006,.012),INK,HARD,0)
			_collarette(s)
		else:
			_pipe(Vector3(.005*s,.023,-1.266),Vector3(.035*s,.053,-1.01),.001,.002,INK,1)
			_ellipsoid(Vector3(.019*s,.057,-1.118),Vector3(.004,.004,.027),INK,HARD,0)
		# Short flank plumes merge breast and shoulder, overlapping the
		# leading edge just enough for the wing to lift away cleanly.
		for i in (10 if fine else 7):
			var alpha:=.59+2.44*i/(9. if fine else 6.)
			var n:=Vector3(s*sin(alpha),cos(alpha),0.)
			var tone:=CINNABAR if phoenix else PEARL
			var edge:=Color("cb532c") if phoenix else IVORY
			var root:=n*.118+Vector3(.0,.0,-.229)
			var drift:=.034*sin(i*107.+s)
			_feather(root,n*.19+Z*(.141+drift),.047,n,tone,edge,n*.039,VANE,0,i*.13)
			_feather(n*.163-Z*.083,n*.119+Z*(.308+drift),.038,n,tone,edge,n*.051,VANE,0,i*.39)
		if not phoenix:_legs(s)

func _collarette(s:float)->void:
	# A swept crest over a short ruff of scalloped, ochre-tipped feathers.
	var count:=13 if fine else 8
	for i in count:
		var t:=i/float(count-1)
		var pin:=Vector3(s*(.011+.041*t),.28-.02*t,-.648+.051*t)
		var end:=Vector3(s*(.016+.142*t),.446-.136*t+.056*sin(44.*t),-.211-.16*t+.107*cos(i*9.62))
		var n:=(Y+X*s*(.13+1.49*t)).normalized()
		_feather(pin,end,.019,n,Color("cd6821"),Color("ffcf69"),
			Vector3(.003*s,.038+.033*cos(i*.59),-.021),VANE,2,t,s*(.3+t))
	for j in (4 if fine else 3):
		for i in (10 if fine else 7):
			var t:=i/(9. if fine else 6.)
			var a:=.18+t*1.615
			var n:=Vector3(s*sin(a),cos(a),0.)
			var base:=Vector3(.0,.247-.023*j,-.564+.043*j)
			var stagger:=.019*sin(i*3.57+j)
			base+=Z*stagger
			var tip:=base+n*(.13+j*.012)+Vector3(.0,-.026-.02*j,.117+.068*t+.01*j)
			_feather(base+n*.087,tip,.027,n,Color("683319"),OCHRE,n*.029,RUFF,1,t+j*.11)
	for i in 4:
		var n:=Vector3(s*.55,-.82,0.)
		var p:=Vector3(.057*s,.179-i*.028,-.59+i*.04)
		_feather(p,p+Z*.201+n*.103,.034,n,CHESTNUT,CINNABAR,n*.022,VANE,1,i*.27)

func _legs(s:float)->void:
	part=FEET
	var root:=Vector3(.067*s,-.068,.173)
	var heel:=Vector3(.079*s,-.098+s*.008,.573)
	var foot:=Vector3(.068*s,-.163+s*.019,1.046+s*.017)
	_pipe(root,heel,.018,.012,INK)
	_ellipsoid(heel,Vector3(.017,.021,.034),Color("383336"),HARD)
	_pipe(heel,foot,.013,.009,Color("3b3836"))
	_ellipsoid(foot,Vector3(.014,.015,.035),INK)
	for j in range(-1,2):
		var mid:=foot+Vector3(j*.019,-.004,.065)
		var tip:=mid+Vector3(j*.011,-.012,.073-.021*absf(j))
		_pipe(foot,mid,.007,.005,Color("353333"))
		_pipe(mid,tip,.005,.003,INK)
		_pipe(tip,tip+Vector3(.0,-.009,.014),.003,.0006,HORN,0)
	_pipe(foot,foot+Vector3(.0,.015,-.034),.005,.001,HORN,1)
	part=NECK

func _wing(s:float)->void:
	part=WING
	var start:=vertex.size()
	var lobes:=24 if fine else 16
	var stations:=18 if fine else 12
	for i in stations+1:
		var t:=float(i)/stations
		var centre:=Vector3((.043+1.055*t)*s,.041+.051*sin(t*PI),-.025-.087*t)
		var h:=(.104-.079*t)*(1.-.33*t)
		var chord:=(.216-.119*t)
		for j in lobes+1:
			var a:=TAU*j/lobes
			var n:=Vector3(.065*s,cos(a),sin(a)*h/chord)
			var c:=SLATE.lerp(CHESTNUT,.76*t) if phoenix else PEARL
			_v(centre+Vector3(.0,h*cos(a),chord*sin(a)),n,c,DOWN,Vector2(j/float(lobes),t))
	_grid(start,stations,lobes)

	# Eleven primary slots open towards the tips. The dark field of a
	# red-crowned crane is inboard, not on its white hand-wing.
	var tips:=[Vector2(1.411,-.252),Vector2(1.534,-.199),Vector2(1.603,-.12),
		Vector2(1.624,-.024),Vector2(1.606,.081),Vector2(1.546,.174),Vector2(1.465,.26),
		Vector2(1.372,.321),Vector2(1.272,.367),Vector2(1.18,.39),Vector2(1.089,.41)]
	for j in tips.size():
		var t:=j*.1
		var seed:=t+.071*s
		var v:Vector2=tips[j]
		var q:=Vector3((1.031-.23*t)*s,.044+.038*t,-.133+.081*t)
		var tip:=Vector3(v.x*s,.015-.088*t+.025*sin(j*1.68+s),v.y)
		var base:=Color("392b29") if phoenix else Color("ccc9bb")
		var end:=Color("765244") if phoenix else IVORY
		var bow:=Vector3(.047*t*s,-.023,.034*(1.-t))
		_feather(q,tip,.061+.018*t,Y,base,end,bow,OUTER if j<6 else VANE,2,seed,-.24*s)
	for j in 16:
		var t:=j/15.
		var q:=Vector3(s*(.087+.718*t),.047+.043*sin(t*2.1),-.01-.063*t)
		var tip:=Vector3(s*(.118+.888*t),-.015-.035*t,.493-.059*t+.014*sin(j*5.714+s))
		_feather(q,tip,.073,Y,Color("211d1d"),Color("513830") if phoenix else Color("302a2a"),
			Vector3(.034*s,.028,0.),VANE,2,t+.09*cos(j),-.174*s)

	# Greater, median and lesser coverts shingle both sides of the airfoil.
	for side:float in [-1.,1.]:
		for row in (3 if fine else 2):
			var count:=20 if fine else 15
			for j in count:
				var t:=float(j)/float(count-1)
				var d:=.118+.932*t
				var mid:=.041+.05*sin(PI*t)
				var hh:=.092-.07*t
				var offset:=.027*sin(j*4.77+s+side*row)
				var root:=Vector3(s*d,mid+side*hh*.23,-.118-.029*t-.026*row)
				var reach:=.369-.135*t-.069*row+offset+.031*t*row
				var tip:=root+Vector3(s*(.051+t*(.141-.027*row)),side*(hh*.61+.004*row)-.007,reach)
				var n:=Y*side
				var tint:=PEARL
				var edge:=IVORY
				if phoenix:
					tint=CHESTNUT.lerp(SLATE,.46*t)
					edge=Color("743722").lerp(Color("c98553"),absf(offset)*33.)
					if row==2:edge=Color("36494c").lerp(Color("a86d3b"),.5*t)
				_feather(root,tip,.054,n,tint,edge,n*(hh*.524+.007*row),VANE,1 if row else 2,t+.1*row,.071*s)
	# Closely fitted marginal coverts wrap from the nose of the
	# leading edge onto both flanks before the staggered rows begin.
	var nfeathers:=34 if fine else 23
	for j in nfeathers:
		var t:=.054+.841*j/float(nfeathers-1)
		for face:float in [-1.,1.]:
			var base:=vertex.size()
			var seed:=.5+.5*sin(14.11*j+face*4.+s)
			var nrows:=6 if fine else 4
			for row in nrows+1:
				var f:=float(row)/nrows
				for col in 3:
					var u:=col-1.
					var loc:=t+f*(.014+.045*t)+u*(.023 if fine else .034)
					var angle:=face*(f*(1.69+.277*seed)-.132-.154*u*u*f)
					var h:=(.104-.079*loc)*(1.-.33*loc)
					var chord:=.216-.119*loc
					var p:=Vector3((.043+1.055*loc)*s,.041+.051*sin(PI*loc),-.025-.087*loc)
					p+=Vector3(.0,h*sin(angle),-chord*cos(angle))
					var n:=Vector3(.07*s+u*.087,sin(angle),-cos(angle)*h/chord).normalized()
					p+=n*(.008+.004*f-.002*u*u)
					var tint:=Color("785339").lerp(SLATE,loc) if phoenix else Color("f3ecde")
					_v(p,n,tint.darkened(.083*seed),VANE,Vector2(u,f),seed)
			_grid(base,nrows,2,1)
	for j in 3:
		var pin:=Vector3(.849*s,.098,-.168)
		var tip:=Vector3((1.173-.04*j)*s,.101+.043*(1.-j),-.204+.05*j)
		_feather(pin,tip,.032,Y,SLATE if phoenix else PEARL,OCHRE if phoenix else IVORY,Y*.023,VANE,1,j*.23)

func _tail()->void:
	part=TAIL
	for j in range(-5,6):
		var s:=j*.2
		var q:=Vector3(.064*s,.016,.203)
		var tip:=Vector3(s*.207,.0,.58-.102*absf(s))
		if phoenix:tip=Vector3(s*.383,-.023+.137*sin(s*7.),1.13-.348*absf(s))
		_feather(q,tip,.077,Y,CHESTNUT if phoenix else PEARL,Color("a5482d") if phoenix else IVORY,
			Vector3(.033*s,.059,.0),VANE,2,s+.5,.23*s)
	if not phoenix:return
	for j in range(-3,4):
		var seed:=(j+3.)/6.
		var p:=Vector3(.041*j,.034*sin(j*2.),.307)
		var tip:=Vector3(.192*j,.18*cos(j*2.68)-.063*j-.17,3.19-.295*absf(j)+.104*sin(j*1.57))
		var bow:=Vector3(.081*sin(j*1.863),.104*cos(j*3.95+.57),.0)
		var end:=Color("894c31") if j%2 else Color("9e3522")
		_feather(p,tip,.074,Y,Color("671f1f"),end,bow,TRAIN,2,seed,j*.327)
		for i in [-1,1]:
			var split:=tip+Vector3(i*.07,.058*i,.02+.175*sin(i*3.+j))
			_feather(p,split,.022,Y,CHESTNUT,Color("b56036"),bow+Y*.072*i,TRAIN,1,seed+.01*i,j*.49)
