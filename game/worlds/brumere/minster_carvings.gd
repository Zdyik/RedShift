extends "res://scripts/relay_forge.gd"
## Castings shared by the two belfries, flying arches and the choir.
## UV2 carries the same stone, bronze and roof codes as the town gables.
const Gothic=preload("gothic_fronts.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const STONE:=Vector2(1,0)
const PALE:=Vector2(2,0)
const BRONZE:=Vector2(4,0)
const DARK:=Vector2(6,0)
const LEAD:=Vector2(7,0)
var tier:int

func finish() -> ArrayMesh:
	var data:=_arrays()
	# Gothic's cut faces do not use the forge's optional payload.
	data[Mesh.ARRAY_COLOR]=null
	data[Mesh.ARRAY_CUSTOM0]=null
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result

func _crest(base:Vector3,h:float,r:float) -> void:
	pivot=BRONZE
	rod(base,base+Y*h,r,r*.39,7)
	rod(base+Y*h*.69-X*h*.243,base+Y*h*.69+X*h*.243,r*.84,-1.,6)
	if tier<2:
		for p:Vector3 in [base+Y*h,base+Y*h*.69-X*h*.243,base+Y*h*.69+X*h*.243]:
			ball(p,Vector3.ONE*r*1.44,6,3)

func _stem(from:Vector3,to:Vector3,r:float) -> void:
	rod(from,to,r,-1.,5,false)

func needle(level:int) -> ArrayMesh:
	tier=level
	pivot=STONE
	box(Y*.82,Vector3(1.04,1.64,1.04))
	if level<2:
		for i in 4:
			at=Transform3D(Basis(Y,i*PI*.5),Vector3.ZERO)
			pivot=DARK
			box(Y*.79+Z*.521,Vector3(.38,1.06,.025))
			pivot=PALE
			for s:float in BOTH:
				_stem(X*.49*s+Z*.49+Y*.12,X*.49*s+Z*.49+Y*1.57,.108)
				_stem(Z*.559+X*s*.57+Y*1.21,Z*.559+Y*1.99,.07)
			if level==0:
				rod(Y*1.09+Z*.557,Y*1.51+Z*.557,.166,.023,5)
		at=Transform3D.IDENTITY
	pivot=PALE
	box(Y*1.58,Vector3(1.24,.14,1.24))
	pivot=STONE
	rod(Y*1.59,Y*5.38,.755,.04,8)
	if tier==0:
		for i in 4:
			var d:=Z.rotated(Y,float(i)*PI*.5+PI*.25)
			for j in 4:
				var a:=Y*(1.91+j*.772)+d*(.67-.142*j)
				rod(a-d*.13,a+d*.126+Y*.21,.095,.033,5)
	pivot=PALE
	rod(Y*5.05,Y*5.64,.171,.046,6)
	return finish()

# Open octagonal stone spire with diminishing tiers of pierced tracery.
# The eight principal ribs bear on an octagonal course over the bell room.
func steeple(level:int) -> ArrayMesh:
	tier=level
	pivot=STONE
	rod(Vector3.ZERO,Y*.69,4.87,4.73,8)
	var rise:=28.
	# The narrow weather roof over the bell chamber is visible through
	# the open stone lattice. Keep sky visible between its outer ribs.
	pivot=LEAD
	rod(Y*.55,Y*18.32,1.713,.078,8)
	var rings:=[0.,.27,.487,.667,.811,.92,1.]
	for side in 8:
		var normal:=Z.rotated(Y,(side+.5)*PI*.25)
		var left:=Z.rotated(Y,side*PI*.25)
		var right:=Z.rotated(Y,(side+1)*PI*.25)
		pivot=PALE
		rod(left*4.55,Y*rise+left*.118,.324,.091,6)
		if level<2:
			var spur:=left*4.719
			pivot=STONE
			rod(spur,spur+Y*2.74,.47,.367,8)
			rod(spur+Y*2.68,spur+Y*5.83,.454,.047,8)
			pivot=PALE
			rod(spur+Y*2.55,spur+Y*2.79,.51,.5,8)
			rod(spur+Y*5.68,spur+Y*6.22,.122,.031,6)
		if level>=2:
			pivot=STONE
			rod(left.lerp(right,.5)*4.54,Y*rise+left*.078,.67,.08,5)
			continue
		for k in rings.size()-1:
			var lo:float=rings[k]
			var hi:float=rings[k+1]
			var r0:=lerpf(4.55,.118,lo)
			var r1:=lerpf(4.55,.118,hi)
			var a:=left*r0+Y*rise*lo
			var b:=right*r0+Y*rise*lo
			var c:=left*r1+Y*rise*hi
			var d:=right*r1+Y*rise*hi
			var tip:=(c+d)*.5
			var mid:=(a+b)*.5
			var width:=lerpf(.166,.064,lo)
			pivot=STONE
			_stem(a,b,width*1.74)
			for start:Vector3 in [a,b]:
				var knee:=start.lerp(c if start==a else d,.47)
				_stem(knee,tip,width)
				_stem(start,mid.lerp(tip,.34),width*.83)
				if level==0 and k<4:
					var hook:=knee+normal*.43
					rod(knee,hook,.16,.107,6)
					rod(hook-Y*.08,hook+Y*.37-normal*.1,.173,.044,5)
			if k<5:
				pivot=PALE
				var centre:=mid.lerp(tip,.46)
				var axis:=(tip-mid).normalized().cross(right-left).normalized()
				ring(centre,axis,r0*.266,width*.94,12,5)
				if k<3:
					# Each mullion divides two lancets below a quatrefoil.
					for j in 4:
						var lobe:=(tip-mid).normalized().rotated(axis,j*PI*.5)
						ring(centre+lobe*r0*.117,axis,r0*.092,width*.61,8,4)
					for first:Vector3 in [a,b]:
						var foot:=first.lerp(mid,.43)
						var join:=foot.lerp(tip,.31)
						_stem(first.lerp(mid,.17),join,width*.83)
						_stem(first.lerp(mid,.82),join,width*.83)
						_stem(join,centre,width*.59)
					_stem(a.lerp(c,.81),b.lerp(d,.81),width)
				_stem(mid,centre-Y*r0*.237,width*.74)
				_stem(centre+Y*r0*.246,tip,width*.74)
			if level==0:
				pivot=PALE
				var n:=maxi(2,roundi((hi-lo)*rise/.92))
				for j in n:
					var p:=a.lerp(c,(j+.48)/n)
					rod(p,p+left*.401+Y*.324,width*1.21,width*.33,5)
	pivot=BRONZE
	rod(Y*27.74,Y*28.86,.328,.109,8)
	_crest(Y*28.54,2.38,.098)
	return finish()

# Industrial louvres, a ribbed copper cupola and a marine daymark all
# bear on the same belfry platform. Preserve their profiles at every LOD.
func crown(city:int,level:int)->ArrayMesh:
	tier=level
	pivot=PALE
	rod(Y*.04,Y*.61,4.89,4.76,8)
	var skin:Array
	var cap:=0.
	match city:
		1:
			skin=[Vector2(4.87,.53),Vector2(4.61,1.23),Vector2(3.3,2.27),Vector2(2.81,9.97),
				Vector2(1.58,12.85),Vector2(1.23,14.66),Vector2(.17,19.55)]
			cap=19.55
		2:
			skin=[Vector2(4.88,.51),Vector2(4.52,1.327),Vector2(4.13,4.18),Vector2(4.51,4.42),
				Vector2(4.46,5.21),Vector2(4.15,6.54),Vector2(3.52,7.92),Vector2(2.61,9.37),
				Vector2(1.25,10.84),Vector2(.857,11.57),Vector2(.199,16.62)]
			cap=16.62
		_:
			skin=[Vector2(4.76,.52),Vector2(3.52,3.41),Vector2(2.42,7.34),Vector2(2.84,7.491),
				Vector2(2.84,7.89),Vector2(2.15,8.047),Vector2(2.15,11.427),
				Vector2(2.58,11.623),Vector2(2.449,11.847),Vector2(.586,14.98),Vector2(.173,18.5)]
			cap=18.5
	pivot=Vector2(11 if city==2 else 7,0)
	turned(Vector3.ZERO,skin,16 if city==2 else 8)
	for j in 8:
		at=Transform3D(Basis(Y,j*PI*.25),Vector3.ZERO)
		pivot=BRONZE
		for k in range(1,skin.size()):
			var a:Vector2=skin[k-1]
			var b:Vector2=skin[k]
			_stem(Y*a.y+Z*a.x,Y*b.y+Z*b.x,.108 if level<2 else .14)
		if level>=2:continue
		if city==1:
			pivot=DARK
			var p:=Vector3(0,6.37,3.076)
			box(p,Vector3(1.497,4.12,.627))
			pivot=LEAD
			for k in 10:
				box(p+Y*(k*.394-1.77)+Z*.389,Vector3(1.616,.106,.42),Basis(X,.56))
			pivot=PALE
			for s:float in BOTH:
				var post:=p+X*s*.837+Z*.36
				_stem(post-Y*2.18,post+Y*2.14,.114)
				_stem(post+Y*2.,p+Y*3.476+Z*.36,.122)
		elif city==2:
			pivot=PALE
			var post:=Y*.31+Z*4.19
			rod(post,post+Y*5.916,.362,.237,7)
			rod(post+Y*5.792,post+Y*8.66,.417,.02,8)
			pivot=BRONZE
			for s:float in BOTH:
				_stem(post+Y*5.05,X*s*1.39+Z*3.92+Y*6.37,.075)
		else:
			pivot=Vector2(12,0)
			box(Y*9.763+Z*2.016,Vector3(1.662,3.162,.273))
			pivot=BRONZE
			for k in range(-1,2):
				_stem(Vector3(k*.815,7.88,2.181),Vector3(k*.815,11.638,2.181),.06)
			var q:=Y*7.836+Z*2.68
			_stem(q,q+Y*1.13,.076)
			for h:float in [.553,1.098]:
				_stem(q+Y*h-X*1.153,q+Y*h+X*1.153,.069)
	at=Transform3D.IDENTITY
	pivot=BRONZE
	for p:Vector2 in skin:
		if p.y>cap*.89 or level>1:continue
		ring(Y*p.y,Y,p.x,.091,16 if city==2 else 8,5)
	_crest(Y*(cap-.1),2.98,.135)
	return finish()

func armillary(level:int)->ArrayMesh:
	tier=level
	pivot=BRONZE
	ring(Vector3.ZERO,Z,2.254,.117,40,6)
	ring(Vector3.ZERO,X,2.019,.096,32,6)
	ring(Vector3.ZERO,Vector3(.3,1,.47).normalized(),2.095,.111,32,6)
	ring(Vector3.ZERO,Vector3(-.61,.42,.33).normalized(),2.176,.127,32,6)
	ball(Vector3.ZERO,Vector3.ONE*.62,12,8)
	if tier<2:
		for i in 24:
			var d:=Y.rotated(Z,TAU*i/24.)
			rod(d*2.228,d*(2.67 if i%3==0 else 2.454),.121,.013,5)
	return finish()

# The side thrust on a west tower bears on raking corner piers. Each
# course retreats separately, with a sloped weathering above its ledge.
func shoulder(level:int)->ArrayMesh:
	tier=level
	var sections:=[Vector3(0.,2.43,2.38),Vector3(2.09,2.237,2.118),
		Vector3(11.34,1.963,1.862),Vector3(14.42,1.768,1.668),
		Vector3(26.59,1.516,1.406),Vector3(36.89,1.172,1.153),
		Vector3(43.12,.805,.859)]
	for j in sections.size()-1:
		var lo:Vector3=sections[j]
		var hi:Vector3=sections[j+1]
		var h:=hi.x-lo.x
		pivot=STONE
		box(Vector3(0.,lo.x+h*.5,lo.z*.5-.364),Vector3(lo.y,h+.025,lo.z))
		var lip:=Y*hi.x+Z*(lo.z-.364)
		pivot=PALE
		box(lip-Z*lo.z*.5,Vector3(lo.y+.234,.349,lo.z+.21))
		if tier>1:continue
		var run:=lo.z-hi.z+.211
		box(lip+Y*.271-Z*(run*.5-.102),Vector3(lo.y+.164,.145,run*1.23),Basis(X,.414))
		pivot=STONE
		box(lip-Y*.223-Z*lo.z*.5,Vector3(lo.y+.123,.141,lo.z+.13))
		for s:float in BOTH:
			var stem:=lip+X*s*(lo.y*.5-.089)
			pivot=PALE
			rod(stem-Y*h,stem,.124,.119,7,false)
			if level==0:
				rod(stem-Y*.752,stem-Y*.312,.112,.219,8)
				rod(stem-Y*(h-.151),stem-Y*(h-.654),.193,.11,8)
		if h<4.:continue
		var foot:=lip-Y*(h-.724)
		var r:=lo.y*.298
		var spring:=lip-Y*(1.108+1.65*r)
		pivot=DARK
		box((foot+spring)*.5,Vector3(r*1.72,foot.distance_to(spring),.093))
		pivot=PALE
		for s:float in BOTH:
			var p:=spring+X*s*r+Z*.124
			_stem(foot+X*s*r+Z*.124,p,.084)
			for k in range(1,6):
				var t:=k*PI/15.
				var q:=spring+Vector3(s*r*(2.*cos(t)-1.),r*2.*sin(t),.124)
				_stem(p,q,.089)
				p=q
		_stem(foot+Z*.122,spring+Z*.122,.067)
		ring(spring+Y*r*.357+Z*.128,Z,r*.548,.066,10,4)
		if tier==0:
			for s:float in BOTH:
				var rake:=lip-Y*.681+Z*.18
				var start:=rake+X*lo.y*.515*s-Y*lo.y*.761
				_stem(start,rake,.088)
				for j2 in 4:
					var q:=start.lerp(rake,(j2+.41)/4.)
					rod(q,q+Y*.188+X*s*.098,.074,.027,5)
	return finish()

# A deep two-centred arch over each of the two open bays in a belfry wall.
func _hood(p:Vector3,r:float) -> void:
	var steps:=8 if tier==0 else 4
	for s:float in BOTH:
		var last:=p+X*r*s
		var high:=last+Y*3.89
		for i in range(1,steps+1):
			var t:=i*PI/(3.*steps)
			var edge:=p+r*Vector3((cos(t)*2.-1.)*s,sin(t)*2.,0.)
			var top:=Vector3(edge.x,high.y,p.z)
			pivot=STONE if i%2 else PALE
			Gothic._face(self,last,edge,top,high,Z)
			Gothic._face(self,last-Z*.71,edge-Z*.71,top-Z*.71,high-Z*.71,-Z)
			Gothic._face(self,last,last-Z*.71,edge-Z*.71,edge,Vector3(-s,-1,0))
			if tier<2:
				_stem(last+Z*.081,edge+Z*.081,.132)
				_stem(last+Y*.377+Z*.111,edge+Y*.377+Z*.111,.089)
			last=edge
			high=top

func belfry(level:int) -> ArrayMesh:
	tier=level
	pivot=STONE
	box(Y*.25,Vector3(9.93,.5,9.93))
	box(Y*11.51,Vector3(9.86,.49,9.86))
	if tier<=1:
		pivot=BRONZE
		for s:float in BOTH:
			var core:=X*s*2.08
			turned(core,[Vector2(1.32,3.54),Vector2(1.3,3.72),Vector2(1.01,3.91),
				Vector2(.864,4.13),Vector2(.689,5.18),Vector2(.51,5.4),Vector2(.11,5.53)],16)
			turned(core,[Vector2(1.32,3.54),Vector2(1.16,3.54),Vector2(.736,4.08),
				Vector2(.526,5.02),Vector2(.08,5.19)],16,Basis.IDENTITY,true)
			rod(core+Y*5.39,core+Y*5.82,.224,.154,10)
			rod(core+Y*3.24,core+Y*7.,.087,-1.,7)
			ball(core+Y*3.23,Vector3(.185,.27,.185),8,5)
			ring(core+Y*3.735,Y,1.28,.056,16,5)
		pivot=DARK
		box(Y*5.97,Vector3(8.71,.49,.72))
	for i in 4:
		at=Transform3D(Basis(Y,i*PI*.5),Vector3.ZERO)
		pivot=STONE
		box(X*4.1+Y*5.92+Z*4.1,Vector3(1.28,11.2,1.28))
		box(Y*5.93+Z*4.225,Vector3(.594,11.21,.867))
		box(Y*.836+Z*4.314,Vector3(7.25,.68,.694))
		pivot=PALE
		box(Y*1.894+Z*4.364,Vector3(7.25,.189,.642))
		for s:float in BOTH:
			_hood(Y*7.51+Z*4.64+X*s*1.909,1.622)
			if level<2:
				var crown:=Y*8.39+Z*4.542+X*s*1.909
				pivot=PALE
				ring(crown,Z,.724,.119,16,5)
				for j in 4:
					ring(crown+X.rotated(Z,j*PI*.5)*.324,Z,.251,.058,8,4)
				for flank:float in BOTH:
					_stem(crown+X*.58*flank+Y*.43,crown+X*1.31*flank-Y*.11,.115)
					_stem(crown+X*.52*flank-Y*.49,crown+X*1.63*flank-Y*1.21,.128)
					var ridge:=crown+Y*2.89+Z*.59
					var foot:=crown+X*flank*1.85-Y*.282+Z*.523
					_stem(foot,ridge,.14)
					if tier==0:
						for k in 7:
							var leaf:=foot.lerp(ridge,(k+.46)/7.)
							rod(leaf,leaf+X*flank*.203+Y*.208,.099,.038,6)
				for j in 6:
					var rail:=Vector3((j-2.5)*.528+s*1.909,1.168,4.356)
					rod(rail,rail+Y*.662,.093,.072,6,false)
					rod(rail+Y*.47,rail+Y*.674,.083,.183,6,false)
		if level<2:
			pivot=PALE
			for x:float in [-3.62,-.215,.215,3.62]:
				var foot:=Vector3(x,.439,4.678)
				_stem(foot,foot+Y*7.076,.147)
				rod(foot+Y*6.68,foot+Y*7.12,.147,.268,7)
				rod(foot,foot+Y*.82,.253,.147,7)
			for j in 11:
				var pier:=Vector3((j-5)*.812,10.93,4.75)
				box(pier,Vector3(.327,.688,.54))
				if level==0: rod(pier-Y*.663,pier-Y*.274,.057,.185,5)
		pivot=STONE
		box(Y*11.816+Z*4.81,Vector3(9.912,.171,.38))
	at=Transform3D.IDENTITY
	return finish()

# Flying arch measured from the outer pier toward the nave along local -Z.
func flyer(level:int) -> ArrayMesh:
	tier=level
	var count:=13 if level==0 else 7
	var end:=Vector3(0,1.35,0)
	var top:=end+Y*.994
	for i in range(1,count+1):
		var t:=float(i)/count
		var edge:=Vector3(0,1.35+5.69*sqrt(1.-(t-1.)*(t-1.)),-11.2*t)
		var coping:=Vector3(0,2.344+6.54*pow(t,.438),-11.2*t)
		pivot=STONE
		for s:float in BOTH:
			var offset:=X*.52*s
			Gothic._face(self,end+offset,edge+offset,coping+offset,top+offset,X*s)
			if level<2:
				pivot=PALE
				_stem(end+offset,edge+offset,.118)
				_stem(top+offset,coping+offset,.106)
				pivot=STONE
		Gothic._face(self,end-X*.52,end+X*.52,edge+X*.52,edge-X*.52,-Y-Z)
		pivot=LEAD
		Gothic._face(self,top-X*.52,top+X*.52,coping+X*.52,coping-X*.52,Y+Z)
		top=coping
		end=edge
	return finish()

func gable() -> ArrayMesh:
	pivot=STONE
	Gothic._tri(self,-X*.5,X*.5,Y,Z)
	return finish()
