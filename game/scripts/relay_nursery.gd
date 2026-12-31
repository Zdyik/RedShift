extends "res://scripts/relay_canopy.gd"
## The park is a faceted cylinder. All growth follows deck-local up. We graft
## the new species above the same first fork as their original support.
const WILLOW := 4
const GINKGO := 5
enum {SUN, TUSSOCK, SHORE, SHADE, CANAL, DUNE, ICE, DANDELION}
const GREEN := Color("61833b")
const OCHRE := Color("ba9549")
const GOLDEN := 2.399963
var rng := RandomNumberGenerator.new()

# Seeded groves continue across facet boundaries. Keep the blossom avenue,
# fruiting trees and the trunk positions used by stories and collisions.
static func stock(kind:int,x:float,z:float,shore:float)->int:
	if kind==0 and shore<11.:return WILLOW
	if kind==1 and shore>19. and cos(x*.062-z*.031)>-.45:return GINKGO
	return kind

static func habitat(shore:float,shade:float,patch:float)->int:
	if shore<2.22:return SHORE
	if shade>.21:return SHADE
	return TUSSOCK if patch>.57 else SUN

# Real hanging whips. Stems and the two leaves at each node share one wind
# phase. The centreline exists at every LOD, even when small blades drop out.
func pendants(socket:Vector3,span:float,salt:int)->void:
	rng.seed=89170+salt*2347
	for j in 5:
		var angle:=j*GOLDEN+rng.randf_range(-.3,.3)
		var ray:=Vector3(cos(angle),0.,sin(angle))
		var side:=UP.cross(ray)
		var end:=socket+ray*span*rng.randf_range(.58,1.01)
		var length_m:=minf(end.y-.93,rng.randf_range(1.46,3.55))
		var phase:=rng.randf()
		var tint:=Color("526838").lerp(Color("9eaf46"),phase)
		var stem:=Color("77613d")
		var shoulder:=socket.lerp(end,.62)+UP*span*rng.randf_range(.19,.37)
		twig(socket,shoulder,.033,stem,phase,0.,.12)
		twig(shoulder,end,.021,stem,phase,.12,.23)
		var previous:=end
		for m in 9:
			var t:=(m+1.)/9.
			var p:=end-UP*(length_m*t)+side*(.092*sin(4.13*t+phase)*t)+ray*(.32*sin(t*2.98)+.08*t)
			var flex:=.23+.98*t
			twig(previous,p,.012-.008*t,stem,phase,flex-.98/9.,flex)
			for hand:float in [-1.,1.]:
				var delta:=side*hand*(.087+.093*phase)+ray*rng.randf_range(-.071,.061)-UP*rng.randf_range(.191,.302)
				blade(p,delta,ray*.034+side*.014,tint.lightened(.07*t),phase,LEAF,m%2==0 or hand>0.,flex)
			previous=p

# The fan has two lobes and a real notch. Coarse fans retain their split
# rather than turning into a convex leaf or a square.
func _fan(p:Vector3,axis:Vector3,side:Vector3,phase:float,ink:Color)->void:
	var k:=pos.size()
	var length_m:=axis.length()
	var face:=side.cross(axis).normalized()
	if face.y<0.:face=-face
	_v(p,face,Vector2(.5,0.),2.*FAN+phase,.23,ink.darkened(.27))
	for i in 9:
		var s:=(i-4.)*.25
		var theta:=s*1.057
		var edge:=(.94+.075*cos(i*2.73+phase*TAU))*(.62 if i==4 else 1.)
		var fan:=axis*cos(theta)+side*length_m*sin(theta)
		var offset:=face*length_m*(.21*s*s+.074*sin(i*2.5))
		_v(p+fan*edge+offset,face+side*.54*s,Vector2(s*.5+.5,edge*.93),2.*FAN+phase,.72,ink)
		if i:
			full.append_array(PackedInt32Array([k,k+i,k+i+1]))
		if i and i%2==0:
			var patch:=PackedInt32Array([k,k+i-1,k+i+1])
			medium.append_array(patch)
			coarse.append_array(patch)

