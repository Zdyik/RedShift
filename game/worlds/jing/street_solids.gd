extends RefCounted
## Compound player-scale collision for static street props. Coordinates are
## in prototype metres, before the placement transform and world rebase.
## Only shape resources survive a page change, never nodes or world poses.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Basin=preload("basin.gd")
const SIDES:=[-1.,1.]
const POSTS:={"s_lamp":4.14,"s_flag":6.62,"s_sign":2.89,"s_pole":6.8}
var _boxes:={}
var _rounds:={}
var _well_liner:ConcavePolygonShape3D

func _place(body:StaticBody3D,t:Transform3D,shape:Shape3D)->void:
	var cs:=CollisionShape3D.new()
	cs.shape=shape
	cs.transform=t
	body.add_child(cs)

func _box(body:StaticBody3D,t:Transform3D,p:Vector3,size:Vector3,turn:=Basis.IDENTITY)->void:
	# Do not pass a nonuniform basis to the physics server. Only the axes
	# of unrotated boxes (e.g. oblong ponds or rails) are stretched.
	var pose:=t*Transform3D(turn,p)
	var dim:=(size*pose.basis.get_scale().abs()).snapped(Vector3.ONE*.001)
	if not _boxes.has(dim):
		var shape:=BoxShape3D.new()
		shape.size=dim
		_boxes[dim]=shape
	_place(body,pose.orthonormalized(),_boxes[dim])

func _round(body:StaticBody3D,t:Transform3D,p:Vector3,r:float,h:float,turn:=Basis.IDENTITY)->void:
	var dim:=Vector2(r*t.basis.x.length(),h*t.basis.y.length()).snapped(Vector2.ONE*.001)
	if not _rounds.has(dim):
		var shape:=CylinderShape3D.new()
		shape.radius=dim.x
		shape.height=dim.y
		_rounds[dim]=shape
	_place(body,(t*Transform3D(turn,p)).orthonormalized(),_rounds[dim])

func _basin(body:StaticBody3D,t:Transform3D,inner:Vector2,w:float,h:float)->void:
	# The bottom is submerged. No surface collider at the water line.
	_box(body,t,Y*(Basin.BOTTOM*.5),Vector3(2.*inner.x,Basin.BOTTOM,2.*inner.y))
	for s:float in SIDES:
		_box(body,t,Vector3(s*(inner.x+w*.5),h*.5,0),Vector3(w,h,2.*inner.y))
		_box(body,t,Vector3(0,h*.5,s*(inner.y+w*.5)),Vector3(2.*(inner.x+w),h,w))

func _well(body:StaticBody3D,t:Transform3D):
	# Keep the real open mouth, lip and submerged floor. Use only the
	# stone profile, never the animated water mesh or tiny rope details.
	if not _well_liner:
		var f:=Basin.Forge.new()
		Basin.well(f,2)
		var faces:=PackedVector3Array()
		for i in f._idx:faces.append(f._pos[i])
		_well_liner=ConcavePolygonShape3D.new()
		_well_liner.backface_collision=true
		_well_liner.set_faces(faces)
	_place(body,t,_well_liner)
	for s:float in SIDES:_box(body,t,Vector3(s,1.19,0),Vector3(.16,2.38,.16))
	_box(body,t,Y*2.09,Vector3(2.76,.177,.177))
	_round(body,t,Y*2.09,.117,.314,Basis(Z,PI*.5))
	_round(body,t,Vector3(0,.735,.095),.155,.334)

