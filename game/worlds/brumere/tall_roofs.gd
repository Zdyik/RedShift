extends RefCounted
## Town roofs above the cornice datum. Keep plate, collar and apex heights
## independent of streaming distance so distant lots don't change shape.
const Batch:=preload("batch.gd")
const Gothic:=preload("gothic_fronts.gd")
const Relief:=preload("street_elevations.gd")
const RoofWorks:=preload("roof_works.gd")
const Forge:=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const SLATE:=Gothic.SLATE
const COPPER:=Gothic.COPPER
const LEAD:=Color("646c66")
const SEAMS:=[-.132,.084,-.059,.142,.052,-.107]
const COLLARS:=[.947,.856,1.062,.893,1.017]

# Consecutive party walls share one cut. A pair of narrow workshops
# often abuts a broad, higher packing hall. The same section must drive
# the roofing, the end masonry and every folded chimney apron.
static func section(width:float,rise:float,bays:int,i:int,seed:int,civic:bool,form:int) -> Vector3:
	var pitch_x:=width/bays
	var primary:=(seed>>8)%bays
	var start:=(i-bays*.5)*pitch_x
	var finish:=start+pitch_x
	var height:=rise
	if civic:
		var slot:=(seed>>16)%6
		if i>0: start+=pitch_x*float(SEAMS[(i+slot)%6])
		if i+1<bays: finish+=pitch_x*float(SEAMS[(i+1+slot)%6])
		var ratio:=(finish-start)/pitch_x
		if i==primary:
			height*=1.29 if bays>2 else 1.145
		else:
			height*=float(COLLARS[(i+slot)%5])*lerpf(1.,ratio,.415)
	elif form!=13 and bays>2 and i==primary:
		height*=1.29
	return Vector3(start,finish-start,height)

# Project the weathering return onto both pitches of a broken roof.
# At the hip the lower of the two slate planes is the exposed surface.
static func _level(v:Vector3,size:Vector2,inset:Vector2,rise:float,top:float) -> float:
	var run:=size*.5-Vector2(absf(v.x),absf(v.z))
	var lower:=minf(run.x/inset.x,run.y/inset.y)
	if lower<=1. or top<=rise: return rise*minf(lower,1.)
	var table:=size-2.*inset
	var transverse:=absf(v.x) if table.x<=table.y else absf(v.z)
	var width:=minf(table.x,table.y)+.18
	return rise-.164+(top-rise+.164)*clampf((.5-transverse/width)/.487,0.,1.)

static func stays(b:Batch,p:Vector3,w:float,d:float,form:int,rise:float,top:float,seed:int) -> void:
	var size:=Vector2(w+.44,d+.44)
	var inset:=(size*.42).min(Vector2.ONE*rise*(1.14 if form==9 else .63))
	if form==10: inset=Vector2(.14,size.y*.48)
	var high:=1.6*(9.+float((seed>>9)%6)*1.85)
	if high<=top:return
	for out:Vector3 in [X,-X,Z,-Z]:
		# Intersect the actual cable with both slate pitches.
		var lo:=0.
		var hi:=6.
		for i in 14:
			var r:=(lo+hi)*.5
			if high*(1.-r/6.)>_level(out*r,size,inset,rise,top):lo=r
			else:hi=r
		var foot:=p+out*lo+Y*high*(1.-lo/6.)
		var drop:=_level(out*(lo-.045),size,inset,rise,top)-_level(out*(lo+.045),size,inset,rise,top)
		var n:=(out*drop+Y*.09).normalized()
		var across:=Y.cross(out)
		var frame:=Basis(across,n,across.cross(n))
		var wire:=(Y*high-out*6.).normalized()
		b.part("box",foot,Vector3(.681,.139,.823),LEAD,"iron",frame)
		b.part("box",foot+n*.089,Vector3(.456,.151,.578),Color("302d2a"),"iron",frame)
		b.rod(foot,foot+wire*.414,.143,LEAD,"iron")
		b.rod(foot+wire*.377,foot+wire*.486,.186,Color("896542"),"brass")
		for s:float in BOTH:
			var bolt:=foot+across*s*.271
			b.rod(bolt+n*.06,bolt+n*.138,.048,Color("443c33"),"iron")