func spurs(socket:Vector3,span:float,salt:int)->void:
	rng.seed=81723+1523*salt
	for k in 8:
		var theta:=k*GOLDEN+salt
		var radial:=Vector3(cos(theta),0.,sin(theta))
		var branch:=(radial+UP*rng.randf_range(.23,1.31)).normalized()*span*rng.randf_range(.61,1.25)
		var phase:=rng.randf()
		var hue:=Color("859835").lerp(Color("e3b13e"),phase)
		var last:=socket
		for j in 4:
			var origin:=socket+branch*((j+1.)*.25)
			twig(last,origin,.013-.0025*j,Color("7d6142"),phase,.23 if j else 0.,.23)
			last=origin
			for i in 3:
				var d:=radial.rotated(UP,2.14*i+.48*j)
				var facing:=(d+UP*rng.randf_range(-.34,1.19)).normalized()
				var blade_length:=rng.randf_range(.104,.177)
				_fan(origin,facing*blade_length,UP.cross(d),phase,hue.lightened(.14*rng.randf()))

# Each patch is one indexed, double-sided surface. A culm and its grains
# move together. The open panicle and flat leaves keep a common wind phase.
func _stalk(start:Vector3,end:Vector3,width:float,phase:float,c:Color,base:float,tip:float,kind:=PETIOLE)->void:
	var k:=pos.size()
	var axis:=(end-start).normalized()
	var side:=axis.cross(Vector3.RIGHT if absf(axis.x)<.91 else Vector3.BACK).normalized()
	var n:=side.cross(axis).normalized()
	if n.y<0.:n=-n
	for s:float in [-1.,1.]:
		_v(start+side*s*width,n+side*s*.56,Vector2(.5+.5*s,0.),kind*2.+phase,base,c.darkened(.18))
	for s:float in [-1.,1.]:
		_v(end+side*s*width*.58,n+side*s*.56,Vector2(.5+.5*s,1.),kind*2.+phase,tip,c)
	_quad(full,k)
	_quad(medium,k)
	if kind==PETIOLE:_quad(coarse,k)

func _grain(p:Vector3,v:Vector3,phase:float,h:float,c:Color)->void:
	var k:=pos.size()
	var side:=v.cross(Vector3.RIGHT).normalized()
	var n:=v.cross(side).normalized()
	var mid:=p+v*.41
	var bulge:=v.length()*.14
	_v(p,n,Vector2(.5,0.),HUSK*2.+phase,h,c.darkened(.32))
	_v(mid-side*bulge,n-side,Vector2(.0,.46),HUSK*2.+phase,h,c)
	_v(mid+n*bulge,n,Vector2(.5,.46),HUSK*2.+phase,h,c.lightened(.09))
	_v(mid+side*bulge,n+side,Vector2(1.,.46),HUSK*2.+phase,h,c)
	_v(p+v,n,Vector2(.5,1.),HUSK*2.+phase,h,c.lightened(.18))
	full.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3,k+1,k+4,k+2,k+2,k+4,k+3]))
	medium.append_array(PackedInt32Array([k,k+1,k+3,k+1,k+4,k+3]))

func _panicle(p:Vector3,ray:Vector3,height:float,tight:bool,stem:Color)->void:
	var phase:=rng.randf()
	var tip:=p+(UP+ray*rng.randf_range(.14,.51))*height
	var previous:=p
	var node:=p.lerp(tip,.53)+UP*(.07*height)
	_stalk(previous,node,.0036,phase,stem,.0,.41)
	_stalk(node,tip,.003,phase,stem,.41,1.)
	var straw:=Color("9b763b").lerp(Color("e2ce8c"),phase)
	for i in 8:
		var s:=i*.103
		var at:=node.lerp(tip,s)
		var d:=ray.rotated(UP,i*GOLDEN)
		var v:=(d*(.043 if tight else .28)+UP*.21)*height*(1.-s*.76)
		var flex:=lerpf(.41,1.,s)
		_stalk(at,at+v,.0019,phase,straw,flex,flex+.09)
		for j in 3:
			var root:=at+v*(1.-.21*j)
			var point:=(d.rotated(UP,2.2*j)*.017+UP*.023)*rng.randf_range(.76,1.34)
			_grain(root,point,phase,flex+.09,straw)
			if not tight and j==1:
				_stalk(root+point,root+point*1.96,.00074,phase,straw,flex+.09,flex+.09,HUSK)

