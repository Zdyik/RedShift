extends SceneTree
## Build the three bedrock spurs and their walkable stonework offline.
## All locations in the survey are measured from the central court.
const Sites=preload("res://worlds/jing/peak_sites.gd")
const Rock=preload("res://worlds/jing/outcrop_mesh.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const GREY:=Color("87867d")
const PALE:=Color("bcb6a0")
const BLACK:=Color("42484a")
const PATINA:=Color("48746b")
const BRASS:=Color("cd9c53")
const TIMBER:=Color("834332")
const OAK_DARK:=Color("503327")
const CLOTH:=[Color("a54425"),Color("36715d"),Color("284171")]
enum { SLATE, GILT, OAK, SILK, LAMP, PAVING, BED, MASON, SWORD, HILT, CUT, DECK, HEMP, LEAF, PANEL }
var f:Forge
var nearby:Forge
var tools:=RandomNumberGenerator.new()
var shoots:=PackedVector4Array()
var cliff:Rock
var caps:=PackedInt32Array()
var hull:PackedVector3Array
var rng:=RandomNumberGenerator.new()
var index:int
var trees:Array[Transform3D]
var scapes:Array
var planting:Array[Transform3D]
var lamps:Array[Vector3]
var falls:Array[Vector3]
var core:Vector3
var floor_y:float

func _initialize()->void:
	var failed:=0
	for i in 3:
		if not OS.get_cmdline_user_args().is_empty() and str(i) not in OS.get_cmdline_user_args():continue
		index=i
		f=Forge.new()
		nearby=Forge.new()
		tools.seed=572167+i*373
		shoots=PackedVector4Array()
		cliff=Rock.new()
		floor_y=-Sites.THRONES[i].y-154.
		rng.seed=90776+i*461
		caps=PackedInt32Array()
		hull=PackedVector3Array()
		trees=[]
		scapes=[]
		planting=[]
		lamps=[]
		falls=[]
		_range()
		_terrace(O,40.,true)
		_terrace(Vector3(0,-15,116),18.,false)
		_pass()
		_compound()
		_foothills()
		_dress()
		_spur_forest()
		cliff.break_faces()
		cliff.indices.append_array(caps)
		var mesh:=cliff.mesh(null)
		for v in cliff.far:hull.append(cliff.vertices[v])
		var surface:=f.mesh()
		if index==0:
			var blades:=[]
			for style in 3:blades.append(preload("res://worlds/jing/sacred_jian.gd").new().build(style))
			mesh.set_meta("blades",blades)
			for slot in preload("res://worlds/jing/jian_sockets.gd").SITES:
				_blade(slot[0],slot[1],slot[2])
		mesh.set_meta("stonework",surface)
		mesh.set_meta("trim",nearby.mesh())
		mesh.set_meta("shoots",shoots)
		mesh.set_meta("collision",hull)
		mesh.set_meta("trees",trees)
		mesh.set_meta("scapes",scapes)
		mesh.set_meta("beds",planting)
		mesh.set_meta("lamps",lamps)
		mesh.set_meta("falls",falls)
		mesh.set_meta("focus",core)
		print(Sites.NAMES[i],"  cliffs ",cliff.vertices.size(),"  craft ",f._pos.size(),"  trees ",trees.size(),"  collision ",hull.size()/3)
		if ResourceSaver.save(mesh,"res://worlds/jing/materials/sect%d.res"%i,ResourceSaver.FLAG_COMPRESS)!=OK:failed+=1
	quit(failed)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	hull.append_array(PackedVector3Array([a,c,b,a,d,c]))

func _solid(p:Vector3,d:Vector3,rot:=Basis.IDENTITY)->void:
	for side in Forge.FACES:
		var c:Vector3=p+rot*(side[0]*d*.5)
		var x:Vector3=rot*(side[1]*d*.5)
		var z:Vector3=rot*(side[2]*d*.5)
		_quad(c-x-z,c+x-z,c+x+z,c-x+z)

func _plant(p:Vector3,size:float)->void:
	var b:=Basis(Y,rng.randf()*TAU)*Basis(Z,rng.randf_range(-.19,.19))
	trees.append(Transform3D(b.scaled_local(Vector3(size,size*rng.randf_range(.72,1.21),size)),p-Y*.27))

func _range()->void:
	_rock(Vector3(0,-1.24,0),43.,true)
	_rock(Vector3(0,-16.3,116),19.1,true)
	var peaks:=[
		[Vector4(-90,22,-7,23),Vector4(92,4,-27,22),Vector4(-20,31,-91,36),Vector4(-133,-21,17,19),Vector4(139,26,-69,24),Vector4(-104,59,-106,25),Vector4(66,46,-125,25)],
		[Vector4(-93,2,1,33),Vector4(100,-11,8,32),Vector4(-23,32,-87,36),Vector4(-108,41,-90,29),Vector4(78,51,-105,37),Vector4(133,26,-67,34),Vector4(-143,13,4,22)],
		[Vector4(-87,1,-4,21),Vector4(83,9,-26,23),Vector4(-54,13,-80,24),Vector4(-124,-38,-8,15),Vector4(114,-23,-77,24),Vector4(-102,33,-111,23),Vector4(39,28,-110,29)]]
	for j in peaks[index].size():
		var v:Vector4=peaks[index][j]
		var p:=Vector3(v.x,v.y,v.z)
		var wide:bool=j<2 or (index==1 and j in [2,4,5]) or (index==0 and j==2)
		_rock(p,v.w,wide)
		# Forest on the shelves, clear around a blade, pagoda or spring.
		if wide:
			for k in int(v.w*v.w*.078):
				var a:=rng.randf()*TAU
				var off:=Vector3(cos(a),0,sin(a))*sqrt(rng.randf_range(.09,.72))*v.w
				if j<2 and off.length()<10.:continue
				if off.z>0. and absf(off.x)<7. and index==1:continue
				_plant(p+off,rng.randf_range(.81,1.86))
		# High offset ribs overlap the mesa instead of ending at one height.
		for k in (5 if wide else 2):
			var a:=TAU*k/5.+rng.randf_range(-.36,.26)
			var radial:=Vector3(cos(a),0,sin(a))
			var up:=rng.randf_range(.13,.94) if radial.z<.4 else rng.randf_range(-.71,-.09)
			if index==1 and radial.z>.38:continue
			_rock(p+v.w*(radial*.98+Y*up),v.w*rng.randf_range(.3,.67),false,p.y-3.85*v.w,-radial*v.w)
		if index!=0 and j in [0,1]:
			if index==1:_place("pavilion" if j==0 else "pagoda",p,1.46 if j==0 else .92)
			else:_place("pagoda",p,1.29 if j==0 else 1.1)
		if index==1 and j in [0,1,2,4,5]:
			falls.append(p+Z*v.w*.88+X*(3. if j%2==0 else -2.))
		for n in 3:
			var a:float=TAU*n/3.+rng.randf()
			var spur:=p+Vector3(cos(a)*v.w*1.24,-rng.randf_range(31.,113.),sin(a)*v.w)
			_rock(spur,v.w*rng.randf_range(.49,.83),false)
	# Low saddle and foreground teeth break up the long converging walls.
	for side:float in [-1.,1.]:
		for j in 8:
			var p:=Vector3(side*rng.randf_range(44.,104.),-rng.randf_range(53.,163.),34.+j*14.)
			_rock(p,rng.randf_range(12.,25.),false)

	if index==0:
		for k in [1,2]:
			_rock(Vector3(0,-63.-5.*k,39.4+59.2*k/3.),11.,false)
	# Vertical joints at the main drum have vegetation on the outer ledges.
	for k in 14:
		var a:float=TAU*k/14.+.21
		if cos(a)>.89:continue
		_rock(Vector3(sin(a)*44.,rng.randf_range(-49.,-7.),cos(a)*44.),rng.randf_range(10.,17.),false,-173.,-Vector3(sin(a),0,cos(a))*44.)

# The lower crags join a continuous, corrugated talus skirt. Profile each
# radial transect against roads, including the neighbouring city's approach.
# Crest roots are on collision vertices rather than a second height formula.
func _foothills()->void:
	var atlas:=preload("res://worlds/jing/atlas.gd").new()
	var city:Dictionary=atlas.sites[atlas.CITIES[index]]
	var peak:Vector3=Sites.THRONES[index]
	var origin:Vector2=city.pos+Vector2(peak.x,peak.z)
	var rays:=160
	var bands:=25
	var rows:Array[PackedVector3Array]=[]
	for b in bands:rows.append(PackedVector3Array())
	for j in rays:
		var a:=TAU*j/rays
		var u:=Vector3(cos(a),0,-sin(a))
		var reach:=268.+46.*sin(4.*a+index)+26.*sin(13.*a)+19.*sin(7.*a+.6)
		for r in range(55,ceil(reach),8):
			var xy:=origin+Vector2(u.x,u.z)*r
			var q:Vector2=xy-city.pos
			if atlas.road_distance(xy)<42. or maxf(absf(q.x),absf(q.y))<537.:
				reach=maxf(42.,r-9.)
				break
		var root_y:float=-peak.y-atlas.site_y(city)
		var h:=minf(-65.,-108.+43.*sin(a*5.+.57*index)+22.*sin(a*9.))
		for b in bands:
			var f:=b/float(bands-1)
			var span:=lerpf(reach,12.,f)
			var pos:=u*span
			var ridge:=sin(15.*a-f*2.9)+.68*cos(27.*a+3.17*f)+.41*cos(a*51.+.89)
			var relief:float=sin(PI*f)*(28.*ridge+6.8*sin(38.*f+6.*a)+rng.randf_range(-5.,5.))
			pos.y=lerpf(root_y-26.,h,pow(f,.83))+relief
			rows[b].append(pos)
			if f<.17 or f>.83 or span<76. or rng.randf()>.41+.21*sin(19.*a+f*6.):continue
			var xy:=origin+Vector2(pos.x,pos.z)
			if atlas.sample(xy).x<pos.y-root_y-1.:
				_plant(pos-Y*.37,rng.randf_range(.93,1.97))
	cliff.loft(rows,1,6.)
	# Fingers of granite flank the approach. Their silhouettes staircase
	# down towards the city and pull the eye up the weathered buttresses.
	for side:float in [-1.,1.]:
		for j in 6:
			var a:float=(.13+j*.214+rng.randf_range(-.078,.088))
			var radial:=Vector3(cos(a)*side,0,sin(a))
			var r:=rng.randf_range(13.8,23.7)
			var offset:=radial*(rng.randf_range(142.,193.)+(12. if j%2 else 0.))
			var xy:=Vector2(offset.x,offset.z)
			var distance:=atlas.road_distance(origin+xy)
			var city_frame:=origin+xy-Vector2(city.pos)
			if distance<57. or maxf(absf(city_frame.x),absf(city_frame.y))<556.:continue
			var tip:=offset+Y*rng.randf_range(-158.,-83.)
			if j%2==0:tip.y+=47.
			_rock(tip,r,false,floor_y,-offset*.31)
			for k in 3:
				var ledge:=tip+Vector3(-radial.z,0,radial.x)*rng.randf_range(-2.5,2.5)
				_plant(ledge,rng.randf_range(1.36,2.12))

func _rock(p:Vector3,r:float,shelf:bool,base:float=INF,root_shift:=Vector3.ZERO)->void:
	var n:=44 if shelf else 19
	var anchored:Dictionary={}
	var spin:=rng.randf()*TAU
	var lean:=Vector3(cos(spin),0,sin(spin))*r*.43
	var rows:Array[PackedVector3Array]=[]
	var angles:=PackedVector3Array()
	for j in n:
		var a:float=TAU*(j+.16*sin(j*2.21))/n
		angles.append(Vector3(cos(a),0,-sin(a))*(.91+.133*sin(a*4.+spin)+rng.randf_range(-.12,.11)))
	var knots:=[0.,.21,.42,.61,.68,.72,.765,.783,.789,.84,.881,.89,.927,.946,.957,.981,1.]
	for band in knots.size():
		var t:float=knots[band]
		var crown:=smoothstep(.84,1.,t)
		var c:=p+lean*(1.-crown)*sin(t*5.+spin)*.9
		c.y=lerpf(floor_y if base==INF else base,p.y,t)
		var row:=PackedVector3Array()
		for j in n:
			var ray:=angles[j]
			var u:=ray.normalized()
			var joint:=.1*sin(j*1.76+spin+t*3.)+.084*cos(j*3.29+t*13.)+.057*sin(38.*t+spin)
			var girth:=lerpf(1.58 if base!=INF else 2.26,.87 if shelf else .9,smoothstep(.1,.86,t))+joint
			girth+=.168*sin(t*15.+spin+.51*sin(j*.66))+.059*cos(j*.75+spin)*sin(t*8.)
			if band in [7,11,14]:girth+=.101
			var cap:=.96+.043*sin(j*3.4+spin) if shelf else .205
			var edge:=ray.lerp(u,.74 if shelf else .1)
			var q:=c+r*ray.lerp(edge,crown)*lerpf(girth,cap,crown)
			q.y+=minf(r*.26,5.)*sin(spin+1.34*j+sin(t*9.))*(1.-crown)
			# A subsidiary spur dies back into its parent, never an open
			# cut under the lip even when looking up from the valley floor.
			if base!=INF:
				var foot:=p+root_shift+ray*r*.21
				foot.y=q.y
				q=foot.lerp(q,smoothstep(.0,.56,t))
			row.append(q)
			if band in [7,8,11,14,15,16]:
				var odds:=.24 if band==16 else (.29 if band in [7,11,14] else .105)
				if index==1:odds*=1.6
				if band==16 and shelf and p.z>=0. and absf(p.x)<2.:continue
				if rng.randf()<odds and q.y>floor_y+145. and not (q.z>34. and absf(q.x)<7.):
					var place:=q-u*.27
					if band<16:place-=Y*.8
					anchored[band*n+j]=trees.size()
					_plant(place,rng.randf_range(.73,1.58) if band==16 else rng.randf_range(.62,1.26))
		rows.append(row)
	if p.y-rows[0][0].y>170.:
		rows=_fault_scarps(rows,p,r,spin,anchored)
	cliff.loft(rows,2 if shelf else 1,2.3 if shelf else 6.)
	var rim:=rows[-1]
	var top:=cliff.vertices.size()
	for v:Vector3 in [p]+Array(rim):
		cliff.vertices.append(v)
		cliff.normals.append(Y)
		cliff.mask.append(Vector2(0.,1.))
	for j in n:
		var tri:=PackedInt32Array([top,top+1+(j+1)%n,top+1+j])
		caps.append_array(tri)
		cliff.middle.append_array(tri)
		cliff.far.append_array(tri)

# Old lower pillars had only three giant bands for the bottom two thirds.
# Insert displaced courses before lofting. They survive in every render
# distance and the collision mesh. The top sockets and original seeds stay.
func _fault_scarps(rows:Array[PackedVector3Array],top:Vector3,r:float,spin:float,anchored:Dictionary)->Array[PackedVector3Array]:
	var out:Array[PackedVector3Array]=[rows[0]]
	var runout:=Vector3(top.x,0.,top.z).normalized()
	var stone:=FastNoiseLite.new()
	stone.seed=78315+index*467
	stone.fractal_octaves=3
	stone.frequency=.049
	for level in range(1,rows.size()):
		var lo:=rows[level-1]
		var hi:=rows[level]
		var count:=clampi(ceili((hi[0].y-lo[0].y)/11.),1,13)
		for sub in range(1,count+1):
			var section:=PackedVector3Array()
			for k in hi.size():
				var p:=lo[k].lerp(hi[k],float(sub)/count)
				var depth:=top.y-p.y
				var weight:=smoothstep(38.,115.,depth)*smoothstep(0.,75.,p.y-floor_y)
				if weight>.001:
					var joint:=stone.get_noise_3d(p.x,p.y*.49,p.z)
					var dip:=p.y+.26*p.x-.17*p.z+6.*joint
					var bed:=stone.get_noise_3d(p.x*.44,dip*1.14,p.z*.44)
					var toe:=smoothstep(123.,268.,depth)
					var step:=(smoothstep(-.21,.046,bed)-.47)*.47
					var jut:=r*weight*(.34*joint+.23*bed+step+.11*sin(dip*.143+spin))
					var face:=Vector3(p.x-top.x,0.,p.z-top.z).normalized()
					p+=face*jut+runout*weight*r*(toe*.42+.34*bed)
					p.y+=weight*clampf(7.7*joint+4.1*bed,-4.25,4.25)
					var socket:=level*hi.size()+k
					if sub==count and anchored.has(socket):
						trees[anchored[socket]].origin+=p-hi[k]
				section.append(p)
			out.append(section)
	return out

func _spur_forest()->void:
	# Pick sites on the exposed envelope. Spawning on every cylinder in
	# this massif would bury most trees inside its neighbours.
	var crown:Dictionary={}
	var grove:=RandomNumberGenerator.new()
	grove.seed=80523+index*249
	for v in cliff.far:
		var p:=cliff.vertices[v]
		if p.y> -47. or p.y<floor_y+129.:continue
		var radius:=Vector2(p.x,p.z).length()
		if radius<80.:continue
		var key:=Vector2i(floori(atan2(p.z,p.x)*23.),floori(p.y/11.))
		if crown.has(key) and crown[key].length_squared()>radius*radius:continue
		crown[key]=Vector3(p.x,0,p.z)
	var sources:Dictionary={}
	for offset in cliff.far.size():
		var v:=cliff.far[offset]
		var p:=cliff.vertices[v]
		if sources.has(v) or p.y> -47. or p.y<floor_y+129.:continue
		sources[v]=true
		var here:=Vector3(p.x,0,p.z)
		var key:=Vector2i(floori(atan2(p.z,p.x)*23.),floori(p.y/11.))
		if not crown.has(key) or here.length()<crown[key].length()-6.:continue
		var n:=cliff.normals[v]
		if n.y<.105:continue
		var stand:=.56+.25*sin(p.x*.049+p.z*.067+p.y*.023)+.14*cos(.19*p.y-.071*p.x)
		if grove.randf()>stand:continue
		var radial:=here.normalized()
		var right:=Y.cross(radial)
		var start:=offset-offset%3
		var q:=cliff.vertices[cliff.far[start+(offset+1)%3]]
		var r:=cliff.vertices[cliff.far[start+(offset+2)%3]]
		for j in grove.randi_range(2,4):
			# Interpolate on the actual outcrop triangle so the members of
			# a clump share the irregular slope rather than floating off it.
			var surface:=p.lerp(q.lerp(r,grove.randf()),grove.randf_range(.03,.48))
			var at:=surface-Y*.71-n*.51
			var size:=grove.randf_range(.86,2.19)
			var turn:=Basis(right,grove.randf_range(.03,.4))*Basis(Y,TAU*grove.randf())
			trees.append(Transform3D(turn.scaled_local(Vector3(size,size*grove.randf_range(.73,1.17),size)),at))

func _place(kind:String,p:Vector3,size:float=1.,yaw:=0.)->void:
	scapes.append([kind,Transform3D(Basis(Y,yaw).scaled(Vector3.ONE*size),p)])
func _paint(color:Color,kind:int=SLATE)->void:
	f.paint(color,.39 if kind==GILT else .79,.71 if kind==GILT else 0.,0.,kind)

# Lit ribs conceal the edges of the individual paper panes. A flared cap
# follows the profile of the eave, with an oxidised bronze rain skirt.
func _lamp(p:Vector3,big:=1.,rail:=false)->void:
	f.at=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*big),p)
	_paint(Color("625e56"),CUT)
	if not rail:
		f.bevel(Y*.088,Vector3(.79,.18,.79),Basis.IDENTITY,.036)
		f.bevel(Y*.242,Vector3(.579,.143,.579),Basis.IDENTITY,.023)
	f.turned(O,[Vector2(.334,.31),Vector2(.32,.393),Vector2(.243,.43),Vector2(.18,.51),Vector2(.16,.731),Vector2(.21,.78),Vector2(.28,.816),Vector2(.28,.864)],8)
	_paint(PATINA,GILT)
	f.turned(O,[Vector2(.19,.839),Vector2(.36,.903),Vector2(.4,.942),Vector2(.4,.983),Vector2(.302,.998)],8)
	_paint(Color("f7c37c"),LAMP)
	f.rod(Y*.988,Y*1.571,.249,.251,8)
	_paint(Color("67503a"),GILT)
	for k in 8:
		var side:=Basis(Y,k*TAU/8.).z*.247
		f.rod(side+Y*.978,side+Y*1.58,.022,.022,5,false)
		if not rail:
			var c:=Basis(Y,(k+.5)*TAU/8.)
			_paint(Color("70523a"),GILT)
			f.ring(Y*1.283+c.z*.234,c.z,.071,.011,10,4)
			for y:float in [1.14,1.426]:
				f.box(Y*y+c.z*.233,Vector3(.143,.012,.013),c)
				f.box(Y*lerpf(y,1.283,.23)+c.z*.233,Vector3(.014,.083,.013),c)
	_paint(Color("766146"),GILT)
	for height:float in [1.063,1.49]:
		f.rod(Y*height,Y*(height+.032),.271,.271,8,false)
	_paint(PATINA,GILT)
	f.turned(O,[Vector2(.26,1.546),Vector2(.312,1.58),Vector2(.427,1.61),Vector2(.452,1.66),Vector2(.39,1.671),Vector2(.26,1.716),Vector2(.116,1.831),Vector2(.081,1.91)],8)
	_paint(Color("a38047"),GILT)
	f.turned(O,[Vector2(.113,1.883),Vector2(.116,1.921),Vector2(.067,1.939),Vector2(.097,2.007),Vector2(.067,2.09),Vector2(.0,2.182)],10)
	if not rail:
		for k in 8:
			var dir:=Basis(Y,k*TAU/8.).z
			f.rod(dir*.111+Y*1.833,dir*.303+Y*1.703,.022,.019,6)
			f.rod(dir*.303+Y*1.703,dir*.462+Y*1.663,.019,.026,6)
			_paint(PATINA,GILT)
			f.ball(dir*.461+Y*1.664,Vector3.ONE*.036,6,4)
		f.ring(Y*.469,Y,.229,.013,16,4)
		f.ring(Y*.697,Y,.183,.018,16,4)
	f.at=Transform3D.IDENTITY
	if not rail:_solid(p+Y*.86*big,Vector3(.53,1.8,.53)*big)
	if lamps.size()<4:lamps.append(p+Y*1.32*big)

