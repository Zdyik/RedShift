extends RefCounted
## A small neighbourhood of stationary volumes in survey coordinates.
## Refresh only when crossing a grid boundary. The outer ring has already
## faded to zero by the time its fog nodes are recycled.
const Air=preload("res://scripts/local_air.gd")
const TILE:=56.
const INNER:=48.
const OUTER:=88.
var bank:Dictionary={}
var tile:=Vector2i.MAX
var last_eye:=Vector3.INF
var last_offset:=Vector2.INF
var last_period:=-1
var entries:Array[Dictionary]=[]
var spare:Array[FogVolume]=[]
var active:=false
var region:=0.

func _place(at:Vector2,y:float,span:Vector3,density:float,tint:Color)->void:
	entries.append({"p":Vector3(at.x,y,at.y),"span":span,"density":density,"tint":tint})

func _jing(a,at:Vector2,seed_value:int)->void:
	var s:Dictionary=a.sites[a.cell(at)]
	var local:Vector2=at-s.pos
	var terrain:Vector3=a.sample(at)
	var altitude:=maxf(terrain.x,.0)
	if s.city>=0 and maxf(absf(local.x),absf(local.y))<500.:
		# Keep the street centre clear. Corners of gardens and the gate
		# have their own low volumes below the trees.
		return
	if terrain.x<2.1 or (s.city in [0,1] and absf(local.y-656.)<32.):
		_place(at,altitude+.94,Vector3(49.,6.2,29.),.0068,Color("c7dfe3"))
	elif terrain.x<93. and absf(terrain.z)<.16 and seed_value%4!=0:
		_place(at,altitude+4.3,Vector3(39.,16.,32.),.0056,Color("e4e9d4"))

func _brumere(a,at:Vector2,seed_value:int)->void:
	var k:int=a.nearest(at)
	var delta:Vector2=at-a.CITIES[k]
	var h:Vector3=a.sample(at)
	if a.urban_distance(delta,k)<a.RADIUS[k]:
		if absf(delta.y)<28. or seed_value%4==0:
			_place(at,h.x+2.8,Vector3(31.,9.7,17.),.0068,Color("dad2c6"))
	elif h.x<1.9:
		_place(at,maxf(.0,h.x)+.83,Vector3(51.,5.1,31.),.011,Color("c3d5e4"))
	elif h.x<180. and seed_value%5!=0:
		_place(at,h.x+4.,Vector3(42.,15.,35.),.006,Color("d3ddcb"))

func _landmarks(a,eye:Vector2)->void:
	if region<.5:
		var site:Dictionary=a.sites[a.cell(eye)]
		var c:Vector2=site.pos
		if site.city==0:
			# The fig hollow's floor, open crown gap and fine spray
			# near the base of the falls have different moisture loads.
			for q in [Vector2(43.,906.),Vector2(58.,917.),Vector2(72.,928.)]:
				if (c+q).distance_to(eye)>140.:continue
				var h:float=a.sample(c+q).x
				_place(c+q,h+5.6,Vector3(24.,20.,21.),.0067,Color("e6ebd4"))
			_place(c+Vector2(-125.,336.),95.,Vector3(24.,15.,24.),.013,Color("d9e7e7"))
		if site.city>=0:
			var y:float=a.site_y(site)
			_place(c+Vector2(14.,531.),y+4.8,Vector3(18.,14.,24.),.0043,Color("ede5ca"))
			_place(c+Vector2(.0,468.),y+3.9,Vector3(26.,14.,18.),.0082,Color("ffebcc"))
			if site.city<2:
				for q in [Vector2(82.,647.),Vector2(-39.,650.),Vector2(9.,661.)]:
					_place(c+q,1.75,Vector3(54.,7.4,28.),.0084,Color("d8e7ed"))
		if site.sacred:
			var point:Vector2=c+a.TREE
			_place(point,a.sample(point).x+5.2,Vector3(32.,19.,30.),.0062,Color("f3e3c8"))
	else:
		var city:Vector2=a.CITIES[a.nearest(eye)]
		var grade:float=a.grade(city.y)
		for q in [Vector2(-23.,5.),Vector2(21.,6.)]:
			_place(city+q,grade+3.6,Vector3(31.,13.,20.),.015,Color("e2d3bd"))
		_place(city+Vector2(0.,40.),grade+2.65,Vector3(29.,11.,24.),.009,Color("eadbc5"))
		_place(a.PIER+Vector2(6.,22.),1.38,Vector3(46.,6.8,31.),.012,Color("bdd3df"))
		# Woodland at the northern junction.
		for q in [Vector2(-49.,9.),Vector2(-33.,23.)]:
			var point:Vector2=a.SWITCH+q
			if point.distance_to(eye)<140.:
				_place(point,a.sample(point).x+4.9,Vector3(29.,19.,28.),.009,Color("e8e4cc"))

func _scan(a)->void:
	entries.clear()
	var centre:=Vector2(tile)*TILE
	_landmarks(a,centre)
	for z in range(-2,3):
		for x in range(-2,3):
			var k:=tile+Vector2i(x,z)
			var seed_value:=absi(hash(k))
			var q:=Vector2(k)*TILE+Vector2(float(seed_value%31)-15.,float((seed_value>>6)%31)-15.)
			if q.distance_squared_to(centre)>132.*132.:continue
			if region<.5:_jing(a,q,seed_value)
			else:_brumere(a,q,seed_value)

func update(parent:Node,a,offset:Vector2,local_eye:Vector3,climate:float,period:int=0)->bool:
	var eye:=local_eye+Vector3(offset.x,0.,offset.y)
	var horizontal:=Vector2(eye.x,eye.z)
	if last_offset==offset and eye.distance_squared_to(last_eye)<.0625 and period==last_period:return active
	region=climate
	last_eye=eye
	last_offset=offset
	last_period=period
	var key:=Vector2i((horizontal/TILE).round())
	if tile!=key:
		tile=key
		_scan(a)
	# Discard only fully transparent cells. Reuse their materials and nodes.
	var keep:Dictionary={}
	for entry in entries:
		var p:Vector3=entry.p
		if p.distance_squared_to(eye)<OUTER*OUTER:keep[p]=entry
	for p:Vector3 in bank.keys():
		if not keep.has(p):
			var old:FogVolume=bank[p]
			old.visible=false
			spare.append(old)
			bank.erase(p)
	var gain:float=[1.,1.14,.63,1.23][period] if climate<.5 else 1.
	for p:Vector3 in keep:
		var entry:Dictionary=keep[p]
		var node:FogVolume=bank.get(p)
		if not node:
			var phase:=float(absi(hash(p))%157)
			if spare.is_empty():
				node=Air.pocket(parent,Vector3.ZERO,entry.span,entry.density,entry.tint,climate,phase)
			else:
				node=spare.pop_back()
				node.size=entry.span
				node.material.set_shader_parameter(&"seed_value",phase)
				node.material.set_shader_parameter(&"aerosol",entry.tint)
			bank[p]=node
		node.position=p-Vector3(offset.x,.0,offset.y)
		Air.set_density(node,entry.density*gain*(1.-smoothstep(INNER,OUTER,p.distance_to(eye))))
	active=not bank.is_empty()
	return active
