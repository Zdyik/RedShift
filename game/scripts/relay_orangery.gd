extends RefCounted
## A planted glass arcade across the boulevard. Two capitals share the
## existing lamp footings. Keep the 17 m and 26 m flyways above the roof.
const F=preload("res://scripts/relay_forge.gd")
const G=preload("res://scripts/relay_garden.gd")
const W=preload("res://scripts/relay_works.gd")
const B=preload("res://scripts/relay_botany.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const JADE:=Color("165450")
const DEEP:=Color("182d34")
const HONEY:=Color("ffd9a0")
const BRASS:=Color("c4924f")
const CREAM:=Color("e8d4a6")
const OAK:=Color("7b4528")
const MOBILITY:=Color("7ad9b5")

static func _arc(f:F,face:float):
	# Rising ribs, webbing between the chords and warm inset rail.
	var last:=Vector3.ZERO
	var chord:=Vector3.ZERO
	for i in 25:
		var t:=(i-12)/12.
		var v:=Vector3(2.542*face,10.296-3.438*pow(absf(t),2.48),t*8.48)
		var upper:=Vector3(v.x,10.59,v.z)
		if i>0:
			f.paint(JADE,.39,.47)
			f.rod(last,v,.189,-1.,8,false)
			f.paint(BRASS,.3,.69)
			f.rod(last+X*.166*face,v+X*.166*face,.061,-1.,6,false)
			f.paint(HONEY,.28,.17,1.44)
			f.rod(last-Y*.181,v-Y*.181,.046,-1.,5,false)
			if i<9 or i>16:
				f.paint(JADE,.39,.4)
				f.rod(v,upper,.078,-1.,6,false)
				f.rod(last if i%2 else chord,upper if i%2 else v,.047,-1.,5,false)
		last=v
		chord=upper
	for s:float in [-1.,1.]:
		var shoulder:=Vector3(face*2.54,6.84,s*8.48)
		f.paint(JADE,.37,.36)
		f.rod(shoulder,shoulder+Y*3.88,.236,.192,8)
		f.rod(shoulder,shoulder+Vector3(0,3.85,7.2*s),.206,.11,8)
		f.paint(BRASS,.33,.72)
		f.ring(shoulder+Y*1.11+Z*s*2.28,X,.873,.074,19,5)
		for z in [1.144,3.264,4.33,5.43]:
			var start:=shoulder+Vector3(0,z*.536,z*s)
			f.rod(start,Vector3(start.x,10.61,start.z),.062,-1.,6,false)
		for y in [.06,.51,3.51]:
			f.rod(shoulder+Y*y,shoulder+Y*(y+.134),.281,-1.,8)
		# Suspended broadsides are fixed to the outer cantilever.
		var clip:=Vector3(3.33*face,10.61,14.72*s)
		f.rod(clip,clip-X*face*1.029,.083,-1.,6)
		f.rod(clip,clip-Y*1.047,.041,-1.,6)
		f.rod(clip-Y*.93-Z*1.228,clip-Y*.93+Z*1.228,.052,-1.,7)
		f.rod(clip-Y*5.78-Z*1.13,clip-Y*5.78+Z*1.13,.046,-1.,7)

static func _clock(f:F,face:float):
	var c:=Vector3(face*3.194,12.32,0)
	f.paint(DEEP,.32,.45)
	f.rod(c-X*.581*face,c,1.93,2.064,40)
	f.paint(BRASS,.3,.79)
	f.ring(c,X,1.933,.122,48,6)
	f.ring(c+X*.038*face,X,1.604,.041,48,5)
	# Dark porcelain with a brass chapter ring. Light the indices, not
	# the whole dial, so the hands survive atmospheric bloom at eye level.
	f.paint(Color("0c343e"),.37,.17)
	f.rod(c,c+X*.08*face,1.749,-1.,48)
	var dial:=c+X*.107*face
	f.paint(BRASS,.29,.71)
	f.ring(dial,X,1.236,.027,40,4)
	f.ring(dial,X,.513,.023,28,4)
	for i in 60:
		var a:=TAU*i/60.
		var dir:=Vector3(0,cos(a),sin(a))
		var big:=i%5==0
		f.paint(HONEY if big else CREAM,.34,.24,.65 if big else .23)
		f.box(dial+dir*(1.465 if big else 1.553),Vector3(.048,.312 if big else .144,.103 if big else .039),Basis(X,a))
		if big:
			f.paint(BRASS,.29,.65)
			f.rod(dial+dir*.51,dial+dir*1.231,.017,-1.,4,false)
	f.paint(HONEY,.35,.14,.86)
	dial+=X*.096*face
	for arm in [Vector3(0,.724,.813*face),Vector3(0,.884,-1.106*face)]:
		f.rod(dial-arm*.21,dial+arm,.098,.044,6)
	f.paint(BRASS,.28,.78)
	f.rod(dial-X*.12,dial+X*.12,.162,-1.,12)
	f.paint(HONEY,.32,.09,.73)
	f.ring(c-X*.117*face,X,2.039,.042,48,4)

static func _iron()->Mesh:
	var f:=F.new()
	f.paint(DEEP,.36,.51)
	f.box(Y*10.846,Vector3(5.32,.634,37.84))
	f.paint(OAK,.49,.09,0.,F.TIMBER)
	for k in 13:
		f.box(Vector3(.397*(k-6),10.469,0),Vector3(.372,.117,37.64))
	for i in 21:
		var z:float=(i-10)*1.86
		f.paint(JADE,.44,.35)
		f.box(Vector3(0.,10.377,z),Vector3(5.432,.198,.216))
		if i%2:
			f.paint(HONEY,.31,.07,1.7)
			f.box(Vector3(0,10.263,z),Vector3(3.969,.055,.096))
	for s:float in [-1.,1.]:
		var base:=Vector3(0,5.555,s*8.48)
		f.paint(JADE,.37,.41)
		var foot:=Vector3(0,0,8.48*s)
		f.turned(foot,[Vector2(.344,.06),Vector2(.331,.44),Vector2(.253,.72),Vector2(.213,4.632),Vector2(.273,5.01),Vector2(.41,5.48),Vector2(.41,5.65)],12)
		f.paint(BRASS,.28,.72)
		for h in [.391,.518,2.78,4.72,5.14]:
			f.rod(foot+Y*h,foot+Y*(h+.093),.34 if h<1. or h>5. else .269,-1.,12)
		f.paint(JADE,.37,.41)
		f.rod(base,base+Y*5.13,.178,.357,10)
		for side:float in [-1.,1.]:
			var arm:=base+Vector3(2.54*side,1.34,0)
			f.rod(base+Y*.19,arm,.156,.237,7)
			f.rod(arm,base+Y*3.06,.114,.104,7)
			f.rod(base+Y*.88,base+Vector3(side*2.42,4.85,0),.104,.083,7)
		f.paint(BRASS,.33,.72)
		for h in [5.865,6.839,7.374,9.84]:
			f.rod(Vector3(0,h,s*8.48),Vector3(0,h+.151,s*8.48),.387,-1.,10)
		_arc(f,s)
		# The glazed arcade is open at both ends to the orchard decks.
		f.paint(JADE,.37,.49)
		f.box(Vector3(2.639*s,10.961,0),Vector3(.183,.714,37.5))
		f.box(Vector3(2.494*s,13.909,0),Vector3(.238,.37,21.2))
		f.paint(BRASS,.33,.61)
		for y in [10.63,11.26,12.21]:
			f.rod(Vector3(2.746*s,y,-18.78),Vector3(2.746*s,y,18.78),.064,-1.,8)
		for i in 41:
			var z:float=(i-20)*.916
			f.paint(JADE,.32,.47)
			f.box(Vector3(2.624*s,11.73,z),Vector3(.091,1.17,.092))
			if i%2:continue
			f.paint(BRASS,.28,.69)
			f.ring(Vector3(2.644*s,11.751,z),X,.389,.039,12,4)
		_clock(f,s)
		# Expanded stone-edged end planters with a root volume below the deck.
		var p:=Vector3(0,10.66,s*15.269)
		f.paint(JADE,.41,.36)
		f.turned(p,[Vector2(.13,-1.24),Vector2(1.49,-1.08),Vector2(2.74,-.24),Vector2(3.04,.817),Vector2(2.97,1.442)],24)
		f.paint(BRASS,.32,.66)
		f.ring(p+Y*1.38,Y,3.008,.107,28,6)
		f.ring(p-Y*.21,Y,2.74,.119,28,6)
		f.paint(DEEP,.81)
		f.rod(p+Y*1.36,p+Y*1.411,2.987,-1.,22)
		f.paint(HONEY,.31,.01,1.23)
		f.ring(p-Y*.397,Y,2.496,.084,28,5)
	# Boiler-plate ribs and a raised ridge vent. No ceiling above 15.24 m.
	for j in 11:
		var z:float=(j-5)*2.071
		for s:float in [-1.,1.]:
			f.paint(JADE,.36,.32)
			var base:=Vector3(s*2.49,11.23,z)
			var cornice:=base+Y*2.86
			f.rod(base,cornice,.095,-1.,7)
			f.rod(cornice,Vector3(0.,15.01,z),.102,-1.,7)
			f.paint(BRASS,.3,.7)
			f.rod(base+Y*1.93,cornice-X*s*.754,.041,-1.,6,false)
	f.paint(JADE,.33,.48)
	f.box(Vector3(0,15.,0),Vector3(.341,.236,21.488))
	for y in [12.4,13.41]:
		for s:float in [-1.,1.]:
			f.paint(CREAM,.34,.31)
			f.rod(Vector3(s*2.49,y,-10.4),Vector3(s*2.49,y,10.4),.041,-1.,5)
	return f.mesh()

static func _glass()->Mesh:
	var f:=F.new()
	for s:float in [-1.,1.]:
		var rot:=Basis(Y,s*PI*.5)
		f.panel(Vector3(2.489*s,12.612,0),Vector2(20.717,2.91),rot)
		f.panel(Vector3(1.247*s,14.549,0),Vector2(20.717,2.657),rot*Basis(X,-1.219))
	return f.mesh()

static func _ivy()->Mesh:
	var f:=F.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=700264
	for face:float in [-1.,1.]:
		for j in 39:
			if absi(j-19)<4:continue
			var z:float=(j-19)*.696
			var root:=Vector3(face*2.69,11.39,z)
			B.tuft(f,root,rng.randf_range(.49,1.264),rng.randi_range(0,3),7)
			if j%3==0:continue
			var p:=root
			var steps:=rng.randi_range(4,14)
			for k in steps:
				var q:=p+Vector3(face*(.019+.048*sin(k)),.018 if k==0 else -.176,rng.randf_range(-.113,.074))
				if k==0:q.x+=face*.275
				f.paint(Color("354d2a"),.73)
				f.rod(p,q,.023,.016,4,false)
				for side:float in [-1.,1.]:
					var hue:=Color("39682a").lerp(Color("92ae49"),rng.randf())
					if j%4==0 and k<3:hue=Color("edafa4")
					var tip:=q+Vector3(face*.16,rng.randf_range(-.35,-.108),side*rng.randf_range(.16,.38))
					B.blade(f,hue,q,tip,Vector3(.03*face,.126,.092*side),X*face*.085)
				p=q
	return f.mesh()

static func build(host:Node3D,body:StaticBody3D,deck:int,hubs:Array,flags:Array):
	if hubs.is_empty():return
	var lamps:=[[Vector3(0.,12.21,0.),14.,HONEY,1.34],[Vector3(0.,9.41,-8.7),9.,HONEY,1.68],[Vector3(0.,9.41,8.7),9.,HONEY,1.68]]
	F.many(host,"Conservatory",_iron(),W.lit(lamps),hubs,[],359.,true,0.,168.)
	F.many(host,"Greenhouse",_glass(),Mats.sm("relay_greenhouse"),hubs,[],277.,false,0.,170.)
	F.many(host,"HangingVines",_ivy(),Mats.sm("relay_prop"),hubs,[],154.,false,0.,126.)
	var orchard:=[[],[]]
	var deck_shape:=BoxShape3D.new()
	deck_shape.size=Vector3(5.34,.683,37.84)
	var cabin:=BoxShape3D.new()
	cabin.size=Vector3(4.975,3.424,20.722)
	var bed:=CylinderShape3D.new()
	bed.radius=2.976
	bed.height=2.49
	var pier:=CylinderShape3D.new()
	pier.radius=.288
	pier.height=10.66
	var owner:int
	for tr:Transform3D in hubs:
		# Share the same shapes across all crossings. Keep the cabs clear
		# below and the express clear overhead, including on curved decks.
		owner=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,tr.translated_local(Y*10.846))
		body.shape_owner_add_shape(owner,deck_shape)
		owner=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,tr.translated_local(Y*12.89))
		body.shape_owner_add_shape(owner,cabin)
		for side:float in [-1.,1.]:
			owner=body.create_shape_owner(body)
			body.shape_owner_set_transform(owner,tr.translated_local(Vector3(0.,5.33,8.48*side)))
			body.shape_owner_add_shape(owner,pier)
			var root:=tr.translated_local(Vector3(0,12.01,15.269*side))
			owner=body.create_shape_owner(body)
			body.shape_owner_set_transform(owner,root.translated_local(-Y*1.223))
			body.shape_owner_add_shape(owner,bed)
			orchard[0].append(root.rotated_local(Y,side*1.87).scaled_local(Vector3(1.21,1.01,1.21)))
			for face:float in [-1.,1.]:
				var at:=root.translated_local(Vector3(face*1.86,.0,-.957*side))
				orchard[1].append(at.rotated_local(Y,face*2.53).scaled_local(Vector3(1.36,1.19,1.36)))
				var anchor:=tr.translated_local(Vector3(3.33*face,7.255,14.72*side)).rotated_local(Y,PI if face>0. else 0.)
				flags.append(anchor.scaled_local(Vector3(1.,2.5,2.51)).translated_local(Vector3(0,-3.75,-.699)))
	for i in 2:
		var tree:=G.tree(i*2,330+i*21+deck)
		var leaves:=Mats.sm("relay_leaf",{"tint":Color("bad981") if i==0 else Color("a1b969"),"petals":.0 if i==0 else .64,"petal":Color("ffaeae") if deck==3 else Color("f8c487")})
		F.many(host,"OrchardCrown",tree[1],leaves,orchard[i],[],313.,true,0.,166.)
		F.many(host,"OrchardBark",tree[0],G.bark_material(),orchard[i],[],317.,true,0.,166.)
