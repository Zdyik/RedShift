extends "res://scripts/relay_apartments.gd"
## The service core and the suites have separate caches. A suite is built once
## per design and palette, and repeated without stretching its furniture.
const S=preload("res://scripts/relay_block_kit.gd")
const NAMES:=["Sleeping suite","Supper club","Reading salon","Listening room","Winter garden","Optics lab","Design studio","Tea gallery","Exchange","Sakura","Pelagic","Solstice","Polar"]
var timber:Color

func furnish(deck:int,type:int):
	k=S.new()
	f=k.f
	shell=k.shell
	region=maxi(0,deck-3)
	shade=INK[region] if deck>2 else Color("263446")
	tone=SHADE[region] if deck>2 else Color("446580")
	pale=PALE[region] if deck>2 else Color("c3c5c0")
	light=LIGHT[region] if deck>2 else Color("ffdaac")
	timber=[Color("c2976d"),Color("a98a62"),Color("ad6943"),Color("897361")][region]
	k.title=NAMES[type]
	rng.seed=74+type*97+deck
	# Plank insert or terrazzo island with a woven border.
	box(timber.lightened(.17) if deck>2 else pale,Y*.009,Vector3(6.76,.017,5.27),(29 if type in [0,2,3,7,9] else 22) if deck>2 else 30)
	shell.paint(shade,.83,(type+1)/16.,0.,24)
	shell.box(Vector3(0,.021,-.13),Vector3(5.09,.01,3.99))
	for j in [-1.,1.]:
		for x in [2.32,2.4]:box(pale,Vector3(j*x,.028,-.13),Vector3(.021,.004,3.94),24)
		for z in [1.82,1.88]:box(tone,Vector3(0,.028,j*z-.13),Vector3(4.62,.004,.025),24)
	if type in [0,2,5,6,8,11]:
		# Coffered ceiling with deep reveals and a rebated light slot.
		for j in [-1.,1.]:
			box(shade,Vector3(j*3.08,3.47,-1.354),Vector3(.205,.169,2.25),23)
			beam(Vector3(j*2.984,3.413,-1.354),Vector3(.032,.064,2.18),.78)
		for j in 3:
			box(timber,Vector3((j-1)*1.968,3.514,-1.39),Vector3(1.933,.092,2.104),23)
			box(shade,Vector3((j-1)*1.968,3.461,-1.39),Vector3(1.82,.019,1.977),21)
		k._register(Vector3(1.95,3.448,-1.96))
	else:
		for j in 9:
			box(timber,Vector3(0,3.44,-2.33+j*.234),Vector3(6.36,.17,.079),23)
		for x in [-2.41,2.41]:
			box(IRON,Vector3(x,3.518,-1.391),Vector3(.063,.046,2.244),32)
	box(IRON,Vector3(0,3.473,-.27),Vector3(6.18,.146,.128),32)
	beam(Vector3(0,3.408,-.27),Vector3(6.08,.075,.074))
	match type:
		0:_sleep()
		1:_dining()
		2:_reading()
		3:_cinema()
		4:_winter()
		5:_lab()
		6:_office()
		7:_tea()
		_:_collection(type-8)
	k.mesh=f.mesh()
	k.finish_mesh=shell.mesh()
	k.material=S.Works.lit([[Vector3(0,2.88,-.16),5.82,light,2.6],[Vector3(-2.,2.41,-1.5),4.3,light,1.81]])
	k.f=null
	k.shell=null
	return k