func _litter(p:Vector3,count:int,x:float,z:float)->void:
	# V-shaped, wind-folded leaves share a single material and near mesh.
	for j in count:
		var basis:=Basis(Y,tools.randf()*TAU)
		var at:=p+Vector3(tools.randf_range(-x,x),tools.randf_range(.004,.01),tools.randf_range(-z,z))
		var scale:=tools.randf_range(.058,.166)
		var top:=at+basis.z*scale+Y*.014
		var centre:=at+basis.z*scale*.524
		var vein:=basis.x*(.26*scale)
		nearby.paint(Color("72622e").lerp(Color("a86432"),tools.randf()),.86,.0,.0,int(LEAF))
		for s:float in [-1.,1.]:
			var start:=nearby._pos.size()
			var n:=(Y-basis.x*.29*s).normalized()
			nearby._v(at,n,Vector2.ZERO,Vector2.ONE)
			nearby._v(centre+vein*s+Y*.012,n,Vector2(.5,s),Vector2.ONE)
			nearby._v(top,n,Vector2(1.,0.),Vector2.ONE)
			nearby._v(centre,n,Vector2(.5,0.),Vector2.ONE)
			nearby._idx.append_array(PackedInt32Array([start,start+1,start+3,start+1,start+2,start+3]))

func _rail(a:Vector3,b:Vector3,posts:int,light:bool=false,cord:bool=false)->void:
	var x:Vector3=(b-a).normalized()
	var out:=x.cross(Y).normalized()
	var rot:=Basis(x,out.cross(x),out)
	var base:=a
	for j in posts+1:
		var q:=a.lerp(b,float(j)/posts)
		var timber:=Color("7d4830")
		var shade:=Color("938e7d").lerp(PALE,tools.randf())
		_paint(timber if cord else shade,OAK if cord else CUT)
		f.bevel(q+Y*.639,Vector3(.329,1.35,.329),Basis.IDENTITY,.025)
		f.box(q+Y*.11,Vector3(.487,.282,.487))
		_paint(Color("947341") if cord else shade.darkened(.08),GILT if cord else CUT)
		f.rod(q+Y*1.24,q+Y*1.33,.253,.216,8)
		if light and j%4==1:_lamp(q+Y*.648,.86,true)
		else:
			if not cord:_paint(shade,CUT)
			f.turned(q,[Vector2(.176,1.32),Vector2(.163,1.37),Vector2(.23,1.435),Vector2(.209,1.52),Vector2(.105,1.594),Vector2(0,1.6)],10)
			for k in 8:
				var leaf:=Basis(Y,k*PI*.25)*Basis(X,.28)
				nearby.paint(Color("ac915c") if cord else shade,.68,.14,.0,int(GILT if cord else CUT))
				nearby.ball(q+Y*1.478+leaf.z*.182,Vector3(.078,.116,.074),6,3,leaf)
		if j>0:
			var m:=base.lerp(q,.5)
			var span:=base.distance_to(q)
			if cord:
				for level:float in [.53,1.124]:
					_paint(Color("674931"),HEMP)
					var prev:=base+Y*level
					for n in range(1,7):
						var t:=n/6.
						var next:=base.lerp(q,t)+Y*(level-.54*t*(1.-t))
						f.rod(prev,next,.064,.064,7,false)
						prev=next
					_paint(Color("696348"),GILT)
					f.rod(q+Y*(level-.079),q+Y*(level+.079),.221,.221,8)
			else:
				_paint(shade,CUT)
				f.bevel(m+Y*1.081,Vector3(span,.179,.24),rot,.018)
				f.box(m+Y*.188,Vector3(span,.161,.221),rot)
				f.box(m+Y*.68,Vector3(span,.125,.179),rot)
				_paint(shade.darkened(.12),PANEL)
				f.box(m+Y*.427,Vector3(span-.325,.39,.123),rot)
				_paint(shade,CUT)
				for s:float in [-1.,1.]:
					var foot:=m+x*span*.179*s
					f.rod(foot+Y*.72,foot+Y, .038,.055,7,false)
					f.ball(foot+Y*.863,Vector3(.065,.078,.065),7,4)
		base=q
	_solid((a+b)*.5+Y*.56,Vector3(a.distance_to(b),1.18,.28),rot)

