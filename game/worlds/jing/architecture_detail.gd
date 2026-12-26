extends RefCounted
## Architectural details are baked into their parent prototype. No child nodes,
## per-house materials or additional collision layers are created here.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# A chamfered step has a worn nosing, a recessed riser and several separate
# tread stones. Its top matches the collision boxes used by districts.gd.
static func tread(k, width: float, height: float, z: float) -> void:
	var n := maxi(2,roundi(width/1.25))
	k._box(k.STONE,0,height*.5-.046,z,width-.027,height-.092,.356)
	var q := Vector3(0,height,z)
	for i in n:
		var a := q + X*(-width*.5+i*width/n+.005)
		var b := a+X*(width/n-.01)
		var back := -Z*.175
		var lip := Z*.173
		var edge := Z*.197-Y*.028
		var toe := Z*.197-Y*.108
		k._quad(a+lip,b+lip,b+back,a+back,k.ASHLAR)
		k._quad(a+edge,b+edge,b+lip,a+lip,k.ASHLAR)
		k._quad(a+toe,b+toe,b+edge,a+edge,k.ASHLAR)
		if i==0: k._quad(a+back-Y*.108,a+toe,a+lip,a+back,k.ASHLAR)
		if i==n-1: k._quad(b+toe,b+back-Y*.108,b+back,b+lip,k.ASHLAR)

static func threshold(k,x: float,y: float,z: float,w: float,h: float) -> void:
	k._box(k.TIMBER,x,y+.125,z+.158,w+.31,.242,.33)
	k._box(k.IRON,x,y+.251,z+.177,w+.34,.032,.34)
	k._box(k.CARVED,x,y+h+.055,z+.196,w+.59,.216,.33)
	for s: float in [-1.,1.]:
		var post := x+s*(w*.5+.15)
		k._box(k.ASHLAR,post,y+.213,z+.24,.39,.426,.49)
		k._box(k.COPING,post,y+.44,z+.24,.43,.071,.53)
		k._box(k.POST,post,y+h*.5+.15,z+.13,.182,h-.29,.226)
		for yy: float in [.18,.84]:
			k._box(k.IRON,x+s*(w*.5-.2),y+h*yy,z+.054,.39,.095,.064)
		_knocker(k,Vector3(x+s*.189,y+1.372,z+.097))

static func _knocker(k,p: Vector3) -> void:
	# Bronze strike plate over a blackened iron escutcheon and a pendant ring.
	var center := p+Z*.108-Y*.106
	var previous := X
	for i in 12:
		var a := (i+1)*TAU/12
		var d := Vector3(cos(a),sin(a),0.)
		k._quad(p,p+previous*.151,p+d*.151,p,k.IRON)
		k._quad(p+previous*.119,p+d*.119,p+d*.065+Z*.055,p+previous*.065+Z*.055,k.GILT)
		for j in 6:
			var start := j*TAU/6.
			var end := (j+1)*TAU/6.
			var low := .1+.018*cos(start)
			var hi := .1+.018*cos(end)
			var bottom := center+Z*.018*sin(start)
			var top := center+Z*.018*sin(end)
			k._quad(bottom+previous*low,bottom+d*low,top+d*hi,top+previous*hi,k.GILT)
		previous = d
	k._box(k.GILT,p.x,p.y,p.z+.065,.091,.072,.12)

static func shutters(k,x: float,y: float,z: float,w: float,h: float) -> void:
	# Solid kick panels under the windows and sliding screens above the rails.
	k._box(k.TIMBER,x,y-.21,z+.048,w*.99,.346,.092)
	for s: float in [-1.,1.]:
		k._box(k.CARVED,x+s*w*.24,y-.21,z+.098,w*.437,.199,.036,false)
		if k._style == 1:
			k._box(k.TIMBER,x+s*(w*.5+.164),y+h*.48,z+.141,.235,h*.95,.114)
			for j in 4:
				k._box(k.POST,x+s*(w*.5+.164),y+h*(.16+j*.208),z+.212,.224,.049,.051,false)
		elif k._style == 2:
			var xx: float = x+s*(w*.5+.115)
			k._box(k.TIMBER,xx,y+h*.48,z+.16,.204,h,.158)
			k._box(k.IRON,xx,y+h*.49,z+.242,.223,.132,.056,false)
		else:
			k._box(k.POST,x+s*w*.376,y+h*.49,z+.066,.055,h,.061,false)

