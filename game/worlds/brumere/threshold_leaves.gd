extends "minster_lights.gd"
## Two-sided joinery, hinged at x=0. Flip the second leaf's winding once,
## keeping both moving bodies right-handed. Shared meshes carry their own
## reduced index lists for the other side of the square.
const PULL:=11
const EDGE:=12
const BOLT:=13
const RAIL:=14
const RECESS:=15
const HEELS:=[.807,3.962]

static func make(b:Batch,w:float,h:float,depth:float,side:float,grand:bool)->MeshInstance3D:
	if not b.palette.has("threshold_finish"):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("threshold.gdshader")
		for k in ["wood","wood_n","sawn","scraped","oxide_n","scratches","deposits","flaking","flaking_n","wood_r"]:
			mat.set_shader_parameter(k,b.palette.surface.get_shader_parameter(k))
		b.palette.threshold_finish=mat
	var key:="carved_%d_%d_%d_%d_%d"%[roundi(w*1000.),roundi(h*1000.),roundi(depth*1000.),int(grand),int(side)]
	if not b.palette.meshes.has(key):
		b.palette.meshes[key]=new()._carve(w,h,depth,side,grand)
	var panel:=MeshInstance3D.new()
	panel.mesh=b.palette.meshes[key]
	panel.material_override=b.palette.threshold_finish
	panel.set_instance_shader_parameter("scale_key",Vector4(w,h,depth,float(b.district_key&65535)/65536.))
	return panel

# Fixed pintle straps are bedded into the returns. The eyes of the
# moving leaves rotate between the two stationary cheeks of each strap.
static func sockets(b:Batch,w:float,h:float,d:float)->MeshInstance3D:
	var key:="heel_straps_%d"%roundi(w*1000.)
	if not b.palette.meshes.has(key):b.palette.meshes[key]=new()._seats(w)
	var sockets:=MeshInstance3D.new()
	sockets.mesh=b.palette.meshes[key]
	sockets.material_override=b.palette.threshold_finish
	sockets.position.z=-d*.5
	sockets.set_instance_shader_parameter("scale_key",Vector4(w,h,d,.18))
	return sockets

func _seats(w:float)->ArrayMesh:
	for y:float in HEELS:
		for s:float in BOTH:
			var heel:=Vector3(s*w,y,0.)
			var n:=-s*X
			pivot=Vector2(IRON,0.)
			bevel(heel-Z*.283,Vector3(.059,.484,.54),Basis.IDENTITY,.012)
			bevel(heel-Z*.672,Vector3(.046,.171,.339),Basis.IDENTITY,.009)
			bevel(heel-Z*.843,Vector3(.054,.179,.179),Basis(X,PI*.25),.009)
			for t:float in BOTH:
				var strap:=heel+Y*t*.142
				bevel(strap-Z*.214,Vector3(.095,.066,.407),Basis.IDENTITY,.012)
				rod(strap-Y*.037,strap+Y*.037,.079,.079,14)
				for z:float in [.17,.378]:
					_pin(strap-Z*z+n*.043,n,.027)
				pivot=Vector2(IRON,0.)
			_pin(heel-Z*.84+n*.022,n,.038)
	return Mason._seal(self)

