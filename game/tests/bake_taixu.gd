extends SceneTree
## Mesh source for the sanctuary. Bake offline so neither world entry nor a
## return from a distant district runs the casework/cloth LOD simplifier.
const Forge = preload("res://scripts/relay_forge.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const O := Vector3.ZERO
const GOLD := Color("dbac62")
const RUSSET := Color("79372a")
const JADE := Color("91baaa")
const CAST := Color("775535")
const PATINA := Color("38544b")
const LACQUER := Color("302321")
const IRON := Color("39342e")
# Forge reserves kind 0 for default paint and remaps it on lit parts.
const ALLOY := 7
const STONE := 1
const WOOD := 2
const TITLE := 3
const BROCADE := 4
const INSET := 5
const LIGHT := 6
var f: Forge

func _initialize() -> void:
	for piece in ["gate","instrument","spire","dial","court"]:
		f=Forge.new()
		match piece:
			"gate": _gate()
			"instrument": _instrument()
			"spire": _spire()
			"dial": _dial()
			"court":
				var kit:=preload("res://worlds/jing/relics.gd").new()
				kit.f=f
				kit._court()
		var mesh:=f.mesh()
		print(piece,"  vertices ",mesh.surface_get_array_len(0),"  bounds ",mesh.get_aabb())
		if ResourceSaver.save(mesh,"res://worlds/jing/materials/taixu_"+piece+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit()

func _alloy(tint:=GOLD,glow:=0.) -> void:
	f.paint(tint,.37,.76,glow,ALLOY)

func _wood(tint:=LACQUER) -> void:
	f.paint(tint,.53,.0,0.,WOOD)

func _curl(origin:Vector3, radius:float, direction:float, gauge:float) -> void:
	# Follow a diminishing radius back into the head of the scroll.
	var last:=origin+U*radius
	for i in range(1,17):
		var t:=i/16.
		var a:=TAU*1.32*t
		var b:=origin+(U*cos(a)+direction*X*sin(a))*radius*(1.-.87*t)
		f.rod(last,b,gauge*(1.22-.6*t),gauge*(1.15-.6*t),6,false)
		last=b
	f.ball(last,Vector3.ONE*gauge*.91,7,4)

func _tablet() -> void:
	var p:=Vector3(0,7.94,.78)
	_wood()
	f.bevel(p,Vector3(4.86,1.845,.23),Basis.IDENTITY,.06)
	_alloy(CAST)
	f.bevel(p+Z*.074,Vector3(4.72,1.74,.14),Basis.IDENTITY,.055)
	_wood(Color("192629"))
	f.bevel(p+Z*.14,Vector3(4.49,1.52,.093),Basis.IDENTITY,.037)
	f.paint(Color("1d2224"),.48,.04,0.,TITLE)
	f.panel(p+Z*.188,Vector2(4.34,1.38))
	for s:float in [-1.,1.]:
		_alloy()
		f.bevel(p+U*.759*s+Z*.171,Vector3(4.567,.044,.039),Basis.IDENTITY,.01)
		f.bevel(p+X*2.279*s+Z*.171,Vector3(.043,1.537,.04),Basis.IDENTITY,.012)
		for d:float in [-1.,1.]:
			var corner:=p+Z*.2+X*2.144*s+U*.64*d
			f.rod(corner,corner-X*.29*s,.018)
			f.rod(corner,corner-U*.28*d,.018)
			f.rod(corner-X*.29*s,corner-X*.52*s-U*.118*d,.016)
			f.ball(corner+X*.122*s+U*.11*d,Vector3(.062,.062,.041),10,5)
			_curl(p+Z*.206+X*1.947*s+U*.231*d,.144,-d*s,.022)
		f.ring(p+Z*.21+X*2.074*s,Z,.089,.014,14,5)
		_alloy(JADE)
		f.ball(p+Z*.211+X*2.074*s,Vector3(.066,.066,.038),10,5)

func _silk(s:float) -> void:
	var origin:=Vector3(s*5.87,6.335,.85)
	_alloy(CAST)
	f.rod(origin-X*.62,origin+X*.62,.061)
	for side:float in [-1.,1.]:
		var pivot:=origin+side*X*.455
		f.rod(pivot,pivot+U*.51-Z*.56,.038)
		_alloy()
		f.ball(origin+side*X*.608,Vector3(.094,.082,.082),10,6)
		f.ring(pivot,U,.066,.013,12,5)
	# A split, double-point hem. Its two halves share fold and wind
	# coordinates up to the split, so the jacquard never slides.
	f.paint(Color.WHITE,.77,0.,0.,BROCADE)
	for half:float in [-1.,1.]:
		for j in 29:
			var v:=j/28.
			for i in 9:
				var u:=half*i/8.
				var tail:=smoothstep(.8,1.,v)
				var fold:=u*8.4+.65*sin(v*4.+s)
				var p:=origin+Vector3(u*.49+half*tail*.029,-v*3.35-.37*tail*(1.-absf(absf(u)*2.-1.)),
						(.018+.046*v)*sin(fold)+.123*sin(v*4.))
				var n:=Vector3(-(.31+.78*v)*cos(fold),.145*cos(v*4.),1.).normalized()
				var k:=f._pos.size()
				f._v(p,n,Vector2(.5+.499*u,v),Vector2(v,s*2.71))
				if i>0 and j>0:
					if half>0.: f._idx.append_array(PackedInt32Array([k-10,k-9,k,k-10,k,k-1]))
					else: f._idx.append_array(PackedInt32Array([k-10,k,k-9,k-10,k-1,k]))

func _gate() -> void:
	for side in 2:
		f.at=Transform3D(Basis(U,side*PI),O)
		_tablet()
		for s:float in [-1.,1.]:
			if side==0: _silk(s)
			# A pierced valance, with raised wire returning along the edge.
			var start:=Vector3(s*6.34,6.93,.42)
			_wood(RUSSET)
			f.bevel(start-X*s*2.03,Vector3(4.1,.24,.21),Basis.IDENTITY,.034)
			f.rod(start-U*.91,start-X*2.19*s,.131,.098,9)
			_alloy(CAST)
			f.rod(start-U*.985+Z*.08,start-X*2.37*s+Z*.08,.05)
			for j in 5:
				var r:=.39-.056*j
				var o:=start-X*(.54+j*(1.23-.107*j))*s-U*(.107+r)+Z*.14
				_alloy(PATINA)
				_curl(o-Z*.049,r,-s,.108-.015*j)
				_alloy(GOLD)
				_curl(o+Z*.048,r,-s,.025-.003*j)
			_alloy()
			for i in 17:
				f.ball(start+Z*.123-X*(.11+i*.237)*s,Vector3(.027,.027,.019),7,4)
			_wood()
			f.bevel(Vector3(8.44*s,4.62,.335),Vector3(3.72,.13,.132))
			_alloy(CAST)
			for x in [7.14,9.67]:
				_curl(Vector3(x*s,4.28,.35),.285,s if x<8. else -s,.061)
	f.at=Transform3D.IDENTITY
	for s:float in [-1.,1.]:
		for x:float in [6.35,10.45]:
			var p:=X*x*s
			var r:=.35 if x<8. else .275
			_alloy(PATINA)
			f.turned(p,[Vector2(r+.123,1.054),Vector2(r+.111,1.163),Vector2(r+.047,1.209),
				Vector2(r+.04,1.592),Vector2(r+.093,1.647),Vector2(r+.084,1.735),Vector2(r,1.79)],24)
			_alloy()
			for h:float in [1.114,1.238,1.562,1.696,4.411]:
				var radius:=r+(.114 if h<1.2 else (.088 if h>1.6 and h<2. else .039))
				f.ring(p+U*h,U,radius,.018,24,5)
			for i in 12:
				var b:=Basis(U,TAU*i/12.)
				var o:=p+U*1.398+b.z*(r+.04)
				f.ring(o,b.z,.069,.012,12,5)
				f.ball(o,Vector3(.037,.037,.02),8,4,b)
			for h:float in [.145,.883]:
				_alloy(IRON)
				f.bevel(p+U*h,Vector3(1.129,.091,1.426),Basis.IDENTITY,.018)
				_alloy(CAST)
				for dx:float in [-.43,.43]:
					for dz:float in [-.713,.713]:
						f.ball(p+Vector3(dx,h,dz),Vector3(.038,.038,.025),8,4)

func _instrument() -> void:
	# The three races are offset in depth; only the inner race is inclined.
	# All pivots and distance marks are in metres even on the horizon.
	_alloy(CAST)
	f.turned(O,[Vector2(16.52,-.24),Vector2(16.84,-.24),Vector2(16.95,-.14),
			Vector2(16.95,.14),Vector2(16.84,.24),Vector2(16.52,.24),Vector2(16.52,-.24)],144,Basis(X,PI*.5))
	_alloy(GOLD,.29)
	for radius:float in [16.49,16.94]:
		f.ring(Z*.224,Z,radius,.085,160,6)
	f.ring(O,Z,18.68,.14,160,8)
	f.ring(-Z*.25,Z,18.46,.049,160,5)
	var inclined:=Basis(X,-.23)*Basis(U,.19)
	f.ring(O,inclined.z,13.81,.116,144,7)
	_alloy(CAST)
	f.ring(O,inclined.z,14.22,.147,144,7)
	for i in 144:
		var b:=Basis(Z,TAU*i/144.)
		var p:=b.y*16.72+Z*.253
		_alloy(GOLD,.17)
		f.box(p,Vector3(.086 if i%3 else .137,.16 if i%3 else .337,.063),b)
		if i%6: continue
		f.at=Transform3D(b,O)
		var h:=U*18.68
		_alloy(CAST)
		f.rod(U*16.37,h,.145,.091,8)
		_alloy()
		f.rod(U*16.42,U*17.15,.189,.155,8)
		f.ball(h,Vector3(.226,.24,.25),9,5)
		if i%3==0:
			var end:=b.inverse()*inclined*b.y*14.
			_alloy(CAST)
			f.rod(U*16.65,end,.186,.134,8)
			f.ball(end,Vector3.ONE*.268,9,5)
			_alloy(GOLD,.43)
			f.ring(h,Z,.73,.112,24,6)
			f.ring(h+Z*.19,Z,.499,.068,18,5)
			f.paint(JADE,.27,.27,.82,INSET)
			f.ball(h+Z*.25,Vector3(.427,.427,.251),14,7)
			_alloy(GOLD,.38)
			f.rod(h+U*.61,h+U*1.77,.182,.009,6)
			for s:float in [-1.,1.]:
				f.rod(h+X*.62*s,h+X*1.28*s,.129,.009,6)
		else:
			_alloy(GOLD,.62)
			f.rod(U*17.29,U*17.755,.167,.004,5)
			f.rod(U*17.27,U*17.071,.167,.004,5)
		f.at=Transform3D.IDENTITY

func _spire() -> void:
	for level in 7:
		var y:=1.+level*4.48
		var half:=5.-.38*level
		for face in 4:
			f.at=Transform3D(Basis(U,face*PI*.5),U*y)
			var e:=Vector3(half+2.148,5.31,half+2.148)
			# Follow the parabolic valley, then turn out onto the lifted
			# corner. Gilt edging stays out of the floor above.
			_alloy(Color("c09857"),.19)
			var prev:=O
			for j in 15:
				var t:=j/7.-1.
				var pt:=Vector3((half+2.34)*t,4.466+.817*t*t*t*t,half+2.378)
				if j>0: f.rod(prev,pt,.056,-1.,7,false)
				prev=pt
			_alloy(CAST)
			f.rod(e+U*.22,e-U*.66,.033)
			f.turned(e,[Vector2(.207,-.91),Vector2(.16,-.854),Vector2(.122,-.623),Vector2(.04,-.56)],10)
			_alloy(GOLD,.18)
			f.ring(e-U*.882,U,.185,.024,10,5)
			f.ball(e-U*.966,Vector3.ONE*.087,8,4)
			f.rod(e-U*.98,e-U*1.27,.022)
			f.rod(e-U*1.182,e-U*1.382,.056,.005,5)
			# Long untapered galleries would cut through the roof below.
			# Keep a short light box on each post, below the dougong.
			for side:float in [-1.,1.]:
				var p:=Vector3(side*half/3.,3.,half+.472)
				if level==0: p.x*=1.41
				_wood()
				f.rod(p-Z*.49+U*.694,p+Z*.19+U*.694,.071)
				_alloy(CAST)
				f.rod(p+U*.23,p+U*.7,.027)
				f.rod(p+U*.251,p+U*.33,.231,.155,8)
				f.rod(p-U*.324,p-U*.255,.154,.217,8)
				f.paint(Color("ffb761"),.62,0.,1.,LIGHT)
				f.rod(p-U*.26,p+U*.26,.177,.176,8)
				_alloy(IRON)
				for dx:float in [-.123,.123]:
					f.rod(p+Vector3(dx,-.27,.126),p+Vector3(dx,.27,.126),.018,-1.,5)
				_alloy()
				f.rod(p-U*.31,p-U*.484,.054,.012,6)
			_alloy(CAST)
			f.box(Vector3(0,3.98,half+.18),Vector3(half*2.1,.127,.119))
	f.at=Transform3D.IDENTITY
	_alloy(GOLD,.27)
	for i in 6:
		f.ring(U*(35.92+i*.48),U,.815-i*.09,.048,20,6)
	f.ball(U*39.13,Vector3(.31,.39,.31))
	f.rod(U*39.36,U*40.52,.138,.008,10)
	for i in 4:
		var start:=U*37.22
		var corner:=Basis(U,PI*.5*i)*Vector3(4.96,33.62,4.96)
		for j in 10:
			var t:=(j+1.)*.1
			var next:=(U*37.22).lerp(corner,t)-U*sin(PI*t)*.684
			f.rod(start,next,.033,-1.,6,false)
			start=next

func _dial() -> void:
	f.paint(Color("484840"),.72,0.,0.,STONE)
	f.rod(-U*.073,U*.05,2.545,2.521,96)
	f.paint(Color("48463d"),.59,.23,0.,STONE)
	f.rod(U*.05,U*.064,2.186,2.186,96)
	_alloy(PATINA)
	f.rod(U*.064,U*.07,1.372,1.372,96)
	for i in 32:
		var t:=Basis(U,TAU*i/32.)
		var grey:=Color("9c968a").darkened(.18*absf(sin(15.16*i)))
		f.paint(grey,.73,0.,0.,STONE)
		var h:=.067+.004*sin(i*1.7)
		f.bevel(t.z*2.35+U*h,Vector3(.445,.059,.292),t,.018)
		if i%4: continue
		f.at=Transform3D(t,O)
		# Broken/solid cast strokes of each trigram stand proud of the
		# inset drum. Irregular verdigris collects in the recesses.
		for j in 3:
			var p:=Vector3(0,.07,1.591+j*.204)
			_alloy(Color("bb9857"),.047)
			if (i>>2)&(1<<j):
				f.bevel(p,Vector3(.642,.023,.069),Basis.IDENTITY,.009)
			else:
				for s:float in [-1.,1.]: f.bevel(p+X*s*.186,Vector3(.263,.023,.069),Basis.IDENTITY,.009)
		var long:=1.372 if i%8==0 else 1.08
		_alloy(GOLD,.09)
		for s:float in [-1.,1.]:
			var heel:=U*.078+X*.161*s+Z*.326
			var tip:=U*.078+Z*long
			f.rod(heel,tip,.023,.014,6)
			f.rod(heel,U*.082,.023,.016,6)
			var k:=f._pos.size()
			f.paint(JADE.darkened(.24 if s>0. else .5),.37,.32,.1,INSET)
			var ridge:=U*.12+Z*.326
			var n:=(heel-tip).cross(ridge-tip).normalized()*s
			for p in [tip,heel,ridge,U*.087]:
				f._v(p,n,Vector2(p.x,p.z),Vector2.ZERO)
			f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2] if s<0. else [k,k+2,k+1,k+1,k+2,k+3]))
		f.at=Transform3D(t*Basis(U,PI/8.)*Basis(X,PI*.5),O)
		var p:=U*1.829-Z*.077
		_alloy(CAST)
		f.ring(p,Z,.227,.034,20,5)
		_alloy(GOLD,.09)
		_curl(p,.202,1.,.018)
		f.at=Transform3D.IDENTITY
	for r:float in [.294,1.355,1.425,2.133,2.19]:
		_alloy(Color("c09a5f"),.141)
		f.ring(U*.076,U,r,.019,96,6)
	_alloy(CAST)
	f.turned(O,[Vector2(.25,.081),Vector2(.212,.134),Vector2(.122,.139),Vector2(.056,.128)],32)
	f.paint(JADE,.26,.33,.43,INSET)
	f.ball(U*.126,Vector3(.128,.036,.128),24,6)