func _terrace(p:Vector3,r:float,large:bool)->void:
	var shape:=Basis(Y,PI/8.)
	var turn:=r/cos(PI/8.)
	f.at=Transform3D(shape,p-shape*p)
	_paint(BLACK,MASON)
	f.rod(p-Y*6.7,p-Y*.73,turn*.88,turn-.15,8,true)
	_paint(PALE)
	f.rod(p-Y*.84,p-Y*.57,turn+.057,turn,8,true)
	_paint(GREY,PAVING)
	f.rod(p-Y*.57,p,turn,turn,8,true)
	f.at=Transform3D.IDENTITY
	# Render and collision polygons share a straight entrance edge.
	var count:=10 if large else 5
	for k in 8:
		var b:=Basis(Y,TAU*k/8.)
		var center:=p+b.z*(r-.38)
		var dx:=b.x*(r-.37)*tan(PI/8.)
		var edge:=k==0 if large else k==4
		if edge:
			for side:float in [-1.,1.]:
				_rail(center+b.x*side*3.67,center+dx*side,count/2,index==2)
		else:_rail(center-dx,center+dx,count,index==2)
		for j in count:
			var q:=center+dx*(2.*(j+.5)/count-1.)
			_paint(PALE)
			# End the threshold flush with the landing. The outside coping
			# may project over the fascia, but would obscure a tread here.
			var depth:=.76 if edge and absf(q.x)<3.67 else 1.06
			f.bevel(q-Y*.14,Vector3(2.*dx.length()/count-.026,.309,depth),b,.025)
	for j in 8:
		var a:=p+Basis(Y,PI/8.+TAU*j/8.).z*turn
		var c:=p+Basis(Y,PI/8.+TAU*(j+1)/8.).z*turn
		hull.append_array(PackedVector3Array([p,c,a]))
		_quad(a,c,c-Y*3.,a-Y*3.)
	# Small cut flags with concentric bronze lines at the entrance.
	for side:float in [-1.,1.]:
		var q:=p+X*side*6.+Z*(31. if large else -10.)
		_flag(q,side,1.18 if large else .91)
		if large:_lamp(q-X*side*2.1,1.35)
		else:_lamp(q+Z*8.-X*side*1.2,1.29)

