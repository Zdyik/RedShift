extends RefCounted
## Additional habits of the valley, wet carr and northern ridge. Tree ages
## share forks across all three levels. Never consume the terrain RNG here.
const Crown = preload("canopy_detail.gd")
const UP := Vector3.UP
const TURN := 2.39996323
const KINDS := ["pine","maple","willow","birch","alder","scots"]

static func choose(height:float, woods:float, colony:float, seed:float) -> String:
	# Wet shores grade into alder and willow. Above the highland edge,
	# expose shorter pines to wind. Birch colonises lighter forest gaps.
	var wet := 1.-smoothstep(2.4,18.5,height)
	var exposed := smoothstep(79.,133.,height)
	var breakout := clampf(.5+.97*colony,.0,1.)
	if wet>.02 and seed<wet*(.29+.73*breakout): return "alder"
	if height<3.8: return "willow"
	var crown := (.29+.68*breakout)*(1.-smoothstep(.22,.77,woods)*.53)
	# Sparse ridge shoulders favour the broad flat crown of mature Scots
	# pine. Narrow conical firs retain the sheltered, darker stands.
	if seed>1.-exposed*crown: return "scots"
	var light := 1.-smoothstep(.14,.48,woods)
	var margin := (1.-wet*.66)*(1.-smoothstep(83.,142.,height))
	if seed>1.-(.16+.73*light)*margin*(1.-.77*breakout): return "birch"
	return "pine" if height>94. or woods>.19 else "maple"

# Sample a measured segment, including the elbow, so lateral shoots start
# on the actual branch instead of the line between its two endpoints.
static func _at(path:PackedVector3Array,t:float) -> Vector3:
	var u:=t*(path.size()-1)
	var i:=mini(floori(u),path.size()-2)
	return path[i].lerp(path[i+1],u-i)

# Keep each original knot as a contact point, rounding the internode
# between knots. A little asymmetric swelling at the junction gives way
# to a more slender, tensioned tip on a branch of the same length.
static func _round(path:PackedVector3Array) -> PackedVector3Array:
	var result:=PackedVector3Array()
	for i in path.size()-1:
		result.append(path[i])
		result.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(i+2,path.size()-1)],.5))
	result.append(path[-1])
	return result

static func _limb(h,path:PackedVector3Array,base:float,end:float,sides:int,a:float,stem:=false) -> void:
	var k:int=h.v.size()
	h._wood(path,base,end,sides)
	if h.level!=0:return
	for j in path.size():
		var t:=j/float(path.size()-1)
		var collar:=1.-smoothstep(.0,.24,t)
		var tension:=sin(PI*t)*(.128+.066*cos(a+8.1*t))
		var radius:=1.+.43*collar-tension+.054*sin(a*1.9+t*16.)
		if stem:radius=1.+.078*sin(a+.41+12.6*t)+.038*cos(a*2.4+t*29.2)
		for i in sides+1:
			var radial:Vector3=h.v[k]-path[j]
			var scale:=radius+.093*cos(TAU*i/sides+a)*collar
			h.v[k]=path[j]+radial*scale
			k+=1