func _ribbon(p:Vector3,ray:Vector3,height:float,width:float,curve:float,c:Color,phase:float)->void:
	var k:=pos.size()
	var side:=UP.cross(ray)
	for j in 4:
		var t:=j/3.
		var axis:=(UP*(1.-1.78*curve*t)+ray*(.17+1.43*curve*t)).normalized()
		var v:=side.rotated(axis,t*(phase-.5)*1.94)
		var n:=axis.cross(v)
		var mid:=p+height*(UP*t*(1.-curve*.89*t)+ray*t*(.17+.715*curve*t))
		var w:=width*(.67+.33*sin(PI*t) if j!=3 else .046)
		for s:float in [-1.,0.,1.]:
			var point:=mid+v*w*s+n*(.28*w*(1.-absf(s)))
			var ink:=c.darkened(.42*(1.-t))
			_v(point,n+v*.49*s+UP*.54,Vector2(s*.5+.5,t),GRAMINOID*2.+phase,t*t,ink)
		if j:
			var first:=k+(j-1)*3
			_quad(full,first,3)
			_quad(full,first+1,3)
			medium.append_array(PackedInt32Array([first,first+3,first+2,first+2,first+3,first+5]))
	coarse.append_array(PackedInt32Array([k,k+6,k+2,k+2,k+6,k+8,k+6,k+10,k+8]))

# The rosette has a serrated scan outline and is folded down the central vein.
# Its ray flowers occupy a second UV chart on the same original Poly Haven scan.
func _rosette()->ArrayMesh:
	for j in 13:
		var angle:=j*GOLDEN
		var ray:=Vector3(cos(angle),0.,sin(angle))
		var side:=UP.cross(ray)
		var phase:=rng.randf()
		var hue:=Color("45591d").lerp(Color("9ea721"),phase)
		var k:=pos.size()
		var line:=ray*(.136+.12*phase)+UP*(.063+.18*(1.-phase))
		for row in 5:
			var t:=row*.25
			var n:=UP+ray*(t-.6)
			var bend:=UP*(.061*sin(t*PI)+.021*t)
			var middle:=line*t+bend
			for hand:float in [-1.,0.,1.]:
				var v:=middle+side*hand*.042+UP*(1.-absf(hand))*.014
				var chart:=Vector2(lerpf(.12,.091,t)+hand*(.021+.052*sin(PI*t)),lerpf(.928,.208,t))
				_v(v,n+side*hand*.62,chart,LEAF*2.+phase,t,hue)
			if row:
				var a:=k+(row-1)*3
				_quad(full,a,3)
				_quad(full,a+1,3)
				medium.append_array(PackedInt32Array([a,a+3,a+2,a+2,a+3,a+5]))
		coarse.append_array(PackedInt32Array([k,k+6,k+2,k+2,k+6,k+8,k+6,k+12,k+8,k+8,k+12,k+14]))
	for j in 2:
		var at:=Vector3(.072-.158*j,.327-.064*j,.066*j)
		var phase:=rng.randf()
		var mid:=at*.46+Vector3(.018,0.,-.021)
		_stalk(Vector3.ZERO,mid,.0038,phase,GREEN,.0,.26)
		_stalk(mid,at,.0035,phase,GREEN,.26,.61)
		var k:=pos.size()
		var centre:=Vector2(.68,.133)
		_v(at,UP,centre,2.*LEAF+phase,.61,Color("df9032"))
		for i in 17:
			var t:=TAU*i/16.
			var ray:=Vector3(cos(t),sin(t)*.37,sin(t))
			var rim:=at+ray*.047+UP*(.008+.004*sin(t*6.))
			_v(rim,UP-ray*.39,centre+Vector2(cos(t)*.109,sin(t)*.119),2.*LEAF+phase,.61,Color("efb229"))
			if i:full.append_array(PackedInt32Array([k,k+i,k+i+1]))
			if i and i%2==0:medium.append_array(PackedInt32Array([k,k+i-1,k+i+1]))
			if i and i%4==0:coarse.append_array(PackedInt32Array([k,k+i-3,k+i+1]))
	return mesh(true)

