extends RefCounted
## Narrow castings on the 3.25 m shop grid. The central entrance and
## its two furnished bays retain their full depth behind the canopy.
const Forge:=preload("res://scripts/relay_forge.gd")
const Batch:=preload("batch.gd")
const Stone:=preload("gothic_fronts.gd")
const Relief:=preload("street_elevations.gd")
const Bays:=preload("street_bays.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const IRON:=Vector2(8.,0.)
const TIMBER:=Vector2(9.,0.)
const FOOT:=Vector2(.291,.347)

# A pair of narrow columns picks up the recessed webs of the arch. The
# junctions become paired colonnettes at the seams between adjacent bays.
static func _arch(fine:bool)->ArrayMesh:
	var f:=Forge.new()
	f.pivot=IRON
	f.box(Y*3.12+Z*.238,Vector3(3.235,.116,.398))
	for s:float in BOTH:
		var foot:=X*(s*1.448)+Z*.284
		if fine:Bays._shoe(f,foot,FOOT,.454)
		else:
			f.pivot=Stone.ASHLAR
			f.box(foot+Y*.301,Vector3(.255,.382,.307))
		f.pivot=IRON
		f.rod(foot+Y*.472,foot+Y*2.183,.098,.074,8,false)
		f.box(foot+Y*2.673,Vector3(.185,1.017,.232))
		f.pivot=Stone.BRONZE
		f.box(foot+Y*2.178,Vector3(.289,.113,.318))
		if fine:
			f.pivot=Stone.TRIM
			f.bevel(foot+Y*.478,Vector3(.285,.089,.344),Basis.IDENTITY,.009)
			f.pivot=Stone.BRONZE
			f.turned(foot,[Vector2(.131,.516),Vector2(.138,.531),Vector2(.132,.559),
				Vector2(.117,.568),Vector2(.101,.59),Vector2(.115,.654),Vector2(.086,.687)],12)
			f.turned(foot,[Vector2(.074,1.88),Vector2(.094,1.89),Vector2(.101,1.956),
				Vector2(.078,1.978),Vector2(.128,2.133)],8)
			f.pivot=IRON
			for k in [-1.,0.,1.]:
				var leaf:=Z.rotated(Y,.92*k)
				f.rod(foot+Y*1.961+leaf*.07,foot+Y*2.122+leaf*.139,.017,.046,5)
		# A shallow ogee leading into a cusped key. Each segment returns
		# into the dark timber behind the breast of the iron casting.
		var a:=X*(s*1.436)+Y*2.21+Z*.432
		var outer:=a+X*(s*.128)
		var bins:=8 if fine else 4
		for j in range(1,bins+1):
			var t:=j*PI/(bins*2.)
			var b:=Vector3(1.436*s*cos(t),2.21+.595*sin(t)+.199*pow(1.-cos(t),4.),.432)
			var edge:=b+Vector3(s*.128*cos(t),.114*sin(t),0.)
			f.pivot=IRON
			Stone._band(f,a,b,edge,outer,.329)
			if fine:
				f.pivot=Stone.BRONZE
				f.rod(a,b,.024,.024,5,false)
			outer=edge
			a=b
		if fine:
			# Pierce the spandrel with a cast trefoil and rivet it to the
			# top rail. The lower lobe bears on the extrados.
			var eye:=X*(s*1.21)+Y*2.881+Z*.318
			f.pivot=IRON
			f.ring(eye,Z,.184,.031,12,4)
			f.rod(eye-X*(s*.17),eye-X*(s*.69)+Y*.204,.031,.036,5,false)
			f.pivot=Stone.BRONZE
			for i in 3:
				f.ring(eye+Y.rotated(Z,i*TAU/3.)*.077,Z,.068,.015,8,4)
			f.rod(eye+X*s*.177,eye+X*s*.246,.035,.035,5,false)
	f.pivot=Stone.ASHLAR
	f.box(Y*3.057+Z*.367,Vector3(.166,.277,.272))
	if fine:
		f.pivot=Stone.BRONZE
		f.rod(Y*3.053+Z*.476,Y*3.053+Z*.555,.081,.037,8)
	return Relief._seal(f)

# An iron shop gate in two leaves. A few shopkeepers fit removable
# boards behind their bars. Others leave the stock visible overnight.
static func _gate(boarded:bool)->ArrayMesh:
	var f:=Forge.new()
	for s:float in BOTH:
		var hinge:=X*(s*1.242)+Z*.382
		f.pivot=IRON
		f.box(hinge+Y*1.491,Vector3(.066,1.944,.081))
		f.box(X*s*.038+Y*1.491+Z*.385,Vector3(.056,1.942,.065))
		for j in 2:
			var y:=.658+j*1.687
			f.box(X*s*.642+Y*y+Z*.372,Vector3(1.211,.088,.065))
			f.rod(hinge+Y*(y-.089),hinge+Y*(y+.089),.053,.053,6)
			f.box(hinge+Y*y-Z*.105,Vector3(.081,.086,.268))
		if boarded:
			f.pivot=TIMBER
			for i in 6:
				var y:=.692+i*.314
				var lean:=.014*sin(i*5.8+s)
				var board:=X*s*.635+Y*y+Z*.234
				f.box(board,Vector3(1.225,.297,.065),Basis(Z,lean))
			f.pivot=IRON
			f.box(X*s*.631+Y*1.48+Z*.301,Vector3(.091,1.96,.076),Basis(Z,s*.49))
		else:
			for j in 5:
				var p:=X*s*(.213+.211*j)+Z*.374
				f.rod(p+Y*.563,p+Y*2.412,.018,.018,5,false)
				f.ring(p+X*s*.104+Y*2.192,Z,.103,.017,12,4)
				f.pivot=Stone.BRONZE
				f.rod(p+Y*2.047,p+Y*2.106,.029,.031,6)
				f.pivot=IRON
		f.pivot=Stone.BRONZE
		for end in [1.075,1.861]:
			f.rod(hinge+Y*end,hinge+Y*end+Z*.061,.025,.021,6)
	var latch:=Y*1.396+Z*.431
	f.pivot=IRON
	f.box(latch,Vector3(.383,.082,.049))
	f.pivot=Stone.BRONZE
	f.ring(latch+Z*.036,Z,.047,.012,10,4)
	f.box(latch+Z*.037-Y*.076,Vector3(.091,.084,.038),Basis(Z,-.15))
	return Relief._seal(f)

static func trim(b:Batch,p:Vector3,basis:Basis,count:int,bay:float,seed:int,lod:int,open_ends:=false)->void:
	var name:="shop_ogee_"+str(lod)
	if not b.palette.meshes.has(name):
		Stone._material(b)
		b.palette.meshes[name]=_arch(lod==0)
		if lod==0:
			b.palette.meshes.shop_gate=_gate(false)
			b.palette.meshes.shop_boards=_gate(true)
	var entry:=floori(count*.5)
	for i in count:
		if absi(i-entry)<=1: continue
		if open_ends and (i==0 or i==count-1):continue
		var at:=p+basis.x*((i+.5-count*.5)*bay)
		var scale:=Vector3(bay/3.25,1.,1.)
		b.part(name,at,scale,Color.WHITE,"coped",basis)
		if lod!=0:continue
		var size:=Vector2(FOOT.x*scale.x,FOOT.y)
		for s:float in BOTH:
			var foot:=at+basis.x*(s*1.448*scale.x)+basis.z*.284
			b.footprint(foot+Y*.12,size.x+.381,size.y+.42,.56,.12,atan2(basis.z.x,basis.z.z),size)
		if gated(i,count,seed):
			var mesh:="shop_boards" if boarded(i,seed) else "shop_gate"
			b.part(mesh,at,scale,Color.WHITE,"coped",basis)

static func gated(i:int,count:int,seed:int)->bool:
	return (i==0 or i==count-1 or i==1) and (hash(Vector2i(seed,i))%5<3)

static func boarded(i:int,seed:int)->bool:
	return (hash(Vector2i(i,seed+751))>>8)%3==0