func _carve(w:float,h:float,d:float,side:float,grand:bool)->ArrayMesh:
	var f:=1. if grand else .49
	var rails:=HEELS if grand else [.498,h-.423]
	var lip:=.103*f
	var kick:=.376*f
	var boards:=12 if grand else 6
	var panel_count:=5 if grand else 3
	var bay:=(w-.21*f)/panel_count
	var centre:=Vector3(w*.5,h*.5,d*.5)
	pivot=Vector2(OAK,0.)
	bevel(centre,Vector3(w-.004,h-.024,d-.051*f),Basis.IDENTITY,.011*f)
	# Face boards are mortised between rising stiles. Their grain and
	# edge breaks continue over both sides and around the free return.
	for i in boards:
		var span:=(w-.026*f)/boards
		pivot=Vector2(OAK,i+.5)
		var offset:=sin(7.159*i+2.*side)*.00154*f
		bevel(Vector3(.013*f+(i+.5)*span,h*.5,d*.5+offset),Vector3(span-.0026*f,h-.022,d),Basis.IDENTITY,.007*f)
	for t:float in BOTH:
		var face:=Z*t
		var field:=Z*(d*.5+t*d*.5)
		pivot=Vector2(RAISED,1.)
		for x:float in [lip*.55,w-lip*.55]:
			bevel(field+X*x+Y*(h*.5)+face*.012*f,Vector3(lip-.011*f,h-.022,.07*f),Basis.IDENTITY,.011*f)
		pivot=Vector2(RAIL,t)
		for y:float in [.102*f,h-.088*f]:
			bevel(field+X*(w*.5)+Y*y+face*.019*f,Vector3(w-2.*lip,.153*f,.056*f),Basis.IDENTITY,.011*f)
		pivot=Vector2(BRASS,.1)
		if t>0. or not grand:
			bevel(field+Vector3(w*.5,.027+kick*.5,t*.042*f),Vector3(w-.178*f,kick,.025*f),Basis.IDENTITY,.005*f)
		for y:float in rails:
			pivot=Vector2(IRON,0.)
			var gauge:=.157 if t<0. and grand else .118
			bevel(field+Vector3(w*.461,y,t*.051*f),Vector3(w*.866,gauge*f,.048*f),Basis.IDENTITY,.009*f)
		var level:=(1.861 if t<0. else 1.61) if grand else 1.222
		_handle(field+X*(w-.69*f)+Y*level,t,f)
	# Layered oak on the free edge. The two riveted angle irons run
	# along the faces while the dark inner tongue remains visible.
	for t:float in BOTH:
		pivot=Vector2(RAISED,t+6.)
		bevel(centre+Vector3(.5*w-.013*f,0.,t*d*.325),Vector3(.021*f,h-.038,d*.305),Basis.IDENTITY,.004*f)
		pivot=Vector2(IRON,0.)
		bevel(centre+Vector3(.5*w-.011*f,0.,t*(d*.5+.018*f)),Vector3(.02*f,h-.043,.063*f),Basis.IDENTITY,.003*f)
	if grand:
		pivot=Vector2(RAIL,.47)
		bevel(Vector3(w*.5,2.47,-.021),Vector3(w-.191,.208,.067),Basis.IDENTITY,.013)
		var bottom:=Vector3(w-.243,rails[0]+.061,-.062)
		var top:=Vector3(.19,rails[1]-.061,-.062)
		var v:=top-bottom
		pivot=Vector2(IRON,.71)
		bevel((bottom+top)*.5,Vector3(.15,v.length()+.097,.042),Basis(Z,atan2(-v.x,v.y)),.008)
		for i in 9:
			var p:=bottom.lerp(top,(i+.5)/9.)
			_pin(p-Z*.018,-Z,.027)
	_deadbolt(w,f,side,grand)
	var far:=_idx.duplicate()
	# The raised mouldings cast narrow shadows to break up the oak field.
	for j in panel_count:
		var u:=X*(.105*f+(j+.5)*bay)
		for tier:Vector2 in [Vector2(kick+.044,rails[0]-.06*f),Vector2(rails[0]+.063*f,rails[1]-.064*f),
				Vector2(rails[1]+.061*f,h-.132*f)]:
			var rise:=minf(bay*.91,(tier.y-tier.x)*.76)
			_arch(u+Y*tier.x+Z*d,tier.y-tier.x-rise,2.*rise/bay,6,
				[Vector3(bay*.39,-.004,RAISED),Vector3(bay*.409,f*.016,RAISED),
				Vector3(bay*.45,f*.036,RAISED),Vector3(bay*.487,f*.017,RAISED),Vector3(bay*.496,-.004,RAISED)])
		# Blind lancets on the reverse. Negative projection and reversed
		# profile put the moulding's normals towards the congregation.
		var base:float=2.565 if grand else rails[0]+.063*f
		var height:float=rails[1]-.061*f-base
		var rise:=bay*.76
		_arch(u+Y*base,height-rise,2.*rise/bay,8,[
			Vector3(bay*.493,.004,RAISED),Vector3(bay*.47,-.034*f,RAISED),
			Vector3(bay*.43,-.047*f,RAISED),Vector3(bay*.397,-.021*f,RAISED),
			Vector3(bay*.363,-.028*f,RAISED),Vector3(bay*.34,.003*f,RAISED)])
		if grand:
			for x:float in BOTH:
				pivot=Vector2(RAISED,.71+j)
				bevel(u+Y*1.618+X*x*(bay*.5-.036)-Z*.011,Vector3(.058,1.53,.057),Basis.IDENTITY,.009)
			for y:float in [.926,2.318]:
				pivot=Vector2(RAIL,j)
				bevel(u+Y*y-Z*.013,Vector3(bay-.119,.072,.055),Basis.IDENTITY,.009)
	for y:float in rails:
		_hinge(Y*y,f)
	var mid:=_idx.duplicate()
	for t:float in BOTH:
		var face:=Z*t
		var field:=Z*(d*.5+t*d*.5)
		if t>0.:
			_garland(field+X*(w-.69*f)+Y*(1.61 if grand else 1.222)+face*.087*f,face,f)
		for y:float in rails:
			_strap(field+Y*y+face*.048*f,w,f,t,grand)
		pivot=Vector2(IRON,0.)
		var arris:=field+X*(w-.068*f)+face*.041*f
		bevel(arris+Y*(h*.5),Vector3(.069*f,h-.054,.014*f),Basis.IDENTITY,.003*f)
		pivot=Vector2(EDGE,.8)
		for j in (16 if grand else 9):
			var rivet:=arris+Y*(.181*f+j*(h-.362*f)/(15. if grand else 8.))
			rod(rivet,rivet+face*.024*f,.021*f,.013*f,6)
		if t<0. and grand:continue
		for j in (12 if grand else 6):
			for y:float in [.027+.051*f,.027+kick-.051*f]:
				var nail:=field+X*(.143*f+j*(w-.286*f)/(11. if grand else 5.))+Y*y+face*.054*f
				rod(nail,nail+face*.019*f,.018*f,.011*f,6)
	if side>0.:
		for i in _pos.size():
			_pos[i]*=Vector3(-1.,1.,1.)
			_nor[i]*=Vector3(-1.,1.,1.)
		for indices:PackedInt32Array in [far,mid,_idx]:
			for i in range(0,indices.size(),3):
				var swap:=indices[i+1]
				indices[i+1]=indices[i+2]
				indices[i+2]=swap
	return Mason._seal(self,{.012:mid,.037:far})