static func seal(b:Batch,peak:Vector3,stack:Vector3,w:float,d:float,form:int,rise:float,top:float,
		axis:Vector3,span:float) -> void:
	var size:=Vector2(w+.44,d+.44)
	var inset:=(size*.42).min(Vector2.ONE*rise*(1.14 if form==9 else .63))
	if form==10: inset=Vector2(.14,size.y*.48)
	var x:=axis*(span*.5+.064)
	var z:=axis.cross(Y)*.79
	var points:=[x+z,-x+z,-x-z,x-z]
	for i in 4:
		var start:Vector3=stack+points[i]
		var end:Vector3=stack+points[(i+1)%4]
		var n:=2 if span>2. and i%2==0 else 1
		var a:=start+Y*_level(start-peak,size,inset,rise,top)
		for j in range(1,n+1):
			var c:=start.lerp(end,float(j)/n)
			var v:=c+Y*_level(c-peak,size,inset,rise,top)
			b.beam(a+Y*.071,v+Y*.071,.382,.205,Color("343839"),"iron")
			b.beam(a+Y*.178,v+Y*.178,.201,.11,LEAD,"iron")
			a=v

# A T-section steel glazing bar with a raised cover, clips and bronze
# studs. The two high saddles clear the existing horizontal purlins.
static func _cover_bar()->ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.LEAD
	f.box(Y*3.51,Vector3(.127,7.02,.089))
	f.pivot=COPPER
	f.box(Y*3.51+Z*.064,Vector3(.057,7.02,.091))
	for i in 4:
		var at:=Y*float([.233,1.75,5.25,6.767][i])
		f.pivot=Gothic.LEAD
		f.box(at+Z*.119,Vector3(.211,.121,.104))
		f.pivot=Gothic.BRONZE
		f.rod(at+Z*.173,at+Z*.214,.048,.036,6,false)
	return Relief._seal(f)

static func glazing(b:Batch,eave:Vector3,shoulder:Vector3,depth:float)->void:
	if not b.palette.meshes.has("glass_cap"):
		Gothic._material(b)
		b.palette.meshes.glass_cap=_cover_bar()
	var up:=eave.direction_to(shoulder)
	var along:=up.cross(Y).normalized()
	var frame:=Basis(along,up,along.cross(up))
	var panes:=maxi(1,roundi(depth*1.34))
	var scale:=Vector3(1.,eave.distance_to(shoulder)/7.,1.)
	for i in range(0,panes-1,4):
		var at:=eave+along*(float(i)/panes-.5)*depth
		b.part("glass_cap",at,scale,Color.WHITE,"coped",frame)
	b.part("glass_cap",eave+along*depth*.5,scale,Color.WHITE,"coped",frame)

# Ridge ventilators on the longer halls. The lower skirt buries into
# both pitches. Open louvres sit under a rolled zinc hood with end stays.
static func _monitor(fine:bool) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.LEAD
	f.box(-Y*.373,Vector3(1.645,1.971,6.764))
	f.pivot=Gothic.SHADE
	f.box(Y*.832,Vector3(1.601,1.403,6.711))
	for s:float in BOTH:
		var foot:=X*s*.906
		var eave:=X*s*1.17+Y*1.512
		var peak:=Y*2.135
		f.pivot=SLATE
		Gothic._face(f,eave-Z*3.624,eave+Z*3.624,peak+Z*3.624,peak-Z*3.624,Y)
		f.pivot=Gothic.DARK
		var end:=Z*s*3.434
		Gothic._tri(f,end+eave,end+eave-X*s*2.34,end+peak,Z*s)
		f.box(end+Y*.526,Vector3(1.898,2.03,.159))
		f.pivot=COPPER
		f.box(eave,Vector3(.166,.162,7.257))
		f.box(foot+Y*.182,Vector3(.26,.186,6.954))
		if not fine:continue
		f.rod(end+eave,end+peak,.072,.071,6,false)
		f.rod(end+eave-X*s*2.34,end+peak,.072,.071,6,false)
		_thorn(f,end+peak,false)
		f.pivot=Gothic.LEAD
		for i in 6:
			f.box(foot+Y*(.342+i*.196),Vector3(.198,.091,6.832),Basis(Z,-s*.428))
		f.pivot=Gothic.BRONZE
		for i in range(-2,3):
			f.box(foot+Y*.782+Z*(i*1.651),Vector3(.155,1.451,.077))
	f.pivot=COPPER
	f.box(Y*2.093,Vector3(.207,.163,7.314))
	return Relief._seal(f)

static func monitor(b:Batch,cap:Vector3,x:Vector3,f:Vector3,depth:float,south:float,lod:int) -> void:
	var length:=minf(depth*.486,11.6)
	var base:=cap+f*(depth*.144*south)
	if lod>1:
		b.part("box",base+Y*.39,Vector3(1.81,2.88,length),Color("424746"),"slate",Basis(x,Y,f))
		return
	var name:="ventilating_ridge"+str(lod)
	if not b.palette.meshes.has(name):
		Gothic._material(b)
		b.palette.meshes[name]=_monitor(lod==0)
	b.part(name,base,Vector3(1.,1.,length/7.252),Color.WHITE,"coped",Basis(x,Y,f))

