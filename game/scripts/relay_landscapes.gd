extends RefCounted
## Street-scale furniture, planting and shade structures. One shared mesh
## per species or assembly, culled in short runs along the promenade.
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const F=preload("res://scripts/relay_forge.gd")
const G=preload("res://scripts/relay_garden.gd")
const L=preload("res://scripts/relay_levels.gd")
const DARK:=Color("20343f")
const BONE:=Color("ddd7bd")
const BRASS:=Color("b17c4a")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK

static func build(deck:int,host:Node3D,body:StaticBody3D):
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
	var grass:=G.bed(2)
	var mulch:=Mats.sm("relay_leaf",{"mode":1,"tint":[Color("6fa485"),Color("e8a052"),Color("b6d1e8")][i]})
	for cut in [lawns,low]:
		DetailGrid.many(host,"Grasses",grass[1],mulch,cut,[],119.,true)
	var shore:=F.new()
	for j in 34:
		var pt:=Vector3(rng.randf_range(-4.55,4.55),.004,rng.randf_range(-.86,.71))
		var r:=rng.randf_range(.19,.59)
		shore.paint([Color("596a62"),Color("915239"),Color("c1d4df")][i].lightened(.19*rng.randf()))
		shore.ball(pt,Vector3(r,r*.66,r*.86),8,4)
		if deck==4:
			for m in 5:
				shore.paint(Color(.14,.28+.29*rng.randf(),.21))
				var tip:=pt+Vector3(.1*sin(m),rng.randf_range(.37,1.19),.18*cos(m))
				shore.rod(pt,tip,.029,.004,4)
				if j%4==0:
					shore.paint(Color("f8c7b5"))
					shore.ball(tip,Vector3(.07,.05,.07),6,4)
	DetailGrid.many(host,"Banks",shore.mesh(),mat,shores,[],184.,true)
	for v in 2:
		var tree:=G.tree([0,2,1][i],3+v)
		var leaf:=G.Canopy.material({"tint":[Color("8fd8ae"),Color("ffab52"),Color("819db0")][i],"petals":[.08,.56,.4][i],"petal":[Color("f8ecbc"),Color("f48836"),Color("adc5d5")][i]})
		DetailGrid.many(host,"Trunks",tree[0],G.bark_material(),groves[v],[],470.,true)
		DetailGrid.many(host,"Canopy",tree[1],leaf,groves[v],[],380.,true,2.)
	var footbridge:=F.new()
	for s in [-1.,1.]:
		var mid:=Vector3(s*2.65,0,0)
		footbridge.paint(DARK)
		footbridge.box(mid+Y*.11,Vector3(.18,.22,10.86))
		for m in 7:
			var a:=mid+Z*(m-3.)*1.78
			footbridge.rod(a,a+Y*1.08,.062,.052,7)
		footbridge.paint(BRASS)
		for h in [.47,1.02]:footbridge.rod(mid+Y*h-Z*5.4,mid+Y*h+Z*5.4,.048,-1.,7)
		footbridge.paint(c,.4,.23,.64)
		footbridge.box(mid+Y*.235,Vector3(.14,.025,10.75))
	DetailGrid.many(host,"Handrails",footbridge.mesh(),mat,decks,[],250.,true)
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
		for j in 9:
			var x:=j*1.52-6.08
			var h:=6.82+cos(x*.43)*.58
			a.paint(Color("b04929") if j%2 else Color("d0a665"))
			a.box(Vector3(x,h,0),Vector3(1.58,.16,9.8),Basis(Z,-sin(x*.43)*.27))
			a.paint(BRASS)
			a.rod(Vector3(x,h-.09,-5.),Vector3(x,h-.09,5.),.082)
		for side in [-1.,1.]:
			for j in 7:
				a.paint(Color("dd743b") if j%2 else BONE)
				a.box(Vector3(-5.3+j*1.77,6.1,side*4.82),Vector3(.99,1.67,.07))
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
		var profile:=[Vector2(2.47,0),Vector2(2.11,1.3),Vector2(2.19,2.),Vector2(1.58,2.53),Vector2(1.17,4.35),Vector2(1.43,6.87),Vector2(1.12,7.1),Vector2(1.7,8.15),Vector2(1.31,10.35),Vector2(.78,10.63),Vector2(.57,13.18),Vector2(.01,13.31)]
		for j in profile.size()-1:
			rock.paint([Color("8f3927"),Color("b86441"),Color("7a3b32"),Color("b35438")][j%4])
			rock.turned(Vector3.ZERO,[profile[j],profile[j+1]],9)
			rock.paint(BRASS)
			rock.ring(Y*profile[j].y,Y,profile[j].x,.066,9,4)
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
	DetailGrid.many(host,"Outcrops",rock.mesh(),mat,spires,[],630.,true)
