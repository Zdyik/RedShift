extends "minster_carvings.gd"
## Free-standing mourners cut from the same limestone as their corbels.
## Model space is in metres. The hem is the datum and +Z faces the steps.
const Batch:=preload("batch.gd")
const ROBE:=Vector2(3.,0.)
const RECESS:=Vector2(4.,0.)
const LINING:=Vector2(5.,0.)

# A smooth closed section loft, with individual curvature on the two sides
# of each fold. Compute normals across the seam in the same metric frame.
func _loft(rows:Array,material:Vector2)->void:
	var count:int=rows[0].size()
	var start:=_pos.size()
	pivot=material
	for j in rows.size():
		var low:PackedVector3Array=rows[maxi(0,j-1)]
		var high:PackedVector3Array=rows[mini(rows.size()-1,j+1)]
		var row:PackedVector3Array=rows[j]
		for i in count:
			var a:Vector3=row[i]
			var r:Vector3=row[(i+1)%count]
			var l:Vector3=row[(i+count-1)%count]
			var n:=(r-l).cross(high[i]-low[i]).normalized()
			var crease:=clampf((a-(r+l)*.5).dot(n)*19.,-.43,.15)
			pivot=Vector2(material.x,crease)
			_v(a,n,Vector2(a.x,a.y),pivot)
			if j>0:
				var u:=start+(j-1)*count+i
				var v:=start+(j-1)*count+(i+1)%count
				_idx.append_array([u,u+count,v,v,u+count,v+count])
	pivot=material

func _mantle(signum:float)->void:
	var count:=60 if tier==0 else 28
	var rows:=[]
	# Height, half width, depth, forward shift. The weight settles onto
	# one knee. The opposite side gathers in an armful of long folds.
	for course:Vector4 in [Vector4(-.01,.483,.383,.018),Vector4(.116,.452,.372,.018),
		Vector4(.31,.419,.349,.024),Vector4(.676,.378,.323,.031),
		Vector4(.99,.36,.315,.055),Vector4(1.27,.352,.281,.038),
		Vector4(1.51,.335,.269,.003),Vector4(1.74,.379,.28,-.025),
		Vector4(2.016,.46,.313,-.022),Vector4(2.21,.451,.293,-.024),
		Vector4(2.364,.29,.23,.012),Vector4(2.43,.187,.16,.026)]:
		var row:=PackedVector3Array()
		var h:=course.x
		for i in count:
			var a:=float(i)*TAU/count
			var turn:=a+signum*(h*.228+.114*sin(h*3.+a))
			var folds:=sin(turn*11.+.66*sin(turn*4.))+.34*cos(turn*17.-h)
			var crease:=(.047*folds-.012*folds*folds)*(.98-.42*h/2.54)
			var knee:=.11*maxf(0.,1.-absf(h-.96)) * maxf(0.,cos(a-.414*signum))
			row.append(Vector3((course.y+crease)*sin(a)+.078*signum*sin(2.36*h),
				h+(.036+.072*h)*sin(a+.17*h)*smoothstep(0.,.34,h),
				(course.z+crease)*cos(a)+course.w+knee))
		rows.append(row)
	_loft(rows,ROBE)
	# The scapular is a separate, overlapping front layer with a diagonal
	# gathered edge. Leave a visible carved return along both sides.
	rows=[]
	for j in 18:
		var row:=PackedVector3Array()
		var f:=j/17.
		for i in count:
			var a:=float(i)*TAU/count
			var side:=sin(a)*signum
			var h:=lerpf(.39+.71*(.5+.5*side)+.161*cos(a),2.334,f)
			var tuck:=sin(21.*f+side*3.+.48*cos(4.*a))
			var r:=.036*sin(a*10.+h*2.03)+.019*tuck
			var neck:=smoothstep(2.134,2.334,h)
			row.append(Vector3((.476+r+.044*cos(h*2.82)-.206*neck)*sin(a)-.038*signum*sin(f*PI),
				h+.047*sin(a*4.)*(1.-f),.023+(.42+r+.028*cos(h*2.54)-.173*neck)*cos(a)))
		rows.append(row)
	var hem:PackedVector3Array=rows[0]
	var underside:=PackedVector3Array()
	var rolled:=PackedVector3Array()
	for i in count:
		var p:=hem[i]
		underside.append(p*Vector3(.41,1.,.41)+Y*.022)
		rolled.append(p*Vector3(.967,1.,.967)-Y*.017)
	rows.push_front(rolled)
	rows.push_front(underside)
	_loft(rows,STONE)
	if tier==0:
		pivot=PALE
		for i in count:_stem(hem[i],hem[(i+1)%count],.012)

