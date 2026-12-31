extends RefCounted
## The stonework shares one batch with the bridge. The original structural
## envelope is also the collision shape, independent of wear and detail.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# The centre of the wider opening needs more stones than the side spans.
# Keep an odd count and give the keystone a raised, slightly wider face.
static func arch(k,z:float,r:float)->void:
	var count:=2*roundi(r*1.71)+1
	var crown:float=k.rise(z)-1.38-k.SPRING
	# Even adjacent joints shifted in opposite directions must subtend
	# no more than the angle of the original 23-chord collision shell.
	var allowance:=.49*(count/23.-1.)
	var a:=Vector3(0,k.SPRING,z-r)
	var outer:=a-Z*.55
	var w:Vector3=X*k.EDGE
	for i in count:
		var key:=i==count/2
		var phase:=z*5.139+i*9.587
		var angle:=PI*(i+1.)/count
		if i<count-1:
			var slide:=.068*sin(phase*4.91)+.043*cos(phase)
			if key:slide+=.068
			elif i+1==count/2:slide-=.068
			angle+=PI*clampf(slide,-allowance,allowance)/count
		var b:=Vector3(0,k.SPRING+crown*sin(angle),z-r*cos(angle))
		var rim:=b+Vector3(0,.55*sin(angle),-.55*cos(angle))
		_vault(k,a,b,outer,rim,w,phase,key)
		for side:float in [-1.,1.]:
			var offset:=w*side
			var p:=Vector3(0,k.rise(a.z)-.275,a.z)+offset-X*side*.01
			var q:=Vector3(0,k.rise(b.z)-.275,b.z)+offset-X*side*.01
			if side<0.:k._face(a+offset,b+offset,q,p,k.MASONRY)
			else:k._face(b+offset,a+offset,p,q,k.MASONRY)
			var stamp:=phase+side*1.83
			var start:=a.lerp(b,.006/a.distance_to(b))
			var end:=b.lerp(a,.006/a.distance_to(b))
			var back_l:=outer.lerp(rim,.006/outer.distance_to(rim))
			var back_r:=rim.lerp(outer,.006/outer.distance_to(rim))
			var points:=PackedVector3Array([start,end,back_r,back_l])
			var depth:float=(.151 if key else .087)+.009*sin(stamp)+.005*cos(stamp*19.3)
			_block(k,points,stamp,offset,X*side,depth,k.MARBLE if i%2==1 else k.VOUSSOIR)
		a=b
		outer=rim

# Turn the radial joints into the vault. Only the lime bedding retreats
# into the masonry. All cut faces lie on or above the navigation envelope.
static func _vault(k,a:Vector3,b:Vector3,outer:Vector3,rim:Vector3,w:Vector3,phase:float,key:bool)->void:
	var head_a:=a+(outer-a)*.066
	var head_b:=b+(rim-b)*.066
	k._face(head_a-w,head_a+w,head_b+w,head_b-w,k.MASONRY)
	k._face(a-w,head_a-w,head_b-w,b-w,k.TRIM)
	k._face(b+w,head_b+w,head_a+w,a+w,k.TRIM)
	var start:=-w.x
	# Stagger the seven courses across the span. The two outer returns
	# are short, the central stones bed beyond the neighbouring joints.
	var stops:=[-5.32,-3.24,-1.18,1.18,3.24,5.32,w.x]
	var joint:=.006/a.distance_to(b)
	for i in stops.size():
		var seed:=phase+i*2.543
		var end:float=stops[i]
		if i<6:end+=.23*sin(seed*.83)+.089*cos(seed*3.5)
		var d:=.011+absf(sin(seed*7.5))*.009
		var l:=X*(start+.004)
		var r:=X*(end-.004)
		var s:=a.lerp(b,joint)
		var t:=b.lerp(a,joint)
		var u:=head_a.lerp(head_b,joint*.3)
		var v:=head_b.lerp(head_a,joint*.3)
		var back:=PackedVector3Array([u+X*start,u+X*end,v+X*end,v+X*start])
		var front:=PackedVector3Array([s+l+X*d,s+r-X*d,t+r-X*d,t+l+X*d])
		for j in 4:
			var run:=.074+.15*absf(sin(seed*3.51+j*1.871))
			front[j]=front[j].lerp(back[j],run)
		var finish:int=k.MARBLE if key or i%3==0 else k.VOUSSOIR
		k._face(front[0],front[1],front[2],front[3],finish)
		for j in 4:
			var next:=(j+1)%4
			k._face(front[j],back[j],back[next],front[next],k.TRIM)
		start=end