func _flag(p:Vector3,side:float,s:float)->void:
	_paint(Color("766f63"),CUT)
	f.bevel(p+Y*.078,Vector3(1.1,.16,1.1),Basis.IDENTITY,.032)
	f.turned(p,[Vector2(.49,.15),Vector2(.49,.211),Vector2(.43,.22),Vector2(.37,.31),Vector2(.37,.5),Vector2(.32,.56),Vector2(.33,.638),Vector2(0.,.64)],12)
	_paint(PATINA,GILT)
	f.rod(p+Y*.624,p+Y*.76,.221,.166,12)
	f.rod(p+Y*.751,p+Y*1.01,.146,.14,12)
	_paint(Color("a17b48"),GILT)
	f.ring(p+Y*.76,Y,.17,.024,16,5)
	for k in 7:
		f.ring(p+Y*(.884+k*.035),Y,.142,.014,12,5)
	_paint(BRASS,GILT)
	f.rod(p,p+Y*(7.4*s),.118,.071,10)
	f.ball(p+Y*7.46*s,Vector3(.157,.29,.157),8,6)
	f.rod(p+Y*(6.9*s)-X*.29*side,p+Y*(6.9*s)+X*side*1.81*s,.065,.065,8)
	_solid(p+Y*3.5*s,Vector3(.29,7.*s,.29))
	_solid(p+Y*.29,Vector3(.83,.58,.83))
	_paint(CLOTH[index],SILK)
	var start:=f._pos.size()
	for i in 18:
		for j in 9:
			var uv:=Vector2(j/8.,i/17.)
			var v:=p+Vector3(side*(.19+uv.x*1.46),6.89-uv.y*(5.02+.34*absf(uv.x-.5)+.113*sin(j*5.21)),uv.y*.18*sin(4.*uv.x+3.*uv.y))*s
			f._v(v,Z,uv,Vector2.ONE)
			if i*j==0:continue
			var q:=start+i*9+j
			f._idx.append_array(PackedInt32Array([q-10,q-9,q,q-10,q,q-1]))

