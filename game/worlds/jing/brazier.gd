extends RefCounted
## A three-footed cast fire vessel. R and G carry burnish and local exposure.
## The body, moulded ornament, legs and handles share one opaque surface.
const Forge=preload("res://scripts/relay_forge.gd")
const MOULD=preload("materials/bronze_relief.res")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const RINGS:=192
var f:Forge

func metal(wear:=.27,exposure:=.83,kind:=26):
	f.paint(Color(wear,exposure,.21),.48,.68,0.,kind)

func build(target:Forge):
	f=target
	# Ground stone, recessed seat and raised ring. Broad enough to actually
	# carry the feet, leaving the space beneath the belly open.
	metal(.0,.89,28)
	f.turned(Vector3.ZERO,[Vector2(.72,-.03),Vector2(.756,.006),Vector2(.747,.051),
		Vector2(.73,.068),Vector2(.71,.072),Vector2(.707,.088),Vector2(.681,.106),
		Vector2(.05,.106)],48)
	f.rod(U*.086,U*.105,.24,.24,24)
	_body()
	metal(.05,.31)
	f.rod(U*.367,U*.379,.035,.035,24)
	for i in 3:_leg(float(i)*TAU/3.)
	for s:float in [-1.,1.]:_ear(s)
	# Raised divisions coincide with parting lines of the mould.
	for i in 6:
		var b:=Basis(U,i*TAU/6.)
		_flange(b)
		# Domed eyes are real undercut bosses set into each relief.
		for s:float in [-1.,1.]:
			var turn:=b*Basis(U,s*TAU/6.*61.5/512.)
			var eye:=turn.z*(_radius(.755)+.007)+U*.755
			metal(.65,.86)
			f.ring(eye,turn.z,.025,.004,16,6)
			metal(.42,.74)
			f.ball(eye,Vector3(.019,.017,.012),14,7,turn)
			metal(.73,.91)
			f.ball(eye+turn.z*.011,Vector3(.009,.009,.004),10,5,turn)
	# Small fasteners seat the sprung edge of the liner, inside the mouth.
	for i in 24:
		var b:=Basis(U,TAU*(i+.5)/24.)
		metal(.52,.76)
		f.ball(b.z*.568+U*1.154,Vector3(.011,.005,.011),8,4,b)
	_fuel()
	f=null

func _fuel():
	# The ash bed and burnt split logs obscure the flame naturally from above.
	var rng:=RandomNumberGenerator.new()
	rng.seed=72391
	f.paint(Color("3c1811"),.93,.0,1.,19)
	f.rod(U*1.01,U*1.095,.499,.527,48)
	for i in 164:
		var t:=Basis(U,i*2.39996)
		var r:=sqrt(float(i)/164.)*.479
		var at:=t.z*r+U*(1.103+rng.randf_range(-.014,.023))
		var w:=rng.randf_range(.031,.069)
		var turn:=t*Basis(X,rng.randf_range(-.65,.71))*Basis(Z,rng.randf_range(-.76,.76))
		f.paint(Color("342925"),.93,.0,rng.randf_range(.055,.92),18)
		f.ball(at,Vector3(w,w*rng.randf_range(.43,.85),w*.84),6,4,turn)
	for i in 7:
		var t:=Basis(U,i*2.4)*Basis(X,rng.randf_range(.035,.23))
		var centre:=t.z*.225+t.x*rng.randf_range(-.092,.092)+U*(1.163+.031*sin(4.*i))
		var radius:=rng.randf_range(.044,.066)
		var half:=rng.randf_range(.157,.215)
		f.paint(Color("2b1b17"),.91,0.,.61,18)
		f.rod(centre-t.z*half,centre+t.z*half,radius,radius*.83,10)
		for j in 10:
			var b:=t*Basis(Z,float(j)*TAU/10.)
			var start:=-half*rng.randf_range(.85,1.07)
			while start<half-.021:
				var l:=minf(rng.randf_range(.037,.138),half-start)
				var offset:=start+.5*l
				var tilt:=b*Basis(X,rng.randf_range(-.088,.092))
				f.paint(Color("302623"),.94,0.,rng.randf_range(.015,.23),18)
				var centreline:=centre+b.y*(radius*(.92-.08*offset/half))+b.z*offset
				f.bevel(centreline,Vector3(radius*rng.randf_range(.51,.65),rng.randf_range(.012,.021),l),tilt,.005)
				start+=l+rng.randf_range(.001,.007)