# A rebate cuts the front face back from the mortar joint. The shoulder
# takes isolated chips; the rear edge stays seated against the spandrel.
static func _block(k,p:PackedVector3Array,seed:float,offset:Vector3,out:Vector3,depth:float,finish:int)->void:
	if out.x>0.:
		p=PackedVector3Array([p[1],p[0],p[3],p[2]])
	var cheek:=PackedVector3Array()
	var face:=PackedVector3Array()
	for i in 4:
		var angle:=seed+2.453*i
		var cut:=.015+.008*sin(angle)+.021*maxf(.0,cos(angle*2.19)*3.-2.)
		var x:=(p[(i+1)%4]-p[i]).normalized()
		var y:=(p[(i+3)%4]-p[i]).normalized()
		face.append(offset+p[i]+out*(depth+.004*cos(angle))+(x+y)*cut)
		cheek.append(offset+p[i]+out*(depth-cut*.83))
	k._face(face[0],face[1],face[2],face[3],finish,false,true)
	for i in 4:
		var j:=(i+1)%4
		var back:=offset-out*.015
		var loss:=sin(seed*9.319+i*2.81)
		if loss>.24:
			var t:=.39+.19*cos(seed+i*5.)
			var u:=cheek[i].lerp(cheek[j],t)-out*(.014+.019*loss)
			var v:=face[i].lerp(face[j],t)
			var w:=back+p[i].lerp(p[j],t)
			k._face(face[i],cheek[i],u,v,finish)
			k._face(v,u,cheek[j],face[j],finish)
			k._face(cheek[i],back+p[i],w,u,k.TRIM)
			k._face(u,w,back+p[j],cheek[j],k.TRIM)
		else:
			k._face(face[i],cheek[i],cheek[j],face[j],finish)
			k._face(cheek[i],back+p[i],back+p[j],cheek[j],k.TRIM)

# Chamfered square shafts. The base spreads the load over the low curb;
# both shoulders remain buried in the through joints of the handrail.
const POST := [
	Vector3(-.013,.262,.042),Vector3(.061,.262,.033),Vector3(.089,.241,.037),
	Vector3(.332,.241,.034),Vector3(.385,.261,.038),Vector3(.423,.261,.044),
	Vector3(.46,.218,.037),Vector3(.488,.189,.032),Vector3(.565,.179,.031),
	Vector3(1.081,.178,.031),Vector3(1.142,.192,.033),Vector3(1.191,.241,.039),
	Vector3(1.209,.247,.041),Vector3(1.23,.243,.033),Vector3(1.252,.211,.028),
	Vector3(1.267,.215,.027),Vector3(1.288,.23,.033),Vector3(1.319,.222,.029),
	Vector3(1.339,.204,.028),Vector3(1.358,.164,.024)]
const SPINDLE := [
	Vector3(.421,.098,.022),Vector3(.516,.098,.025),Vector3(.578,.063,.024),
	Vector3(.694,.059,.022),Vector3(.802,.076,.027),Vector3(.874,.099,.028),
	Vector3(.968,.099,.026)]

# Open sepals sit in the valleys between the six lobes of the inner bud.
# The projecting edge folds back into the stone instead of ending in air.
const CUP:=[Vector3(.064,.073,.052),Vector3(.107,.157,.097),Vector3(.161,.198,.109),
	Vector3(.232,.162,.102),Vector3(.209,.091,.076)]