static func bracket(k,p: Vector3,s: float) -> void:
	# Squared bearing block, crossed arms, two stepped projections, and the
	# cantilever that transfers the load of the eave back to the column.
	var x := p.x
	var y := p.y
	var z := p.z
	k._box(k.POST,x,y-.69*s,z+.104*s,.44*s,.24*s,.42*s,false)
	k._box(k.CARVED,x,y-.58*s,z+.153*s,.59*s,.099*s,.51*s)
	k._box(k.PAINT,x,y-.431*s,z+.221*s,1.065*s,.176*s,.281*s)
	k._box(k.POST,x,y-.337*s,z+.378*s,.203*s,.203*s,1.194*s)
	k._box(k.TIMBER,x,y-.234*s,z+.778*s,.72*s,.16*s,.295*s)
	for side: float in [-1.,1.]:
		k._box(k.POST,x+side*.415*s,y-.335*s,z+.248*s,.211*s,.191*s,.426*s,false)
		k._box(k.CARVED,x+side*.415*s,y-.204*s,z+.27*s,.29*s,.083*s,.49*s,false)
		k._box(k.PAINT,x+side*.267*s,y-.098*s,z+.742*s,.16*s,.147*s,.358*s,false)
		var a := p+Vector3(side*.36,-.441,.097)*s
		var b := p+Vector3(side*.77,-.194,.272)*s
		k._rib(k.POST,a,b,s*.142,s*.135,true)
	k._box(k.GILT,x,y-.355*s,z+.993*s,.129*s,.091*s,.052*s)
	k._box(k.PAINT,x,y-.036*s,z+.556*s,1.672*s,.117*s,.232*s)

static func rafters(k,half: float,y: float,lift: float,z: float) -> void:
	# The cut ends are staggered, with the curved outer course following
	# the eave and the tail disappearing into the soffit.
	var pitch := .451
	for j in range(-floori(half/pitch),floori(half/pitch)+1):
		var x := pitch*j
		if absf(x)>half-.21: continue
		var tip := Vector3(x,y+lift*pow(x/half,4.)-.115,z-.066)
		var foot := Vector3(x*.92,y-.084,z-1.3)
		k._rib(k.TIMBER,foot,tip,.142,.153,true)
		k._panel(k.CARVED,tip.x,tip.y+.068,tip.z+.003,.119,.106)

static func ridge_terminals(k,half: float,y: float,thick: float) -> void:
	# Stacked glazed ceramic and an upswept split tail at the ridge ends.
	for side: float in [-1.,1.]:
		var p := Vector3((half-.264)*side,y+.155,0)
		var q := p+Vector3(.362*side,.533,0)
		var r := q+Vector3(-.15*side,.51,0)
		k._rib(k.RIDGE,p,q,.47,.475,true)
		k._rib(k.RIDGE,q,r,.371,.253,true)
		k._rib(k.RIDGE,r,r+Vector3(-.42*side,.355,0),.22,.145,true)
		if k._lod != 0: continue
		for i in 5:
			var a := q+Vector3(-.092*side*i,i*.086,0)
			var b := a+Vector3(-.372*side,.305,0)
			k._rib(k.CARVED,a,b,thick*1.32,.051,true)
		for i in 3:
			var foot := p-X*(.62+i*.26)*side
			k._ring(k.RIDGE,foot,.427-i*.052,.117,.063,7)
	k._box(k.RIDGE,0,y+thick*1.28,0,2.*half-.72,.112,thick*.68)

static func _arc(x: float, outer: bool) -> Vector3:
	var a := (x-.5)*PI
	return Vector3((5.5 if outer else 5.)*sin(a),3.36+(3.075 if outer else 2.588)*cos(a),0)

static func _portal_vault(k,front: bool) -> void:
	# The inner bed runs from the tunnel center to the outer face. The outer
	# archivolt is a ring of individually keyed blocks, with a proud keystone.
	var count := 19 if k._lod==0 else 11
	for i in count:
		var a := float(i)/count
		var b := float(i+1)/count
		var pa := _arc(a,false)
		var pb := _arc(b,false)
		var ha := _arc(a,true)
		var hb := _arc(b,true)
		var mid := (i*2+1)==count
		var lip := 5.39 if mid else 5.27+.024*cos(i*4.3)
		var side := Z*lip
		# In both orientations local Z points out of the gate.
		k._quad(pa,pb,pb+side,pa+side,k.STONE)
		k._quad(pa+Z*5.009,pb+Z*5.009,Vector3(pb.x,6.03,5.009),Vector3(pa.x,6.03,5.009),k.STONE)
		var inset := .012 if k._lod==0 else 0.
		k._quad(pa.lerp(pb,inset)+side,pb.lerp(pa,inset)+side,hb.lerp(ha,inset)+side,ha.lerp(hb,inset)+side,k.ASHLAR)
		if k._lod==0:
			k._quad(ha+side,hb+side,hb+Z*5.0,ha+Z*5.0,k.COPING)
			k._quad(pa+Z*5.,pa+side,ha+side,ha+Z*5.,k.COPING)
			k._quad(pb+side,pb+Z*5.,hb+Z*5.,hb+side,k.COPING)
	if not front or k._lod>0: return
	# The two folded gate leaves rest along the inner walls.
	for s: float in [-1.,1.]:
		k._box(k.DOOR,s*4.923,1.76,1.438,.137,3.49,4.78)
		for y: float in [.31,1.73,3.27]:
			k._box(k.IRON,s*4.834,y,1.438,.064,.144,4.78)
			for i in 8:
				k._box(k.GILT,s*4.79,y,-.744+i*.62,.05,.068,.069,false)

