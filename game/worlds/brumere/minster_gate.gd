extends "road_iron.gd"
## One full-size gate leaf in its own hinge coordinates. The caster and
## latch sit on the meeting stile. Both faces can be approached on foot.
const SPAN:=4.94
const HINGE:=4.99
const ANGLE:=.54
const BARS:=24
const STEP:=(SPAN-.16)/BARS

func _crest_height(x:float)->float:
	var t:=x/SPAN
	return 2.642+.883*(1.-t)*(1.-t)+.238*pow(t,5.)

# Split leaves grow from the curl rather than a flat cutout. Fold the
# two faces back from a common ridge and return the fine edge to the stem.
func _frond(root:Vector3,d:Vector3,turn:float,face:float)->void:
	var cross_axis:=Z.cross(d.normalized())*turn
	var tip:=root+d+Z*face*.048
	for s:float in BOTH:
		var last:=root
		var edge:=root+cross_axis*s*.004
		for j in range(1,8):
			var t:=j/7.
			var p:=root.lerp(tip,t)+sin(t*PI)*(cross_axis*.056+Z*face*.037)
			var width:=.003+.043*pow(maxf(0.,sin(PI*t)),.62)*(.95 if j%2 else .74)
			var outside:=p+cross_axis*s*width-Z*face*width*.64
			var n:=(Z*face+cross_axis*s*.64).normalized()
			var a:=_pos.size()
			for q:Vector3 in [last,edge,outside,p]:
				_v(q,n,Vector2(q.x,q.y),Vector2.ONE*1000.)
			if (edge-last).cross(p-last).dot(n)<0.:
				_idx.append_array([a,a+1,a+2,a,a+2,a+3])
			else:_idx.append_array([a,a+2,a+1,a,a+3,a+2])
			last=p
			edge=outside

func _vine(p:Vector3,s:float,t:float)->void:
	var path:=PackedVector3Array()
	var steps:=21 if tier==0 else 10
	for j in steps+1:
		var f:=float(j)/steps
		var a:=f*7.34
		var r:=.332*pow(1.-f,1.45)+.022
		path.append(p+Vector3((.354-r*cos(a))*s,r*1.414*sin(a)*t,.038))
	paint(LEAF)
	_roll(path,.017,.022)
	if tier:return
	var centre:=path[-1]
	paint(ARRIS)
	rod(centre-Z*.027,centre+Z*.029,.03,.019,7)
	for face:float in BOTH:
		for j in [2,3,4]:
			var d:=(path[j+1]-path[j]).normalized()
			_frond(path[j]+Z*face*.015,d*(.364-j*.037),-s*t,face)