# The promenade strips have no raised box. Their anchors are on the paving.
# Every clump starts just below the local floor, also along the ring's curve.
func border(deck:int,verge:bool)->ArrayMesh:
	rng.seed=deck*251+(40 if verge else 176)
	var index:=deck-4
	for j in 17:
		var base:=Vector3((j-8)*.385,rng.randf_range(-.016,-.009),rng.randf_range(-.64,.64))
		var size:=rng.randf_range(.69,1.19)*(.72 if verge else 1.)
		var tint:Color=[Color("59975a"),Color("8a9049"),Color("9bac9d")][index]
		for i in 12:
			var phase:=rng.randf()
			var direction:=Vector3(cos(i*GOLDEN+j),0.,sin(i*GOLDEN+j))
			var stem:=base+direction*phase*.132
			var tone:=tint.lightened(.13*phase).darkened(.27*rng.randf())
			var length_m:=size*(.49+.35*phase)
			if deck==4 and i%3==0:
				var joint:=stem+UP*.32*length_m
				_stalk(stem,joint,.004,phase,tone,0.,.23)
				blade(joint,(direction*.61+UP*.57)*length_m,UP.cross(direction)*.12,tone,phase,LEAF,true)
			else:
				var curve:=.54+.46*phase if deck!=5 else .25+.58*phase
				var half:float=[.017,.059,.009][index]
				_ribbon(stem,direction,length_m,half,curve,tone,phase)
		if deck!=5 and j%4==2:_panicle(base,Vector3.BACK,size*.93,deck==4,tint)
	return mesh(true)

func bed(kind:int,variation:int=0)->ArrayMesh:
	rng.seed=5111+kind*167+variation
	if kind==DANDELION:return _rosette()
	var count:int=[22,31,33,12,18,23,18][kind]
	var tall:float=[.21,.39,.71,.45,.72,.49,.26][kind]
	var half:float=[.006,.007,.013,.082,.11,.052,.011][kind]
	var curve:float=[.62,.81,.36,.74,.77,.43,.76][kind]
	var green:Color=[Color("779345"),Color("758539"),Color("71904a"),Color("59853c"),Color("28865a"),Color("79957b"),Color("99b2af")][kind]
	var spread:float=[.133,.089,.127,.096,.15,.084,.073][kind]
	for i in count:
		var a:=GOLDEN*i+rng.randf_range(-.32,.32)
		var ray:=Vector3(cos(a),0.,sin(a))
		var at:=ray*spread*sqrt(rng.randf())-UP*.013
		var age:=rng.randf()
		var h:=tall*rng.randf_range(.58,1.24)
		var hue:=green.darkened(.23*age).lightened(.13*rng.randf())
		if kind<=SHORE and i%12==0:hue=hue.lerp(OCHRE,.64)
		if kind in [SHADE,CANAL]:
			var rise:=UP*h*(.12+.73*age)
			var stem:=at+rise*.36
			_stalk(at,stem,.004,age,green,.0,.23)
			blade(stem,ray*h*(1.-.31*age)+rise*.64,UP.cross(ray)*half,hue,age,LEAF,true)
		else:
			_ribbon(at,ray,h,half*(.59+age*.57),curve*rng.randf_range(.51,1.41),hue,age)
		if kind in [TUSSOCK,SHORE] and i<4:
			_panicle(at,ray,h*(1.41 if kind==SHORE else 1.53),kind==SHORE,green)
	if kind==SUN:
		# Low trifoliate leaves survive below the tips of mown blades.
		for i in 9:
			var d:=Vector3(cos(i*GOLDEN),0.,sin(i*GOLDEN))
			var at:=d*rng.randf_range(.05,.231)
			var hub:=at+UP*rng.randf_range(.08,.137)
			_stalk(at,hub,.002,i*.1,green,0.,.23)
			for j in 3:
				var v:=d.rotated(UP,j*TAU/3.)
				blade(hub,v*.048+UP*.023,UP.cross(v)*.027,Color("4b7532"),i*.1,LEAF,true)
	return mesh(true)