static func calyx(k,at:Vector3)->void:
	for i in 6:
		var a:=(TAU*i+PI-.57-.38*cos(at.x+at.z))/6.
		var outward:=Vector3(cos(a),0,sin(a))
		var side:=outward.cross(Y)
		var phase:=at.x+at.z*1.342+i*3.139
		var prev:=PackedVector3Array()
		for j in CUP.size():
			var section:Vector3=CUP[j]
			var c:=at+Y*section.x
			var mid:=c+outward*section.y+Y*(.009*sin(phase+j*.29))
			# Turn the free edge into the bud. The two intermediate
			# arrises catch light without leaving a triangular open flank.
			var edge:=c+outward*section.z-Y*(.044 if j>=3 else .004)
			var width:float=[.027,.069,.081,.051,.035][j]
			var row:=PackedVector3Array()
			for u:float in [-1.,-.28,.28,1.]:
				row.append(mid.lerp(edge,pow(absf(u),1.85))+side*(u*width))
			if j>0:
				for n in 3:
					k._face(prev[n],row[n],row[n+1],prev[n+1],k.TRIM if j==4 else k.MARBLE)
			prev=row

static func _lip(a:Vector3,b:Vector3,side:Vector3,seed:float,step:int)->Vector3:
	var v:=a.lerp(b,.47+.21*cos(seed*1.3))
	if step<=10 or step==POST.size()-1:return v
	var loss:=maxf(.0,.93*sin(seed*2.75+step*.81))*.009
	return v-side*(loss+.003*sin(seed+step))-Y*(loss*.54+.002*cos(seed+step))

static func post(k,at:Vector3,small:=false)->void:
	var first: int = k._v.size()
	var prev:=PackedVector3Array()
	var seed:=at.x*2.363+at.z*9.179
	var levels:=SPINDLE if small else POST
	var row_id:=0
	for s:Vector3 in levels:
		var rad:=s.y*(1.+.021*sin(seed))
		var bend:=.003*sin(seed+s.x*4.79)
		var c:=at+Vector3(bend,s.x,.003*cos(seed+s.x*3.27))
		var row:=PackedVector3Array()
		for axis in 4:
			var tangent:=Vector3(cos(PI*.5*axis),0,sin(PI*.5*axis))
			var across:=tangent.cross(Y)
			var grain:=seed+row_id*8.07+axis*4.29
			var corner:=s.z*(1.+.16*sin(grain))
			var chip:=maxf(.0,sin(grain*3.627)*5.-4.)*s.z*.59
			var side:=c+tangent*rad
			row.append(side-across*(rad-corner-chip))
			row.append(side+across*(rad-corner))
		if not prev.is_empty():
			var color:int=k.MARBLE if small or row_id in [7,8,9,10] or row_id>=15 else k.TRIM
			for j in 8:
				var n:=(j+1)%8
				if not small and row_id>10 and j%2==0:
					var outward:=Y.cross(row[n]-row[j]).normalized()
					var before:=_lip(prev[j],prev[n],outward,seed+j*7.17,row_id-1)
					var next:=_lip(row[j],row[n],outward,seed+j*7.17,row_id)
					k._face(prev[j],row[j],next,before,color)
					k._face(before,next,row[n],prev[n],color)
					continue
				k._face(prev[j],row[j],row[n],prev[n],color)
		prev=row
		row_id+=1
	if small and k._profiles:
		k._profiles.sweep(k._indices,first,SPINDLE.size()-1,8,2,3,true)
	if not small:
		k._face(prev[0],prev[7],prev[6],prev[1],k.MARBLE)
		k._face(prev[1],prev[6],prev[5],prev[2],k.MARBLE)
		k._face(prev[2],prev[5],prev[4],prev[3],k.MARBLE)

# Cross sections in transverse metres. The handrail has a rounded drip
# shoulder, the curb keeps its straight bearing under the stone spindles.
const GRIP := [
	Vector2(-.107,.914),Vector2(.107,.914),Vector2(.128,.931),Vector2(.128,.99),
	Vector2(.158,1.014),Vector2(.16,1.098),Vector2(.134,1.134),Vector2(.079,1.161),
	Vector2(0,1.174),Vector2(-.079,1.161),Vector2(-.134,1.134),Vector2(-.16,1.098),
	Vector2(-.158,1.014),Vector2(-.128,.99),Vector2(-.128,.931)]