func _pin(p:Vector3,out:Vector3,r:float)->void:
	pivot=Vector2(IRON,0.)
	rod(p,p+out*r*.32,r*1.23,r*1.14,10)
	pivot=Vector2(EDGE,0.)
	rod(p+out*r*.28,p+out*r*.88,r,r*.71,8)
	rod(p+out*r*.88,p+out*r*.964,r*.71,r*.41,8)

func _hinge(p:Vector3,f:float)->void:
	pivot=Vector2(IRON,0.)
	# The eye is centred on the actual axis of rotation.
	bevel(p+Vector3(.067,0.,-.047)*f,Vector3(.154,.137,.065)*f,Basis.IDENTITY,.012*f)
	turned(p,[Vector2(.022,-.294),Vector2(.044,-.277),Vector2(.052,-.229),
		Vector2(.067,-.224),Vector2(.072,-.204),Vector2(.065,-.176),
		Vector2(.064,-.104),Vector2(.079,-.094),Vector2(.082,.094),
		Vector2(.067,.104),Vector2(.065,.177),Vector2(.077,.187),
		Vector2(.075,.216),Vector2(.05,.228),Vector2(.04,.242),
		Vector2(.051,.268),Vector2(.043,.299),Vector2(.008,.326)].map(
			func(v:Vector2)->Vector2:return v*f),14)
	pivot=Vector2(EDGE,.16)
	for s:float in BOTH:
		ring(p+Y*s*.103*f,Y,.068*f,.009*f,14,5)