static func portal(k, front: bool) -> void:
	if k._style!=2: _portal_vault(k,front)
	if k._lod == 2: return
	for s: float in [-1.,1.]:
		var x := s*5.272
		k._box(k.ASHLAR,x,1.68,5.141,.546,3.36,.347)
		k._box(k.COPING,x,3.34,5.191,.682,.203,.416)
		var post := s*10.88
		k._box(k.STONE,post,3.9,5.16,1.543,7.62,.604)
		k._box(k.COPING,post,7.515,5.265,1.754,.406,.677)
		k._box(k.ASHLAR,post,.54,5.364,1.88,1.08,.62)
		if k._style == 2:
			k._box(k.POST,s*5.23,3.11,5.3,.44,6.22,.63)
			k._rib(k.TIMBER,Vector3(s*5.12,4.04,5.33),Vector3(s*3.05,5.969,5.33),.404,.43,true)
			k._box(k.IRON,s*5.26,4.22,5.3,.54,.186,.721)
			for j in 3:
				k._box(k.IRON,s*(6.9+j*1.128),5.135,5.017,.22,1.49,.096)
		elif k._lod == 0:
			for j in 6:
				k._box(k.COPING,x,.373+j*.487,5.32,.5,.448,.04)
			for j in 9:
				k._box(k.ASHLAR,post,1.45+j*.68,5.447,1.49,.641,.09)
			k._box(k.ASHLAR,s*8.295,1.793,5.119,4.51,.226,.327)
		if k._lod==0:
			# Recessed decorative stone panel in each pier.
			k._box(k.COPING,s*8.405,4.36,5.115,2.263,3.32,.22)
			k._box(k.STONE,s*8.405,4.36,5.227,2.051,3.131,.054)
			k._box(k.ASHLAR,s*8.405,6.069,5.18,2.598,.235,.47)
			k._box(k.ASHLAR,s*8.405,2.673,5.17,2.35,.195,.355)
			k._panel(k.CARVED,s*8.405,4.46,5.27,1.848,2.835)

static func gatehouse(k) -> void:
	if k._lod == 2: return
	var old: Basis = k._rot
	for side in [0,2]:
		k._rot = k.ROT[side]
		k._box(k.POST,0,7.95,5.06,23.34,.276,.601)
		k._box(k.PAINT,0,11.512,5.15,23.38,.389,.54)
		k._box(k.CARVED,0,11.273,5.167,23.24,.143,.592)
		for i in 8:
			var x := (i-3.5)*22./7.
			k._column(x,5.133,7.85,3.88,.217)
			if k._lod==0: bracket(k,Vector3(x,11.865,5.133),1.134)
		var fence = k.POST if k._style!=1 else k.TIMBER
		k._box(fence,0,8.996,5.372,23.39,.116,.144)
		k._box(fence,0,8.32,5.35,23.39,.125,.123)
		for j in 22:
			var x := (j-10.5)*1.06
			k._box(fence,x,8.51,5.37,.115,1.213,.125,false)
			if k._lod == 0:
				k._box(k.CARVED,x,9.17,5.37,.16,.128,.174)
				if j>0: k._panel(k.CARVED,x-.53,8.64,5.39,.899,.355)
		if k._style==0:
			for s: float in [-1.,1.]:
				for i in 3: k._lantern(s*(1.571+3.14*i),11.22,5.759,1.116)
		elif k._style==1:
			k._box(k.PLASTER,0,8.49,5.218,23.265,.91,.131)
	k._rot = old

static func fire_gable(k) -> void:
	for s: float in [-1.,1.]:
		var x := s*9.404
		for j in 4:
			var z := 10.2-j*2.39
			k._box(k.PLASTER,x,16.611+j*1.183,0,.377,1.654,z)
			k._box(k.RIDGE,x,17.492+j*1.183,0,.652,.219,z+.337)
			if k._lod==0:
				for sign_z: float in [-1.,1.]:
					k._box(k.ASHLAR,x,17.09+j*1.183,(z*.5+.047)*sign_z,.404,.472,.128)

static func signal_turret(k) -> void:
	# A lower, wider military crest above the northern gate.
	for s: float in [-1.,1.]:
		k._box(k.STONE,s*9.36,14.04,0,1.95,3.89,7.56)
		k._box(k.ASHLAR,s*9.36,16.017,0,2.27,.375,7.86)
		for i in 4:
			k._box(k.STONE,s*9.36,16.471,i*2.-3.,1.52,.629,1.12)
		k._box(k.TIMBER,s*9.366,17.31,3.06,1.69,1.14,1.64)
		k._box(k.PAINT,s*9.366,17.866,3.06,1.94,.214,1.85)
		k._box(k.RIDGE,s*9.366,18.118,3.06,2.26,.366,2.02)
		k._ring(k.TIMBER,Vector3(s*9.366,18.253,3.06),1.5,.138,.104)
		k._ring(k.IRON,Vector3(s*9.366,19.705,3.06),.648,.184,.002)
