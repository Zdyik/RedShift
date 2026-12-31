extends Node3D
## Exterior cutaway seen through the observation windows. All the galleries
## share station space, with each horizon at the corresponding landing height.
const L=preload("res://scripts/relay_levels.gd")
const F=preload("res://scripts/relay_forge.gd")
const G=preload("res://scripts/relay_garden.gd")
const Shell=preload("res://scripts/relay_train_shell.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SLATE:=Color("364b61")
const DARK:=Color("192938")
const PALE:=Color("bfcbcc")
const GOLD:=Color("f0aa55")
const ICE:=Color("a1e5f4")
const STONE:=[Color("435568"),Color("75889a"),Color("78576b"),Color("7b9153"),Color("7dabaa"),Color("cc834d"),Color("a7c5d7")]
var city
var mat:Material
var movers:=[]
var wheels:=[]
var clock:=0.

func build(ring,craft:Mesh,loading = null):
	city=ring
	mat=Mats.sm("relay_prop",{"air":0.})
	name="OrbitalGalleries"
	# The planet is at optical infinity. Towers, promenades, orbital rail,
	# passing vehicles and the laminated panes each have their own parallax.
	var sky:=F.new()
	sky.box(Vector3(170.,340.,70.),Vector3(1800.,2780.,1790.))
	sky.place(self,"Horizon",Mats.sm("relay_limb"))
	var glass:=F.new()
	glass.panel(Vector3(212.,345.,106.),Vector2(220.,1120.))
	glass.panel(Vector3(102.7,381.,133.),Vector2(54.,1048.),Basis(Y,PI*.5))
	glass.panel(Vector3(322.,345.,156.),Vector2(100.,1120.),Basis(Y,-PI*.5))
	glass.panel(Vector3(212.,905.,156.),Vector2(220.,101.),Basis(X,PI*.5))
	glass.place(self,"LaminatedGlass",Mats.sm("relay_glazing"))
	_ring()
	for deck in L.IDS.size():
		if loading: await loading.step()
		var view:=Node3D.new()
		view.name=L.DECK[deck]
		view.position.y=L.LANDINGS[deck]-4.8
		add_child(view)
		_balcony(view,deck)
		if deck>=2:_blocks(view,deck)
		if deck>=3:_park(view,deck)
		else:_port(view,deck)
		for n in 2:
			var flyer:=Kit.mi(view,craft,mat)
			flyer.rotation.y=PI*.5 if n else -PI*.5
			flyer.scale=Vector3.ONE*(1.2+n*.43)
			flyer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			movers.append([flyer,deck,n])
	hide()

func _ring():
	var f:=F.new()
	# Distant orbital viaducts outside the habitat rim.
	for j in 3:
		for k in range(-18,19):
			var z:float=-552.+j*71.
			var x:=k*39.
			var rise:=sin(k*.12+j)*107.+k*6.
			var a:=atan2(cos(k*.12+j)*12.84+6.,39.)
			f.at=Transform3D(Basis(Z,a),Vector3(145.+x,222.+j*284.+rise,z))
			f.paint(SLATE)
			f.box(Vector3.ZERO,Vector3(44.,13.,35.))
			f.paint(PALE)
			for s in [-1.,1.]:f.box(Y*s*6.8,Vector3(44.,2.,37.))
			f.paint(ICE if j!=1 else GOLD,.4,.21,.91)
			for n in 5:f.box(Vector3(n*8.-16.,1.,17.67),Vector3(6.,2.8,.5))
			if k%5==0:
				f.paint(SLATE)
				f.box(Y*9.,Vector3(12.,48.,46.))
				f.paint(PALE)
				f.box(Y*32.,Vector3(9.,4.,32.))
			elif k%2==0:
				f.paint(Color("28557e"),.27,.52)
				f.box(Y*21.,Vector3(34.,29.,.91),Basis(X,.63))
	for x in [-242.,-93.,374.,523.]:
		f.at=Transform3D(Basis.IDENTITY,Vector3(x,0,-168.))
		for side in [-1.,1.]:
			f.paint(SLATE)
			f.box(Vector3(side*13.,385.,0),Vector3(6.,1242.,24.))
			for k in 24:
				var h:=-214.+k*52.
				f.paint(PALE)
				f.box(Vector3(side*13.,h,0.),Vector3(10.,6.,29.))
				f.paint(DARK)
				f.box(Vector3(0.,h+26.,side*8.),Vector3(2.,59.,5.),Basis(Z,.47*side))
				f.paint(ICE,.31,.22,.74)
				f.box(Vector3(side*13.,h+1.,14.6),Vector3(8.,1.1,.7))
	f.place(self,"OrbitalViaduct",mat)

func _balcony(view:Node3D,deck:int):
	var f:=F.new()
	var c:Color=L.HUE[deck]
	for i in range(-4,5):
		var x:=145.+i*82.
		var lip:=88.-absf(i)*2.7
		f.at=Transform3D(Basis.IDENTITY,Vector3(x,0,lip))
		f.paint(STONE[deck],.61,.08)
		f.box(Vector3(0,-1.2,-119.),Vector3(82.,2.39,238.))
		f.paint(SLATE)
		f.box(Vector3(0,-5.,-118.),Vector3(81.94,5.6,234.))
		f.paint(DARK)
		f.box(Vector3(0,-5.74,-1.4),Vector3(81.96,7.5,3.6))
		f.paint(PALE)
		for y in [-.36,-8.9]:f.box(Vector3(0,y,0),Vector3(82.,1.2,1.5))
		f.paint(c,.24,.44,.78)
		f.box(Vector3(0,-1.44,.5),Vector3(81.7,.28,.41))
		for n in 12:
			var x0:=n*6.8-37.4
			f.paint(SLATE)
			f.box(Vector3(x0,-5.,.42),Vector3(.68,6.53,.84),Basis(Z,.43))
			f.paint(c,.28,.27,.75)
			f.box(Vector3(x0+1.,-6.72,.5),Vector3(3.23,.79,.51))
		# A service soffit visible on approach from the deck below.
		for n in 5:
			var p:=Vector3(-32.+16.*n,-8.,-119.)
			f.paint(DARK)
			f.box(p,Vector3(2.6,1.5,232.))
			f.paint(PALE)
			f.box(p-Y*.75,Vector3(.89,.54,232.))
			for k in 5:
				var light:=p+Z*(k*45.-89.)
				f.paint(SLATE)
				f.box(light-Y*.33,Vector3(15.8,.78,1.15))
				f.paint(c,.26,.3,.9)
				f.box(light-Y*1.08,Vector3(.56,.19,29.))
				f.box(light-Y*.78+X*4.,Vector3(5.6,.23,.49))
		# Service ducts and radiator beds behind the last row of tower roofs.
		for n in 4:
			var base:=Vector3(-30.+20.*n,.14,-199.)
			f.paint(SLATE)
			f.box(base,Vector3(18.2,.58,74.))
			f.paint(DARK)
			for j in 5:f.box(base+Z*(14.*j-28.)+Y*.48,Vector3(17.,.46,12.75))
			f.paint(c,.38,.31,.56)
			f.box(base+X*9.+Y*.34,Vector3(.38,.12,68.))
		# A short edge beam at the rim frames the street without hiding it.
		for s in [-1.,1.]:
			f.paint(DARK)
			f.box(Vector3(s*31.,2.,-2.),Vector3(.86,5.,.99))
			f.paint(c,.37,.3,.91)
			f.box(Vector3(s*31.,4.4,-2.),Vector3(.57,1.99,.57))
		if i%2==0:
			f.paint(DARK)
			f.box(Vector3(22.,-4.22,1.27),Vector3(35.6,5.7,.9))
			var signpost:=Kit.label(view,L.label(deck),Vector3(x+22.,-4.12,lip+1.733),794,c,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
			signpost.visibility_range_end=245.
	f.place(view,"GalleryEdge",mat)

func _blocks(view:Node3D,deck:int):
	# Reuse the storey meshes, heights, lights and spacing of the inhabited
	# street. Leave the atrium-facing side open to the gardens.
	var blocks=city.blocks
	var spots:=[]
	var trims:={}
	var colours:=[]
	var bridges:=F.new()
	var last:=Vector3.INF
	for d in blocks.plots:
		if d.deck!=deck or d.z>535. or absf(d.x)>361. or (d.z>435. if deck>=3 else d.z<435.):continue
		if d.n<2 or (d.n<10 and (deck==2 or d.z<358.)):continue
		var z:float=-28.-posmod(d.id,4)*16. if d.n>=10 else -2.
		var point:=Vector3(145.+d.x,0,z)
		if d.n>=10:
			# Keep the crossing on the same storey as the walkable skywalks.
			if point.distance_to(last)<56. and d.id%3!=0:
				var rot:=Basis(Y,-atan2(point.z-last.z,point.x-last.x))
				var width:=point.distance_to(last)
				var centre:Vector3=(point+last)*.5+Y*(blocks.H*9+1.61)-Z*5.8
				bridges.paint(DARK)
				bridges.box(centre,Vector3(width,3.29,4.1),rot)
				bridges.paint(PALE)
				for h in [-1.7,1.7]:bridges.box(centre+Y*h,Vector3(width,.45,4.68),rot)
				bridges.paint(L.HUE[deck],.38,.23,.61)
				for j in 11:
					bridges.box(centre+rot*Vector3((j-5)*width/11.,0,2.12),Vector3(width*.075,1.8,.21),rot)
			last=point
		for i in d.n:
			var tint:Color=blocks.Storey.PALETTE[(d.theme+i/4)%6].lightened(.39).lerp(L.HUE[deck],.54)
			if (7*d.id+3*i)%11<4:tint=tint.darkened(.56)
			spots.append(Transform3D(Basis.IDENTITY,point+Y*i*blocks.H).scaled_local(Vector3(d.size.x/blocks.FULL.x,1.,d.size.y/blocks.FULL.y)))
			tint.a=d.style+1
			colours.append(tint)
		if d.style>=0:
			for i in d.n+1:
				var key:=Vector3i(deck,d.style,2 if i==d.n else int(i==0))
				if not trims.has(key):trims[key]=[]
				trims[key].append(Transform3D(Basis.IDENTITY,point+Y*i*blocks.H))
	for key in trims:preload("res://scripts/town.gd").stack(view,"HouseTrim%d%d"%[key.y,key.z],"bay%d_%s"%[key.y,["f","g","t"][key.z]],trims[key],362.,125.)
	if not spots.is_empty():F.many(view,"StreetFront",blocks.facades[deck],blocks.curtain[deck],spots,colours,0.,false,0.,125.)
	if not bridges.empty():bridges.place(view,"Skybridges",mat)

func _street_mesh(host:Node3D,prefix:String)->Mesh:
	for child in host.get_children():
		if child is MultiMeshInstance3D and str(child.name).begins_with(prefix):
			return child.multimesh.mesh
	return null

func _park(view:Node3D,deck:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=deck*2173
	var trees:=[]
	var rocks:=[]
	var ports:=[]
	var f:=F.new()
	for i in range(-13,14):
		var x:=147.+i*26.
		for j in 3:
			var size:=rng.randf_range(1.13,2.25)
			var v:=Vector3(x+rng.randf_range(-10.,10.),0.,[74.,35.,5.][j])
			trees.append(Transform3D(Basis(Y,rng.randf()*TAU).scaled(Vector3.ONE*size),v))
		if i%3==1:ports.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.43),Vector3(x,0.,48.)))
		else:rocks.append(Transform3D(Basis(Y,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.,2.12)),Vector3(x,0.,26.)))
		f.paint(PALE if deck!=5 else GOLD)
		f.box(Vector3(x,.08,58.),Vector3(4.6,.27,21.8))
		f.paint(DARK)
		for s in [-1.,1.]:f.box(Vector3(x+s*2.3,.64,58.),Vector3(.19,1.31,18.4))
	f.place(view,"Quays",mat)
	var water:=F.new()
	water.box(Vector3(145.,.01,58.),Vector3(725.,.05,17.))
	var finish:=preload("res://scripts/relay_finish.gd")
	var channel:=finish.material("relay_ice",deck,{"vista":true}) if deck==6 else finish.material("relay_waterway",deck,{"region":maxi(deck-4,0)})
	water.place(view,"Channel",channel)
	if deck==3:
		var pair:=G.tree(2,8)
		F.many(view,"CherryTrunks",pair[0],mat,trees)
		F.many(view,"CherryWalk",pair[1],G.Canopy.material({"tint":Color("80b245"),"petals":.51,"petal":Color("ff9080")}),trees)
		var bridge:=F.new()
		bridge.paint(GOLD)
		bridge.ring(Y*1.6,Z,12.,.41,36,7,PI,TAU)
		bridge.paint(DARK)
		for j in 11:
			var t:=j*.1*PI
			bridge.rod(Vector3(cos(t)*12.,1.2,0.),Vector3(cos(t)*12.,1.6+sin(t)*12.,0.),.116)
		bridge.box(Y*1.3,Vector3(26.,.57,4.37))
		F.many(view,"MoonwellBridges",bridge.mesh(),mat,ports)
		return
	var host:Node3D=city.districts.hosts[deck]
	for group in [["District1",trees],["Outcrops",rocks],["Loggias",ports]]:
		var mesh:=_street_mesh(host,group[0])
		if mesh:F.many(view,group[0],mesh,mat,group[1],[],0.,true)
	for j in 3:
		var orbit:MeshInstance3D=city.districts.fixtures[Vector2i(deck,j)].mesh
		var loc:=Vector3(131.+(j-1)*99.,19.2,30.)
		var piece:=Kit.mi(view,orbit.mesh,mat,loc,Vector3.ZERO,Vector3.ONE*2.13,false)
		wheels.append([piece,deck,j])
		var pylon:=F.new()
		pylon.paint(SLATE)
		pylon.rod(Vector3.ZERO,Y*19.4,.95,.42,10)
		for r in [2.,3.,5.]:
			pylon.paint(L.HUE[deck],.33,.42,.72)
			pylon.ring(Y*(r-2.),Y,r,.15,24,5)
		Kit.mi(view,pylon.mesh(),mat,loc-Y*19.2-Z*1.74)

