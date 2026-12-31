extends RefCounted
## Upper crossover supports use hub-local coordinates. Routes 19 and 20
## are related by a half turn. Only the free span inside the plaza has
## its own foundation. All other reaction points reuse portal caps.
const F=preload("res://scripts/relay_forge.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("344550")
const IRON:=Color("5e717b")
const RUST:=Color("ab5236")
const COPPER:=Color("955f43")
const ZINC:=Color("9ea6a3")
const CAST:=Color("b1afa5")
const STEEL:=8
const PYLON:=7
const SIDES:=[-1.,1.]
const DEPTH:=1.76
const COURT:=175.

static func _station(link:Trunk,axis:Vector3,value:float)->float:
	var lo:=0.
	var hi:=link.length
	for i in 21:
		var mid:=(hi+lo)*.5
		if axis.dot(link.sample(mid))<value:lo=mid
		else:hi=mid
	return (lo+hi)*.5

static func _beam(f:F,a:Vector3,b:Vector3,width:float,depth:float,colour:Color,lod:int):
	var run:=(b-a).normalized()
	var side:=run.cross(Y).normalized()
	var basis:=Basis(side,side.cross(run),-run)
	var length:=a.distance_to(b)
	f.paint(colour,.47,.52,0.,STEEL)
	f.box((a+b)*.5,Vector3(width,depth,length+.057),basis)
	if lod!=0:return
	for s:float in SIDES:
		f.paint(colour.lightened(.071),.43,.58,0.,STEEL)
		f.box((a+b)*.5+basis.y*(s*depth*.463),Vector3(width*1.21,depth*.129,length+.045),basis)

static func _seat(f:F,p:Vector3,frame:Basis,lod:int):
	f.paint(DARK,.5,.44,0.,STEEL)
	f.box(p-Y*.232,Vector3(3.416,.497,1.925),frame)
	if lod>0:return
	for s:float in SIDES:
		var q:=p+frame.x*(.63*s)
		f.paint(IRON,.45,.52,0.,STEEL)
		f.box(q+Y*.066,Vector3(.907,.187,1.79),frame)
		f.paint(ZINC,.4,.57,0.,STEEL)
		f.box(q+Y*.14,Vector3(.815,.182,1.605),frame)

static func _court(f:F,link:Trunk,lod:int):
	var p:=link.sample(COURT)-Y*DEPTH
	var foot:=Vector3(p.x,.09,p.z)
	var right:=link.rights[link.arc.bsearch(COURT)]
	var frame:=Basis(right,Y,right.cross(Y))
	var split:=p-Y*8.62
	f.paint(CAST,.73,.03,0.,PYLON)
	f.rod(foot,p-Y*.36,1.406,1.217,18 if lod==0 else 10)
	f.paint(DARK,.47,.49,0.,STEEL)
	f.rod(foot,foot+Y*1.383,1.463,1.448,16)
	f.rod(split-Y*.762,split+Y*.326,1.383,1.405,16)
	_seat(f,p,frame,lod)
	for d:float in SIDES:
		var q:=link.sample(COURT+5.72*d)-Y*DEPTH
		_seat(f,q,frame,lod)
		var ankle:=split-frame.z*d
		var cap:=q-Y*.413
		_beam(f,ankle,cap,1.54,1.19,IRON,lod)
		if lod==2:continue
		f.paint(COPPER,.45,.53,0.,STEEL)
		for k:float in SIDES:
			f.rod(ankle+right*k*.814,cap+right*k*.814,.184,.127,9)
	if lod==0:
		f.paint(IRON,.44,.5,0.,STEEL)
		f.rod(foot+Y*.153,foot+Y*.289,1.51,1.493,22)
		f.rod(foot+Y*1.291,foot+Y*1.41,1.47,1.457,22)
		for i in 12:
			var face:=right.rotated(Y,i*TAU/12.)
			var stud:=foot+Y*.76+face*1.441
			f.paint(DARK,.51,.43,0.,STEEL)
			f.box(stud,Vector3(.127,.95,.184),Basis(face,Y,face.cross(Y)))
			f.paint(ZINC,.47,.55,0.,STEEL)
			f.rod(stud+face*.042,stud+face*.127,.058,.056,6)
		var drain:=right*1.403
		f.paint(COPPER,.42,.52,0.,STEEL)
		f.rod(foot+drain+Y*.568,p+drain-Y*.039,.172,.151,10)
		f.paint(DARK,.45,.51,0.,STEEL)
		f.rod(foot+drain,foot+drain+Y*.892,.239,.233,12)
		for i in range(4,39,6):
			var at:=foot+Y*i
			var r:=lerpf(1.406,1.217,float(i)/(p.y-.45))
			f.paint(IRON,.43,.51,0.,STEEL)
			f.rod(at-Y*.092,at+Y*.092,r+.057,r+.057,18)
			f.box(at+drain*.938,Vector3(.341,.147,.392),frame)
			f.paint(ZINC,.43,.59,0.,STEEL)
			f.rod(at+drain-Y*.123,at+drain+Y*.12,.203,.201,10)

static func _splice(f:F,a:Vector3,b:Vector3,frame:Basis,side:Vector3,main:bool):
	# Backing plate, captive shear pin and exposed corner fasteners.
	var plate:=a+side*.301
	f.paint(DARK,.43,.51,0.,STEEL)
	f.box(plate,Vector3(.067,.812,.833),frame)
	f.paint(IRON,.43,.53,0.,STEEL)
	f.rod(plate+side*.022,plate+side*.113,.249,.236,12)
	f.paint(ZINC,.42,.6,0.,STEEL)
	f.rod(plate+side*.092,plate+side*.138,.138,.126,8)
	for z:float in SIDES:
		for y:float in SIDES:
			var nut:=plate+frame.z*(z*.316)+Y*(y*.305)+side*.029
			f.rod(nut,nut+side*.076,.052,.048,6)
		var top:=b+side*.297+frame.z*(z*.329)
		f.rod(top,top+side*.096,.068,.065,6)
	if not main:return
	var cap:=b+side*.368
	f.paint(DARK,.46,.49,0.,STEEL)
	f.box(cap,Vector3(.146,.357,.742),frame)
	f.paint(ZINC,.42,.54,0.,STEEL)
	f.box(cap+Y*.174+side*.035,Vector3(.245,.027,.803),frame)
	f.paint(Color("ff9264"),.28,.17,1.06)
	for i in 3:
		f.box(cap+side*.073+frame.z*((i-1)*.208),Vector3(.032,.119,.177),frame)

static func _light(f:F,p:Vector3,frame:Basis):
	# Suspended crossbeam luminaires at alternating portals. Recess the
	# lens into a dark hood with an exposed rolled guard on both edges.
	f.paint(DARK,.47,.49,0.,STEEL)
	f.bevel(p,Vector3(1.673,.269,.453),frame,.061)
	f.paint(COPPER,.48,.51,0.,STEEL)
	f.box(p-Y*.122,Vector3(1.572,.087,.411),frame)
	for i in 3:
		var at:=p-Y*.161+frame.x*((i-1)*.499)
		f.paint(Color("efa564"),.31,.13,.78)
		f.box(at,Vector3(.465,.044,.318),frame)
		f.paint(Color("ffe8c9"),.29,.08,1.92)
		f.box(at-Y*.024,Vector3(.406,.013,.231),frame)

static func _lattice(f:F,link:Trunk,start:float,lod:int):
	# Twin variable-depth through trusses. The wind bracing never enters
	# the lower five metres over the deck, even on the ascending chord.
	var cuts:=18 if lod<2 else 12
	var old_low:=PackedVector3Array()
	var old_top:=PackedVector3Array()
	for i in cuts+1:
		var t:=float(i)/cuts
		var s:=lerpf(start,COURT,t)
		var p:=link.sample(s)
		var right:=link.rights[link.arc.bsearch(s)]
		var basis:=Basis(right,Y,right.cross(Y))
		var rise:=5.62+2.426*sin(t*PI)
		# The inboard lower chord clears the roof of the through lane at
		# the diverge. Return its loads into the parapet beam there, with
		# the floor cross-girder terminating short of the raised joint.
		var lift:=1.-smoothstep(90.,110.,s)
		var low:=PackedVector3Array()
		var top:=PackedVector3Array()
		for k in 2:
			var signum:=float(SIDES[k])
			var a:=p+right*(signum*(Trunk.CROSS_LIP+.497))-Y*.881
			if k==0:a+=Y*(lift*2.54)
			var b:=p+right*(signum*(Trunk.CROSS_LIP+.299))+Y*rise
			low.append(a)
			top.append(b)
			var main:=i%3==0
			f.paint(IRON,.46,.57,0.,STEEL)
			f.rod(a,b,.201 if main else .132,.161 if main else .13,9,false)
			if i>0:
				_beam(f,old_low[k],a,.388,.676,IRON,lod)
				_beam(f,old_top[k],b,.524,.603,RUST,lod)
				if i%2==0:_beam(f,old_low[k],b,.283,.351,COPPER,lod)
				else:_beam(f,old_top[k],a,.283,.351,COPPER,lod)
			if lod==0:
				f.paint(DARK,.46,.57,0.,STEEL)
				var axis:=(b-a).normalized()
				f.rod(a+axis*.457,a+axis*.857,.227,.198,9)
				f.rod(b-axis*.738,b-axis*.303,.199,.199,9)
				f.paint(COPPER,.43,.54,0.,STEEL)
				f.bevel(a,Vector3(.574,.976,.974),basis,.071)
				f.bevel(b,Vector3(.643,.816,1.067),basis,.062)
				_splice(f,a,b,basis,right*signum,main)
				if i>0:
					f.paint(Color("91715a"),.44,.5,0.,STEEL)
					var offset:=right*signum*.247-Y*.051
					f.rod(old_low[k]+offset,a+offset,.077,.077,7,false)
		if lift>.01:
			var inward:=p-right*(Trunk.CROSS_LIP-.34)-Y*.812
			_beam(f,inward,low[1],.539,.521,DARK,lod)
			_beam(f,inward,low[0],.661,.328,DARK,lod)
		else:_beam(f,low[0],low[1],.564,.621,DARK,lod)
		if i%2==0:
			_beam(f,top[0],top[1],.323,.427,RUST,lod)
			if lod<2:_light(f,p+Y*(rise-.312),basis)
		if i>0 and lod<2:
			f.paint(IRON,.42,.53,0.,STEEL)
			f.rod(old_top[i%2],top[1-i%2],.097,.097,8,false)
		old_top=top
		old_low=low

static func _arm(f:F,p:Vector3,out:Vector3,height:float,lod:int):
	# Over the east-west connector the arm sits on a cap over a
	# distributor ramp. Its heel must clear that lower shoulder too.
	var high:=height>40.
	var seat:=9. if high else (8.85 if absf(p.x)<300. else 9.76)
	var at:=p+out*(seat-out.dot(p))
	at.y=height
	var frame:=Basis(out,Y,out.cross(Y))
	var bearing:=p-Y*DEPTH
	var end:=Vector3(p.x,height,p.z)
	var start:=at-Y*(3.372 if high else 1.052)
	f.paint(IRON,.47,.48,0.,STEEL)
	f.bevel(at,Vector3(1.416,1.294,2.686),frame,.091)
	_beam(f,at,end+out*1.11,1.873,1.029,IRON,lod)
	_beam(f,start,end+out*.389,1.38,.706,DARK,lod)
	f.paint(CAST,.68,.08,0.,PYLON)
	f.bevel((end+bearing)*.5,Vector3(1.431,bearing.y-end.y,1.643),frame,.135)
	_seat(f,bearing,frame,lod)
	if lod==2:return
	f.paint(DARK,.47,.54,0.,STEEL)
	f.box(start,Vector3(1.506,.735,2.758),frame)
	if high:
		# Reach either the outer leg or the recessed leg beside a bypass.
		_beam(f,start,start-out*2.671,1.755,.671,IRON,lod)
		_beam(f,start-out*2.252,at,1.298,.642,DARK,lod)
	for s:float in SIDES:
		f.paint(RUST,.49,.51,0.,STEEL)
		f.rod(start+frame.z*(s*.765),end+frame.z*(s*.765),.169,.156,8)
		if lod>0:continue
		for i in 4:
			var web:=at.lerp(end,.24+.194*i)+frame.z*(s*.955)
			f.paint(DARK,.47,.51,0.,STEEL)
			f.box(web,Vector3(.079,.892,.208),frame)
		var anchor:=start+frame.z*(s*1.364)
		f.paint(COPPER,.47,.49,0.,STEEL)
		f.box(anchor,Vector3(.919,.671,.092),frame)
		f.paint(ZINC,.4,.59,0.,STEEL)
		for d:float in SIDES:
			var nut:=anchor+out*(d*.312)
			f.rod(nut,nut+frame.z*(s*.12),.077,.068,6)

static func _portal(f:F,p:Vector3,out:Vector3,lod:int):
	var datum:=Vector3(p.x,27.35,0.)
	var sill:=Vector3(p.x,p.y-DEPTH-1.021,0.)
	var frame:=Basis(out,Y,out.cross(Y))
	var offset:=Trunk.E_WIDTH+1.06
	_beam(f,sill-out*(offset+.79),sill+out*(offset+.79),2.076,1.501,IRON,lod)
	_seat(f,p-Y*DEPTH,frame,lod)
	for s:float in SIDES:
		var side:=out*s
		var neck:=sill+side*offset
		f.paint(CAST,.69,.04,0.,PYLON)
		f.bevel((sill+datum)*.5+side*offset,Vector3(1.417,sill.y-datum.y,2.158),frame,.142)
		_beam(f,neck-Y*4.513,neck-side*4.592,1.591,1.127,DARK,lod)
		f.paint(COPPER,.48,.52,0.,STEEL)
		f.bevel(neck-Y*.357,Vector3(1.546,1.591,2.292),frame,.113)
		if lod==2:continue
		for k:float in SIDES:
			var face:=frame.z*k
			var brace:=neck-Y*4.513
			f.paint(COPPER,.48,.49,0.,STEEL)
			f.rod(brace+face*.847,neck-side*4.592+face*.847,.186,.183,10,false)
			f.paint(DARK,.45,.52,0.,STEEL)
			for i in 7:
				f.box(sill+face*1.052+side*(.612+1.214*i),Vector3(.091,1.413,.227),frame)
			if lod==0:
				var pad:=neck-side*1.214+face*1.183
				f.paint(COPPER,.48,.52,0.,STEEL)
				f.box(pad,Vector3(.681,1.219,.092),frame)
				f.paint(ZINC,.44,.57,0.,STEEL)
				for d:float in SIDES:
					for h:float in SIDES:
						var bolt:=pad+Y*(h*.437)+side*(d*.212)
						f.rod(bolt,bolt+face*.118,.065,.063,6)
		if lod==0:_light(f,sill+side*3.88-Y*.937,frame)

static func build(f:F,link:Trunk,lod:int):
	var d:=1. if link.style==19 else -1.
	var start:=_station(link,Z*d,-137.)
	_arm(f,link.sample(start),-X*d,43.71,lod)
	_lattice(f,link,start,lod)
	_court(f,link,lod)
	_portal(f,link.sample(_station(link,X*d,137.)),Z*d,lod)
	for x:float in [247.,329.]:
		_arm(f,link.sample(_station(link,X*d,x)),Z*d,27.08,lod)

static func solids(b:Batch,link:Trunk):
	var center:=link.sample(COURT)
	var height:=center.y-DEPTH-.36
	b.solid(Vector3(center.x,height*.5,center.z),Vector3(2.745,height,2.745))