# Projecting stones and braces below the parapet are part of the long
# silhouette. The small pegs and foot wear share one closer mesh.
func _beam(a:Vector3,b:Vector3,h:float,w:float,color:Color=OAK_DARK,up:=Y)->void:
	var x:=(b-a).normalized()
	var z:=x.cross(up).normalized()
	_paint(color,OAK)
	f.box(a.lerp(b,.5),Vector3(a.distance_to(b),h,w),Basis(x,z.cross(x),z))

func _stairs(a:Vector3,b:Vector3,frame:Basis)->void:
	var run:=b-a
	var stone:=index==0
	var pace:=run.z/84.
	for i in 84:
		var p:=a.lerp(b,(i+.5)/84.)
		var left:=-3.39
		var n:=4 if stone else 2
		for j in n:
			var right:=-3.39+(j+1)*6.78/n+tools.randf_range(-.33,.33)
			if j==n-1:right=3.39
			var mid:=p+X*(left+right)*.5+Y*tools.randf_range(-.004,.003)
			if stone:
				var tone:=Color("85877f").lerp(Color("afa697"),tools.randf())
				_paint(tone,CUT)
				f.board(mid-Y*.113,Vector3(right-left-.009,.28,pace-.004),Basis.IDENTITY,.022,1.)
			else:
				for h:float in [-1.,1.]:
					var tone:=Color("69452d").lerp(Color("966744"),tools.randf())
					_paint(tone,DECK)
					f.board(mid-Y*.113+Z*h*pace*.25,Vector3(right-left-.008,.28,pace*.5-.006),Basis.IDENTITY,.013,.86)
			left=right
		for s:float in [-1.,1.]:
			var pin:=p+X*s*2.58+Y*.028
			if not stone:
				nearby.paint(BLACK,.65,.52,0.,int(GILT))
				for h:float in [-1.,1.]:
					nearby.rod(pin+Z*h*.18-Y*.015,pin+Z*h*.18+Y*.009,.024,.02,6)
			# Drains have an inset lip and accumulate debris around the post.
			if i%3==0:
				var foot:=p+run/84.+X*2.954*s
				_paint(Color("6e716a") if stone else OAK_DARK,CUT if stone else OAK)
				f.bevel(foot+Y*.062,Vector3(.33,.37,run.length()/28.-.012),frame,.024)
			if tools.randf()<.36:_litter(pin-.002*Y,4,.48,.26)

func _arc_block(center:Vector3,turn:Basis,t0:float,t1:float,lower:float,upper:float,half_width:float,fill:bool)->void:
	# This is a wedge with radial joints. The spandrel above its extrados
	# terminates against the underside of the ramp.
	var v:=PackedVector3Array()
	for a:float in [t0,t1]:
		var axis:=turn.y*sin(a)-turn.z*cos(a)
		var lo:=center+axis*lower
		var hi:=center+axis*upper
		if fill:hi=lo+turn.y*(upper-lower*sin(a))
		for q:Vector3 in [lo,hi]:v.append(q-X*half_width);v.append(q+X*half_width)
	for face in [[0,4,6,2],[1,3,7,5],[0,2,3,1],[4,5,7,6],[2,6,7,3],[0,1,5,4]]:
		var a:=v[face[0]]
		var normal:=(v[face[1]]-a).cross(v[face[2]]-a).normalized()
		var first:=f._pos.size()
		for k:int in face:f._v(v[k],normal,Vector2.ZERO,Vector2.ONE)
		f._idx.append_array(PackedInt32Array([first,first+2,first+1,first,first+3,first+2]))

func _vaults(a:Vector3,run:Vector3,frame:Basis)->void:
	var radius:=run.length()/6.
	# The two end springers bear on stepped abutments tied back into
	# the landing walls. Neither arch is cantilevered from a thin fascia.
	for end in 2:
		var bearing:=a+run*end
		var back:=Z*(1. if end else -1.)
		var shoulder:=bearing+back*2.1
		shoulder.z-=1.42
		_paint(BLACK,MASON)
		f.box(shoulder-Y*9.66,Vector3(7.63,16.56,8.78))
		_solid(shoulder-Y*9.66,Vector3(7.63,16.56,8.78))
		for h:float in [3.88,11.7,16.34]:
			_paint(Color("807c6e"),CUT)
			f.bevel(shoulder-Y*h,Vector3(8.2,.63,9.21),Basis.IDENTITY,.071)
	for k in 3:
		var base:=a+run*(k/3.)
		var c:=base+run/6.-frame.y*11.76
		for j in 31:
			var t0:=PI*j/31.
			var t1:=PI*(j+1)/31.
			_paint(Color("858275").lerp(Color("b7b5ac"),tools.randf()),CUT)
			var key:=j==15
			_arc_block(c,frame,t0+.00086,t1-.00086,radius-(1.67 if key else 1.37),radius,3.48 if key else tools.randf_range(3.281,3.322),false)
			_paint(GREY,MASON)
			_arc_block(c,frame,t0,t1,radius-.015,10.9,3.16,true)
		if k>0:
			var spring:=base-frame.y*11.76
			var pivot:=base-Y*68.
			_paint(BLACK,MASON)
			f.rod(pivot,spring,4.35,3.64,10)
			f.rod(spring-Y*2.36,base-Y*.76,3.72,3.51,10)
			_solid(pivot+Y*34.,Vector3(5.64,67.,5.2))
			for depth:float in [1.14,2.67,17.9,30.2,49.]:
				var at:=spring.lerp(pivot,depth/56.)
				var lip:=3.93+.014*depth
				_paint(Color("645e53"),CUT)
				f.rod(at-Y*.75,at-Y*.23,lip-.4,lip+.16,10)
				_paint(Color("898479"),CUT)
				f.rod(at-Y*.24,at+Y*.19,lip+.21,lip+.15,10)
				f.rod(at+Y*.18,at+Y*.63,lip+.15,lip-.24,10)
	for s:float in [-1.,1.]:
		for j in 28:
			var at:=a+run*((j+.5)/28.)-frame.y*.86+X*3.28*s
			_paint(Color("797468").lerp(PALE,tools.randf()),CUT)
			f.bevel(at,Vector3(.57,.41,run.length()/28.-.015),frame,.04)
			if j%2==0:
				_paint(GREY,CUT)
				f.bevel(at-frame.y*.39,Vector3(.53,.46,.66),frame,.038)
				f.bevel(at-frame.y*.77-X*.16*s,Vector3(.59,.32,.51),frame,.029)
		for k in 3:
			var key:=a+run*((k+.5)/3.)-frame.y*1.93+X*3.43*s
			_paint(Color("726753"),CUT)
			f.rod(key-X*.22*s,key+X*.18*s,.811,.718,12)
			_paint(PATINA,GILT)
			f.ring(key+X*.18*s,X,.49,.084,18,5)
			f.ball(key+X*.18*s,Vector3(.175,.245,.245),12,6)