func _deadbolt(w:float,f:float,side:float,grand:bool)->void:
	# A single sliding throw engages the opposite keeper. Only the
	# bolt, stop and thumbpiece share the translation in the shader.
	var axis:=Vector3(w,2.151 if grand else 1.501,-.125*f)
	var first:=side<0.
	var offsets:=[.668,.168] if first else [.083]
	for offset:float in offsets:
		var p:=axis-X*offset*f
		pivot=Vector2(IRON,0.)
		bevel(p+Z*.095*f,Vector3(.136,.286,.084)*f,Basis.IDENTITY,.011*f)
		pivot=Vector2(BRASS,0.)
		bevel(p+Z*.042*f,Vector3(.082,.104,.097)*f,Basis.IDENTITY,.006*f)
		ring(p,X,.045*f,.019*f,14,6)
		for s:float in BOTH:_pin(p+Y*(s*.101*f)+Z*.063*f,-Z,.016*f)
	if first:
		pivot=Vector2(BOLT,0.)
		rod(axis-X*.789*f,axis+X*.133*f,.032*f,-1.,14)
		rod(axis-X*.376*f,axis-X*.312*f,.044*f,-1.,12)
		var nub:=axis-X*.343*f
		rod(nub,nub-Z*.084*f,.022*f,-1.,10)
		turned(nub-Z*.082*f,[Vector2(.018,-.031),Vector2(.039,-.016),
			Vector2(.044,.008),Vector2(.039,.025),Vector2(.023,.039),
			Vector2(.011,.041)].map(func(v:Vector2)->Vector2:return v*f),12,Basis(X,-PI*.5))
		rod(nub-Z*.121*f,nub-Z*.125*f,.013*f,.008*f,10)
		rod(axis-X*.797*f,axis-X*.763*f,.047*f,-1.,12)
	# A brass rim lock with a dark escutcheon on one side, a keeper
	# on the other, both screwed through the meeting stiles.
	var plate:=Vector3(w,1.59 if grand else 1.077,-.068*f)
	var span:=.337 if first else .151
	plate.x-=(.024+span*.5)*f
	pivot=Vector2(IRON,0.)
	bevel(plate,Vector3(span,.362,.134)*f,Basis.IDENTITY,.016*f)
	pivot=Vector2(BRASS,.38)
	plate-=Z*.069*f
	bevel(plate,Vector3(span-.014,.353,.018)*f,Basis.IDENTITY,.003*f)
	for s:float in BOTH:
		for t:float in BOTH:
			_pin(plate+Vector3(s*(span*.5-.041),.139*t,-.007)*f,-Z,.014*f)
	if first:
		var centre:=plate+Y*.056*f
		pivot=Vector2(BRASS,0.)
		rod(centre,centre-Z*.043*f,.086*f,.071*f,17)
		rod(centre-Z*.043*f,centre-Z*.084*f,.037*f,.046*f,12)
		ring(centre-Z*.046*f,Z,.061*f,.012*f,18,6)
		ring(centre-Z*.081*f,Z,.044*f,.008*f,14,5)
		pivot=Vector2(RECESS,0.)
		rod(centre-Z*.083*f,centre-Z*.086*f,.036*f,-1.,12)
		var hole:=plate-Y*.066*f
		rod(hole,hole-Z*.014*f,.023*f,-1.,12)
		bevel(hole-Y*.037*f-Z*.008*f,Vector3(.022,.064,.011)*f)

func _handle(p:Vector3,t:float,f:float)->void:
	var face:=Z*t
	var centre:=p+face*.087*f
	pivot=Vector2(IRON,0.)
	bevel(p+face*.037*f,Vector3(.214,.417,.107)*f,Basis(Z,PI*.25),.02*f)
	pivot=Vector2(BRASS,0.)
	rod(centre-face*.031*f,centre+face*.081*f,.118*f,.069*f,14)
	ring(centre+face*.055*f,face,.091*f,.024*f,17,6)
	var axis:=centre+face*.094*f
	rod(axis-X*.064*f,axis+X*.064*f,.042*f,-1.,10)
	rod(centre-Y*.336*f-face*.083*f,centre-Y*.336*f+face*.039*f,.061*f,.043*f,10)
	# The ring has a true pivot through its upper pin. Its small inertial
	# swing is driven by the velocity of the moving leaf.
	pivot=Vector2(PULL,p.y*t)
	ring(axis-Y*.171*f,face,.171*f,.029*f,28,8)
	ring(axis-Y*.342*f,X,.034*f,.011*f,11,5)

# Raised cast lobes on an oak-leaf backplate. A narrow vein climbs
# each lobe, rolling back towards the wood at the tip.
func _garland(centre:Vector3,face:Vector3,f:float)->void:
	pivot=Vector2(BRASS,0.)
	var boss:=centre+face*.102*f
	var dome:=[]
	for k in range(-2,7):
		var angle:=k*1.52/6.
		dome.append(Vector2(.067*cos(angle),.048*sin(angle))*f)
	turned(boss,dome,16,Basis(Quaternion(Y,face)))
	rod(boss+face*.046*f,boss+face*.048*f,.011*f,.006*f,12)
	for s:float in BOTH:
		ring(boss+X*s*.057*f-face*.008*f,X,.043*f,.006*f,12,5)
	for j in range(-2,3):
		var stem:=Y.rotated(Z,j*.526)*f
		var len:float=.47-absf(j)*.081
		var origin:=centre-face*.021*f
		rod(origin,origin+stem*len,.013*f,.004*f,6)
		_lobe(origin+stem*.079,stem*(len-.079),face,.043*f)
		for s:float in BOTH:
			_lobe(origin+stem*len*.53,stem.rotated(Z,s*.565)*len*.337,face,.029*f)