static func broad(h,alder:bool) -> void:
	var age:int=h.variant
	var lod:int=h.level
	var tall:float=(7.8 if alder else 11.4)+.92*age
	var angle:=1.82*age
	var lean:Vector3=h._axis(angle)
	var base:=Color("516646") if alder else Color("899249").lerp(Color("987040"),age*.22)
	var stems:=3 if alder else 1
	var spread:=.9 if alder else .43
	for stem in stems:
		var axis:Vector3=h._axis(angle+TURN*stem)
		var high:=tall*(1.-.119*stem)
		var path:=PackedVector3Array()
		for i in 9:
			var t:=i/8.
			var skew:=t*(.07+.33*sin(t*5.8+stem+age))
			var offset:=axis*spread*(t*(2.15-.62*t)+.16*sin(t*PI))
			var lee:=UP.cross(lean)*(.16+.055*age)*sin(8.7*t)*(.35+.65*t)
			path.append(offset+lee+lean*(.26*t*t+skew)+h._axis(TURN*i)*(.014+.132*t)+UP*lerpf(-.53,high,t))
		if lod==2: path=PackedVector3Array([path[0],path[4],path[8]])
		elif lod==0:path=_round(path)
		_limb(h,path,.173 if alder else .221,.015,[16,5,3][lod],angle+stem,true)
		if lod==0 and stem==0:h._roots(.129,path[2]*.69)
		var count:=(7+age%2 if alder else 17+age)
		for i in count:
			var seed:=i*1.74+age*4.33+stem*7.12
			var at:float=(i+.37+.33*sin(seed))/count
			var t:=lerpf(.31 if alder else .277,.968,at)
			var p:=_at(path,t)
			var theta:=angle+TURN*(i+stem*.4)+.49*sin(seed*2.61)
			var arm:Vector3=h._axis(theta)
			var side:=UP.cross(arm)
			var length:=(2.23 if alder else 2.82)*(.92+.22*cos(seed*1.53))*(1.-.63*at*at)
			var crook:=p+arm*(.39*length)+side*(.38*cos(theta*3.1))+UP*(.81+.55*sin(theta))
			var tip:=p+arm*length+UP*((.91 if alder else 1.31)+.68*sin(theta*2.3)+.18*at)
			var limbs:=PackedVector3Array()
			var rings:=6 if lod==0 else 2
			for ring in rings+1:
				var r:=float(ring)/rings
				var offset:=(side*.102*sin(r*TAU+theta)+UP*.08*cos(r*8.34+seed))*sin(PI*r)
				limbs.append(p.lerp(crook,r).lerp(crook.lerp(tip,r),r)+offset)
			if lod==0:limbs=_round(limbs)
			_limb(h,limbs,(.072 if alder else .067)*(1.-.5*at),.008,7 if lod==0 else 3,seed)
			var form:=Crown.ALDER if alder else Crown.BIRCH
			if lod==0 and h.high_detail and sin(seed*1.72)>-.78:
				# Inner renewal spur. Stop short of the lowest trunk gap to
				# keep the stand open and the older, shaded limbs readable.
				var joint:=_at(limbs,.238+.083*sin(seed))
				var out:=arm*.31+side*.46*cos(seed*4.2)+UP*(.21+.28*sin(seed*3.62))
				var node:=joint+out*.48+UP*.084
				var high_tip:=joint+out
				h._wood([joint,node,high_tip],.012,.004,4)
				for hand:float in [-1.,1.]:
					var ray:=arm*.17+side*.25*hand+UP*(.28*sin(seed+hand)-.14)
					Crown.spur(h,node if hand<0. else high_tip,ray,side,base.darkened(.18),seed+hand,form)
			var forks:=(5 if alder else 6)+roundi(sin(seed*3.14)*1.31)
			for slot in forks:
				var a:=theta+TURN*slot+sin(seed)*.42
				var f:=.25+.75*(slot+.61+.31*cos(a*3.4))/forks
				var origin:=_at(limbs,f)
				var flank:=side*(1. if slot%2 else -1.)
				var ray:=(arm*(.28+.56*f)+flank*(.69+.32*cos(a))+UP*(.46+.55*sin(a))).normalized()
				var extent:=(.92+.29*cos(a*2.13))*(1.-.13*at)
				var elbow:=origin+ray*extent*.48+UP*(.136+.082*sin(a))+side*.083*sin(a*4.)
				var end:=origin+ray*extent+UP*(.19 if alder else -.12)
				var colour:=base.darkened(.119*(1.-at)+.085*cos(a*4.7))
				var twig:=PackedVector3Array()
				if lod==0:
					# Stagger the heel, rising knee and flexing last year's
					# growth. All leaf-bearing shoots sample this exact path.
					var heel:=origin.lerp(elbow,.26)+arm*.041+UP*.011
					var knee:=origin.lerp(elbow,.63)+flank*.041*cos(a)+UP*.027
					var bend:=elbow.lerp(end,.47)+flank*.052*sin(a*2.31)+UP*.055
					twig=PackedVector3Array([origin,heel,knee,elbow,bend,end])
					_limb(h,twig,.015+.002*sin(a*2.8),.003,4,a)
					if h.high_detail:
						var inward:=(arm*.53-flank*.81+UP*.58*sin(a*1.79)).normalized()
						var reach:=inward*(.27+.073*cos(a*3.05))
						if cos(a*5.14)<.76:
							Crown.spur(h,heel,reach,flank,colour.darkened(.09),a,form)
						if sin(a*2.8)>.05:
							Crown.spur(h,knee,ray*.13+flank*.16+UP*.23,arm,colour,a+TURN,form)
				elif lod==1:h._wood([origin,elbow,end],.016,.004,3)
				Crown.spray(h,origin,elbow,end,colour,a,form,twig)
				if alder and slot%3==1 and lod==0 and h.high_detail:
					_cluster(h,end,UP.cross(ray).normalized(),a)