func _port(view:Node3D,deck:int):
	var f:=F.new()
	for i in range(-4,6):
		var x:=142.+i*65.
		f.at=Transform3D(Basis.IDENTITY,Vector3(x,0.,11.))
		if deck==0:
			# Freighter cradles and loading gantries below dock control.
			f.paint(GOLD)
			for u in [-1.,1.]:
				f.box(Vector3(u*20.,16.,0.),Vector3(2.4,32.,2.85))
				f.truss(Vector3(u*20.,31.,-18.),Vector3(u*20.,31.,36.),2.3,2.4,.29,10)
			f.box(Y*32.,Vector3(44.,2.2,4.3))
			f.paint(SLATE)
			f.rod(Vector3(0,7.,-10.),Vector3(0,7.,19.),5.8,5.8,12)
			f.paint(PALE)
			f.rod(Vector3(0,7.,19.),Vector3(0,7.,31.),5.77,1.8,12)
			for n in 4:
				for j in 2:
					f.paint(GOLD if (n+j)%3==0 else SLATE)
					f.box(Vector3(-16.+n*10.8,1.8+j*3.7,55.),Vector3(9.8,3.41,3.8))
		elif deck==1:
			f.paint(SLATE)
			f.rod(Vector3.ZERO,Y*19.,8.,3.8,12)
			f.paint(PALE)
			f.rod(Y*18.,Y*24.,3.82,15.,16)
			f.paint(DARK)
			f.rod(Y*24.,Y*29.,15.,14.8,16)
			f.paint(ICE,.33,.35,.93)
			for j in 16:
				var pivot:=Basis(Y,j*PI/8.)
				f.box(pivot*Vector3(0,26.4,14.78),Vector3(4.92,3.8,.37),pivot)
			f.paint(PALE)
			f.rod(Y*29.,Y*31.,15.9,14.,16)
			f.ball(Y*31.,Vector3(9.1,8.45,9.1),15,8)
			f.rod(Y*37.,Y*52.,.48,.21,7)
			f.paint(SLATE)
			for s in [-1.,1.]:
				f.box(Vector3(s*15.,11.,23.),Vector3(2.42,22.,2.73))
				f.box(Vector3(s*15.,20.,11.),Vector3(1.71,1.31,26.))
				f.box(Vector3(s*15.,20.,35.),Vector3(1.71,1.31,26.),Basis(X,.17))
			f.box(Vector3(0.,4.2,23.),Vector3(54.,8.42,17.))
			f.paint(DARK)
			f.box(Vector3(0.,5.,32.),Vector3(53.,4.4,2.))
			f.paint(ICE,.26,.24,.74)
			for n in 13:f.box(Vector3(n*4.-24.,5.44,33.),Vector3(3.45,2.6,.23))
			f.paint(PALE)
			f.box(Vector3(0.,8.42,23.),Vector3(57.,.88,21.6))
			f.box(Vector3(0.,13.,45.),Vector3(66.,.86,6.2))
			f.paint(GOLD,.28,.4,1.8)
			f.ball(Y*52.,Vector3.ONE*.8,7,4)
		else:
			var tint:Color=[Color("eb648a"),Color("90cdd8"),Color("feb568")][posmod(i,3)]
			f.paint(SLATE)
			f.box(Y*8.,Vector3(52.,16.,23.))
			for j in 3:
				f.paint(DARK)
				f.box(Vector3(0.,3.8+j*5.,13.),Vector3(55.,4.8,4.))
				f.paint(tint,.28,.31,.62)
				for k in 7:f.box(Vector3(-22.+k*7.4,3.91+j*5.,15.2),Vector3(6.81,2.04,.41))
			f.paint(DARK)
			f.box(Vector3(0.,22.4,13.),Vector3(43.,9.6,3.))
			var word:String=["KESSARI","PRISM","LINE   3","VELA"][posmod(i,4)]
			Kit.label(view,word,Vector3(x,22.4,25.514),1510,tint,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
			f.paint(GOLD)
			f.box(Vector3(0.,9.,39.),Vector3(66.,1.48,6.3))
			f.box(Vector3(0.,4.5,39.),Vector3(3.,9.,4.9))
	f.place(view,"Port",mat)
	if deck==2:
		var beam:=F.new()
		beam.paint(DARK,.46,.54)
		beam.box(Vector3(144.,9.19,50.),Vector3(736.,.94,2.21))
		beam.paint(Shell.ALLOY,.36,.61)
		beam.box(Vector3(144.,9.735,50.),Vector3(736.,.17,2.74))
		for j in 12:
			var x:float=-180.+j*62.
			beam.paint(SLATE)
			beam.box(Vector3(x,4.42,50.),Vector3(1.1,8.85,1.78))
			beam.box(Vector3(x,7.89,50.),Vector3(4.76,1.77,2.46))
			beam.paint(ICE,.34,.16,.98)
			beam.panel(Vector3(x,7.89,51.26),Vector2(3.61,.31))
		beam.place(view,"Line3Guideway",mat)
		var train:=F.new()
		for j in 4:
			train.at=Transform3D(Basis.IDENTITY,X*j*17.)
			_gallery_car(train,j)
		movers.append([train.place(view,"Line3",mat),2,2])

# A view through both walls. Sills, mullions and the lit interior stay in
# one opaque mesh, avoiding a second glazing pass from across the lift.
static func _gallery_car(f:F,j:int):
	var facing:=1 if j==3 else (-1 if j==0 else 0)
	var a:=-5.22 if facing<0 else -8.31
	var b:=5.22 if facing>0 else 8.31
	var mid:=(a+b)*.5
	var length:=b-a
	f.paint(Shell.PEARL,.35,.32)
	f.bevel(Vector3(mid,1.77,0),Vector3(length,.73,3.74),Basis.IDENTITY,.134)
	f.bevel(Vector3(mid,-1.19,0),Vector3(length,1.554,3.74),Basis.IDENTITY,.17)
	f.paint(Shell.INK,.42,.44)
	f.box(Vector3(mid,-2.,0),Vector3(length-.12,.37,3.04))
	f.box(Vector3(mid,2.161,0),Vector3(length*.66,.19,2.46))
	for x:float in [a+1.57,b-1.57]:
		f.box(Vector3(x,-2.319,0),Vector3(2.47,.583,2.43))
	f.paint(Shell.ALLOY,.41,.47)
	for h:float in [a+.17,b-.17]:f.box(Vector3(h,.48,0),Vector3(.35,1.945,3.74))
	if j<3:
		f.paint(Shell.RUBBER)
		f.box(Vector3(8.5,0,0),Vector3(.43,3.78,3.12))
	f.paint(Shell.BLUE,.54)
	f.box(Vector3(mid,-.29,-1.37),Vector3(length-.54,.56,.64))
	f.paint(Color("ffe5bb"),.31,.12,1.64)
	for s:float in [-1.,1.]:
		f.box(Vector3(mid,1.356,s*1.256),Vector3(length-.44,.126,.24))
	for k in 7:
		var x:=a+.39+(length-.78)*k/6.
		f.paint(Shell.INK,.38,.31)
		for s:float in [-1.,1.]:
			f.box(Vector3(x,.49,1.768*s),Vector3(.189,2.07,.19))
		if k==1 or k==5:
			f.paint(Shell.ALLOY,.39,.46)
			f.box(Vector3(x,.451,1.795),Vector3(.54,1.88,.18))
			f.paint(Shell.GOLD,.39,.41)
			f.box(Vector3(x,-.21,1.89),Vector3(.167,3.34,.053))
	f.paint(Shell.BLUE,.35,.26)
	f.box(Vector3(mid,-1.303,0),Vector3(length,.57,3.797))
	f.paint(Shell.ICE,.31,.11,1.63)
	f.panel(Vector3(mid,-1.465,1.915),Vector2(length,.136))
	if facing!=0:
		f.at=f.at*Transform3D(Basis(Y,0. if facing>0 else PI),X*(b if facing>0 else a))
		_gallery_nose(f,facing>0)

# Sample the real cab at the silhouette and livery boundaries only.
static func _gallery_nose(f:F,forward:bool):
	const ROWS:=[0,2,5,6,9,12,13,15,19,21,24,27,28]
	const SEG:=12
	var scale3:=Vector3(1.17,1.113,1.25)
	for i in ROWS.size()-1:
		match ROWS[i]:
			0,9:f.paint(Shell.INK,.41,.26)
			2:f.paint(Shell.BLUE,.39,.34)
			5:f.paint(Shell.ICE if forward else Shell.RED,.34,.13,2.5)
			12:f.paint(Shell.GOLD,.31,.59)
			15,19:f.paint(Color("0d2941"),.13,.45)
			_:f.paint(Shell.PEARL,.35,.32)
		var first:=f._pos.size()
		for k in SEG+1:
			var t:=k*2./SEG-1.
			for row:int in [ROWS[i],ROWS[i+1]]:
				var p:=Shell._point(row,t)*scale3-Y*1.14
				f._v(p,(Shell._normal(row,t)/scale3).normalized(),Vector2(t*2.9,p.y),Shell.RAW)
			if k:
				var q:=first+(k-1)*2
				f._idx.append_array(PackedInt32Array([q,q+2,q+1,q+1,q+2,q+3]))
	# The gallery can also be seen from below while the lift is moving.
	for row:int in [0,28]:
		f.paint(Shell.GUN if row==0 else Shell.PEARL,.43,.28)
		var first:=f._pos.size()
		var normal:=-Y if row==0 else Y
		f._v(Y*(Shell.SECTIONS[row].x*scale3.y-1.14),normal,Vector2.ZERO,Shell.RAW)
		for k in SEG+1:
			var p:=Shell._point(row,k*2./SEG-1.)*scale3-Y*1.14
			f._v(p,normal,Vector2(p.x,p.z),Shell.RAW)
			if k:
				var q:=first+k
				f._idx.append_array(PackedInt32Array([first,q+1,q] if row==0 else [first,q,q+1]))
	for s:float in [-1.,1.]:
		f.paint(Shell.WHITE if forward else Shell.RED,.32,.11,3.2)
		f.box(Vector3(2.979,-.728,s*.856),Vector3(.135,.167,.754),Basis(Y,s*.439))

func update(eye:Vector3,inside:bool,time:float):
	visible=inside or (eye.x>85. and eye.x<105. and absf(eye.z-199.)<7. and eye.y> -209. and eye.y< -144.)
	if not visible:return
	clock=time
	for pair in movers:
		var ship:Node3D=pair[0]
		var n:int=pair[2]
		var x:float=fposmod(129.*pair[1]+n*318.+clock*(19.+n*8.),634.)-172.
		if n==2:ship.position=Vector3(x,12.4,50.)
		else:ship.position=Vector3(x if n else 290.-x,18.+n*20.+sin(time*.41+pair[1])*2.,78.-n*53.)
	for wheel in wheels:
		var angle:float=time*(.18+.07*wheel[2])
		if wheel[1]==5:wheel[0].rotation.z=angle
		else:wheel[0].rotation.y=angle