func _trestle(a:Vector3,run:Vector3,frame:Basis)->void:
	# Socket the floor crossbeams through the two longitudinal chords.
	var gallery:=index==1
	var count:=10 if gallery else 20
	var rise:=4.74 if gallery else 1.7
	for k in count+1:
		var node:=a+run*(float(k)/count)
		_beam(node-X*3.91-Y*1.03,node+X*3.91-Y*1.03,.388,.31)
		_beam(node-X*3.53-Y*rise,node+X*3.53-Y*rise,.27,.28)
		for s:float in [-1.,1.]:
			var hi:=node+X*s*3.1-Y*.87
			var lo:=node+X*s*3.1-Y*rise
			_beam(hi+Y*.21,lo-Y*.25,.28,.26,TIMBER,X)
			_paint(PATINA,GILT)
			f.rod(hi+X*s*.19,hi+X*s*.25,.131,.115,8)
			if k==count:continue
			_beam(hi,hi+run/count,.5,.43)
			_beam(lo,lo+run/count,.31,.34,TIMBER)
			var mid:=lo+.5*run/count if not gallery else hi+.5*run/count
			var joint:=hi if not gallery else lo
			_beam(joint,mid,.23,.24,OAK_DARK,X)
			_beam(mid,joint+run/count,.23,.24,OAK_DARK,X)
			if gallery:_beam(hi+.5*run/count,lo+.5*run/count,.19,.22,TIMBER,X)
func _gallery(a:Vector3,run:Vector3,frame:Basis)->void:
	for j in 11:
		var q:=a+run*(j*.1)
		_beam(q-X*4.39+Y*3.89,q+X*4.39+Y*3.89,.34,.27)
		_beam(q-X*2.21+Y*4.73,q+X*2.21+Y*4.73,.19,.22,TIMBER)
		_beam(q+Y*4.,q+Y*5.78,.32,.32,TIMBER,X)
		if j<10:
			_beam(q+Y*5.66,q+run*.1+Y*5.66,.32,.38)
			_paint(Color("4c5656"),CUT)
			f.rod(q+Y*6.09,q+run*.1+Y*6.09,.222,.222,10)
		for s:float in [-1.,1.]:
			var x:=q+X*s*3.08
			_paint(TIMBER,OAK)
			f.rod(x-Y*1.02,x+Y*4.39,.214,.184,12)
			_beam(x+Y*4.16,q+Y*5.67,.26,.21)
			_solid(x+Y*2.2,Vector3(.39,4.6,.39))
			_paint(BLACK,CUT)
			f.rod(x-Y*.03,x+Y*.4,.333,.238,8)
			_paint(PATINA,GILT)
			f.rod(x+Y*.39,x+Y*.54,.23,.223,10)
			for end:float in [-1.,1.]:
				if (j==0 and end<0.) or (j==10 and end>0.):continue
				_beam(x+Y*2.95,x+Y*3.88+frame.z*1.06*end,.24,.21,TIMBER)
			for n in 3:
				var bracket:=x+Y*(3.96+.162*n)
				_beam(bracket-X*.43*s,bracket+X*s*(.56+.25*n),.135,.28,Color("8b482d"))
				_beam(bracket-frame.z*(.43+.26*n),bracket+frame.z*(.43+.26*n),.14,.21,Color("444e42"))
			if j==10:continue
			# Two pitches form a concave tiled eave. The structural stringer
			# under each drip line supports the soffit and the round tile ends.
			_beam(q+Y*4.16+X*s*4.19,q+run*.1+Y*4.16+X*s*4.19,.21,.23)
			_beam(q+Y*4.55+X*s*2.9,q+run*.1+Y*4.55+X*s*2.9,.22,.2)
			var points:=[Vector2(0.,5.91),Vector2(2.97,4.66),Vector2(4.65,4.45)]
			for h in 2:
				var start:Vector3=q+X*s*points[h].x+Y*points[h].y
				var end:Vector3=q+X*s*points[h+1].x+Y*points[h+1].y
				var across:=(end-start).normalized()*s
				var up:=frame.z.cross(across).normalized()
				# Keep the along-slope edge registered with the neighbouring bay.
				var shape:=Basis(across,up,frame.z)
				_paint(Color("524235"),OAK)
				var centre:=start.lerp(end,.5)+run*.05
				f.box(centre-up*.107,Vector3(start.distance_to(end)+.045,.208,run.length()*.1+.013),shape)
				_paint(Color("475052"),CUT)
				f.box(centre+up*.035,Vector3(start.distance_to(end)+.06,.073,run.length()*.1+.018),shape)
				_solid(centre,Vector3(start.distance_to(end),.29,run.length()*.1),shape.orthonormalized())
				for k in 18:
					var off:=run*(k/180.)
					_paint(Color("54595b").lerp(Color("717175"),tools.randf()),CUT)
					f.rod(start+up*.083+off,end+up*.083+off,.109,.112,7)
					if h==1:
						var cap:=end+off+up*.041
						f.rod(cap,cap+X*s*.08,.143,.14,8)
					if k%2==0:
						_beam(start-up*.209+off,end-up*.209+off,.129,.134)
	_trestle(a,run,frame)

func _chains(a:Vector3,run:Vector3,frame:Basis)->void:
	for s:float in [-1.,1.]:
		var prev:=a+X*s*3.35+Y*6.4
		for j in 41:
			var t:=j/40.
			var q:=a+run*t+X*s*3.35
			var wire:=q+Y*(6.4-4.*t*(1.-t)*4.7)
			if j>0:
				_paint(Color("564d3f"),GILT)
				f.rod(prev,wire,.127,.127,10)
				f.rod(prev-Y*.212,wire-Y*.212,.061,.061,7)
			if j%2==0:
				_paint(Color("494944"),GILT)
				f.rod(q-Y*.93,wire,.061,.061,7)
				_paint(BRASS,GILT)
				f.rod(wire-Y*.29,wire+Y*.112,.113,.187,8)
				nearby.paint(BRASS,.5,.62,0.,int(GILT))
				for n in 3:
					nearby.ring(wire+frame.z*(n-1)*.077,frame.z,.14,.028,9,4)
			if j in [0,40]:
				_paint(PATINA,GILT)
				f.rod(q-Y*3.,wire+Y*.57,.32,.218,10)
				_paint(BRASS,GILT)
				f.rod(wire+Y*.44,wire+Y*.69,.31,.19,10)
				f.ball(wire+Y*.76,Vector3(.194,.28,.194),10,6)
			prev=wire
	_trestle(a,run,frame)

func _pass()->void:
	var a:=Z*39.4
	var b:=Z*98.6-Y*15.
	var run:=b-a
	var u:=run.normalized()
	var basis:=Basis(X,u.cross(X),u)
	var width:=6.72
	_paint(OAK_DARK if index else BLACK,OAK if index else MASON)
	f.box((a+b)*.5-basis.y*.62,Vector3(width,1.02,run.length()),basis)
	_solid((a+b)*.5-basis.y*.29,Vector3(width,.56,run.length()),basis)
	for s:float in [-1.,1.]:
		_rail(a+X*3.14*s,b+X*3.14*s,19,true,index!=0)
	_stairs(a,b,basis)
	match index:
		0:_vaults(a,run,basis)
		1:_gallery(a,run,basis)
		2:_chains(a,run,basis)