func _radius(y:float)->float:
	var d:=y-.781
	return .681-1.44*d*d-.61*d*d*d

func _body():
	# radius, height, burnish, exposure. Closely spaced profile points form
	# small light-catching arrises and the dark channels between them.
	var rows:=[
		Vector4(.008,.368,.11,.32),Vector4(.26,.376,.09,.36),
		Vector4(.436,.408,.17,.39),Vector4(.538,.458,.19,.55),
		Vector4(.588,.504,.15,.65),Vector4(.612,.545,.13,.7),
		Vector4(.624,.564,.23,.76),Vector4(.644,.569,.47,.87),
		Vector4(.652,.577,.57,.89),Vector4(.65,.59,.34,.73),
		Vector4(.633,.596,.11,.39),Vector4(.635,.602,.15,.54),
		Vector4(.647,.606,.48,.83),Vector4(.646,.611,.4,.83)]
	var start:=rows.size()
	for j in 27:
		var y:=.612+j*.292/26.
		rows.append(Vector4(_radius(y),y,.26,.92))
	var end:=rows.size()-1
	rows.append_array([Vector4(.668,.906,.52,.92),Vector4(.67,.912,.5,.83),
		Vector4(.658,.919,.18,.55),Vector4(.65,.924,.12,.38),
		Vector4(.651,.93,.15,.58),Vector4(.662,.935,.46,.9),
		Vector4(.66,.946,.52,.93),Vector4(.634,.958,.24,.78),
		Vector4(.588,.976,.17,.65),Vector4(.551,1.011,.14,.49),
		Vector4(.55,1.041,.16,.59),Vector4(.565,1.046,.54,.87),
		Vector4(.565,1.054,.61,.88),Vector4(.552,1.06,.22,.58),
		Vector4(.556,1.081,.21,.55),Vector4(.583,1.099,.19,.46),
		Vector4(.609,1.105,.31,.69),Vector4(.616,1.112,.48,.93),
		Vector4(.619,1.133,.52,.88),Vector4(.617,1.145,.66,.98),
		Vector4(.604,1.154,.62,.99),Vector4(.576,1.157,.55,.94),
		Vector4(.558,1.154,.31,.91),Vector4(.543,1.15,.23,.81),
		Vector4(.536,1.142,.16,.62),Vector4(.522,1.073,.08,.43),
		Vector4(.512,1.048,.1,.37)])
	var k:=f._pos.size()
	var ridge:=Image.create_from_data(64,32,false,Image.FORMAT_RGBA8,
			MOULD.get_data().slice(MOULD.get_mipmap_offset(4),MOULD.get_mipmap_offset(5)))
	for i in rows.size():
		var p:Vector4=rows[i]
		var face:=i>=start and i<=end
		metal(p.z,p.w,27 if face else 26)
		for j in RINGS+1:
			var a:=TAU*j/RINGS
			var phase:=a*6./TAU+.5
			var v:=clampf(1.-float(i-start)/(end-start),0.,1.)
			var r:=p.x
			if face:
				r+=ridge.get_pixel(int(fract_pos(phase)*ridge.get_width()),int(v*(ridge.get_height()-1))).a*.0135
			# Slightly uneven shrinkage across the seams, shared on both sides.
			r+=.0021*sin(5.*a+1.8*p.y)+.0015*cos(13.*a+3.*p.y)+.00065*sin(37.*a+4.*p.y)
			var y:=p.y+.0016*sin(4.*a+.43*p.y)+.00063*cos(21.*a)
			var n:=Vector3(sin(a),0,cos(a))
			f._v(r*n+y*U,n,Vector2(.66*a,y),Vector2(phase,v))
	for i in rows.size():
		for j in RINGS+1:
			var index:=k+i*(RINGS+1)+j
			var across:=f._pos[k+i*(RINGS+1)+(j+1)%RINGS]-f._pos[k+i*(RINGS+1)+(j+RINGS-1)%RINGS]
			var up:=f._pos[k+mini(i+1,rows.size()-1)*(RINGS+1)+j]-f._pos[k+maxi(0,i-1)*(RINGS+1)+j]
			f._nor[index]=across.cross(up).normalized()
			if i<rows.size()-1 and j<RINGS:
				var u:=index+RINGS+1
				f._idx.append_array(PackedInt32Array([index,u,index+1,index+1,u,u+1]))

