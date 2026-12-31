extends RefCounted
## Cable tower and dispatch rooms at the heart of a Vesper interchange.
## Local +Z looks towards the charging court. The collar is rotationally
## invariant so either skyline accepts the same twelve stay saddles.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("17232a")
const GIRDER:=Color("465461")
const TITANIUM:=Color("a5b0ac")
const CAST:=Color("938f85")
const OXIDE:=Color("a04629")
const PIPE:=Color("8a5739")
const AMBER:=Color("ffb15a")
const LAMP:=Color("ffe1ad")
const RED:=Color("ff3118")
const PALE:=Color("98e4ff")
const FACE:=PI*.25
static var _meshes:={}
static var _skin:ShaderMaterial
static var _foot:CylinderShape3D

static func build(b:Batch,position:Vector3,cell:Vector2i,district:int,style:int,lod:int)->void:
	if not _skin:
		_skin=ShaderMaterial.new()
		_skin.shader=preload("res://shaders/vesper/motor_pylon.gdshader")
		_skin.set_shader_parameter("stone",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		_skin.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_skin.set_shader_parameter("micro",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	var key:=Vector2i(style,lod)
	if not _meshes.has(key):
		var f:=F.new()
		_foundation(f,lod)
		_shaft(f,lod)
		_galleries(f,lod,style==2)
		_head(f,lod,style==2)
		_meshes[key]=Batch.near_mesh(f)
	var tower:=Kit.mi(b.root,_meshes[key],_skin,position,Y*rad_to_deg(FACE),Vector3.ONE,lod==0)
	tower.name="Cable control"
	if lod>0:return
	if not _foot:
		_foot=CylinderShape3D.new()
		_foot.radius=11.81
		_foot.height=7.32
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	shape.shape=_foot
	shape.position=position+Y*3.66
	body.add_child(shape)
	b.root.add_child(body)
	if b.ground:b.ground.disc(position,11.85)
	var code:="M%02d"%(1+posmod(hash(cell),96))
	var wing:=1. if style==2 else -1.
	for i in 2:
		var yaw:=FACE+PI*i
		var frame:=Basis(Y,yaw)
		var at:=position+X.rotated(Y,FACE)*wing*2.7+frame.z*9.49
		Type.raised(b.root,Plan.NAMES[district].to_upper(),Type.BOLD,at+Y*40.27,yaw,Vector2(19.8,2.02),.129,Color("e4e7d4"),.78,true,295.)
		var base:=position+frame.z*11.94
		Type.transfer(b.root,"MAINTENANCE   /   "+code,Type.SERIAL,base+Y*3.75,yaw,5.1,.53,LAMP,"glass",85.)
	for i in 2:
		var yaw:=FACE+PI*(.5+i)
		Type.transfer(b.root,code,Type.BOLD,position+Basis(Y,yaw).z*12.57+Y*26.45,yaw,6.68,4.4,TITANIUM,"glass",215.)

# Continuous chamfered box section. Dimensions vary along height. The
# underside is closed even where the profile overhangs the bearing.
static func _section(f:F,a:Vector3,b:Vector3,w:Vector2,v:Vector2,cut:float)->void:
	var ring:=[Vector2(1.,1.),Vector2(-1.,1.),Vector2(-1.,-1.),Vector2(1.,-1.)]
	var lo:=PackedVector3Array()
	var hi:=PackedVector3Array()
	for j in 4:
		var corner:Vector2=ring[j]
		for i in 2:
			var d:=Vector2(cut,0.) if i!=j%2 else Vector2(0.,cut)
			var u:=corner*(w*.5-d)
			var t:=corner*(v*.5-d)
			lo.append(a+Vector3(u.x,0.,u.y))
			hi.append(b+Vector3(t.x,0.,t.y))
	for j in 8:
		var k:=(j+1)%8
		var n:=(hi[j]-lo[j]).cross(lo[k]-lo[j]).normalized()
		var ix:=f._pos.size()
		var h:=Vector2(lo[j].distance_to(lo[k]),a.distance_to(b))*.5
		f._v(lo[j],n,-h,h)
		f._v(lo[k],n,Vector2(h.x,-h.y),h)
		f._v(hi[j],n,Vector2(-h.x,h.y),h)
		f._v(hi[k],n,h,h)
		f._idx.append_array([ix,ix+1,ix+2,ix+2,ix+1,ix+3])
	for side in 2:
		var ix:=f._pos.size()
		for j in 8:
			f._v(hi[j] if side else lo[7-j],Y if side else -Y,Vector2.ZERO,w)
		for j in range(1,7):
			f._idx.append_array([ix,ix+j,ix+j+1])

static func _foundation(f:F,lod:int)->void:
	f.paint(CAST,.72,.03)
	f.rod(Vector3.ZERO,Y*4.23,11.85,11.66,40)
	f.paint(INK,.46,.58)
	f.rod(Y*4.23,Y*7.84,11.68,8.79,40)
	f.paint(GIRDER,.45,.54)
	f.rod(Y*4.09,Y*4.38,11.98,-1.,40)
	if lod!=0:return
	for j in 12:
		var face:=Basis(Y,TAU*j/12.)
		f.at=Transform3D(face,Vector3.ZERO)
		var edge:=Z*11.7
		if j%6==0:
			f.paint(INK,.44,.41)
			f.bevel(edge+Y*2.089,Vector3(5.74,4.18,.46),Basis.IDENTITY,.083)
			f.paint(GIRDER,.4,.44)
			for k in 15:
				f.box(edge+Vector3(0.,.14+k*.216,.257),Vector3(4.66,.193,.06),Basis(X,.22))
			f.paint(TITANIUM,.4,.52)
			f.box(edge+Vector3(0.,4.25,.59),Vector3(6.4,.224,2.84))
			f.paint(LAMP,.27,.12,2.9)
			f.box(edge+Vector3(0.,4.12,1.53),Vector3(3.92,.066,.206))
		else:
			for s:float in [-1.,1.]:
				var bolt:=edge+X*s*1.07
				f.paint(GIRDER,.44,.43)
				f.rod(bolt+Y*.39,bolt+Y*4.07,.185,.167,8)
				for h:float in [.67,3.81]:
					f.paint(PIPE,.43,.57)
					f.rod(bolt+Y*h,bolt+Y*(h+.171),.247,-1.,8)
			f.paint(INK,.6,.17)
			f.box(edge+Y*2.68,Vector3(1.47,1.45,.246))
			f.paint(GIRDER,.41,.46)
			for k in 7:
				f.box(edge+Vector3(0.,2.13+k*.196,.183),Vector3(1.38,.126,.162),Basis(X,.38))
			f.paint(AMBER,.27,.12,1.77)
			f.box(edge+Vector3(0.,3.632,.134),Vector3(1.14,.089,.103))
	f.at=Transform3D.IDENTITY

static func _shaft(f:F,lod:int)->void:
	# The narrow service core remains visible through two tapered pylons.
	f.paint(INK,.44,.57)
	f.box(Y*37.4,Vector3(6.84,64.9,7.22))
	for s:float in [-1.,1.]:
		var a:=Vector3(s*4.74,5.41,0.)
		var b:=Vector3(s*9.18,19.31,0.)
		var c:=Vector3(s*9.18,34.42,0.)
		var d:=Vector3(s*4.175,68.71,0.)
		f.paint(CAST,.64,.035)
		_section(f,a,b,Vector2(7.12,10.41),Vector2(6.6,10.02),.86)
		_section(f,b,c,Vector2(6.6,10.02),Vector2(6.6,10.02),.86)
		_section(f,c,d,Vector2(6.6,10.02),Vector2(7.84,9.34),.86)
		f.paint(GIRDER,.48,.42)
		f.box(Vector3(s*12.39,26.45,0.),Vector3(.32,5.3,7.54))
		for i in 2:
			var t:=2.*i-1.
			var offset:=Z*5.02*t-X*1.57*s
			f.paint(GIRDER,.44,.53)
			f.rod(a+offset,b+offset,.47,.41,8)
			f.rod(b+offset,c+offset,.41,.41,8)
			f.rod(c+offset,d+offset-Z*t*.34,.41,.38,8)
		if lod==2:continue
		for i in 5:
			var pipe:=Vector3((i-2)*1.21,0.,s*4.19)
			f.paint(PIPE if i%3==0 else GIRDER,.42,.64)
			f.rod(pipe+Y*6.56,pipe+Y*67.65,.437,.397,8,false)
			if lod==0:
				for j in 6:
					var pt:=pipe+Y*(9.9+j*10.)
					f.paint(TITANIUM,.45,.52)
					f.rod(pt,pt+Y*.24,.525,-1.,8)
		for j in 8:
			var platform:=Vector3(0.,10.62+7.11*j,4.55*s)
			f.paint(GIRDER,.43,.5)
			f.box(platform,Vector3(7.44,.45,2.88))
			f.paint(LAMP,.22,.13,2.7)
			f.box(platform+Vector3(-2.01,-.249,s*.9),Vector3(1.68,.107,.19))
			if lod!=0:continue
			_rail(f,platform+Z*s*1.34+Y*.207,7.18)
			if j<7:
				var dx:=1.46 if j%2==0 else -1.46
				var base:=platform+Z*s*.646-X*dx
				var top:=platform+Z*s*.646+X*dx+Y*7.11
				f.paint(OXIDE,.56,.28)
				for side:float in [-1.,1.]:
					f.rod(base+Z*side*.44,top+Z*side*.44,.098,-1.,5)
				f.paint(TITANIUM,.47,.49)
				for k in 15:
					f.box(base.lerp(top,(k+.5)/15.),Vector3(.279,.082,.914))
		if lod==0:
			# A short access gallery below the identification plate. It is
			# aligned with the maintenance landing behind the pier.
			var foot:=Vector3(s*13.03,23.47,0.)
			f.paint(GIRDER,.48,.49)
			f.box(foot,Vector3(2.04,.29,9.76))
			for k in 5:
				var post:=foot+Z*(k-2)*2.36
				f.rod(post-X*s*.75-Y*1.749,post+X*s*.904,.143,.114,6)
				f.paint(TITANIUM,.4,.47)
				f.box(post+X*s*.918+Y*.609,Vector3(.09,1.164,.094))
			for h:float in [.704,1.17]:
				f.box(foot+X*s*.918+Y*h,Vector3(.105,.089,9.546))
			for t:float in [-1.,1.]:
				f.paint(PALE,.24,.14,1.56)
				f.box(foot+X*s*.693+Z*t*2.347-Y*.161,Vector3(.163,.09,1.36))
				var p:=Vector3(s*9.31,20.,t*5.18)
				f.paint(INK,.44,.51)
				f.box(p+Y*6.64,Vector3(1.089,13.28,.42))
				for k in 7:
					f.paint(OXIDE,.46,.32)
					f.box(p+Vector3(0.,1.25+k*1.74,t*.214),Vector3(.817,1.48,.045))
				f.paint(PALE,.23,.22,2.4)
				f.box(p+Y*13.01+Z*t*.229,Vector3(.748,.17,.16))

static func _rail(f:F,p:Vector3,width:float)->void:
	f.paint(TITANIUM,.52,.34)
	f.box(p+Y*1.055,Vector3(width,.098,.094))
	f.box(p+Y*.572,Vector3(width,.061,.061))
	var n:=ceili(width/2.31)
	for k in n+1:
		f.box(p+X*((float(k)/n-.5)*width)+Y*.539,Vector3(.076,1.078,.076))

static func _galleries(f:F,lod:int,twin:bool)->void:
	# The cantilever supports a control room overlooking the high lanes.
	# A second, narrower survey deck faces the opposite direction above.
	var s:=1. if twin else -1.
	var centre:=X*2.7*s
	f.paint(INK,.53,.41)
	_section(f,centre+Y*36.,centre+Y*39.18,Vector2(22.94,11.64),Vector2(35.8,18.28),1.19)
	f.paint(GIRDER,.44,.47)
	f.box(centre+Y*40.27,Vector3(35.37,2.79,18.98))
	f.paint(OXIDE,.44,.31)
	f.box(centre+Y*41.599,Vector3(36.03,.48,19.52))
	f.paint(AMBER,.23,.24,.97,F.WINDOWS)
	_section(f,centre+Y*41.72,centre+Y*45.08,Vector2(33.34,16.82),Vector2(35.17,18.19),1.79)
	f.paint(GIRDER,.41,.5)
	_section(f,centre+Y*45.06,centre+Y*46.3,Vector2(36.88,19.82),Vector2(35.89,18.58),1.72)
	var upper:=-X*1.98*s
	f.paint(INK,.45,.55)
	f.box(upper+Y*53.91,Vector3(24.42,2.12,14.13))
	f.paint(PALE,.33,.19,.87,F.WINDOWS)
	f.box(upper+Y*55.87,Vector3(24.02,2.12,12.47))
	f.paint(GIRDER,.46,.49)
	f.box(upper+Y*57.32,Vector3(24.89,.9,14.66))
	for t:float in [-1.,1.]:
		var side:=Z*t
		f.paint(GIRDER,.41,.53)
		f.rod(side*3.97+Y*47.71-X*6.*s,side*4.95+Y*53.47-X*14.41*s,.61,.72,8)
		f.rod(side*3.58+Y*28.+X*10.34*s,side*6.94+Y*39.34+X*18.14*s,.88,1.147,8)
		f.paint(RED,.22,.07,4.42,F.BLINK)
		f.box(centre+Vector3(17.55*s,46.36,7.13*t),Vector3(.33,.47,.33))
		if lod==2:continue
		for k in 11:
			var p:=centre+X*((k-5)*2.9)
			f.paint(GIRDER,.46,.5)
			f.box(p+side*8.74+Y*43.36,Vector3(.249,3.59,.483),Basis(X,.191*t))
			f.paint(LAMP,.23,.15,2.46)
			if k%2==1:f.box(p+side*8.54+Y*38.84,Vector3(1.798,.123,.44))
		f.paint(INK,.41,.41)
		f.box(centre+side*8.34+Y*46.18,Vector3(34.31,.38,1.941))
		for k in 6:
			var p:=centre+side*6.35+X*((k-2.5)*5.37)
			f.paint(GIRDER,.46,.5)
			f.box(p+Y*47.06,Vector3(4.82,1.76,2.24))
			if lod!=0:continue
			f.paint(INK,.5,.36)
			for i in 4:
				f.box(p+side*1.12+Y*(46.61+i*.31),Vector3(4.19,.188,.131))
		if lod!=0:continue
		# Recessed service troughs in the soffit are visible when looking
		# up from beneath the spiral. Buttresses follow the sloping steel.
		for k in 9:
			var root:=centre+X*((k-4)*2.78)
			f.paint(GIRDER,.4,.47)
			f.box(root+side*7.31+Y*37.41,Vector3(.192,.52,4.71),Basis(X,-t*.759))
			f.paint(TITANIUM,.42,.52)
			f.box(root+side*7.51+Y*37.256,Vector3(.33,.084,4.71),Basis(X,-t*.759))
			if k==8:continue
			var tray:=root+X*1.39+side*7.28+Y*37.47
			f.paint(GIRDER,.51,.41)
			f.box(tray,Vector3(1.921,.312,1.98),Basis(X,-t*.759))
			f.paint(INK,.53,.34)
			f.box(tray+side*.143-Y*.131,Vector3(1.639,.151,1.713),Basis(X,-t*.759))
			for j in 5:
				var slat:=tray+side*(.23+(j-2)*.229)+Y*(-.235+(j-2)*.216)
				f.paint(LAMP if j==4 and k%3 else GIRDER,.36,.29,2.17 if j==4 and k%3 else 0.)
				f.box(slat,Vector3(1.51,.105,.18),Basis(X,-t*.54))
		for k in 3:
			var conduit:=centre+Y*(35.794-.035*k)+side*(4.03+k*.439)
			f.paint(PIPE if k==0 else GIRDER,.43,.61)
			f.rod(conduit-X*11.14,conduit+X*11.14,.18,-1.,8)
		for k in 7:
			f.paint(GIRDER,.45,.56)
			f.box(centre+Y*35.72+side*4.469+X*(k-3)*3.521,Vector3(.23,.684,1.538))
		_rail(f,centre+side*9.12+Y*46.33,33.94)
		_rail(f,upper+side*7.08+Y*57.77,24.64)
		for k in 6:
			var p:=centre+side*9.59+Y*40.32+X*((12.18+k*.84)*s)
			f.paint(TITANIUM,.49,.25)
			f.box(p,Vector3(.366,1.596,.258),Basis(Z,-s*.26))
		f.paint(GIRDER,.51,.56)
		f.rod(upper+side*5.73-X*8.38*s+Y*57.58,upper+side*5.73-X*8.38*s+Y*64.55,.182,.067,7)
		f.paint(RED,.19,.11,3.,F.BLINK)
		f.rod(upper+side*5.73-X*8.38*s+Y*64.41,upper+side*5.73-X*8.38*s+Y*64.78,.153,.113,7)

static func _head(f:F,lod:int,twin:bool)->void:
	# The 71 m stay collar receives the anchors in motor_stack.gd at
	# radius 9.5 m. Even the far ring encloses the sixteen cable pairs.
	f.paint(CAST,.61,.05)
	f.rod(Y*62.3,Y*67.86,6.97,10.22,24)
	f.paint(INK,.46,.48)
	f.rod(Y*67.82,Y*74.19,10.23,-1.,24)
	f.paint(OXIDE,.42,.34)
	f.rod(Y*73.88,Y*74.76,10.76,10.29,24)
	if lod!=2:
		for j in 24:
			var n:=Basis(Y,j*TAU/24.)
			f.paint(GIRDER,.42,.55)
			f.box(n.z*10.11+Y*70.61,Vector3(.507,6.47,.73),n)
			if j%2==1:
				f.paint(LAMP,.24,.14,2.31)
				f.box(n.z*10.131+Y*67.53,Vector3(1.67,.174,.529),n)
	for s:float in [-1.,1.]:
		var a:=Vector3(4.16*s,74.27,0.)
		var b:=Vector3((10.46 if twin else 6.279)*s,89.,0.)
		var end:=Vector3(2.03*s,116.,0.) if twin else Vector3(13.28*s,113.,0.)
		if s<0. and not twin:end=Vector3(-8.88,97.21,0.)
		f.paint(CAST,.63,.05)
		_section(f,a,b,Vector2(7.68,10.39),Vector2(5.83,8.83),.868)
		_section(f,b,end,Vector2(5.83,8.83),Vector2(3.962,5.26),.73)
		f.paint(OXIDE,.52,.37)
		f.box(end,Vector3(4.139,2.9,5.42))
		f.paint(GIRDER,.41,.58)
		f.box(end+Y*1.619,Vector3(4.79,.58,6.14))
		if not twin or s>0.:
			var mast:=end+Y*1.833
			var tip:=mast+Y*(15. if s>0. else 8.24)
			f.paint(TITANIUM,.33,.57)
			f.rod(mast,tip,.579,.124,8)
			if lod<2:
				for k in 3:
					var p:=mast.lerp(tip,.11+.18*k)
					f.paint(GIRDER,.42,.5)
					f.box(p,Vector3(2.27,.283,.403))
					for t:float in [-1.,1.]:
						f.paint(TITANIUM,.44,.54)
						f.box(p+X*t*1.066,Vector3(.339,1.739,.338))
			f.paint(RED,.24,.13,5.12,F.BLINK)
			f.rod(tip-Y*.31,tip+Y*.35,.307,.214,8)
		for t:float in [-1.,1.]:
			var face:=Z*t
			f.paint(GIRDER,.43,.49)
			f.rod(a+face*5.08,b+face*4.37,.52,.44,7)
			f.rod(b+face*4.37,end+face*2.55,.44,.307,7)
			if lod==2:continue
			f.paint(RED,.26,.13,4.1,F.BLINK)
			f.box(end+face*2.75+Y*2.09,Vector3(.368,.427,.307))
			for j in 3:
				var p:=b.lerp(end,.17+j*.26)+face*(3.97-j*.48)
				f.paint(GIRDER,.41,.53)
				f.box(p,Vector3(3.7,.74,1.291))
				f.paint(PALE,.19,.08,2.7)
				f.box(p+Y*.385+face*.328,Vector3(2.73,.157,.522))
	if twin:
		f.paint(INK,.41,.47)
		f.box(Y*116.85,Vector3(8.77,2.14,5.84))
		f.box(Y*90.29,Vector3(23.52,2.92,6.18))
		f.paint(AMBER,.27,.16,1.07,F.WINDOWS)
		f.box(Y*92.437,Vector3(16.38,1.49,5.93))
		f.paint(GIRDER,.44,.51)
		f.box(Y*93.32,Vector3(17.34,.419,6.379))
	else:
		# Inspection davit hung between the two offset blades.
		f.paint(GIRDER,.43,.54)
		f.box(Vector3(-2.57,93.24,0.),Vector3(26.61,1.43,3.29))
		for t:float in [-1.,1.]:
			f.paint(TITANIUM,.38,.47)
			for k in 4:
				f.rod(Vector3(10.29,104.42+k*1.46,t*1.96),Vector3(4.79-k*3.44,93.56,t*1.32),.144,.127,7)