# A glazed lookout above a few corner houses. The dome is made of
# trapezoidal panes on the actual radial bars, with an open crown.
static func _lookout(fine:bool) -> ArrayMesh:
	var f:=Forge.new()
	var iron:=Vector2(81.,0.)
	var glass:=Vector2(82.,0.)
	f.pivot=iron
	f.turned(Vector3.ZERO,[Vector2(3.02,.17),Vector2(3.05,.512),
		Vector2(2.788,.683),Vector2(2.81,.829)],12)
	f.turned(Vector3.ZERO,[Vector2(2.676,3.007),Vector2(2.971,3.135),
		Vector2(2.976,3.291),Vector2(2.757,3.362)],12)
	for i in 12:
		var a:=Basis(Y,i*TAU/12.)*Z
		var c:=Basis(Y,(i+1)*TAU/12.)*Z
		var mid:=(a+c)*.5
		var foot:=a*2.71+Y*.754
		var head:=a*2.71+Y*3.176
		f.pivot=glass
		Gothic._face(f,foot,head,c*2.71+Y*3.176,c*2.71+Y*.754,mid)
		f.pivot=iron
		f.rod(foot,head,.115,.114,6,false)
		if fine:
			f.rod(foot,foot+Y*.267,.177,.123,6,false)
			f.rod(head-Y*.278,head,.137,.206,6,false)
			for t:float in [.335,.665]:
				var bar:=a.lerp(c,t)*2.716
				f.rod(bar+Y*.792,bar+Y*3.109,.035,.036,4,false)
			for h:float in [1.597,2.692]:
				f.rod(a*2.719+Y*h,c*2.719+Y*h,.043,.044,4,false)
		var edge:=a*2.75+Y*3.312
		var centre:=mid*2.75+Y*3.312
		var other:=c*2.75+Y*3.312
		for j in range(1,5):
			var angle:=1.204*j*.25
			var radius:=2.75*cos(angle)
			var height:=Y*(3.312+2.24*sin(angle))
			var next:=a*radius+height
			var far:=c*radius+height
			f.pivot=glass
			Gothic._face(f,edge,other,far,next,mid+Y)
			f.pivot=iron
			f.rod(edge,next,.068,.07,5,false)
			if fine:
				f.rod(centre,mid*radius+height,.036,.036,4,false)
				f.rod(next,far,.034,.034,4,false)
			edge=next
			other=far
			centre=mid*radius+height
		f.rod(edge,edge+Y*(.721 if i%3==0 else .376),.068,.014,5,false)
		if fine:
			f.rod(edge+Y*.231,other+Y*.231,.036,.036,4,false)
	f.turned(Vector3.ZERO,[Vector2(1.121,5.351),Vector2(1.122,5.532),
		Vector2(.53,5.694),Vector2(.144,6.251),Vector2(.076,6.724),Vector2(.012,7.621)],12)
	if fine:
		f.turned(Y*6.44,[Vector2(.071,-.195),Vector2(.172,-.126),Vector2(.213,0.),
			Vector2(.172,.126),Vector2(.052,.209)],10)
	return Relief._seal(f)

static func lookout(b:Batch,p:Vector3,lod:int) -> void:
	if lod>1:
		b.part("shaft",p+Y*1.63,Vector3(5.56,3.263,5.56),Color("494847"),"slate")
		b.part("sphere",p+Y*3.182,Vector3(5.46,4.63,5.46),LEAD,"iron")
		return
	var name:="glazed_lookout"+str(lod)
	if not b.palette.meshes.has(name):b.palette.meshes[name]=_lookout(lod==0)
	b.part(name,p,Vector3.ONE,Color.WHITE,"roof_skin")

static func pitch(w:float,d:float,form:int,style:int,seed:int,rank:int,rise:float) -> float:
	if d<=12. or form==13: return rise
	var step:=float((seed>>18)%6)*.311
	var extra:=.83 if rank>0 or style==3 else 0.
	if form<10:
		return minf(minf(w,d)*.409,4.45+.362*rise+step+extra)
	if form==10: return minf(12.3,d*.413+step)
	var width:=(d if form==12 else w)+.44
	var bays:=maxi(2,roundi(width/float(7+(seed>>11)%5)))
	var bay:=width/bays
	if form==14: return maxf(rise,bay*.492)
	# On a long row the end wall, rather than the block depth, sets
	# the roof angle. The largest bay still has its own higher collar.
	return minf(bay*1.073,bay*.54+step+rise*.243+extra)

