extends RefCounted
## Components shared along the garden streets. Their origins are the same
## pole sockets and shop centre lines as the street collision assemblies.
const F=preload("res://scripts/relay_forge.gd")
const Plants=preload("res://scripts/relay_botany.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLACK:=Color("1a242a")
const COPPER:=Color("b37c42")
const GOLD:=Color("ffd895")

static func festoon(deck:int)->Mesh:
	var f:=F.new()
	# Mast extensions and stays, supported by two opposing lamp posts.
	for s in [-1.,1.]:
		var base:=Vector3(0,5.61,s*8.48)
		f.paint(BLACK,.46,.55)
		f.rod(base,base+Y*2.87,.098,.059,8)
		f.rod(base-Z*s*.92,base+Y*1.88,.035,-1.,5)
		f.paint(COPPER,.36,.72)
		for y in [.23,1.9,2.67]:
			f.rod(base+Y*y,base+Y*(y+.13),.115,-1.,8)
		f.ball(base+Y*2.91,Vector3(.123,.154,.123),8,5)
	# The same material draws both fixed metalwork and the suspended
	# lights. UV2 carries a support number and the attached part.
	for k in f._uv2.size():f._uv2[k]=Vector2(0,-1)
	var prev:=Vector3.ZERO
	for i in 25:
		var t:=(i-12)/12.
		var node:=Vector3(0.,6.53+t*t*1.83,8.48*t)
		f.paint(BLACK,.54,.39)
		if i>0:
			var wire:=f._pos.size()
			f.rod(prev,node,.024,-1.,5,false)
			for k in range(wire,f._pos.size()):f._uv2[k]=Vector2(i-1+(k-wire)%2,0)
		prev=node
		if i==0 or i==24:continue
		var start:=f._pos.size()
		if (i-2)%4!=0:
			f.rod(node,node-Y*.144,.032,-1.,5,false)
			f.paint(GOLD,.38,.04,3.37)
			f.ball(node-Y*.186,Vector3(.079,.103,.079),6,4)
			for k in range(start,f._pos.size()):f._uv2[k]=Vector2(i,1)
			continue
		var centre:=node-Y*(.62+.11*sin(i*3.72))
		f.rod(node,centre+Y*.34,.019,-1.,5,false)
		var crimson:Color=[Color("f07739"),Color("e34824"),Color("dfa645"),Color("e57327"),Color("c74b31")][deck-2]
		f.paint(GOLD if i%8==2 else crimson,.69,.01,1.61 if i%8==2 else 1.43)
		f.turned(centre,[Vector2(.147,-.367),Vector2(.251,-.268),Vector2(.302,-.14),Vector2(.304,.126),Vector2(.251,.268),Vector2(.147,.367)],12)
		for s in [-1.,1.]:
			f.paint(BLACK,.46,.32)
			f.rod(centre+Y*.342*s,centre+Y*.411*s,.183,.154,10)
			f.paint(COPPER,.36,.64)
			f.ring(centre+Y*.267*s,Y,.252,.014,12,3)
		f.rod(centre-Y*.405,centre-Y*.51,.037,-1.,5)
		for k in range(start,f._pos.size()):f._uv2[k]=Vector2(i,2)
		f.paint(crimson,.81,.0,.26)
		var tassel:=f._pos.size()
		f.rod(centre-Y*.505,centre-Y*.717,.036,.075,6)
		for k in range(tassel,f._pos.size()):f._uv2[k]=Vector2(i,3)
	return f.mesh()

static func loggia(seed_id:int)->Mesh:
	var f:=F.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=6835+31*seed_id
	# Planter shelf, cantilevers, timber fascia, fluted guard and rail cap.
	f.paint(BLACK,.45,.41)
	f.box(Vector3(0,-.14,.955),Vector3(5.83,.231,1.69))
	for x in [-2.5,-.74,.74,2.5]:
		f.rod(Vector3(x,-.814,.16),Vector3(x,-.18,1.598),.078,-1.,5)
		f.box(Vector3(x,-.42,.24),Vector3(.17,.98,.208))
	f.paint(Color("8c4729") if seed_id==0 else Color("376055"),.53,.05,0.,32)
	for j in 3:f.box(Vector3(0.,.049+j*.124,1.625),Vector3(5.76,.113,.397))
	for s in [-1.,1.]:f.box(Vector3(s*2.81,.164,.83),Vector3(.147,.389,1.32))
	f.paint(COPPER,.39,.58)
	for j in 21:
		var p:=Vector3((j-10)*.284,.31,1.587)
		f.rod(p,p+Y*.616,.018,-1.,4,false)
	f.rod(Vector3(-2.899,.949,1.587),Vector3(2.899,.949,1.587),.052,-1.,8)
	for s in [-1.,1.]:
		f.rod(Vector3(2.85*s,.949,1.587),Vector3(2.85*s,.949,.13),.048,-1.,7)
	f.paint(GOLD,.32,.09,.95)
	f.box(Vector3(0,-.263,1.679),Vector3(5.53,.034,.072))
	for j in 14:
		var base:=Vector3((j-6.5)*.394,.302,rng.randf_range(1.48,1.73))
		Plants.tuft(f,base,rng.randf_range(.45,1.29),rng.randi_range(0,3),8)
		if rng.randf()<.29:continue
		var p:=base+Z*.295+Y*.135
		f.paint(Color("38502d"),.79)
		f.rod(base,p,.026,-1.,4,false)
		var ends:=rng.randi_range(4,10)
		for k in ends:
			var q:=p+Vector3(rng.randf_range(-.096,.096),-.137,.046*cos(k*2.31))
			f.paint(Color("38502d"),.79)
			f.rod(p,q,.017,-1.,4,false)
			for s in [-1.,1.]:
				var hue:=Color("406927").lerp(Color("a6b84b"),rng.randf()*.76)
				if k==2 and seed_id==1:hue=Color("e79176")
				var end:=p+Vector3(s*rng.randf_range(.073,.215),rng.randf_range(-.227,-.096),rng.randf_range(.057,.186))
				var breadth:=rng.randf_range(.034,.084)
				var span:=Vector3(breadth*s,breadth*.81,rng.randf_range(-.045,.045))
				if k%3==1:Plants._frond(f,hue,p,end,span,.037)
				else:Plants.blade(f,hue,p,end,span,Z*.037)
			p=q
	return f.mesh()