func _hooded(signum:float)->void:
	# Carve the outside up over the bent head, curl the lip back inside
	# and close the cavity in shadow. Stations are Z, Y, width, depth.
	var count:=44 if tier==0 else 24
	var rows:=[]
	for c:Vector4 in [Vector4(-.302,2.296,.111,.127),Vector4(-.233,2.354,.282,.331),
		Vector4(-.046,2.391,.383,.448),Vector4(.148,2.408,.349,.449),
		Vector4(.369,2.403,.306,.427),Vector4(.49,2.397,.28,.378),
		Vector4(.514,2.397,.254,.357),Vector4(.478,2.394,.223,.336),
		Vector4(.365,2.393,.212,.302),Vector4(.192,2.39,.18,.261)]:
		var row:=PackedVector3Array()
		for i in count:
			var a:=TAU*i/count
			var tuck:=.013*cos(a*7.+.6*c.x)
			row.append(Vector3((c.z+tuck)*sin(a)-signum*.043, c.y-(c.w+tuck)*cos(a),
					c.x-.082*cos(a)+.023*sin(3.*a)+signum*.056*sin(a)))
		rows.append(row)
	_loft(rows,ROBE)
	if tier==0:
		pivot=PALE
		var rim:PackedVector3Array=rows[6]
		for i in count:_stem(rim[i],rim[(i+1)%count],.012)
	pivot=RECESS
	ball(Vector3(-signum*.047,2.374,.262),Vector3(.197,.327,.161),16,12,Basis(X,.38))
	pivot=LINING
	# The eyes are covered by the cowl. The profile continues under the
	# nose into the hands rather than exposing an uncarved face.
	var chin:=Vector3(-signum*.047,2.352,.362)
	ball(chin,Vector3(.136,.184,.098),18,12,Basis(X,.217))
	rod(chin+Y*.105+Z*.066,chin+Z*.109-Y*.025,.021,.038,9)
	for s:float in BOTH:
		var brow:=chin+Y*.088+Z*.072
		rod(brow,brow+X*s*.096-Y*.018,.026,.016,9)
		rod(brow-Y*.042,brow-Y*.053+X*s*.083,.012,.009,8)
	for s:float in BOTH:
		# A return in the carved sleeve runs from the shoulder around
		# the elbow up to the cuff. Gravity draws its outer folds down.
		var shoulder:=Vector3(.296*s,2.247,.012)
		var back:=Vector3(.673*s,1.575+.062*s*signum,.004)
		var bend:=Vector3(.365*s,1.277+.086*s*signum,.695)
		var wrist:=Vector3(.096*s-signum*.037,2.116,.548)
		var axis:=Vector3.ZERO
		var sleeve:=[]
		var steps:=32 if tier==0 else 17
		var cuts:=32 if tier==0 else 16
		for j in steps+1:
			var row:=PackedVector3Array()
			var u:=float(j)/steps
			var p:=shoulder.bezier_interpolate(back,bend,wrist,u)
			axis=shoulder.bezier_derivative(back,bend,wrist,u).normalized()
			var radial:=(X-axis*axis.x).normalized()
			var sweep:=radial.cross(axis)
			var loose:=sin(PI*u)
			var cuff:=1.-smoothstep(.83,1.,u)
			for i in cuts:
				var a:=i*TAU/cuts
				var r:=.203-.094*u+.032*loose
				r+=cuff*(.021*sin(a*6.+u*4.)+.014*sin(30.*u+3.38*cos(a)))
				r*=.51+.49*smoothstep(.0,.19,u)
				var d:=radial*sin(a)+sweep*cos(a)
				var fall:=maxf(-d.y,0.)*loose*(.058+.032*cos(6.*a))
				row.append(p+r*d-Y*fall)
			sleeve.append(row)
		_loft(sleeve,ROBE)
		ring(wrist-axis*.037,axis,.109,.019,17,6)
		ring(wrist-axis*.078,axis,.117,.009,17,5)
		rod(wrist-axis*.061,wrist,.107,.117,12)
		var palm:=wrist+Vector3(-s*.043,.077,.012)
		ball(palm,Vector3(.048,.098,.079),13,8,Basis(Z,s*.322))
		if tier==0:
			var thumb:=palm+Z*.056
			rod(thumb-Y*.047,thumb+Y*.068-X*s*.022,.036,.023,9)
			for j in 4:
				var knuckle:=palm+Vector3(-s*.009,.061,.051-.034*j)
				var tip:=knuckle+Vector3(-s*.024,.094+.013*j,-.043)
				var joint:=knuckle.lerp(tip,.57)+Z*.009
				rod(knuckle,joint,.023,.019,9)
				rod(joint,tip,.019,.015,9)
				ball(tip,Vector3.ONE*.015,7,4)
		else:ball(palm+Y*.09,Vector3(.04,.091,.065),9,6)