# The same rib provides the geological backing for the retaining wall and
# the shelf on which the roots sit. Cap and coarse physics share vertices.
func _buttress(center:Vector3,axis:Basis,width:float,reach:float,depth:float)->void:
	var rows:Array[PackedVector3Array]=[]
	var n:=13
	var radii:=PackedFloat32Array()
	for j in n:radii.append(tools.randf_range(.82,1.21))
	for section:Vector3 in [Vector3(-1.,-.74,.73),Vector3(-.66,-.37,.95),Vector3(-.54,.16,1.),Vector3(-.4,.26,.95),Vector3(-.22,.12,.94),Vector3(-.158,.23,1.),Vector3(-.07,.19,.84),Vector3(0.,.11,.74)]:
		var row:=PackedVector3Array()
		for j in n:
			var a:=TAU*j/n
			var rel:=Vector3(cos(a)*width,0.,-sin(a)*reach)*radii[j]*section.z
			rel.x+=width*(.11*sin(4.*section.x)+tools.randf_range(-.042,.043))
			rel.z+=reach*(section.y+tools.randf_range(-.08,.08))
			rel.y=depth*section.x+tools.randf_range(-.7,.1)
			row.append(center+axis*rel)
		rows.append(row)
	cliff.loft(rows,2,2.2)
	var top:=cliff.vertices.size()
	for v:Vector3 in [center]+Array(rows[-1]):
		cliff.vertices.append(v)
		cliff.normals.append(Y)
		cliff.mask.append(Vector2(0.,1.))
	for j in n:
		var tri:=PackedInt32Array([top,top+1+(j+1)%n,top+1+j])
		caps.append_array(tri)
		cliff.middle.append_array(tri)
		cliff.far.append_array(tri)
	# Sparse crowns on protected rock, with low growth on exposed ends.
	if reach>5. and tools.randf()<.69:
		var scale:=tools.randf_range(.57,1.33)
		var tilt:=Basis(Y,tools.randf()*TAU)*Basis(Z,tools.randf_range(-.41,.46))
		trees.append(Transform3D(tilt.scaled_local(Vector3(scale,.83*scale,scale)),center-Y*.62+axis.z*.31*reach))
	for k in 8:
		var offset:=Vector3(tools.randf_range(-.34,.34)*width,-.26,tools.randf_range(.11,.53)*reach)
		shoots.append(Vector4((center+axis*offset).x,center.y+offset.y,(center+axis*offset).z,tools.randf_range(1.32,3.81)))

func _revetment(p:Vector3,r:float,large:bool)->void:
	var depth:=48. if large else 36.
	for k in 8:
		var b:=Basis(Y,TAU*k/8.)
		var center:=p+b.z*r
		var span:=2.*r*tan(PI/8.)
		var entrance:=k==(0 if large else 4)
		for j in (5 if large else 3):
			var x:=span*((j+tools.randf_range(.2,.81))/(5. if large else 3.)-.5)
			if entrance and absf(x)<5.2:continue
			var reach:=tools.randf_range(4.,11.) if large else tools.randf_range(2.9,6.8)
			var drop:=tools.randf_range(.57,7.8) if j%2 else tools.randf_range(3.5,15.)
			_buttress(center+b.x*x-Y*drop,b,tools.randf_range(3.74,7.9),reach,depth*tools.randf_range(.59,1.43))
		# Course lengths are staggered, with individual capstones extending
		# beyond the retaining wall. Recess the lower courses into the crag.
		for j in 3:
			var count:=(13 if large else 7)+j%2
			var left:=-span*.5+.095*j
			for q in count:
				var right:=span*(float(q+1)/count-.5)+tools.randf_range(-.241,.241)
				if q==count-1:right=span*.5-.095*j
				var at:=center+b.x*(left+right)*.5-Y*(1.16+j*.75)-b.z*(.18+.24*j)
				var tone:=Color("58574d").lerp(Color("908c7b"),tools.randf())
				_paint(tone,CUT)
				f.box(at,Vector3(right-left-.028,.732,tools.randf_range(.68,.87)),b)
				left=right
		for j in (6 if large else 3):
			var at:=center+b.x*span*((j+.5)/(6. if large else 3.)-.5)
			if entrance and absf(at.x)<3.9:continue
			_paint(Color("70756c"),CUT)
			f.bevel(at-Y*.657,Vector3(1.12,.32,1.01),b,.037)
			f.bevel(at-Y*.961,Vector3(.753,.36,.92),b,.033)
			if j%2==1:
				for s:float in [-1.,1.]:
					_paint(Color("5d5d51"),CUT)
					f.box(at+b.x*s*.185+b.z*.549-Y*.47,Vector3(.09,.243,.868),b)
				f.box(at+b.z*.549-Y*.58,Vector3(.442,.127,.868),b)
			for u in 3:
				var ground:=at+b.z*.241+b.x*tools.randf_range(-.52,.52)-Y*.589
				shoots.append(Vector4(ground.x,ground.y,ground.z,tools.randf_range(.83,1.71)))

func _dress()->void:
	_revetment(O,40.,true)
	_revetment(Vector3(0,-15,116),18.,false)
	if index==0:
		# Deep bridge piers sit in the weathered saddles.
		for j in [1,2]:
			var foot:=Vector3(0.,-41.-7.3*j,39.4+59.2*j/3.)
			for side:float in [-1.,1.]:
				var axis:=Basis(Y,side*PI*.5)
				_buttress(foot+axis.z*3.,axis,6.1,9.7,55.)
				var ledge:=Vector3(0.,0.,39.4).lerp(Vector3(0,-15,98.6),j/3.)+Vector3(side*3.67,-12.36,-2.93)
				for n in 7:
					shoots.append(Vector4(ledge.x,ledge.y,ledge.z+tools.randf_range(-1.46,1.46),tools.randf_range(1.3,2.35)))
	# Leaf drifts are confined to the corners and the feet of the lamps.
	for side:float in [-1.,1.]:
		for j in 5:
			var at:=Vector3(side*12.4,0.,-8.+j*8.)
			_litter(at,34,1.33,1.09)
		for j in 4:_litter(Vector3(side*(31.-j*2.17),0.,21.+j*2.06),65,2.48,2.51)
		for j in 7:_litter(Vector3(side*(5.+2.83*j),0.,tools.randf_range(30.,32.)),21,2.21,1.32)
		for j in 6:
			var drain:=Vector3(side*14.96,0.,-6.+j*6.)
			_paint(Color("665e4b"),GILT)
			for k in 8:
				f.box(drain+Y*.009+Z*(k-3.5)*.081,Vector3(.395,.019,.034))
			for k:float in [-1.,1.]:
				f.box(drain+Y*.01+X*k*.196,Vector3(.04,.023,.66))
			_litter(drain+X*side*.33,24,.346,.461)
		for j in 19:
			var ring:=Basis(Y,.154*j*side)
			var at:=ring.z*tools.randf_range(11.91,13.17)
			_litter(at,17,.62,.81)
		for j in 13:
			var q:=Vector3(side*tools.randf_range(5.49,6.57),.0,tools.randf_range(30.83,31.63))
			shoots.append(Vector4(q.x,q.y,q.z,tools.randf_range(.23,.52)))
		if index==1:_beds(side)
		if index==2:
			for j in 7:
				var bearing:=Basis(Y,side*(.31+.18*j))
				var station:=bearing.z*10.28
				_paint(PATINA,GILT)
				f.bevel(station+Y*.36,Vector3(.63,.743,.678),bearing,.055)
				_paint(Color("b09b72"),GILT)
				f.bevel(station+Y*.79,Vector3(.75,.156,.71),bearing)
				for n in 5:
					f.box(station+bearing.x*(n-2.)*.126+Y*.873,Vector3(.029,.013,.22+.116*(n%2)),bearing)

func _beds(side:float)->void:
	for j in 4:
		var p:=Vector3(side*(17.9+j*3.8),.67+.55*j,12.)
		var depth:=22.-j*2.
		for face:float in [-1.,1.]:
			var at:=p+X*side*face*1.871
			for k in 14:
				var pt:=at+Z*depth*((k+.5)/14.-.5)
				_paint(Color("787369").lerp(Color("aaa18d"),tools.randf()),CUT)
				f.bevel(pt+Y*.073,Vector3(.257,.238,depth/14.-.014),Basis.IDENTITY,.021)
			for k in 4:
				var pt:=p+Z*face*(depth*.5-.06)+X*(k-1.5)*.891
				_paint(GREY,CUT)
				f.bevel(pt+Y*.078,Vector3(.879,.224,.238),Basis.IDENTITY,.021)
		for k in 192:
			var pos:=p+Y*.08+X*tools.randf_range(-1.67,1.67)+Z*depth*tools.randf_range(-.469,.469)
			shoots.append(Vector4(pos.x,pos.y,pos.z,tools.randf_range(.62,.99)))
		# Weathered bamboo supports follow the irrigation ledge.
		for z:float in [-.31,.31]:
			var foot:=p-X*1.48*side+Z*depth*z
			_paint(Color("816338"),OAK)
			f.rod(foot,foot+Y*1.13,.026,.018,7)
			f.rod(foot+Y*.53,foot+Y*.608,.032,.032,7)
			f.rod(foot+Y*1.09,foot+Y*1.13,.021,.022,7)
			f.bevel(foot+Y*.894,Vector3(.33,.19,.041),Basis(Y,.66*side),.008)
	_litter(Vector3(15.51*side,0.,12.),125,.48,10.)