static func _thorn(f:Forge,p:Vector3,fine:bool) -> void:
	f.pivot=Gothic.LEAD
	f.rod(p-Y*.101,p+Y*.51,.141,.061,6,false)
	f.rod(p+Y*.49,p+Y*1.46,.062,.012,6,false)
	if fine:
		f.pivot=COPPER
		f.turned(p,[Vector2(.092,.334),Vector2(.156,.421),Vector2(.145,.488),
			Vector2(.077,.554),Vector2(.037,.836),Vector2(.107,.965),Vector2(.053,1.03)],6)
		for s:float in BOTH:
			var leaf:=X*s*.189+Y*.977
			f.rod(p+Y*.664,p+leaf,.033,.052,5,false)
			f.rod(p+leaf,p+leaf+Y*.197-X*.061*s,.058,.009,5,false)

# A lucarne, not a rectangular vent. The side cheeks and slates run
# back into the main pitch, where the folded lead valleys disappear.
static func _lucarne(tier:int) -> ArrayMesh:
	var f:=Forge.new()
	var high:=Y*4.344
	var back:=Z*5.73
	var spring:=Y*2.379
	f.pivot=Gothic.DARK
	Gothic._face(f,-X*1.109,X*1.109,spring+X*1.109,spring-X*1.109,Z)
	Gothic._tri(f,spring-X*1.109,spring+X*1.109,high,Z)
	Gothic._face(f,-X*1.109-back,X*1.109-back,spring+X*1.109-back,spring-X*1.109-back,-Z)
	Gothic._tri(f,spring-X*1.109-back,spring+X*1.109-back,high-back,-Z)
	for s:float in BOTH:
		var foot:=X*s*1.109
		var shoulder:=foot+spring
		f.pivot=Gothic.DARK
		Gothic._face(f,foot,shoulder,shoulder-back,foot-back,X*s)
		f.pivot=SLATE
		Gothic._face(f,shoulder,high,high-back,shoulder-back,Y)
		if tier>=2: continue
		f.pivot=Gothic.ASHLAR
		var lip:=Z*.178
		f.box(foot*.868+spring*.5,Vector3(.222,spring.y,.357))
		Gothic._band(f,shoulder+lip,high+lip,high+lip+Y*.356,shoulder+lip+X*s*.202,.428)
		f.pivot=COPPER
		f.rod(shoulder+lip+X*s*.202,high+lip+Y*.356,.082,.084,6,false)
		f.rod(shoulder+lip,shoulder-back,.067,.064,6,false)
		if tier==0:
			f.pivot=Gothic.TRIM
			f.box(shoulder*.978+lip*.5,Vector3(.44,.164,.498))
			f.rod(foot*.823+lip,shoulder-foot*.177+lip,.057,.057,6,false)
	if tier<2:
		Gothic._lancet(f,Y*.313+Z*.017,.553,2.731,false)
		f.pivot=Gothic.TRIM
		f.box(Y*.178-Z*.187,Vector3(2.394,.203,1.196))
		f.pivot=COPPER
		f.rod(high+Z*.214,high-back,.113,.114,6,false)
		if tier==0:
			f.pivot=Gothic.LEAD
			for j in range(1,4):
				f.box(Y*(.313+j*.468)+Z*.068,Vector3(1.112,.046,.114))
			f.pivot=Gothic.TRIM
			f.ring(Y*3.357+Z*.094,Z,.181,.041,10,5)
			_thorn(f,high+Y*.203,false)
	return Relief._seal(f)

# The roof under the dormer has z = -y * run. Build one flashing
# in a 45 degree plane, then scale its run with the slate pitch and
# the height of this particular window. The apron turns up its cheeks.
static func _soakers()->ArrayMesh:
	var f:=Forge.new()
	var climb:=Y-Z
	for s:float in BOTH:
		var out:=X*s
		var foot:=out*1.109+Z*.047
		var shoulder:=foot+climb*2.379
		var apex:=Z*.047+climb*4.344
		var lap:=out*.235
		f.pivot=Gothic.LEAD
		Gothic._face(f,foot,shoulder,shoulder+lap,foot+lap,Y)
		Gothic._face(f,shoulder,apex,apex+climb*.243,shoulder+lap,Y)
		var hem:=out*.026
		Gothic._face(f,foot+hem,shoulder+hem,shoulder+hem+Z*.212,foot+hem+Z*.212,out)
		f.pivot=Gothic.COPPER
		f.rod(foot+lap,shoulder+lap,.029,.028,5,false)
		f.rod(shoulder+lap,apex+climb*.243,.031,.029,5,false)
		for j in 5:
			var fold:=foot+climb*(j+.57)*.47+Z*.015
			f.rod(fold,fold+lap,.022,.016,5,false)
	return Relief._seal(f)