# A pointed blind or pierced opening in the plane facing +Z.
func _lancet(base:Vector3,w:float,h:float,r:float)->void:
	for s:float in BOTH:
		var last:=base+X*w*s
		_stem(last,last+Y*h,r)
		last+=Y*h
		for j in range(1,9):
			var angle:=j*PI/24.
			var q:=base+Y*h+Vector3(s*(2.*cos(angle)-1.)*w,2.*sin(angle)*w,0)
			_stem(last,q,r)
			last=q

func _flower(p:Vector3,r:float)->void:
	ring(p,Z,r,.021,16,5)
	if tier==0:
		for j in 4:
			ring(p+X.rotated(Z,j*PI/2.)*r*.432,Z,r*.442,.014,10,4)

# Single projecting bay of the carved gallery. The folds have seven
# vertical stations since these figures are above the entrance heads.
func _gallery(s:float)->ArrayMesh:
	pivot=STONE
	box(Y*1.46+Z*.107,Vector3(1.195,2.927,.31))
	pivot=RECESS
	box(Y*1.005+Z*.267,Vector3(1.06,1.817,.031))
	for side:float in BOTH:
		var centre:=Y*1.912+Z*.2825
		var prev:=centre+X*side*.53
		for j in range(1,7):
			var a:=j*PI/18.
			var p:=centre+Vector3(.53*side*(2.*cos(a)-1.),.956*sin(a),0.)
			Gothic._tri(self,centre,prev,p,Z)
			Gothic._face(self,prev,p,p+Z*.529,prev+Z*.529,Vector3(-side,-1.,0.))
			prev=p
	pivot=PALE
	box(Y*.057+Z*.423,Vector3(1.201,.197,.981))
	box(Y*2.877+Z*.468,Vector3(1.201,.196,1.074))
	box(Y*2.669+Z*.439,Vector3(1.194,.248,.844))
	var arch:=Y*.116+Z*.821
	_lancet(arch,.529,1.751,.074)
	if tier==0:
		_lancet(arch-Z*.138,.477,1.731,.062)
	for side:float in BOTH:
		var q:=arch+X*.526*side
		pivot=STONE
		rod(q+Y*1.598,q+Y*1.78,.093,.163,7)
		rod(q,q+Y*.184,.157,.086,7)
		pivot=PALE
		rod(q+Y*1.78,q+Y*1.835,.166,.153,7)
		if tier==0:
			_flower(q+Y*2.295+Z*.032,.121)
			_stem(q+Y*1.836,q+Y*2.167,.04)
	if s==0.:return finish()
	var p:=Vector3(0.,.173,.666)
	pivot=STONE
	rod(p-Y*.057,p+Y*.136,.395,.35,8)
	var rows:=[]
	var steps:=24 if tier==0 else 12
	for cut:Vector3 in [Vector3(.119,.314,.241),Vector3(.165,.304,.221),
			Vector3(.517,.235,.206),Vector3(.987,.207,.183),
			Vector3(1.283,.268,.184),Vector3(1.457,.285,.172),Vector3(1.574,.112,.109)]:
		var row:=PackedVector3Array()
		for j in steps:
			var a:=j*TAU/steps
			var fold:=.047*cos(7.*a+s*cut.x*1.393)
			row.append(p+Vector3((cut.y+fold)*sin(a)+s*.056*sin(3.48*cut.x),
				cut.x,(cut.z+fold)*cos(a)+.036*cos(cut.x*6.)))
		rows.append(row)
	_loft(rows,ROBE)
	pivot=PALE
	var head:=p+Y*1.727-X*.064*s
	ball(head,Vector3(.193,.243,.199),10,6)
	var face:=head+Z*.17-Y*.025
	ball(face,Vector3(.122,.153,.116),9,5)
	if s>0.:
		turned(head,[Vector2(.179,.101),Vector2(.198,.146),Vector2(.168,.231),
			Vector2(.058,.407)],8)
	else:
		ball(head-Z*.067,Vector3(.219,.307,.252),9,6)
	if tier==0:
		rod(face+Z*.104+Y*.028,face+Z*.14-Y*.043,.019,.027,6)
		for side:float in BOTH:
			rod(face+Y*.029+Z*.104,face+Y*.014+Z*.084+X*.09*side,.027,.023,6)
		rod(face-Y*.082+Z*.04,face-Y*.243+Z*.079,.091,.014,7)
		if s>0.:
			pivot=STONE
			var book:=p+Y*1.217+Z*.241
			for side:float in BOTH:
				bevel(book+X*.091*side,Vector3(.195,.274,.097),Basis(Y,.351*side),.022)
		else:
			var staff:=p+Z*.287-X*.118
			rod(staff+Y*.176,staff+Y*1.508,.039,.037,7)
			ring(staff+Y*1.56,Z,.068,.023,10,5)
			rod(staff+Y*1.55,staff+Y*1.703,.025,.023,6)
	for side:float in BOTH:
		var elbow:=p+X*side*.231+Y*(.936+.061*s*side)
		var wrist:=p+Y*(1.163+.146*s*side)+Z*.287+X*.106*side
		if s<0:wrist.x=p.x-.118
		pivot=ROBE
		rod(p+X*.167*side+Y*1.443,elbow,.131,.132,7)
		rod(elbow,wrist,.144,.067,7)
		pivot=PALE
		ball(wrist,Vector3(.052,.09,.055),6,4)
	return finish()