# Attached pairs of last year's woody strobiles. Share the close index list.
static func _cluster(h,p:Vector3,axis:Vector3,a:float) -> void:
	for sign_:float in [-1.,1.]:
		var tangent:=UP.cross(axis).normalized()
		var path:=(axis*.047*sign_-UP*.083+tangent*.015*sin(a))
		var tip:=p+path*.42
		for j in 4:
			var v:float=j/3.
			var width:float=[.005,.018,.014,.004][j]
			var centre:=p.lerp(tip,v)+path*v*.59
			var k:int=h.v.size()
			for i in 5:
				var n:=tangent.rotated(path.normalized(),i*TAU/5.)
				h._point(centre+n*width,n,Color("684332"),Vector2(i*.25,v),15.,.25)
				if j<3:
					var x:=k+i
					var y:=k+(i+1)%5
					h.fine.append_array(PackedInt32Array([x,x+5,y,y,x+5,y+5]))

static func scots(h) -> void:
	var age:int=h.variant
	var lod:int=h.level
	var tall:float=[8.8,11.7,9.45][age]
	var drift:Vector3=h._axis(age*1.73+.3)
	var upper:=Color("566c58").lerp(Color("657059"),.31*age)
	var trunk:=PackedVector3Array()
	for i in 8:
		var t:=i/7.
		var bend:=drift*(t*(.72+.39*age)+.36*sin(PI*t))
		trunk.append(UP*lerpf(-.59,tall,t)+bend+h._axis(TURN*i)*(.028+.19*t))
	if lod==2:trunk=PackedVector3Array([trunk[0],trunk[4],trunk[7]])
	h._wood(trunk,.294,.048,[16,5,3][lod])
	if lod==0:h._roots(.139)
	for i in 14:
		var at:=i/14.
		var p:=_at(trunk,.44+.54*at)
		var theta:=TURN*i+.91*age
		var ray:Vector3=h._axis(theta)
		var wing:=UP.cross(ray)
		var arm:=(ray+drift*.26).normalized()
		var d:=arm*((3.48+.57*cos(theta*4.33))*(1.-at*.54))
		var elbow:=p+d*.41-UP*.12+wing*.29
		var tip:=p+d+UP*(1.28+.49*sin(theta*1.68))
		var path:=PackedVector3Array([p,elbow,tip])
		if lod==2:path=PackedVector3Array([p,tip])
		h._wood(path,.116-.071*at,.016,5 if lod==0 else 3)
		var count:int=[5,4,3][lod]
		for j in count:
			var slot:=roundi(j*4./(count-1))
			var origin:=_at(path,.47+.129*slot)
			var a:=theta+slot*TURN
			var twig:=(arm*.31+wing*(.73 if slot%2 else -.7)+UP*(.73+.53*sin(a))).normalized()
			var limb:=twig*(1.34+.35*sin(theta*3.6+slot))
			var tint:=upper.darkened(.13+.097*cos(a*1.91)-.14*at)
			if lod==0 and h.high_detail:
				Crown.bough(h,origin,limb,UP.cross(twig).normalized(),.58+.34*sin(a),tint,a,true)
			else:
				Crown.whorl(h,origin,limb,UP.cross(twig).normalized(),tint,a)