func fract_pos(t:float)->float:return t-floorf(t)

func _flange(b:Basis):
	# A continuous flange with notches in its leading edge. The root
	# never separates from the mould when seen from a grazing angle.
	var k:=f._pos.size()
	const SECTION:=[Vector2(-1.,0.),Vector2(-1.,.18),Vector2(-.82,.26),
		Vector2(-.57,.36),Vector2(-.51,.91),Vector2(-.42,.99),Vector2(-.30,1.),
		Vector2(.30,1.),Vector2(.42,.99),Vector2(.51,.91),Vector2(.57,.36),
		Vector2(.82,.26),Vector2(1.,.18),Vector2(1.,0.)]
	var rows:=[Vector2(.611,.002),Vector2(.616,.016)]
	for j in 5:
		var y:=.619+j*.056
		var rise:=.042+.006*sin(j*2.43)
		rows.append_array([Vector2(y,.023),Vector2(y+.004,.024),Vector2(y+.007,rise-.003),
			Vector2(y+.01,rise),Vector2(y+.043,rise+.002),Vector2(y+.047,rise),
			Vector2(y+.051,.025)])
	rows.append_array([Vector2(.9,.02),Vector2(.905,.004)])
	var step:int=SECTION.size()
	for i in rows.size():
		var p:Vector2=rows[i]
		var y:=p.x
		for j in step:
			var v:Vector2=SECTION[j]
			var tip:=v.y
			metal(.24+.32*tip,.48+.44*tip)
			var at:=U*y+b.z*(_radius(y)-.003+tip*p.y)+b.x*(.028*v.x)
			f._v(at,b.z,Vector2(.028*v.x,y),Vector2.ZERO)
			if i<rows.size()-1 and j<step-1:
				var h:=k+i*step+j
				f._idx.append_array(PackedInt32Array([h,h+step,h+1,h+1,h+step,h+step+1]))
	for i in rows.size():
		for j in step:
			var h:=k+i*step+j
			var tangent:=f._pos[h+int(j<step-1)]-f._pos[h-int(j>0)]
			var up:=f._pos[h+step*int(i<rows.size()-1)]-f._pos[h-step*int(i>0)]
			f._nor[h]=tangent.cross(up).normalized()

func _leg(a:float):
	var b:=Basis(U,a)
	var foot:=b.z*.504+U*.104
	var turn:=b*Basis(X,-.18)
	metal(.24,.7)
	f.turned(foot,[Vector2(.096,0.),Vector2(.107,.01),Vector2(.112,.028),
		Vector2(.107,.044),Vector2(.098,.055),Vector2(.086,.067),Vector2(.078,.089),
		Vector2(.077,.126),Vector2(.086,.211),Vector2(.108,.265),Vector2(.138,.301),
		Vector2(.15,.345),Vector2(.152,.389),Vector2(.13,.435)],32,turn)
	# Hoof and stepped shoulder disappear into the heavy lower wall.
	metal(.19,.56)
	f.ball(b.z*.51+U*.143,Vector3(.112,.046,.131),20,8,b)
	metal(.51,.82)
	for j:float in [-1.,0.,1.]:
		var tip:=foot+b.z*.08+b.x*.048*j
		f.ball(tip+U*.038,Vector3(.031,.029,.062),12,5,b)
	for y:float in [.067,.219,.239,.302]:
		var r:=.085 if y<.07 else (.09 if y<.22 else (.098 if y<.26 else .136))
		f.ring(foot+turn.y*y,turn.y,r,.007,26,6)
	for j in 10:
		var t:=turn*Basis(U,j*TAU/10.)
		metal(.29,.6)
		f.rod(foot+t.y*.076+t.z*.077,foot+t.y*.214+t.z*.086,.006,.009,7)
	metal(.28,.8)
	f.ball(b.z*.507+U*.478,Vector3(.158,.126,.105),24,10,b)
	for s:float in [-1.,1.]:
		var axis:=b*Basis(Z,s*.48)
		metal(.53,.77)
		f.ball(b.z*.588+b.x*.066*s+U*.489,Vector3(.072,.018,.026),15,6,axis)
		f.ring(b.z*.599+b.x*.05*s+U*.456,b.z,.021,.006,16,6)
	metal(.43,.78)
	f.ball(b.z*.606+U*.45,Vector3(.026,.057,.031),13,7,b)