func _lobe(p:Vector3,delta:Vector3,face:Vector3,r:float)->void:
	var x:=delta.cross(face).normalized()
	var last:=PackedVector3Array()
	for j in 12:
		var t:=j/11.
		var node:=p+delta*t+face*r*(.41*sin(t*PI)+.23*t)
		var span:=r*(.051+sin(t*PI)*(.81+.18*sin(4.2*PI*t)))
		var row:=PackedVector3Array()
		for k in range(-2,3):
			var u:=k*.5
			row.append(node+x*u*span+face*span*(.40-.61*u*u))
		if j>0:
			for i in 4:Mason._face(self,last[i],last[i+1],row[i+1],row[i],face)
		last=row

func _strap(p:Vector3,w:float,f:float,t:float,grand:bool)->void:
	var face:=Z*t
	pivot=Vector2(IRON,.2)
	bevel(p+X*w*.883,Vector3(.15,.15,.051)*f,Basis(Z,PI*.25),.008*f)
	bevel(p+X*.117*f,Vector3(.137,.281,.099)*f,Basis.IDENTITY,.017*f)
	pivot=Vector2(EDGE,.63)
	for i in (12 if grand else 7):
		var bolt:=p+X*(.123*f+i*(w*.883-.123*f)/(11. if grand else 6.))+face*.026*f
		rod(bolt,bolt+face*.039*f,.029*f,.017*f,7)
	if t<0.:
		# Smaller street doors use simple, light, riveted straps.
		if grand:
			for s:float in BOTH:
				var high:=p.y>2.
				var extent:=.311 if high==(s>0.) else .243
				_scroll(p+X*.526,s,extent,-1.)
				_scroll(p+X*.911,s,extent*.511,1.)
				if not high or s<0.:_scroll(p+X*2.143,s,.163,1.)
		return
	# A wide return scroll and smaller paired leaves are hand-forged
	# out of the parent strap and bedded directly against the boards.
	for s:float in BOTH:
		pivot=Vector2(IRON,.34)
		for pair in 2:
			var path:=PackedVector3Array()
			var span:=w*(.459 if pair==0 else .218)
			var root:=p+X*w*(.485 if pair==0 else .864)-Z*.015*f
			var rise:=f*(.426 if s<0. and p.y<1.1 else .684)
			if pair==1:rise*=.44
			# Keep the forging narrower than the inner radius at the
			# curl's tip. A near-zero radius folds the rib back on itself.
			for u:Vector2 in [Vector2(.0,.0),Vector2(.18,.056),Vector2(.36,.118),
					Vector2(.507,.233),Vector2(.584,.366),Vector2(.611,.538),
					Vector2(.646,.719),Vector2(.72,.856),Vector2(.808,.913),
					Vector2(.893,.866),Vector2(.931,.758),Vector2(.892,.668),Vector2(.835,.696)]:
				path.append(root-X*span*u.x+Y*s*rise*u.y)
			_rib(path,(.026 if pair==0 else .011)*f,.032*f,true)
			for i in [3,6,11]:
				var line:=path[i-1].direction_to(path[i])
				for r:float in BOTH:
					_frond(path[i],line.rotated(Z,r*.76)*(.135 if pair==0 else .085)*f,Z,.037*f,.032*f)

# Flat rolled iron with a rounded lip. The back of the return lies
# against the rails, and its taper terminates in a forged button.
func _scroll(p:Vector3,s:float,r:float,direction:float)->void:
	var prev:=PackedVector3Array()
	var tip:=Vector3.ZERO
	pivot=Vector2(IRON,.1)
	for j in 29:
		var u:=j/28.
		var a:=u*TAU*1.137
		var stroke:=Vector3(direction*sin(a),-s*cos(a),0.)
		tip=p+Y*s*r+stroke*r*(1.-.839*u)
		var w:=.017+.05*r-.014*u
		var row:=PackedVector3Array([tip+stroke*w+Z*.018,tip+stroke*w-Z*.016,
			tip+stroke*(w-.005)-Z*.021,tip-stroke*(w-.005)-Z*.021,
			tip-stroke*w-Z*.016,tip-stroke*w+Z*.018])
		if j>0:
			for k in 5:
				var n:Vector3=[stroke,stroke-Z,-Z,-stroke-Z,-stroke][k]
				Mason._face(self,prev[k],row[k],row[k+1],prev[k+1],n)
		prev=row
	rod(tip+Z*.024,tip-Z*.023,.024,.018,10)
