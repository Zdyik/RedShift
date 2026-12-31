extends RefCounted
## Street-scale furniture, planting and shade structures. One shared mesh
## per species or assembly, culled in short runs along the promenade.
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const F=preload("res://scripts/relay_forge.gd")
const G=preload("res://scripts/relay_garden.gd")
const L=preload("res://scripts/relay_levels.gd")
const Mesa=preload("res://scripts/relay_mesa.gd")
const Bank=preload("res://scripts/station_bank.gd")
const DARK:=Color("20343f")
const BONE:=Color("ddd7bd")
const BRASS:=Color("b17c4a")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK

static func build(deck:int,host:Node3D,body:StaticBody3D,channels:Array,waves,detail:float):
	var rng:=RandomNumberGenerator.new()
	rng.seed=deck*1337
	var i:=deck-4
	var c:Color=L.HUE[deck]
	var groves:=[[],[]]
	var low:=[]
	var shores:=[]
	var arches:=[]
	var lawns:=[]
	var spires:=[]
	var decks:=[]
	for k in range(-23,24):
		var tr:=G.spot(k*G.FACET,430.)
		tr.origin+=L.shift(deck)
		for side in [-1.,1.]:
			var z:float=side*(36. if deck==5 else 31.)
			for a in [-34.,-14.,14.,34.]:
				var seed_x:float=a+rng.randf_range(-3.,3.)
				var tree:=tr.translated_local(Vector3(seed_x,.04,side*rng.randf_range(54.,59.)))
				tree=tree.rotated_local(Y,rng.randf()*TAU)
				var h:=rng.randf_range(.83,1.32)
				groves[rng.randi()%2].append(tree.scaled_local(Vector3(1.,h,1.)))
				Kit.cylinder_part(body,tree.origin+tree.basis.y*1.68,.34,3.36,tree.basis)
			for a in [-38.,-18.,-8.,8.,18.,38.]:
				for offset in [-1.,1.]:
					if side<0. and offset>0. and absf(a)<10. and absi(k)<2:continue
					var q:=tr.translated_local(Vector3(a,.04,z+6.26*offset))
					shores.append(q.rotated_local(Y,PI if offset<0 else 0.))
					if absf(a)>10.:
						var v:=tr.translated_local(Vector3(a,.05,side*11.5))
						if offset<0.:low.append(v)
				var g:=tr.translated_local(Vector3(a,.04,side*58.))
				lawns.append(g)
			# The apertures on the central approach and the race course stay free.
			for a in [-23.,24.]:
				var block:=tr.translated_local(Vector3(a,.04,side*(16. if deck==5 else 17.)))
				block=block.rotated_local(Y,rng.randf()*TAU)
				var h:=rng.randf_range(.67,1.57)
				spires.append(block.scaled_local(Vector3(1.,h,1.)))
				Kit.cylinder_part(body,block.origin+block.basis.y*1.62*h,2.13,3.24*h,block.basis)
			for a in [-29.,0.,29.]:
				if absi(k)<2 and a==0. and side<0.:continue
				var q:=tr.translated_local(Vector3(a,.18,z))
				decks.append(q)
				for s in [-1.,1.]:
					Kit.box_part(body,q*Vector3(2.65*s,.48,0),Vector3(.133,.96,10.8),q.basis)
			var port:=tr.translated_local(Vector3(0,.04,side*50.))
			arches.append(port)
			for a in [-6.1,6.1]:
				Kit.cylinder_part(body,port*Vector3(a,3.45,0),.41,6.9,tr.basis)
	var mat:=Mats.sm("relay_prop")
	var mulch:=G.Canopy.material({"understory":true,"herb_range":88.})
	for cut in [0,1]:
		var clump:=G.Nursery.new().border(deck,cut==1)
		DetailGrid.many(host,"Grasses%d"%cut,clump,mulch,lawns if cut==0 else low,[],91.,true,.21,32.)
	var shore:=F.new()
	var shale:=F.new()
	var shore_profile:=Bank.new(true)
	for j in 34:
		var pt:=Vector3(rng.randf_range(-4.55,4.55),.004,rng.randf_range(-.86,.71))
		var r:=rng.randf_range(.19,.59)
		var shade:Color=[Color("596a62"),Color("915239"),Color("c1d4df")][i].lightened(.19*rng.randf())
		if deck==4:
			# Slightly battered river stones. Rasterise the SAME cross
			# section used by this planting bed, including the worn lip.
			var first:=shale._pos.size()
			shale.paint(shade)
			shale.ball(pt,Vector3(r,r*.66,r*.86),12,7)
			for n in range(first,shale._pos.size()):
				var d:=shale._pos[n]-pt
				d*=.96+.061*sin(d.x*18.+j)*cos(d.z*13.+d.y*17.)
				d.y=minf(d.y,r*.46+.18*d.z-.09*d.x)
				shale._pos[n]=pt+d
			shore_profile.stone(shale._pos,first,12,7,Transform3D.IDENTITY,Color.WHITE,r*.52)
			for m in 5:
				shore.paint(Color(.27,.35+.22*rng.randf(),.205))
				var tip:=pt+Vector3(.1*sin(m),rng.randf_range(.37,1.19),.18*cos(m))
				shore.rod(pt,tip,.029,.004,4)
				if j%4==0:
					shore.paint(Color("f8c7b5"))
					shore.ball(tip,Vector3(.07,.05,.07),6,4)
		else:
			shore.paint(shade)
			shore.ball(pt,Vector3(r,r*.66,r*.86),8,4)
	if deck==4:
		var atlas:=ImageTexture.create_from_image(shore_profile.data)
		for channel:ShaderMaterial in channels: channel.set_shader_parameter("bank_profile",atlas)
		var frames: Array=[]
		for tr:Transform3D in shores: frames.append(Bank.coordinates(tr,3990.))
		var rocks:=shale.mesh()
		DetailGrid.many(host,"TideglassStones",rocks,Bank.shingle(true,waves),shores,frames,184.,true,0.,37.)
		if detail>=.65:
			var echo:=Mats.sm("station_edge_echo",{"line":.025})
			DetailGrid.many(host,"StoneEcho",rocks,echo,shores,[],18.,false,.5,18.)
			var stems:=Mats.sm("station_edge_echo",{"line":.025,"vegetation":true})
			DetailGrid.many(host,"StemEcho",shore.mesh(),stems,shores,[],18.,false,1.2,18.)
	DetailGrid.many(host,"Banks",shore.mesh(),mat,shores,[],184.,true)
	for v in 2:
		var tree:=G.tree([0,2,1][i],3+v)
		var leaf:=G.Canopy.material({"tint":[Color("8fd8ae"),Color("ffab52"),Color("819db0")][i],"petals":[.08,.56,.4][i],"petal":[Color("f8ecbc"),Color("f48836"),Color("adc5d5")][i]})
		DetailGrid.many(host,"Trunks",tree[0],G.bark_material(),groves[v],[],470.,true)
		DetailGrid.many(host,"Canopy",tree[1],leaf,groves[v],[],380.,true,2.)
	var pier:=mat
	if deck==4:
		pier=preload("res://scripts/relay_finish.gd").material("relay_pier",deck)
		# The centre span at each lock stays rail-free for boarding. The
		# side fascia belongs to the slab, independent of the railing set.
		var cross:=F.new()
		var walks:=[]
		for k in range(-23,24):
			for side:float in [-1.,1.]:
				for x:float in [-29.,0.,29.]:
					var anchor:=G.spot(k*G.FACET,430.)
					anchor.origin+=L.shift(deck)
					walks.append(anchor.translated_local(Vector3(x,.18,side*31.)))
		for s:float in [-1.,1.]:
			var edge:=X*(s*2.919)
			cross.paint(Color("234447"),.37,.18)
			cross.box(edge-Y*.149,Vector3(.18,.302,12.))
			cross.paint(Color("909e8c"),.4,.34)
			cross.box(edge-Y*.016,Vector3(.21,.048,12.16))
			cross.paint(Color("b38a57"),.35,.63)
			cross.bevel(edge+X*s*.125-Y*.052,Vector3(.021,.028,12.),Basis.IDENTITY,.004)
			for j in 6:
				var q:=edge+Z*(2.*j-5.)
				cross.paint(Color("456668"),.55,.36)
				cross.bevel(q-Y*.13+X*s*.102,Vector3(.047,.179,1.955),Basis.IDENTITY,.011)
				cross.paint(DARK,.34,.49)
				for z:float in [-.82,.82]:
					cross.rod(q+X*s*.117-Y*.087+Z*z,q+X*s*.142-Y*.087+Z*z,.019,-1.,6)
		DetailGrid.many(host,"TidalSkirts",cross.mesh(),pier,walks,[],108.,true)
	var footbridge:=F.new()
	for s in [-1.,1.]:
		var mid:=Vector3(s*2.65,0,0)
		footbridge.paint(DARK)
		footbridge.box(mid+Y*.11,Vector3(.18,.22,10.86))
		for m in 7:
			var a:=mid+Z*(m-3.)*1.78
			footbridge.paint(DARK,.46,.32)
			footbridge.rod(a,a+Y*1.045,.062,.052,12)
			footbridge.paint(Color("57605b"),.38,.57)
			footbridge.bevel(a+Y*.252,Vector3(.207,.033,.227),Basis.IDENTITY,.009)
			footbridge.rod(a+Y*.257,a+Y*.316,.084,.069,12)
			footbridge.paint(BRASS,.32,.78)
			for h:float in [.47,1.02]:
				footbridge.rod(a+Y*h-Z*.084,a+Y*h+Z*.084,.065,-1.,12)
		footbridge.paint(BRASS,.33,.81)
		for h in [.47,1.02]:footbridge.rod(mid+Y*h-Z*5.4,mid+Y*h+Z*5.4,.048,-1.,12)
		footbridge.paint(c,.4,.23,.64)
		footbridge.box(mid+Y*.235,Vector3(.14,.025,10.75))
	DetailGrid.many(host,"Handrails",footbridge.mesh(),pier,decks,[],250.,true)
	var a:=F.new()
	for side in [-1.,1.]:
		a.paint(BRASS if deck==5 else DARK)
		a.rod(X*6.1*side,X*6.1*side+Y*7.1,.42,.26,10)
		a.paint(c,.31,.31,.78)
		for j in 5:a.ring(X*6.1*side+Y*(1.37*j+.41),Y,.418-.027*j,.042,12,4)
	if deck==4:
		# A fan of overlapping shell ribs.
		for j in 9:
			var p:=Vector3(0,6.8,j*.47-1.88)
			a.paint(BONE)
			a.ring(p,Z,6.13,.146,32,6,PI,TAU)
			a.paint(c,.34,.16,.51)
			a.ring(p,Z,6.29,.042,30,5,PI,TAU)
	elif deck==5:
		# Standing seams on a vaulted copper sunshade. A pair of ribs
		# transfers load to the post heads, with a folded drip edge.
		for side:float in [-1.,1.]:
			var foot:=X*side*6.1
			a.paint(Color("583828"),.39,.51)
			a.rod(foot,foot+Y*.63,.61,.46,12)
			a.rod(foot+Y*5.51,foot+Y*6.063,.33,.49,16)
			for z:float in [-4.71,-2.4,2.4,4.71]:
				a.rod(foot+Y*4.73,foot+Y*6.08+Z*z,.11,.078,9)
			a.bevel(foot+Y*6.04,Vector3(.35,.25,10.18))
		for j in 16:
			var x:float=(j-7.5)*.81
			var h:=7.37-.029*x*x
			var b:=Basis(Z,atan(-.058*x))
			var p:=Vector3(x,h,0.)
			a.paint([Color("975037"),Color("a3593b"),Color("814a37"),Color("b36e49")][(j*7+j/3)%4],.44,.41)
			a.bevel(p,Vector3(.81/b.x.x-.008,.087,9.79),b,.012)
			a.paint(Color("674531"),.49,.44)
			a.box(p+b.x*(.403/b.x.x),Vector3(.044,.159,9.83),b)
			for end:float in [-1.,1.]:
				a.paint(BRASS,.4,.61)
				a.box(p+Z*(end*4.889)-Y*.082,Vector3(.82/b.x.x,.14,.065),b)
				a.paint(Color("47372d"),.48,.51)
				for z:float in [2.4,4.71]:
					a.box(p-Y*.162+Z*end*z,Vector3(.829/b.x.x,.223,.14),b)
				# Perforated valance with oxidised rails, heavier at the eaves.
				for n in 3:
					var length:float=.27+.31*pow(absf(x)/6.1,2.)+.073*cos((j*3+n)*.32)
					a.paint(Color("985535") if (n+j)%4 else Color("64817a"),.45,.43)
					a.box(p+X*(n-1)*.268+Z*end*4.82-Y*(.09+.5*length),Vector3(.18,length,.038),Basis(Y,end*.39))
	else:
		for side in [-1.,1.]:
			for j in 6:
				a.paint(Color("5e7494"))
				a.box(Vector3(3.2*side,8.78,j*.76-1.9),Vector3(8.22,.37,.74),Basis(Z,-side*.57))
			a.paint(c,.32,.35,.77)
			a.box(Vector3(3.2*side,8.59,2.34),Vector3(8.22,.11,.14),Basis(Z,-side*.57))
	DetailGrid.many(host,"Loggias",a.mesh(),mat,arches,[],580.,true)
	var rock:=F.new()
	if deck==5:
		Mesa.build(rock)
	elif deck==4:
		rock.paint(DARK)
		rock.rod(Vector3.ZERO,Y*.61,2.29,2.14,24)
		for j in 7:
			rock.paint(Color("88c2bd"),.37,.46)
			rock.ring(Y*(.65+j*.92),Y,2.12-.18*j,.13,20,5)
			for m in 8:
				var u:=Vector3(cos(.78*m+j),0,sin(.78*m+j))
				rock.paint(Color(.08,.33+.03*j,.21))
				rock.ball(Y*(.88+j*.92)+u*(2.07-.18*j),Vector3(.49,.54,.46),7,4)
		rock.paint(c,.29,.46,.75)
		rock.rod(Y*.56,Y*7.33,.22)
	else:
		for j in 13:
			var v:=Vector3(sin(j*2.4),0,cos(j*2.4))
			var h:=rng.randf_range(3.2,11.2)
			rock.paint(Color("5f91bf").lerp(Color("a9f3ee"),j/14.),.17,.52,.19)
			rock.rod(v*1.13,Y*h+v*1.92,.71,.017,5)
			rock.paint(Color("b6e2ed"))
			rock.ball(v*1.24,Vector3(1.13,.71,1.16),9,5)
	DetailGrid.many(host,"Outcrops",rock.mesh(),Mesa.material() if deck==5 else mat,spires,[],630.,true)