func _ear(side:float):
	# Upright openwork handle, with cast fillets, a recessed outer rib and
	# skirted feet. Sweep along a rounded square arch, open at the bottom.
	var b:=Basis(U,side*PI*.5)
	var frame:=b*Basis(X,.194)
	var base:=b.z*.553+U*1.10
	var arch:=PackedVector2Array([Vector2(-.123,0.),Vector2(-.123,.16),Vector2(-.123,.255)])
	for j in 9:
		var a:=PI-float(j)*PI/16.
		arch.append(Vector2(-.072+.051*cos(a),.265+.051*sin(a)))
	for j in 9:
		var a:=PI*.5-j*PI/16.
		arch.append(Vector2(.072+.051*cos(a),.265+.051*sin(a)))
	arch.append_array(PackedVector2Array([Vector2(.123,.255),Vector2(.123,.16),Vector2(.123,0.)]))
	var k:=f._pos.size()
	const SIDES:=20
	for i in arch.size():
		var p:=arch[i]
		var along:=(arch[mini(i+1,arch.size()-1)]-arch[maxi(i-1,0)]).normalized()
		var left:=-frame.x*along.y+frame.y*along.x
		for j in SIDES+1:
			var v:=TAU*j/SIDES
			var c:=cos(v)
			var s:=sin(v)
			var n:=(left*signf(c)*pow(absf(c),1.56)+frame.z*signf(s)*pow(absf(s),1.56)).normalized()
			var offset:=left*signf(c)*pow(absf(c),.48)*.037+frame.z*signf(s)*pow(absf(s),.48)*.042
			metal(.24+.35*absf(c),.87)
			f._v(base+p.x*frame.x+p.y*frame.y+offset,n,Vector2(v*.04,i*.042),Vector2.ZERO)
			if i<arch.size()-1 and j<SIDES:
				var h:=k+i*(SIDES+1)+j
				var q:=h+SIDES+1
				f._idx.append_array(PackedInt32Array([h,q,h+1,h+1,q,q+1]))
	for s:float in [-1.,1.]:
		var anchor:=base+frame.x*.123*s
		metal(.36,.69)
		f.bevel(anchor+U*.035,Vector3(.109,.129,.139),frame,.023)
		metal(.67,.82)
		for y:float in [.102,.12,.227]:
			f.bevel(anchor+frame.y*y,Vector3(.086,.012,.1),frame,.004)
		f.rod(anchor+frame.z*.065+frame.y*.039,anchor+frame.z*.077+frame.y*.039,.024,.019,12)
	for sign_z:float in [-1.,1.]:
		for edge:float in [-1.,1.]:
			var last:=Vector3.ZERO
			metal(.62,.96)
			for i in range(1,arch.size()-1):
				var p:=arch[i]
				var d:=(arch[i+1]-arch[i-1]).normalized()
				var at:=base+(p.x-d.y*.019*edge)*frame.x+(p.y+d.x*.019*edge)*frame.y+frame.z*sign_z*.041
				if i>1:f.rod(last,at,.004,.004,6,false)
				last=at