static func lucarne(b:Batch,p:Vector3,frame:Basis,seed:int,lod:int,scale:=1.,form:=0) -> void:
	var tier:=mini(2,lod)
	var name:="lucarne"+str(tier)
	if not b.palette.meshes.has(name):
		Gothic._material(b)
		b.palette.meshes[name]=_lucarne(tier)
	var rise:=.793+float((seed>>14)%4)*.087
	b.part(name,p+frame.z*.574,Vector3(scale,rise*scale,1.),Color.WHITE,"coped",frame)
	if lod==0 and form in [8,9]:
		if not b.palette.meshes.has("soakers"):b.palette.meshes.soakers=_soakers()
		var run:=rise*scale*(1.14 if form==9 else .63)
		b.part("soakers",p+frame.z*.22,Vector3(scale,rise*scale,run),Color.WHITE,"coped",frame)

static func row(b:Batch,p:Vector3,n:Vector3,length:float,form:int,seed:int,lod:int,projection:=false) -> void:
	if form>=13 or (form in [10,12] and absf(n.x)>.5) or (form==11 and absf(n.z)>.5): return
	var frame:=Basis(Y.cross(n),Y,n)
	var pairs:=(seed>>8)%3!=0 and length>18.
	var count:=clampi(roundi(length/5.2),3,6)
	var spacing:=length/(count+1.)
	for i in count:
		var along:=(i-(count-1)*.5)*spacing
		if pairs and i in [1,count-2]:
			along+=.739 if i==count-2 else -.739
		if count==5 and i==2 and pairs:
			if form in [8,9]:
				# A wider paired dormer sits above the service stair.
				var high:=1.462
				var point:=p+Y*high-n*high*(1.14 if form==9 else .63)
				for side:float in BOTH:
					lucarne(b,point+frame.x*side*1.148,frame,seed,lod,.916,form)
			continue
		if projection and absf(along)<6.04: continue
		var clear:=length*.5-absf(along)>5.8
		lucarne(b,p+frame.x*along,frame,seed,lod,.882,form if clear else 0)

# Rolled lower foot, two raised beads and a genuine bore inside the rim.
# Unwrap the clay all the way through the turn, including the dark return.
static func _fireclay() -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=Vector2(83.,0.)
	f.turned(Vector3.ZERO,[Vector2(.17,0.),Vector2(.199,.031),Vector2(.201,.106),
		Vector2(.191,.133),Vector2(.157,.153),Vector2(.144,.692),Vector2(.168,.707),
		Vector2(.169,.743),Vector2(.144,.761),Vector2(.142,.876),Vector2(.184,.898),
		Vector2(.19,.945),Vector2(.178,.984),Vector2(.153,1.),Vector2(.118,.987),
		Vector2(.109,.937),Vector2(.102,.069)],14)
	for i in f._uv.size():
		f._uv[i]=Vector2(float(i%15)*TAU/14.*.226,f._pos[i].y)
	return Relief._seal(f)

# A shared chimney breast for the adjoining fireplaces. The flues sit
# on one brick plinth with projecting dies and a corbelled stone coping.
static func bank(b:Batch,base:Vector3,ht:float,axis:Vector3,count:int,tint:Color,seed:int,lod:int) -> float:
	var frame:=Basis(axis,Y,axis.cross(Y))
	var span:=count*.664+.276
	var p:=base+Y*ht
	b.part("box",base+Y*(ht*.5),Vector3(span,ht,1.346),tint,"roof_skin" if lod==0 else "brick",frame)
	b.part("box",p,Vector3(span+.418,.243,1.72),Color("786c59"),"stone",frame)
	if lod>=3:return span
	if lod<2:
		b.part("box",p-Y*.281,Vector3(span+.277,.233,1.569),tint,"brick",frame)
		b.part("box",p-Y*.468,Vector3(span+.158,.126,1.507),Color("5c5045"),"stone",frame)
		b.part("box",p+Y*.197,Vector3(span+.083,.178,1.395),Color("514840"),"stone",frame)
		for s:float in BOTH:
			var die:=base+axis*s*(span*.5-.325)
			b.part("box",die+Y*((ht-.5)*.5),Vector3(.483,ht-.5,1.519),tint,"roof_skin" if lod==0 else "brick",frame)
			if lod==0:
				var tie:=p+axis*s*(span*.5-.325)
				b.part("box",tie-Y*.606,Vector3(.59,.162,1.657),Color("746653"),"stone",frame)
				b.part("box",tie-Y*1.141,Vector3(.563,.165,1.612),tint,"brick",frame)
		if lod==0:
			b.part("box",p-Y*.196,Vector3(span+.397,.091,1.686),Color("464342"),"iron",frame)
			b.part("box",p-Y*1.839,Vector3(span+.097,.084,1.587),Color("4a4641"),"iron",frame)
	for i in count:
		var variant:=(seed>>(i*3))%9
		var pot:=p+axis*(i-(count-1)*.5)*.661+Y*.247
		var h:=1.503+float(variant)*.061
		var clay:=Color("935840") if variant>6 else Color("754733")
		if lod==0:
			if not b.palette.meshes.has("fireclay"): b.palette.meshes.fireclay=_fireclay()
			b.part("fireclay",pot,Vector3(1.522,h,1.522),clay,"roof_skin")
		else:
			b.part("shaft",pot+Y*(h*.5),Vector3(.519,h,.519),clay,"brick")
	return span