func _panel():
	box(shade,Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	k.collider(Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	for j in 23:
		box(timber,Vector3((j-11)*.266,1.52,-2.42),Vector3(.187,2.96,.11),23)
	beam(Vector3(0,3.02,-2.37),Vector3(6.03,.04,.053),1.12)

func _pot(p:Vector3,h:=1.87):
	Plants.pot(f,p,h,region)
	k.collider(p+Y*.38,Vector3(.63,.76,.63))

func _cabinet(p:Vector3,w:float):
	box(IRON,p+Y*.435,Vector3(w,.79,.64),32)
	box(pale,p+Y*.865,Vector3(w+.06,.07,.73),27)
	k.collider(p+Y*.45,Vector3(w,.9,.69))
	box(IRON,p+Y*.053,Vector3(w-.17,.092,.5),32)
	var n:=ceili(w/.61)
	for j in n:
		var pt:=p+X*w*((j+.5)/n-.5)
		box(timber,pt+Vector3(0,.445,.334),Vector3(w/n-.014,.728,.046),23)
		box(BRASS,pt+Vector3(.09,.729,.38),Vector3(.182,.014,.046),32)
	beam(p+Vector3(0,.081,.317),Vector3(w-.14,.019,.042),.58)

func _sleep():
	_panel()
	for s in [-1.,1.]:
		var p:=Vector3(s*1.76,0,-1.89)
		_cabinet(p,.92)
		lantern(p+Y*1.68,.177)
		k.loose.append([C.WATCH if s<0. else C.BOOK,p+Y*.9])
	var bed_at:=Vector3(0,0,-.93)
	box(timber,bed_at+Y*.243,Vector3(2.29,.42,2.62),23)
	for i in 5:cushion(tone,Vector3((i-2)*.524,.87,-2.199),Vector3(.511,1.37,.21))
	cushion(MILK,bed_at+Y*.51,Vector3(2.21,.267,2.56))
	cushion(pale,bed_at+Vector3(0,.682,.33),Vector3(2.25,.136,1.93))
	cushion(tone,bed_at+Vector3(0,.744,.94),Vector3(2.28,.054,.52))
	for i in 9:box(MILK,Vector3(0,.773,.09+i*.019),Vector3(2.18,.004,.009),24)
	for s in [-1.,1.]:k.loose.append([C.PILLOW,Vector3(s*.51,.645,-1.75)])
	k.collider(bed_at+Y*.38,Vector3(2.3,.76,2.61))
	k.collider(Vector3(0,.784,-2.192),Vector3(2.6,1.57,.22))
	_pot(Vector3(-2.8,.02,.8))

func _seat(at:Vector3,turn:float):
	var rot:=Basis(Y,turn)
	for i in [-1,1]:
		for j in [-1,1]:
			var delta:=rot*Vector3(i*.21,0,j*.21)
			post(at+delta*1.15,at+delta+Y*.47,.029,BRASS)
	cushion(tone,at+Y*.489,Vector3(.618,.144,.59),rot)
	cushion(shade,at+Y*.797-rot.z*.264,Vector3(.616,.571,.118),rot*Basis(X,-.13))
	k.collider(at+Y*.529,Vector3(.64,1.06,.65),rot)

func _dining():
	_panel()
	_cabinet(Vector3(0,0,-1.94),5.87)
	box(pale,Vector3(0,1.38,-2.292),Vector3(5.87,.96,.081),26)
	for i in 8:box(timber,Vector3((i-3.5)*.73,2.28,-2.13),Vector3(.717,.82,.436),23)
	beam(Vector3(0,1.84,-1.962),Vector3(5.76,.045,.061))
	for j in 2:
		var stove:=Vector3(1.26+j*.51,.906,-1.96)
		f.paint(IRON)
		f.rod(stove,stove+Y*.023,.212,-1.,28)
		f.paint(ALLOY)
		f.ring(stove+Y*.026,Y,.188,.01)
	f.pipe([Vector3(-1.45,.9,-2.14),Vector3(-1.45,1.31,-2.14),Vector3(-1.45,1.31,-1.86),Vector3(-1.45,1.19,-1.86)],.026)
	box(IRON,Vector3(-1.45,.904,-1.89),Vector3(.86,.016,.432),32)
	var c:=Z*.48
	box(timber,c+Y*.817,Vector3(2.94,.108,1.14),23)
	k.collider(c+Y*.435,Vector3(2.93,.87,1.13))
	for j in [-1.,1.]:
		box(IRON,Vector3(j*1.12,.4,.48),Vector3(.13,.81,.89),32)
		for s in [-1.,1.]:
			_seat(c+Vector3(j*.82,0,s*.976),PI if s>0. else 0.)
			k.loose.append([C.PLATE,c+Vector3(j*.82,.871,s*.325)])
		lantern(Vector3(j*.66,2.36,.47),.25)
	for j in 4:k.loose.append([[C.MISO,C.SOUP,C.TIN,C.SYRUP][j],Vector3(-2.69+j*.31,.9,-2.)])
	k.loose.append([C.FRUIT,c+Y*.871])

func _shelf(p:Vector3,w:float):
	box(shade,p+Y*1.38,Vector3(w,2.76,.16),23)
	k.collider(p+Vector3(0,1.38,.152),Vector3(w,2.76,.51))
	for j in 6:
		var line:=p+Vector3(0,.24+j*.465,.141)
		box(timber,line,Vector3(w,.061,.47),23)
		beam(line+Vector3(0,-.038,.206),Vector3(w-.15,.012,.025),.81)
		for i in int(w/.113)-1:
			if (i+j*5)%17>12 or j==5:continue
			var h:=rng.randf_range(.208,.394)
			var spine:Color=[tone,pale,IRON,MILK,timber,Color("803e2c"),Color("32455c")][rng.randi()%7]
			var pt:=line+Vector3(-w*.5+.114+i*.113,h*.5+.03,.06+.044*sin(float(i+j)))
			box(spine,pt,Vector3(.102,h,.21),24)
			var foil:=BRASS if i%3==0 else (shade if spine==MILK else pale)
			for offset in [.082,.21]:
				box(foil,pt+Vector3(0,h*(offset-.38),.106),Vector3(.082,.006,.004),32)
			box(foil,pt+Vector3(0,h*.14,.106),Vector3(.038,h*.24,.004),23)

func _sofa(at:Vector3):
	k.seating(1,at+Y*.027,Vector3(2.448,1.032,.98))
	for side in [-1.,1.]:
		var pt:=at+Vector3(side*.714,.713,.038)
		cushion(tone if side<0. else shade,pt,Vector3(.423,.394,.178),Basis(X,-.41)*Basis(Z,.186*side))
	var sideboard:=at+X*1.715
	_round(sideboard,.324,.561)
	k.loose.append([C.BOOK,sideboard+Y*.561,.22])

func _round(at:Vector3,r:float,h:float):
	f.paint(BRASS,.36,.57)
	f.turned(at,[Vector2(r*.72,.024),Vector2(r*.72,.045),Vector2(r*.68,.064),Vector2(.182,.091),Vector2(.13,.147),Vector2(.102,h-.149),Vector2(.116,h-.121),Vector2(.196,h-.091),Vector2(r*.83,h-.061)],32)
	f.paint(IRON,.24,.7)
	f.rod(at+Y*(h-.081),at+Y*(h-.061),r*.92,-1.,36)
	f.paint(BRASS,.25,.67)
	f.ring(at+Y*(h-.043),Y,r,.008,40,5)
	shell.paint(pale,.4,.17,0.,27)
	shell.rod(at+Y*(h-.061),at+Y*h,r,-1.,40)
	k.collider(at+Y*h*.5,Vector3(r*1.75,h,r*1.75))

func _reading():
	_shelf(Vector3(0,0,-2.35),5.83)
	_sofa(-Z*.75)
	_round(Vector3(-.51,0,.755),.6,.47)
	k.loose.append([C.BOOK,Vector3(-.61,.47,.79)])
	k.loose.append([C.TEA,Vector3(-.27,.47,.67)])
	k.seating(0,Vector3(1.91,.027,.67),Vector3(.898,1.08,.81),Basis(Y,-1.86))
	_pot(Vector3(-2.61,0,-.63))
	lantern(Vector3(1.92,2.39,.72),.33)

func _cinema():
	_panel()
	_cabinet(Vector3(0,0,-1.91),4.06)
	box(IRON,Vector3(0,1.93,-2.24),Vector3(3.21,1.84,.11),32)
	box(shade,Vector3(0,1.93,-2.17),Vector3(3.13,1.76,.04),6)
	for j in 41:
		var h:=.072+.817*absf(sin(.316*j)*cos(.514*j))
		beam(Vector3((j-20)*.064,1.928,-2.137),Vector3(.033,h,.015),.62)
	for s in [-1.,1.]:
		var v:=Vector3(s*2.47,.81,-1.8)
		box(IRON,v,Vector3(.56,1.62,.63),32)
		k.collider(v,Vector3(.56,1.62,.63))
		for y in [-.33,.218,.561]:
			f.paint(ALLOY)
			f.ring(v+Y*y+Z*.33,Z,.098 if y>.5 else .188,.02,24,6)
		k.seating(0,Vector3(.995*s,.027,.25),Vector3(.92,1.144,.866),Basis(Y,PI))
	k.loose.append([C.RADIO,Vector3(-1.45,.9,-1.93)])

func _winter():
	for s in [-1.,1.]:
		var c:=Vector3(2.13*s,0,0)
		box(pale,c+Y*.328,Vector3(1.29,.656,4.4),27)
		box(shade,c+Y*.66,Vector3(1.21,.051,4.3),23)
		k.collider(c+Y*.626,Vector3(1.29,1.25,4.4))
		for j in 6:Plants.pot(f,c+Vector3(sin(j*7.)*.178,.698,-1.73+j*.681),.79+.454*(j%3),region)
		for z in [-1.66,1.66]:post(c+Z*z+Y*2.53,c+Z*z+Y*3.54,.018,IRON)
		beam(c+Y*2.52,Vector3(.32,.063,3.77))
	_round(-Z*1.32,.711,.83)
	for i in 3:k.loose.append([[C.SEED,C.REEF,C.POT][i],Vector3((i-1)*.36,.83,-1.3)])

func _lab():
	_panel()
	_cabinet(Vector3(0,0,-1.88),5.78)
	for j in 8:
		box(IRON,Vector3((j-3.5)*.72,1.915,-2.23),Vector3(.69,1.24,.22),32)
		for i in 7:beam(Vector3((j-3.5)*.72-.22,1.5+i*.132,-2.099),Vector3(.16+sin(i+j)*.088,.029,.054),.711)
	_round(-Z*.26,1.04,.912)
	var p:=Vector3(0,1.67,-.26)
	f.paint(ALLOY,.26,.59)
	for j in 4:f.ring(p,Vector3(.52*j,1.,sin(j*1.73)),.52+j*.084,.017,40,6)
	f.paint(light,.23,.47,.94)
	f.ball(p,Vector3.ONE*.251,32,16)
	for i in 5:k.loose.append([[C.GYRO,C.LENS,C.SCAN,C.SCOPE,C.ROTOR][i],Vector3(-1.53+i*.73,.9,-1.81)])
	_seat(Vector3(1.97,0,.026),-1.44)

func _office():
	_shelf(Vector3(-1.62,0,-2.36),2.87)
	_cabinet(Vector3(1.48,0,-2.02),2.75)
	for s in [-1.,1.]:
		var v:=Vector3(1.62*s,0,-.32)
		_cabinet(v,2.12)
		box(IRON,v+Y*1.38,Vector3(1.48,.82,.123),32)
		box(tone,v+Y*1.38+Z*.07,Vector3(1.43,.77,.018),6)
		for i in 7:beam(v+Vector3(-.24,1.135+i*.071,.082),Vector3(.29+.114*(i%4),.017,.013),.81)
		k.seating(0,v+Z*1.114+Y*.027,Vector3(.732,.942,.747),Basis(Y,PI))
		k.loose.append([C.TABLET,v+Vector3(.41,.9,.211)])
		lantern(v+Y*2.626,.21)

func _tea():
	_panel()
	for j in [-1.,1.]:
		var c:=Vector3(j*1.59,0,-.39)
		_round(c,.714,.763)
		_seat(c-Z*1.132,0.)
		_seat(c+Z*1.132,PI)
		lantern(c+Y*2.36,.32)
		for s in [-1.,1.]:k.loose.append([C.TEA,c+Vector3(.16*s,.763,s*.26)])
	_pot(Vector3(2.81,0,-1.79))

func _collection(id:int):
	# Ground-floor exhibits opposite the arch from the lift lobby.
	_panel()
	for s in [-1.,1.]:
		_cabinet(Vector3(2.31*s,0,-1.94),1.2)
		lantern(Vector3(2.31*s,2.46,-1.92),.219)
		k.loose.append([[C.GAUGE,C.SEED,C.REEF,C.QUARTZ,C.SCOPE][id],Vector3(2.31*s,.9,-1.94)])
	var at:=Vector3(0,0,-.54)
	_round(at,1.37,.569)
	at+=Y*.57
	match id:
		0:
			# A small physical maquette of the exchange district.
			for x in range(-3,4):
				for z in range(-3,4):
					var v:=at+Vector3(x,0,z)*.26
					if v.distance_to(at)>1.136:continue
					var h:=.14+rng.randf_range(.39,1.65)*(1.1-v.distance_to(at)*.67)
					box(BRASS if z%3 else ALLOY,v+Y*h*.5,Vector3(.197,h,.197),32)
					for j in int(h*9.):
						beam(v+Y*(j*.11+.064),Vector3(.213,.012,.213),.48)
			for j in 5:
				f.paint(light,.24,.46,.6)
				f.ring(at+Y*.009,Y,1.14+j*.043,.008,56,4)
		1:
			shell.paint(timber,.7,.04,0.,23)
			shell.rod(at,at+Y*.18,.91,1.,32)
			f.paint(Color("4d6638"))
			f.ball(at+Y*.188,Vector3(.99,.142,.99))
			f.paint(Color("5e3826"))
			f.rod(at+Y*.21,at+Vector3(.16,1.16,0),.171,.096,10)
			for j in 12:
				var v:=Vector3(cos(j*2.4),0,sin(j*2.4))
				var tip:=at+v*(1.11-j*.069)+Y*(1.11+j*.11)
				var base:=at+Vector3(.12,.85,0)
				var elbow:=base.lerp(tip,.54)-Y*.171
				f.paint(Color("563225"))
				f.rod(base,elbow,.075,.047,9)
				f.rod(elbow,tip,.051,.012,8)
				Plants.tuft(f,at+v*.79+Y*.239,.29,0,9)
				for n in 18:
					var q:=tip+Vector3(rng.randf_range(-.326,.326),rng.randf_range(-.13,.126),rng.randf_range(-.33,.33))
					f.paint(Color("694937"))
					f.rod(tip,q,.009,.004,4,false)
					var axis:=Basis(Y,rng.randf()*TAU)*Basis(X,rng.randf_range(-.6,1.32))
					for i in 5:
						var rot:=axis*Basis(Y,i*TAU/5.)
						var end:=q+rot.x*.063+rot.y*.031
						f.paint(Color("bd6472").lerp(Color("ffe5cd"),rng.randf_range(.29,.97)),.73)
						var k0:=f._pos.size()
						for pt in [q,q+rot.x*.036+rot.z*.027,end,q+rot.x*.036-rot.z*.027]:
							f._v(pt,rot.y,Vector2.ZERO,Vector2.ONE)
						f._idx.append_array(PackedInt32Array([k0,k0+2,k0+1,k0,k0+3,k0+2,k0,k0+1,k0+2,k0,k0+2,k0+3]))
					f.paint(Color("465828"),.67)
					f.ball(q-axis.y*.046,Vector3(.089,.013,.029),5,3,axis)
		2:
			f.paint(Color("2a9099"),.126,.48,.19)
			f.rod(at,at+Y*.082,1.23,-1.,44)
			for j in 14:
				var start:=at+Vector3(cos(j*2.4),0,sin(j*2.4))*rng.randf_range(.168,.86)
				var h:=rng.randf_range(.43,1.67)
				for n in 6:
					var p:=start+Y*h*(n+1)/6.
					f.paint([Color("f88d63"),Color("57a6a1"),Color("c94f42")][j%3])
					f.rod(p-Y*h/6.,p,.076-.009*n,.061-.009*n,8)
					var tip:=p+Vector3(sin(j+n)*.23,.29,cos(n+j)*.26)
					f.rod(p,tip,.037,.012,7)
					f.paint(light,.33,.18,.48)
					f.ball(tip,Vector3.ONE*.042,8,4)
			for i in [0.,2.13]:f.ring(at+Y*i,Y,1.29,.038,56,6)
		3:
			f.paint(BRASS,.36,.63)
			f.turned(at,[Vector2(.48,0),Vector2(.27,.38),Vector2(.59,.74),Vector2(.612,.857)],32)
			var center:=at+Y*1.294
			f.paint(light,.44,.22,.73)
			f.ball(center,Vector3.ONE*.491,32,16)
			for i in 32:
				var radial:=Vector3(cos(i*TAU/32.),sin(i*TAU/32.),0.)
				f.paint(BRASS,.22,.64)
				f.rod(center+radial*.742,center+radial*(1.01 if i%2 else 1.28),.07,.023,9)
			f.ring(center,Z,.672,.087,48)
		4:
			var centre:=at+Y*1.245
			post(at,centre,.081,BRASS)
			f.paint(light,.4,.24,.69)
			f.ball(centre,Vector3.ONE*.426,32,16)
			for j in 6:
				var axis:=Vector3(.21*j,1.,sin(j*1.3)).normalized()
				f.paint(BRASS,.41,.69)
				f.ring(centre,axis,.566+j*.16,.021,48,7)
				f.paint([tone,ALLOY,timber][j%3],.26,.4)
				f.ball(centre+axis.cross(X).normalized().rotated(axis,2.4*j)*(.566+j*.16),Vector3.ONE*(.11+.041*(j%3)))
	k.collider(at+Y*1.25,Vector3(2.29,2.5,2.25))