static func gallery(b:Batch,p:Vector3,turn:Basis,lod:int,span:float,count:int)->void:
	if lod>1:return
	var pitch:=span/count
	var order:=[1,-1,1,0,-1,1]
	for j in count:
		var s:int=order[(-1-j%6) if p.x>0. else j%6]
		var name:="minster_gallery_%d_%d"%[s,lod]
		if not b.palette.meshes.has(name):
			var cutter:=new()
			cutter.tier=lod
			b.palette.meshes[name]=cutter._gallery(s)
		var foot:=p+turn.x*(j-(count-1)*.5)*pitch
		b.part(name,foot,Vector3(pitch/1.2,1.,1.),Color.WHITE,"effigy",turn)

func _shrine(s:float)->ArrayMesh:
	pivot=STONE
	# Bracket runs into the masonry. A dark recess makes the folds legible.
	bevel(Vector3(0,1.389,-.354),Vector3(1.083,3.548,.352),Basis.IDENTITY,.086)
	pivot=RECESS
	box(Vector3(0,1.476,-.173),Vector3(.924,3.019,.031))
	pivot=PALE
	turned(Vector3.ZERO,[Vector2(.126,-.904),Vector2(.242,-.768),Vector2(.226,-.695),
		Vector2(.468,-.436),Vector2(.58,-.361),Vector2(.612,-.261),Vector2(.584,-.216),
		Vector2(.688,-.168),Vector2(.688,-.083),Vector2(.557,.008)],8)
	rod(-Y*.052,Y*.015,.556,.53,8)
	for j in 9:
		var d:=Z.rotated(Y,(j-4)*PI*.126)
		rod(d*.26-Y*.702,d*.563-Y*.361,.045,.093,7)
		rod(d*.482-Y*.492,d*.566-Y*.388,.104,.021,7)
	_mantle(s)
	_hooded(s)
	pivot=STONE
	rod(Y*3.85,Y*4.741,.622,.041,8)
	turned(Y*3.861,[Vector2(.59,-.074),Vector2(.728,-.023),Vector2(.745,.108),Vector2(.603,.187)],8)
	for j in range(-2,3):
		at=Transform3D(Basis(Y,j*PI*.25),Vector3.ZERO)
		pivot=PALE
		var post:=Vector3(-.278,2.986,.674)
		_lancet(Y*2.921+Z*.673,.276,.097,.041)
		_lancet(Y*3.131+Z*.674,.275,.093,.036)
		_flower(Y*3.411+Z*.688,.106)
		rod(post,post+Y*1.045,.072,.047,8)
		rod(post+Y*.922,post+Y*1.699,.116,.007,7)
		rod(post-Y*.096,post+Y*.139,.018,.079,7)
		for k in 4:
			var q:=post+Y*(1.087+k*.137)
			rod(q,q+Y*.069+Z*.124,.061,.024,5)
		_stem(post+Y*.886,Y*4.731,.049)
		# The ribs converge on a boss below the central spine.
		_stem(post+Y*.25,Y*3.645,.047)
		_stem(post+Y*.306,Y*3.534+Z*.317,.031)
	at=Transform3D.IDENTITY
	rod(Y*3.477,Y*3.914,.127,.197,8)
	rod(Y*3.477,Y*3.647,.049,.184,8)
	rod(Y*4.565,Y*5.178,.119,.009,7)
	return finish()