# Ashlar treads are individual weather-capped blocks. Keep the tips of
# the buttresses and the narrow over-sailing courses in the silhouette.
static func _stairs(f:Forge,steps:int,tier:int) -> void:
	var dx:=4./steps
	var dy:=7.55/steps
	for i in steps:
		var width:=8.-i*2.*dx
		var mid:=Y*(dy*(i+.5)+.072)
		f.pivot=Gothic.DARK
		f.box(mid-Z*.176,Vector3(width,dy+.001,.642))
		if tier>=2: continue
		for s:float in BOTH:
			var shoulder:=Y*(dy*(i+1)+.085)+X*s*(width-dx)*.5
			f.pivot=Gothic.ASHLAR
			f.box(shoulder-Z*.181,Vector3(dx+.178,.219,.892))
			f.pivot=COPPER
			f.box(shoulder+Y*.108-Z*.182,Vector3(dx+.202,.054,.942))
			if tier==0:
				f.pivot=Gothic.TRIM
				f.box(shoulder-Y*.164-Z*.131,Vector3(dx+.063,.093,.744))

# A carved face on the end of a trussed roof; the matching structural
# triangle and its reverse are already part of the street shell.
static func _gable_end(stepped:bool,tier:int) -> ArrayMesh:
	var f:=Forge.new()
	if stepped:
		_stairs(f,7,tier)
		if tier>=2:return Relief._seal(f)
		Gothic._lancet(f,Y*.629+Z*.162,.632,3.298,tier==0)
		f.pivot=Gothic.TRIM
		f.box(Vector3(0.,4.893,.212),Vector3(1.068,1.117,.149))
		f.pivot=Gothic.LEAD
		f.box(Vector3(0.,4.904,.294),Vector3(.859,.903,.062))
		f.pivot=COPPER
		f.box(Vector3(0.,4.905,.355),Vector3(.437,.437,.113),Basis(Z,PI*.25))
	else:
		for s:float in BOTH:
			var toe:=X*3.994*s+Z*.163
			var head:=Y*7.563+Z*.163
			f.pivot=Gothic.ASHLAR
			Gothic._band(f,toe,head,head+Y*.557,toe+X*s*.271,.51)
			f.pivot=COPPER
			f.rod(toe+X*s*.257,head+Y*.546,.094,.094,6,false)
			f.pivot=Gothic.TRIM
			f.box(toe-Z*.16+Y*.105,Vector3(.484,.36,.637))
			if tier==0:
				f.rod(toe,head,.081,.081,6,false)
				for i in range(1,7):
					var start:=toe.lerp(head,i/7.)+X*.256*s-Z*.09
					f.rod(start,start+X*.061*s+Y*.276,.101,.063,6,false)
			Gothic._lancet(f,X*s*.977+Y*.588+Z*.024,.715,3.537,false)
		var eye:=Y*5.307+Z*.041
		f.pivot=Gothic.SHADE
		f.rod(eye-Z*.055,eye+Z*.043,.659,.659,12)
		f.pivot=Gothic.TRIM
		f.ring(eye+Z*.081,Z,.679,.112,12,5)
		if tier==0:
			for i in 3:
				f.ring(eye+Z*.092+Basis(Z,i*TAU/3.)*Y*.299,Z,.228,.061,9,4)
			f.pivot=Gothic.LEAD
			for s:float in BOTH:
				for j in range(1,5):
					f.box(X*s*.977+Y*(.566+j*.514)+Z*.062,Vector3(1.419,.044,.059))
	f.pivot=Gothic.ASHLAR
	f.box(Y*.164-Z*.068,Vector3(8.063,.242,.674))
	f.box(Y*7.718,Vector3(.616,.679,.573))
	f.pivot=Gothic.TRIM
	f.box(Y*8.085,Vector3(.787,.173,.714))
	_thorn(f,Y*8.196,tier==0)
	return Relief._seal(f)

static func gable_end(b:Batch,p:Vector3,n:Vector3,width:float,h:float,stepped:bool,lod:int) -> void:
	if lod>=2 and not stepped: return
	var tier:=mini(lod,2)
	var name:=("crowstep" if stepped else "bargeboard")+str(tier)
	if not b.palette.meshes.has(name):
		Gothic._material(b)
		b.palette.meshes[name]=_gable_end(stepped,tier)
	b.part(name,p,Vector3(width/8.,h/7.55,1.),Color.WHITE,"coped",Basis(Y.cross(n),Y,n))