func _blade(p:Vector3,s:float,angle:float)->void:
	var b:=Basis(Y,angle)
	_solid(p+Y*3.88*s,Vector3(.776,6.94,.29)*s,b)
	_solid(p+Y*7.43*s,Vector3(2.27,.575,.29)*s,b)
	_solid(p+Y*8.77*s,Vector3(.344,2.4,.344)*s,b)
	for side:float in [-1.,1.]:
		_solid(p+b*Vector3(side*1.295,7.684,0)*s,Vector3(.62,.208,.219)*s,b*Basis(Z,.58*side))

func _astrolabe()->void:
	core=Y*13.
	_paint(BLACK,MASON)
	f.rod(O,Y*.84,10.3,9.8,32)
	f.rod(Y*.84,Y*1.35,9.01,8.61,32)
	_paint(BRASS,GILT)
	for j in 4:f.ring(Y*(.31+.32*j),Y,10.3-.51*j,.114,64,9)
	for j in 8:
		var u:=Basis(Y,j*TAU/8.).z
		f.rod(u*7.62+Y,u*5.46+Y*3.,.58,.24,12)
		f.ball(u*5.46+Y*3.,Vector3.ONE*.38)
	f.rod(Y,Y*3.12,4.9,3.28,32)
	for a in [Vector3(0,0,1),Vector3(.6,.67,-.13),Vector3(-.5,.63,.24),Vector3(.17,1.,.155)]:
		var axis:Vector3=a.normalized()
		var lead:=axis.cross(X)
		var r:float=10.7-.83*absf(a.y)
		_paint(BRASS,GILT)
		for s:float in [-1.,1.]:f.ring(core+axis*.238*s,axis,r,.145,96,10)
		_paint(PATINA,GILT)
		f.ring(core,axis,r,.247,96,10)
		_paint(BRASS,GILT)
		for j in 48:
			var q:=core+lead.normalized().rotated(axis,j*TAU/48.)*r
			f.rod(q-axis*.311,q+axis*.311,.055 if j%4 else .148,-1.,7)
			if j%12==0:f.ball(q,Vector3.ONE*.456,14,8)
		for k in 48:
			var u:=lead.normalized().rotated(axis,(k+.5)*TAU/48.)
			_solid(core+u*r,Vector3(.75,.53,TAU*r/48.),Basis(axis,u,axis.cross(u)))
	_paint(BRASS,GILT)
	f.ball(core,Vector3.ONE*1.45,32,20)
	_solid(core,Vector3.ONE*2.36)
	_solid(core,Vector3(.34,22.6,.34),Basis(Z,-PI*.25))
	f.rod(core-Vector3(8.,8.,0),core+Vector3(8.,8.,0),.19,.12,12)
	var prev:=core
	for j in 7:
		var pt:Vector3=core+[Vector3(-6,2,1),Vector3(-4,4,1),Vector3(-2,4.67,-1),Vector3(.3,3.8,-1),Vector3(3,3.8,.1),Vector3(3.9,.75,0),Vector3(1,-.81,-.43)][j]
		if j:f.rod(pt,prev,.052,.052,6)
		_paint(BRASS,LAMP)
		f.ball(pt,Vector3.ONE*.36)
		prev=pt
		_paint(BRASS,GILT)
	for k in 32:
		var v:=Basis(Y,TAU*k/32.).z
		var w:=Basis(Y,TAU*(k+1)/32.).z
		for band in [Vector4(10.3,0,9.8,.84),Vector4(9.01,.84,8.61,1.35),Vector4(4.58,1.35,3.28,3.12)]:
			var h:Vector4=band
			_quad(v*h.x+Y*h.y,w*h.x+Y*h.y,w*h.z+Y*h.w,v*h.z+Y*h.w)
			hull.append_array(PackedVector3Array([Y*h.w,w*h.z+Y*h.w,v*h.z+Y*h.w]))

func _compound()->void:
	_place("arch",Vector3(0,-15,111),1.07)
	for side:float in [-1.,1.]:
		_plant(Vector3(side*12.,-15,120),1.1)
		_plant(Vector3(side*11.,-15,105),.81)
		for k in 4:
			_plant(Vector3(side*(31.-k*2.17),0.,21.+k*2.06),rng.randf_range(.92,1.27))
		_plant(Vector3(side*20.,0.,-30.),1.26)
		for j in 3:_flag(Vector3(side*18,0,-12+j*13),side,.95)
		for j in 5:_lamp(Vector3(side*12.4,0,-8.+j*8.),1.24)
	if index==0:
		_place("hall",Vector3(0,0,-23.5),1.39)
		for s:float in [-1.,1.]:
			_place("hall",Vector3(28.4*s,0,-3.),.91,-s*PI*.5)
			_place("pavilion",Vector3(26.*s,0,17.),.83)
			_place("pagoda",Vector3(26.*s,0,-23.),.68)
		core=Y*.23
		_paint(BLACK,PAVING)
		f.rod(O,Y*.154,8.16,8.,72)
		_solid(Y*.069,Vector3(12.1,.158,12.1))
		for i in 8:
			var b:=Basis(Y,TAU*i/8.)
			_paint(BRASS,GILT)
			for j in 3:
				if i&(1<<j):
					for s:float in [-1.,1.]:f.box(b*Vector3(s*.62,.16,5.7+j*.45),Vector3(.97,.025,.193),b)
				else:f.box(b*Vector3(0,.16,5.7+j*.45),Vector3(2.31,.025,.193),b)
	elif index==1:
		_place("hall",Vector3(-5,0,-24.),1.27)
		_place("pagoda",Vector3(22,0,-22.),1.27)
		_place("hall",Vector3(-29.,0,-4.),.82,PI*.5)
		core=Vector3(0,.15,-2.)
		_paint(BLACK)
		f.rod(core-Y*.15,core,6.3,6.2,32)
		_solid(core-Y*.09,Vector3(9,.17,9))
		for side:float in [-1.,1.]:
			for j in 4:
				var p:=Vector3(side*(17.9+j*3.8),0.,12.)
				var height:=.67+.55*j
				var depth:=22.-j*2.
				_paint(GREY,MASON)
				f.bevel(p+Y*height*.5,Vector3(3.92,height,depth))
				_paint(Color("413522"),BED)
				f.box(p+Y*height,Vector3(3.61,.21,depth-.24))
				_solid(p+Y*height*.5,Vector3(3.83,height+.11,depth))
				for n in 39:
					var q:=p+Vector3(rng.randf_range(-1.57,1.57),height+.1,rng.randf_range(-.46,.46)*depth)
					planting.append(Transform3D(Basis(Y,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.37,2.41)),q))
	else:
		_place("hall",Vector3(0.,0.,-26.4),1.08)
		for s:float in [-1.,1.]:
			_place("pavilion",Vector3(26.*s,0.,8.),1.48)
			_place("pagoda",Vector3(27.*s,0.,-21.),.87)
		_astrolabe()
	_paint(BRASS,GILT)
	for r in [11.08,11.44,15.7]:f.ring(Y*.012,Y,r,.042,120,7)