func _cap()->ArrayMesh:
	# Three blind cusped openings continue around every side of a pier.
	for j in 4:
		at=Transform3D(Basis(Y,j*PI*.5),Vector3.ZERO)
		pivot=STONE
		for s:float in BOTH:
			var q:=Vector3(s*.489,.93,.558)
			rod(q,q+Y*2.261,.064,.059,8)
			rod(q,q+Y*.23,.107,.076,8)
			rod(q+Y*2.136,q+Y*2.269,.071,.122,8)
			_lancet(Vector3(s*.184,.94,.58),.179,1.369,.031)
		pivot=PALE
		_lancet(Vector3(0,.94,.586),.367,1.418,.047)
		_flower(Vector3(0,2.626,.61),.15)
		_flower(Vector3(0,3.385,.606),.197)
		pivot=STONE
		Gothic._tri(self,Vector3(-.607,3.171,.575),Vector3(.607,3.171,.575),Vector3(0,3.865,.575),Z)
		pivot=PALE
		for s:float in BOTH:
			var begin:=Vector3(s*.613,3.207,.602)
			var end:=Vector3(0.,3.859,.602)
			rod(begin,end,.081,.074,7)
			for k in 5:
				var q:=begin.lerp(end,(k+.37)/5.)
				rod(q,q+Vector3(s*.079,.111,0),.059,.02,6)
		rod(Vector3(0,3.701,.592),Vector3(0,4.077,.592),.074,.015,6)
	at=Transform3D.IDENTITY
	rod(Y*3.526,Y*3.962,.811,.353,8)
	return finish()

static func place_stone(b:Batch,p:Vector3,turn:Basis,lod:int,s:float=0.)->void:
	var key:="vigil_%d_%d"%[int(s),lod]
	if not b.palette.has("effigy"):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("minster_vigil.gdshader")
		for donor in ["ashlar","ashlar_n","grime","silt","freestone","worn_n"]:
			mat.set_shader_parameter(donor,b.palette.abbey.get_shader_parameter(donor))
		b.palette.effigy=mat
	if not b.palette.meshes.has(key):
		var cutter:=new()
		cutter.tier=lod
		b.palette.meshes[key]=cutter._cap() if s==0. else cutter._shrine(s)
	b.part(key,p,Vector3.ONE,Color.WHITE,"effigy",turn)