static func _pinnacle(fine:bool) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.ASHLAR
	f.box(Y*.216,Vector3(.574,.707,.574))
	f.pivot=Gothic.TRIM
	f.box(Y*.612,Vector3(.716,.16,.716))
	f.pivot=COPPER
	f.rod(Y*.686,Y*2.134,.416,.093,8,false)
	if fine:
		f.pivot=Gothic.LEAD
		for i in 4:
			var ray:=Basis(Y,i*PI*.5)*Z
			f.rod(Y*.684+ray*.42,Y*2.116+ray*.09,.052,.029,5,false)
			for j in range(1,4):
				var foot:=Y*(.665+j*.326)+ray*(.437-j*.072)
				f.rod(foot,foot+Y*.205+ray*.053,.065,.034,5,false)
	_thorn(f,Y*2.064,fine)
	return Relief._seal(f)

static func pinnacle(b:Batch,p:Vector3,scale:float,lod:int) -> void:
	if lod>=2: return
	var name:="crocket"+str(lod)
	if not b.palette.meshes.has(name):
		Gothic._material(b)
		b.palette.meshes[name]=_pinnacle(lod==0)
	b.part(name,p,Vector3(1.,scale,1.),Color.WHITE,"coped")

# A square-to-octagon transition and four smaller pinnacles mark the
# civic halls. Share the upper gallery with projecting corner towers.
static func hall(b:Batch,p:Vector3,r:float,rise:float,lod:int) -> void:
	var tier:=mini(lod,2)
	var name:="lantern_hall"+str(tier)
	if not b.palette.meshes.has(name):
		Gothic._material(b)
		b.palette.meshes[name]=Gothic._spire(tier)
	var span:=r/2.207
	b.part(name,p,Vector3(span,(rise+3.76)/16.91,span),Color.WHITE,"coped",Basis(Y,PI*.25))
	if lod>=2: return
	b.box(p+Y*.562,Vector3(r*2.11,.334,r*2.11),LEAD,"iron")
	for sx:float in BOTH:
		for sz:float in BOTH:
			var post:=p+Vector3(sx,0.,sz)*r*.934
			b.box(post+Y*.718,Vector3(.959,1.421,.959),Color("71695d"),"stone")
			pinnacle(b,post+Y*1.398,1.406,lod)

# Close the old flat table with a recessed upper saddle. Use the same
# slate shell as street roofs, but turn the ridge along the longer axis.
static func crown(b:Batch,base:Vector3,span:float,depth:float,roof:Color,seed:int,lod:int,
		south:float,terrace:bool,step:=Vector2.ZERO) -> float:
	var width:=minf(span,depth)
	if width<3.35: return 0.
	var axis:=X if depth<span else Z
	var length:=maxf(span,depth)
	var yaw:=PI*.5 if depth<span else 0.
	var highest:=minf(width*(.328+.051*((seed>>6)%4)),6.12)
	if step.y>0.:highest=maxf(highest,step.y+2.51)
	var height:=highest
	var top:=base+Y*height
	if step.y>0.:
		_saddles(b,base,axis,length,width,height,step,roof,seed,lod)
	else:
		b.box(base+Y*(height*.5-.082),Vector3(width+.18,height+.164,length+.19),Color(roof,11./16.),"facade",yaw)
		b.box(top,Vector3(.317,.224,length+.412),LEAD,"iron",yaw)
	if lod<2:
		var across:=Y.cross(axis)
		for s:float in BOTH:
			height=highest-(step.y if s>0. else 0.)
			var verge:=base+axis*s*(length*.5+.139)
			var tip:=verge+Y*height
			for flank:float in BOTH:
				b.beam(verge+across*flank*(width*.5+.038),tip,.222,.228,LEAD,"iron")
			if height>2.63 and (s<0. or (seed>>7)%3):
				pinnacle(b,tip-axis*s*.152,.803+.094*((seed>>4)%5),lod)
			if lod==0:
				var lip:=base+across*s*(width*.5+.156)
				b.box(lip,Vector3(.207,.229,length+.547),LEAD,"iron",yaw)
				if terrace and s==south and length>7. and width>4.:
					# A narrow accessible gutter between the slate breaks.
					# The cast guard stands on its outside folded edge.
					var deck:=lip+across*s*.288-Y*.065
					b.box(deck,Vector3(.953,.198,length+.637),Color("465050"),"iron",yaw)
					var rim:=deck+across*s*.432
					b.box(rim,Vector3(.223,.341,length+.712),LEAD,"iron",yaw)
					RoofWorks.crest(b,rim+Y*.141,axis,length-.623,seed)
					for flank:float in BOTH:
						var end:=rim+axis*flank*(length*.5-.203)
						b.box(end+Y*.207,Vector3(.474,.491,.474),Color("6d6357"),"stone")
						pinnacle(b,end+Y*.352,.516,lod)
				if height<2.34: continue
				var vent:=verge+Y*height*.345
				b.rod(vent-axis*.159,vent+axis*.159,.711,Color("746957"),"stone")
				b.rod(vent-axis*.179,vent+axis*.179,.539,Color("292622"),"iron")
				var frame:=Basis(across,Y,axis)
				for j in range(-2,3):
					var blade:=vent+Y*(j*.164)+axis*s*.224
					b.part("box",blade,Vector3(.993-.061*j*j,.071,.146),LEAD,"iron",frame*Basis(X,s*.484))
		if lod==0 and step.y==0. and (seed>>13)%4!=1:
			RoofWorks.crest(b,top+Y*.087,axis,length-.351,seed)
	return highest