func _leaf()->void:
	paint(BRACE)
	for h:float in [.153,.706,1.026]:
		box(Vector3(SPAN*.5,h,0.),Vector3(SPAN,.078,.107))
	for dz:float in [0.,-.252]:
		var path:=PackedVector3Array()
		for j in BARS+1:
			var x:=.08+j*STEP
			path.append(Vector3(x,_crest_height(x)+dz,0.))
		_roll(path,.04,.051)
	for j in BARS+1:
		var x:=.08+j*STEP
		var h:=_crest_height(x)
		var thick:=j%6==0
		var size:=.107 if thick else .036
		paint(BRACE)
		box(Vector3(x,(h+.18)*.5,0),Vector3(size,h-.032,size+.013),Basis(Y,.096*sin(j*12.7)))
		if thick:
			paint(CLIP)
			for y:float in [.25,1.125,h-.37,h+.027]:
				box(Vector3(x,y,0),Vector3(.155,.074,.16))
		paint(ARRIS)
		var head:=Vector3(x,h+.019,0.)
		turned(head,[Vector2(.039,0.),Vector2(.029,.084),Vector2(.067,.155),Vector2(.043,.198),Vector2(.003,.361 if thick else .288)],7 if not tier else 4)
		if tier==0:
			paint(BEAD)
			for y:float in [.153,1.026,h-.254]:
				var stud:=Vector3(x,y,0.)
				rod(stud-Z*.069,stud+Z*.069,.019,.022,6)
		if j==BARS:break
		paint(SCALE)
		var q:=Vector3(x+STEP*.5,.867,0)
		ring(q,Z,.105,.0145,14 if tier==0 else 8,4)
		ring(Vector3(q.x,_crest_height(q.x)-.126,0.),Z,.082,.014,12 if tier==0 else 8,4)
		if j%6==0 and tier==0:
			for k in 4:
				ring(q+X.rotated(Z,k*PI*.5)*.047,Z,.043,.008,8,4)
		if j%6==3:
			var y:=(_crest_height(x)-.234+1.068)*.5
			paint(CLIP)
			box(Vector3(x,y,.025),Vector3(.078,.099,.121))
			for end:float in [1.057,h-.298]:
				var stem:=Vector3(x,end,0.)
				var dir:=signf(y-end)
				rod(stem,stem+Y*dir*.286,.047,.026,8)
				if tier==0:
					for dx:float in BOTH:
						_frond(stem+Y*dir*.087,Vector3(dx*.186,.261*dir,.023),dir*dx,1.)
			for s:float in BOTH:
				for t:float in BOTH:
					_vine(Vector3(x,y,.0),s,t)
					if tier==0:
						paint(CLIP)
						var foot:=Vector3(x,.432,.013)
						var line:=PackedVector3Array()
						for i in 16:
							var a:=i*.399
							line.append(foot+Vector3(s*.262*(1.-cos(a)),t*.207*sin(a),.031))
						_roll(line,.014,.012,true)
	# Forged pintles with alternating straps and a through bolt.
	paint(ARRIS)
	for h:float in [.323,1.24,2.93]:
		var p:=Y*h
		box(p+X*.22,Vector3(.46,.098,.146))
		rod(p-Y*.179,p+Y*.179,.089,.089,10)
		for signum:float in BOTH:
			var knuckle:=p+Y*signum*.111
			rod(knuckle-Y*.042,knuckle+Y*.042,.108,.108,10)
	paint(BRACE)
	var lock:=Vector3(SPAN-.16,1.246,0)
	bevel(lock,Vector3(.253,.494,.157),Basis.IDENTITY,.022)
	for side:float in BOTH:
		paint(BRAZE)
		var at_lock:=lock+Z*side*.086
		bevel(at_lock,Vector3(.213,.416,.028),Basis.IDENTITY,.005)
		var centre:=at_lock+Y*.067
		rod(centre,centre+Z*side*.124,.047,.029,10)
		var lever:=centre+Z*side*.124
		turned(lever,[Vector2(.026,.0),Vector2(.03,.039),Vector2(.022,.056),Vector2(.021,.077),
			Vector2(.033,.132),Vector2(.035,.181),Vector2(.031,.19),Vector2(.035,.198),Vector2(.014,.21)],14,Basis(Z,PI*.5))
		ring(centre+Z*side*.019,Z,.046,.01,16,5)
		for dx:float in BOTH:
			for dy:float in BOTH:
				var nut:=at_lock+X*dx*.079+Y*dy*.178
				rod(nut,nut+Z*side*.03,.014,.01,6)
		paint(BRACE)
		var keyhole:=at_lock-Y*.077
		rod(keyhole,keyhole+Z*side*.018,.021,.021,10)
		box(keyhole-Y*.023,Vector3(.019,.052,.035))
	paint(ARRIS)
	var caster:=Vector3(SPAN-.27,.088,0)
	rod(caster-Z*.043,caster+Z*.043,.088,.088,14)
	paint(BRAZE)
	rod(caster-Z*.057,caster+Z*.057,.038,.038,10)

static func install(b:Batch,level:int,s:float)->void:
	var key:="close_wicket"+str(level)
	if not b.palette.has("great_iron"):
		b.palette.great_iron=b.palette.road_iron.duplicate()
		b.palette.great_iron.set_shader_parameter("gate",true)
	if not b.palette.meshes.has(key):
		var smith:=new()
		smith.tier=level
		smith._leaf()
		b.palette.meshes[key]=smith.mesh()
	var axis:=Vector3(-s*ANGLE,0.,sqrt(1.-ANGLE*ANGLE))
	var facing:=Basis(axis,Y,axis.cross(Y))
	var heel:=Vector3(s*HINGE,.12,-31.278)
	b.part(key,heel,Vector3.ONE,Color.WHITE,"great_iron",facing)
	var centre:=heel+axis*(SPAN*.5)
	b.solid_basis(centre+Y*1.411,Vector3(SPAN,2.822,.164),facing)
	if not level:
		b.footprint(centre,SPAN+.23,.64,.51,.1,atan2(-axis.z,axis.x),Vector2(SPAN,.09))
		b.footprint(heel+axis*(SPAN-.27),.36,.249,.89,.41,atan2(-axis.z,axis.x),Vector2(.096,.086))
	for y:float in [.323,1.24,2.93]:
		var q:=heel+Y*y
		b.part("formed",q+X*s*.13,Vector3(.284,.129,.104),Color("433c34"),"iron")
		b.part("formed",q+X*s*.141,Vector3(.065,.321,.226),Color("504943"),"iron")
		for a:float in BOTH:
			var h:=q+Y*.111*a+X*s*.099
			b.rod(h,h+X*s*.06,.034,Color("80633d"),"brass")