func fit(body:StaticBody3D,kind:String,t:Transform3D)->bool:
	match kind:
		"s_pond":_basin(body,t,Basin.POND,.32,.40)
		"s_canal":_basin(body,t,Basin.CANAL,.36,.46)
		"s_well":_well(body,t)
		"censer":
			_round(body,t,Y*.053,.735,.106)
			_round(body,t,Y*.762,.668,.79)
			for i in 3:
				var b:=Basis(Y,i*TAU/3.)
				_round(body,t,b.z*.485+Y*.288,.113,.372)
			for s:float in SIDES:_box(body,t,Vector3(s*.589,1.298,0),Vector3(.107,.304,.318))
		"court_lamp":
			_round(body,t,Y*.113,.45,.226)
			_round(body,t,Y*.704,.206,1.)
			_round(body,t,Y*1.481,.367,.638)
			_round(body,t,Y*1.795,.548,.102)
			_round(body,t,Y*1.982,.159,.302)
		"s_urn":
			_round(body,t,Y*.136,.93,.272)
			_round(body,t,Y*1.125,.834,.846)
			for i in 3:
				var b:=Basis(Y,preload("ritual_urn.gd").AXIS+i*TAU/3.)
				_round(body,t,b.z*.533+Y*.54,.155,.56)
			for s:float in SIDES:_box(body,t,Vector3(s*.8,1.71,0),Vector3(.106,.34,.5))
		"s_lamp","s_flag","s_sign","s_pole":
			var h:float=POSTS[kind]
			_box(body,t,Y*.235,Vector3(.427,.47,.427))
			_box(body,t,Y*(h+.47)*.5,Vector3(.175,h-.47,.175))
			if kind=="s_sign":
				_box(body,t,Vector3(.66,1.873,0),Vector3(.61,1.593,.11))
				_box(body,t,Vector3(.51,2.762,0),Vector3(1.48,.105,.115))
			elif kind=="s_lamp":
				_box(body,t,Vector3(0,3.89,.45),Vector3(.14,.14,1.52))
				_round(body,t,Vector3(0,3.15,.93),.41,1.)
			elif kind=="s_flag":
				_box(body,t,Vector3(.89,6.24,0),Vector3(2.4,.103,.103))
		"s_cart":
			_box(body,t,Y*.58,Vector3(1.22,.13,2.18))
			_box(body,t,Vector3(0,1.04,-.24),Vector3(1.21,.79,1.51))
			for s:float in SIDES:
				_box(body,t,Vector3(.5*s,.47,1.4),Vector3(.11,.11,2.26),Basis(X,.344))
				_round(body,t,Vector3(.717*s,.52,-.13),.53,.12,Basis(Z,PI*.5))
		"s_stall":
			_box(body,t,Y*.468,Vector3(3.49,.936,1.86))
			for s:float in SIDES:
				for j:float in SIDES:_box(body,t,Vector3(s*1.56,1.68,j*.74),Vector3(.11,1.49,.11))
				_box(body,t,Vector3(0,2.59,s*.57),Vector3(3.92,.085,1.23),Basis(X,.32*s))
		"s_court_seat":
			_box(body,t,Vector3(-.32,.287,0),Vector3(2.26,.47,.684))
			_box(body,t,Vector3(0,1.22,-.35),Vector3(2.94,1.367,.105))
			_round(body,t,Vector3(1.116,.394,.069),.33,.684)
		"s_tea_rest":
			_box(body,t,Y*.415,Vector3(1.43,.726,.932))
			for s:float in SIDES:_box(body,t,Vector3(s*.999,.24,s*.143),Vector3(.458,.376,.463))
			_round(body,t,Vector3(0,1.537,-.617),.06,2.97)
		"s_dyer":
			_box(body,t,Vector3(0,.441,.154),Vector3(3.99,.778,.953))
			for s:float in SIDES:_box(body,t,Vector3(1.835*s,1.739,-.546),Vector3(.128,3.374,.128))
			for z:float in [-.548,.585]:_box(body,t,Vector3(0,3.265,z),Vector3(4.32,.14,.13))
		"s_loading":
			_box(body,t,Y*.172,Vector3(3.59,.24,1.77))
			_box(body,t,Vector3(0,.607,-.23),Vector3(3.25,.63,1.11))
			_box(body,t,Vector3(-.13,1.237,-.276),Vector3(1.925,.63,1.04))
			_box(body,t,Vector3(0,.526,.553),Vector3(2.35,.468,.47))
			for s:float in SIDES:_round(body,t,Vector3(s*1.714,1.426,-.799),.079,2.748)
			_box(body,t,Vector3(0,2.676,-.799),Vector3(3.91,.117,.114))
		"s_junk":
			# Preserve the open fore and aft deck and the swept bow.
			_box(body,t,Y*.6,Vector3(9.,.71,2.49))
			_box(body,t,Y*1.673,Vector3(5.62,1.44,2.5))
			_box(body,t,Y*2.49,Vector3(5.62,.32,1.58))
			for s:float in SIDES:
				_box(body,t,Vector3(5.3*s,.98,0),Vector3(2.14,.59,2.3),Basis(Z,s*.37))
				_box(body,t,Vector3(0,1.075,s*1.21),Vector3(9.1,.32,.18))
			_box(body,t,Vector3(4.18,2,0),Vector3(.106,2.42,.106))
		"s_rail":
			_box(body,t,Y*.53,Vector3(8.,1.02,.18))
			for x:float in [-3.89,0.,3.89]:_box(body,t,Vector3(x,1.18,0),Vector3(.23,.32,.23))
		"board":
			_box(body,t,Y*1.56,Vector3(.123,3.12,.122))
			_box(body,t,Vector3(.44,1.91,0),Vector3(.816,1.66,.12))
		"bollard":_round(body,t,Y*.365,.155,.73)
		"net":
			for s:float in SIDES:_round(body,t,X*2.12*s+Y*1.57,.068,3.14)
			_box(body,t,Vector3(0,1.736,.045),Vector3(3.91,2.25,.112))
		"awning","madder","ocher","pine_cloth":
			for s:float in SIDES:_round(body,t,Vector3(s*3.84,1.555,1.48),.073,3.11)
			_box(body,t,Y*3.136,Vector3(8.29,.069,3.43),Basis(X,.237))
		"winch":
			_round(body,t,Y*2.61,.19,5.22)
			_round(body,t,Vector3(.69,1.184,0),.8,.12,Basis(Z,PI*.5))
		_:
			return false
	return true