# Break the upper ridge at the party wall. The narrower slate faces are
# cut into one another. A stepped lead skirt follows each of the two rakes.
static func _saddles(b:Batch,base:Vector3,axis:Vector3,length:float,width:float,
		rise:float,step:Vector2,roof:Color,seed:int,lod:int)->void:
	var across:=Y.cross(axis)
	var frame:=Basis(across,Y,axis)
	var foot:=base+axis*step.x
	var half:=(width+.18)*.5
	for s:float in BOTH:
		var height:=rise-(step.y if s>0. else 0.)
		var run:=length*.5-s*step.x
		var centre:=foot+axis*(run*.5*s)
		var tip:=foot+Y*height
		var y:=centre+Y*height
		var tint:=roof if s<0. else roof.lerp(Color("444b47"),.195)
		b.part("box",centre+axis*(s*.044)+Y*(height*.5-.082),Vector3(width+.18,height+.164,run+.102),Color(tint,11./16.),"facade",frame)
		b.part("box",y+axis*(s*.083),Vector3(.315,.231,run+.229),LEAD,"iron",frame)
		if lod>1:continue
		if lod==0:
			RoofWorks.crest(b,y+Y*.103,axis,run-1.183,seed+(1 if s>0. else 2))
		for side:float in BOTH:
			var out:=side*across
			var toe:=foot+out*half-Y*.164
			var apex:=tip+out*half*.026
			var cover:=axis*(s*.126)
			b.beam(toe+cover,apex+cover,.371,.243,Color("515453"),"iron")
			if lod>0: continue
			var up:=toe.direction_to(apex)
			var normal:=up.cross(axis*side)
			var slope:=Basis(-axis*side,up,normal)
			var count:=maxi(1,roundi(run/6.07))
			for j in count:
				var along:=run*(j+.52)/count
				# The centre bays are reserved for lanterns and flues.
				if j==1 or j==count-1:continue
				var seat:=toe.lerp(apex,.424+.103*((seed>>j)%3))+axis*(s*along)
				# One daylight frame stands on a folded zinc curb. Its
				# underside is buried in the slates, even on a shallow rake.
				if not b.palette.meshes.has("garret_light"):
					b.palette.meshes.garret_light=_roof_light()
				b.part("garret_light",seat,Vector3.ONE,Color.WHITE,"coped",slope)
			for k in range(1,5):
				var strap:=toe.lerp(apex,k*.195)+cover
				b.part("box",strap+normal*.082,Vector3(.476,.109,.141),COPING_STRAP,"iron",slope)
	if lod<2:
		pinnacle(b,foot+Y*rise,.86,lod)
		b.part("box",foot+Y*(rise-step.y*.5),Vector3(.478,step.y+.247,.512),LEAD,"iron",frame)

const COPING_STRAP:=Color("726b5d")

static func _roof_light()->ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.LEAD
	f.box(Z*.012,Vector3(2.285,1.943,.16))
	f.pivot=Gothic.SHADE
	f.box(Z*.089,Vector3(2.122,1.723,.116))
	for s:float in BOTH:
		f.pivot=Gothic.COPPER
		f.box(Y*s*.864+Z*.173,Vector3(2.187,.106,.131))
		f.box(X*s*1.032+Z*.169,Vector3(.099,1.715,.128))
		f.pivot=Gothic.LEAD
		f.box(X*s*.508+Z*.172,Vector3(.037,1.685,.066))
		f.box(Y*s*.268+Z*.168,Vector3(2.018,.042,.062))
	f.pivot=Gothic.BRONZE
	f.box(Z*.191,Vector3(.089,1.777,.096))
	f.box(Y*.945+Z*.197,Vector3(2.283,.086,.23))
	f.rod(-X*1.126-Y*.936+Z*.106,X*1.126-Y*.936+Z*.106,.044,.044,6,false)
	return Relief._seal(f)
