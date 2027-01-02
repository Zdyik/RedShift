extends RefCounted
## Swept botanical surfaces for the nursery. Width, cupping, droop and
## notches are evaluated before normals, so specular highlights follow them.
const F=preload("res://scripts/relay_forge.gd")
const Detail=preload("res://scripts/vesper/street_details.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const CLAY=16
const SOIL=17
const LEAF=18
const FLOWER=19
const POLLEN=20
const STEM=21
const GLAZE=22

static func _blade(f:F,start:Vector3,tip:Vector3,side:Vector3,bend:Vector3,
		tint:Color,key:float,petal:bool,far:bool):
	var rings:=(4 if far else (6 if petal else 8))
	var width:=4 if far else 6
	var first:int
	var dir:=tip-start
	var out:=side.cross(dir).normalized()
	var corners:=PackedVector3Array()
	for i in rings+1:
		var t:=float(i)/rings
		var belly:=sin(PI*t)
		var arc:=start+dir*t+bend*(4.*t*(1.-t))
		var span:=pow(maxf(.004,belly),.47 if petal else .65)*(.36+t if petal else 1.42-t)
		var curl:=side.length()*(.28 if petal else .37)*smoothstep(.0,.49,belly)
		for j in width+1:
			var v:=float(j)*2./width-1.
			var edge:=pow(absf(v),2.)
			var roll:float=belly*(edge*.64+.32*absf(v))*curl
			roll+=curl*(v*(t-.5)*.33+.13*edge*sin(13.*t+key))
			var nick:=1.-.115*edge*belly*maxf(.0,sin(19.*t+key*8.+v))
			var p:=arc+side*v*span*nick+out*roll
			if not petal:
				p-=dir*(.17*span*edge*pow(1.-t,3.))
			else:
				p+=out*(curl*.4*sin(key+v*4.)*t)
			corners.append(p)
	f.paint(tint,.48 if petal else .36,.015,0.,FLOWER if petal else LEAF)
	for face in [1,-1]:
		first=f._pos.size()
		for i in rings+1:
			for j in width+1:
				var h:=i*(width+1)+j
				var along:=corners[h+(width+1 if i<rings else 0)]-corners[h-(width+1 if i else 0)]
				var across:=corners[h+(1 if j<width else 0)]-corners[h-(1 if j else 0)]
				f._v(corners[h],across.cross(along).normalized()*face,Vector2(float(j)*2./width-1.,float(i)/rings),Vector2(key,face))
				if i and j:
					var a:=first+h-width-2
					Detail._quad(f,a,a+width+1,a+1,face==1)

static func _bud(f:F,p:Vector3,dir:Vector3,tint:Color,size:float):
	f.paint(tint,.53,.02,0.,POLLEN)
	f.turned(p,[Vector2(.004,-.02)*size,Vector2(.013,-.009)*size,Vector2(.015,.004)*size,
		Vector2(.012,.014)*size,Vector2(.001,.022)*size],10,Basis(Quaternion(Y,dir.normalized())))

static func _orchid(f:F,root:Vector3,k:int,far:bool):
	var s:float=1. if k%2 else -1.
	var a:=root+Vector3(.027*s,.324,.012)
	var b:=root+Vector3(-.107*s,.391,.072)
	var end:=root+Vector3(-.217*s,.158,.147)
	var stem:=Color("4a5a29")
	f.paint(Color("76533a"),.72,.04,0.,STEM)
	f.rod(root-X*s*.022,root-X*s*.022+Y*.278,.0037,.0033,7)
	f.paint(stem,.62,.0,0.,STEM)
	Detail.bend(f,root,a,b,end,.003,18,6)
	f.ring(root+Vector3(-.013*s,.184,.018),Y,.022,.0027,13,5)
	var tone:Color=[Color("ac5b79"),Color("bb7c63"),Color("a95287"),Color("d7689b")][k%4]
	for blossom in 5:
		var t:=.212+blossom*.147
		var origin:=root.bezier_interpolate(a,b,end,t)
		var p:=origin+Vector3((.047 if blossom%2==0 else -.022)*s,.014+.036*sin(k+blossom*2.17),.053+.026*(blossom%2))
		f.paint(stem,.58,.05,0.,STEM)
		f.rod(origin,p,.0026,.0018,7)
		var face:=Basis(Y,.36*sin(k+blossom*2.14))*Basis(X,-.19+.37*cos(blossom*1.42))*Basis(Z,.31*sin(k*.84+blossom*3.1))
		var count:=3 if far else 5
		for j in count:
			var rot:=face*Basis(Z,[.0,2.26,-2.26,1.23,-1.23][j])
			var size:=.053+.009*sin(k+2.46*blossom+1.84*j)
			var shift:=face.z*(.003 if j>=3 else -.005)
			_blade(f,p+shift,p+shift+rot.y*size,rot.x*(.031 if j>=3 else .021),
				-face.z*.009,tone.darkened(.038*(j%3)),k*7.+j+blossom*.31,true,far)
		_bud(f,p+face.z*.012,face.z,Color("e5ac36"),.58)
		if not far:
			_blade(f,p,p+face.z*.028-face.y*.02,face.x*.017,face.y*.004,Color("98284c"),k+.54,true,false)
	_bud(f,end,-Y,tone.darkened(.24),.88)
	_bud(f,root.bezier_interpolate(a,b,end,.943),Z-Y,tone.darkened(.4),.68)

static func grow(f:F,p:Vector3,k:int,far:bool):
	var h:=.132+.032*sin(k*3.84+.7)
	var r:=.107+.008*cos(k*2.71)
	var clay:Color=[Color("88472f"),Color("315149"),Color("96583d"),Color("625540")][k%4]
	var segs:=13 if far else 32
	f.paint(Color("725335"),.42,.59,0.,1)
	f.turned(p,[Vector2(.117,.0),Vector2(.138,.009),Vector2(.144,.021),Vector2(.141,.024),
		Vector2(.132,.015),Vector2(.08,.009)],segs)
	f.paint(Color("261b15"),.68,.04,0.,SOIL)
	f.rod(p+Y*.006,p+Y*.01,.126,.131,segs)
	p+=Y*.01
	f.paint(clay,.59 if k%2==0 else .31,.01,0.,CLAY if k%2==0 else GLAZE)
	f.pivot=Vector2(p.y,h)
	f.turned(p,[Vector2(r*.68,.0),Vector2(r*.73,.007),Vector2(r*.75,.022),Vector2(r,h-.027),
			Vector2(r+.01,h-.024),Vector2(r+.012,h-.008),Vector2(r+.009,h-.002),
			Vector2(r,h+.001),Vector2(r-.007,h-.003),Vector2(r-.009,h-.028)],segs)
	f.pivot=Vector2.INF
	if not far:
		f.paint(clay.darkened(.15),.52,.01,0.,CLAY)
		f.pivot=Vector2(p.y,h)
		f.ring(p+Y*.011,Y,r*.738,.003,28,5)
		f.ring(p+Y*(h-.025),Y,r+.009,.0034,32,5)
		f.pivot=Vector2.INF
	var root:=p+Y*(h-.013)
	f.paint(Color("513b21"),.85,.0,0.,SOIL)
	f.rod(root-Y*.012,root,r-.009,r-.008,segs)
	if not far:
		for j in 12:
			var d:=root+Basis(Y,j*2.39996).x*(.024+.0056*j)
			f.paint(Color("69513b").lightened(.27*(j%3)),.79,.02,0.,STEM)
			f.rod(d-Y*.001,d+Y*(.004+.002*sin(j)),.0068,.0041,6)
	var flower:=k in [0,3,6,9,11,13,16]
	if flower:_orchid(f,root,k,far)
	var green:=Color("527638").lerp(Color("1f564c"),.49+.45*sin(1.61*k))
	for i in (6 if flower else 9):
		var a:float=.343+k*1.4+i*2.4
		var direction:=Vector3(cos(a),0.,sin(a))
		var tip:=root+direction*(.14+.049*sin(i*.61+k))+Y*(.046+.068*cos(k+i*2.23))
		if direction.z<0.:tip.z=maxf(.154,tip.z)
		var side:=direction.cross(Y)*(.041 if flower else .066)
		var bend:=Y*(.067+.026*sin(k+i*1.73))
		_blade(f,root+direction*.013,tip,side,bend,green.darkened(.098*(i%4)),float(k*11+i),false,far)
	if not flower:
		var s:=1. if k%2 else -1.
		var outer:=Vector3(p.x+s*.11,p.y+.025,.528)
		var base:=outer-Y*(.163+.05*cos(k))+X*s*.052+Z*.047
		f.paint(green,.68,.0,0.,STEM)
		Detail.bend(f,root,root+Vector3(s*.08,.15,.14),outer+Y*.131+Z*.04,outer,.0031,10,6)
		Detail.bend(f,outer,outer-Y*.073,base+Y*.09,base,.0027,7,5)
		# Intermediate leaves follow the actual vine, including the shelf turn.
		for j in 10:
			var start:=outer.bezier_interpolate(outer-Y*.073,base+Y*.09,base,maxf(.0,(j-3.)/6.))
			if j<3:start=root.bezier_interpolate(root+Vector3(s*.08,.15,.14),outer+Y*.131+Z*.04,outer,.44+j*.186)
			var end:=start+Vector3(.075 if j%2 else -.079,-.061,.039+.034*sin(j*1.7))
			var side:=(end-start).cross(Z).normalized()*.041
			_blade(f,start,end,side,Z*.019,green.lightened(.053*(j%4)),k+j*.573,false,far)