const KERB := [
	Vector2(-.244,-.028),Vector2(.244,-.028),Vector2(.244,.069),Vector2(.218,.097),
	Vector2(.218,.289),Vector2(.177,.326),Vector2(.187,.349),Vector2(.187,.442),
	Vector2(.159,.466),Vector2(-.159,.466),Vector2(-.187,.442),Vector2(-.187,.349),
	Vector2(-.177,.326),Vector2(-.218,.289),Vector2(-.218,.097),Vector2(-.244,.069)]

static func _length(k,centre:Vector3,grade:float,grip:bool)->void:
	var first: int = k._v.size()
	var cross_section:=GRIP if grip else KERB
	var seed:=centre.z*1.376+centre.x*3.73
	var count:=6 if grip else 4
	var prev:=PackedVector3Array()
	for i in count+1:
		var s:=i/float(count)
		var z:=(s-.5)*3.70
		var slip:=.004*sin(seed*.87+s*12.7)
		var camber:=-.011*sin(PI*s)+.004*cos(seed*12.+s*19.)
		var at:=centre+Vector3(slip,z*grade+camber,z)
		var row:=PackedVector3Array()
		for j in cross_section.size():
			var f:Vector2=cross_section[j]
			var defect:=sin(seed*9.37+i*3.22+j*4.173)
			var chip:=maxf(.0,defect*9.-8.)*.014
			var shoulder:=absf(f.x)>.096 and f.y>.32
			var reach:=f.x*(1.+.016*sin(seed+s*11.))
			if shoulder:reach-=signf(f.x)*chip
			row.append(at+Vector3(reach,f.y+defect*.002-.41*chip,0.))
		if i>0:
			for j in row.size():
				if not grip and j==0:continue
				var n:=(j+1)%row.size()
				var pale:bool=(j>=3 and j<=12) if grip else (j>=5 and j<=11)
				k._face(prev[j],prev[n],row[n],row[j],k.MARBLE if pale else k.TRIM)
				if grip and j>=4 and j<=11:
					# Interpolate across the rounded top, keeping the step
					# under the handrail a sharp material boundary.
					var along:=row[j]-prev[j]
					var left:=(prev[n]-prev[j-1]).cross(along).normalized()
					var right:=(row[n+1]-row[j]).cross(along).normalized()
					k._n[-4]=left
					k._n[-3]=right
					k._n[-2]=right
					k._n[-1]=left
		prev=row
	if k._profiles:
		k._profiles.sweep(k._indices,first,count,cross_section.size() if grip else cross_section.size()-1,2,count)

# An open, four-lobed stone eye fits between the two middle spindles.
# The light through its centre comes from the real opening and both
# lateral faces have a narrow bevel returning into the opening.
static func _eye(k,centre:Vector3,grade:float)->void:
	var first: int = k._v.size()
	var prev:=PackedVector3Array()
	for i in 17:
		var t:=TAU*(i%16)/16.
		var bulge:=1.-.215*pow(sin(t*2.),2.)
		var outer:=Vector2(.433*cos(t),.265*sin(t))*bulge
		var inner:=Vector2(.313*cos(t),.152*sin(t))*bulge
		var row:=PackedVector3Array()
		for pair:Vector2 in [Vector2(.0,-.067),Vector2(.0,.067),Vector2(.175,.086),
				Vector2(.86,.086),Vector2(1.,.062),Vector2(1.,-.062),Vector2(.86,-.086),Vector2(.175,-.086)]:
			var p:=outer.lerp(inner,pair.x)
			row.append(centre+Vector3(pair.y,.696+p.y+grade*p.x,p.x))
		if i:
			for j in 8:
				var n:=(j+1)%8
				k._face(prev[j],prev[n],row[n],row[j],k.MARBLE)
		prev=row
	if k._profiles: k._profiles.sweep(k._indices,first,16,8,1,2)

static func rail(k,centre:Vector3,pitch:float)->void:
	var grade:=-tan(pitch)
	_length(k,centre,grade,false)
	_length(k,centre,grade,true)
	for z:float in [-1.23,-.48,.48,1.23]:
		post(k,centre+Vector3(0,z*grade,z),true)
	_eye(k,centre,grade)
