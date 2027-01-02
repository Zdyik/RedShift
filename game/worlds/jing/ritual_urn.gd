extends RefCounted
## The standing incense ding. All distances here precede the gate's 1.55
## scale. The three mask centres and the three feet share the same axes.
const Forge=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const AXIS:=PI*.5+.27-TAU/3.
const SHELL:=[
	Vector2(.012,.702),Vector2(.42,.71),Vector2(.552,.733),Vector2(.665,.765),
	Vector2(.739,.802),Vector2(.798,.851),Vector2(.83,.913),Vector2(.848,.995),
	Vector2(.851,1.063),Vector2(.847,1.14),Vector2(.837,1.194),Vector2(.812,1.243),
	Vector2(.787,1.271),Vector2(.775,1.291),Vector2(.755,1.31),Vector2(.741,1.341),
	Vector2(.742,1.393),Vector2(.763,1.416),Vector2(.815,1.439),Vector2(.838,1.447)]
const LIP:=[
	Vector2(.802,1.431),Vector2(.842,1.438),Vector2(.858,1.447),Vector2(.862,1.458),
	Vector2(.858,1.468),Vector2(.847,1.473),Vector2(.845,1.499),Vector2(.859,1.502),
	Vector2(.869,1.516),Vector2(.865,1.535),Vector2(.853,1.545),Vector2(.834,1.548),
	Vector2(.82,1.545),Vector2(.79,1.542),Vector2(.774,1.546),Vector2(.741,1.545),
	Vector2(.728,1.534)]
enum {BODY, RIDGE, RIM, FOOT, HANDLE, INNER, EYE, FILET}
var f:Forge
var near:bool
var far:bool
var segments:int

func _bronze(zone:int,polished:=false):
	f.pivot=Vector2(-48,zone)
	if polished:f.paint(Color("956d42"),.41,.71,0.,26)
	else:f.paint(Color("575441"),.58,.55,0.,25)

func build(forge:Forge,close:bool,distant:bool):
	f=forge
	near=close
	far=distant
	segments=84 if near else (18 if far else 32)
	f.paint(Color("5d6567"),.76,0.,0.,27)
	if far:
		f.rod(Vector3.ZERO,Y*.272,.958,.843,segments)
	else:
		f.rod(Y*.239,Y*.272,.858,.843,segments)
		f.turned(Vector3.ZERO,[Vector2(.956,.0),Vector2(.962,.054),Vector2(.948,.069),
			Vector2(.91,.082),Vector2(.902,.095),Vector2(.882,.105),
			Vector2(.874,.131),Vector2(.875,.165),Vector2(.899,.174),
			Vector2(.903,.193),Vector2(.894,.201),Vector2(.888,.235),
			Vector2(.843,.272)],segments)
	var bronze_start:=f._pos.size()
	_bronze(BODY)
	f.turned(Vector3.ZERO,SHELL if not far else [SHELL[0],SHELL[4],SHELL[7],SHELL[10],SHELL[15],SHELL[-1]],segments)
	_bronze(RIM,true)
	f.turned(Vector3.ZERO,LIP if not far else [LIP[0],LIP[2],LIP[10],LIP[-1]],segments)
	_bronze(INNER)
	f.turned(Vector3.ZERO,[Vector2(.691,1.39),Vector2(.712,1.46),LIP[-1]],segments,Basis.IDENTITY,true)
	if not far:
		_bronze(FILET,true)
		for row in [Vector3(.802,.862,.016),Vector3(.82,.891,.009),
				Vector3(.781,1.282,.014),Vector3(.759,1.314,.009),Vector3(.754,1.405,.012)]:
			f.ring(Y*row.y,Y,row.x,row.z,segments,7 if near else 4)
	for i in 3:
		var angle:=AXIS+i*TAU/3.
		_foot(angle)
		if not far:_mask(angle)
	for sign_x in [-1.,1.]:_handle(sign_x)
	if near:
		# Carry the same slight casting distortion through every attached
		# ridge and band. Keep the stone course planar and independent.
		for i in range(bronze_start,f._pos.size()):
			var p:=f._pos[i]
			var phase:=atan2(p.x,p.z)
			var warp:=.0023*sin(7.*phase+2.3*p.y)+.0011*sin(16.*phase-8.*p.y)
			f._pos[i]=p+Vector3(p.x*warp,.0008*sin(21.*phase+p.y*11.),p.z*warp)
	f.pivot=Vector2.INF
	_incense()

# Cast bosses use a single vertex at each pole. The cap fans meet the
# shoulder with continuous normals and no zero-area tips.
func _boss(centre:Vector3,radii:Vector3,sides:int,rows:int,turn:Basis):
	var top:=f._pos.size()
	var bottom:=top+1+(rows-1)*sides
	f._v(centre+turn.y*radii.y,turn.y,Vector2.ZERO,f.pivot)
	for row in range(1,rows):
		var theta:=PI*row/rows
		for j in sides:
			var phi:=TAU*j/sides
			var d:=Vector3(sin(theta)*cos(phi),cos(theta),sin(theta)*sin(phi))
			f._v(centre+turn*(d*radii),turn*(d/radii).normalized(),Vector2(d.x,d.y),f.pivot)
			var a:=top+1+(row-1)*sides+j
			var b:=top+1+(row-1)*sides+(j+1)%sides
			if row==1:f._idx.append_array(PackedInt32Array([top,a,b]))
			if row==rows-1:f._idx.append_array(PackedInt32Array([a,bottom,b]))
			else:f._idx.append_array(PackedInt32Array([a,a+sides,b,b,a+sides,b+sides]))
	f._v(centre-turn.y*radii.y,-turn.y,Vector2.ZERO,f.pivot)

func _foot(angle:float):
	var frame:=Basis(Y,angle)
	var foot:=frame.z*.581+Y*.263
	var axis:=(Y*.578-frame.z*.13).normalized()
	var tilt:=frame*Basis(X,-.221)
	_bronze(FOOT)
	if far:
		f.rod(foot,foot+axis*.601,.112,.168,8)
		return
	var first:=f._pos.size()
	f.turned(foot,[Vector2(.116,0),Vector2(.135,.019),Vector2(.135,.047),
		Vector2(.121,.061),Vector2(.103,.074),Vector2(.098,.121),
		Vector2(.111,.224),Vector2(.122,.333),Vector2(.137,.376),
		Vector2(.161,.394),Vector2(.166,.435),Vector2(.191,.492),Vector2(.188,.555)],
		28 if near else 14,tilt)
	# A splayed leg still has to bear flat on the stone.
	for i in range(first,f._pos.size()):
		var p:=f._pos[i]
		var rise:=(p-foot).dot(axis)
		p.y=lerpf(.263+rise,p.y,smoothstep(.0,.071,rise))
		f._pos[i]=p
	_bronze(FILET,true)
	for profile in [Vector3(.117,.066,.009),Vector3(.103,.126,.008),
			Vector3(.135,.37,.012),Vector3(.164,.428,.01)]:
		f.ring(foot+axis*profile.y,axis,profile.x,profile.z,22 if near else 11,6 if near else 4)
	if near:
		_bronze(FOOT)
		for j in 10:
			var ray:=(tilt*Basis(Y,j*TAU/10.)).z
			f.rod(foot+axis*.151+ray*.098,foot+axis*.365+ray*.124,.006,.017,7,false)
		_bronze(FILET,true)
		for j in 9:
			var rot:=tilt*Basis(Y,j*TAU/9.)
			_boss(foot+axis*.403+rot.z*.159,Vector3(.014,.013,.01),8,4,rot)

func _handle(side:float):
	# Open swing of the handle, with an outward cant. A rectangular cast
	# section turns through the stepped arch, including both bevels.
	var half:=[Vector2(.22,1.512),Vector2(.225,1.604),Vector2(.236,1.68),
		Vector2(.239,1.732),Vector2(.225,1.776),Vector2(.19,1.809),
		Vector2(.149,1.819),Vector2(.117,1.826),Vector2(.079,1.844),Vector2(0,1.849)]
	if far:half=[half[0],half[3],half[5],half[8],half[9]]
	var path:Array[Vector3]=[]
	for i in half.size()*2-1:
		var pt:Vector2=half[mini(i,2*half.size()-2-i)]
		var offset:=.754+.255*(pt.y-1.512)
		path.append(Vector3(side*offset,pt.y,pt.x if i<half.size() else -pt.x))
	if near:path=_rounded(path)
	var corners:=[Vector2(1.,-.68),Vector2(1.,.68),Vector2(.74,1.),Vector2(-.74,1.),
		Vector2(-1.,.68),Vector2(-1.,-.68),Vector2(-.74,-1.),Vector2(.74,-1.)]
	_bronze(HANDLE)
	var k:=f._pos.size()
	for i in path.size():
		var tangent:=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var b:=tangent.cross(X).normalized()
		var normal:=b.cross(tangent)
		for j in corners.size():
			var corner:Vector2=corners[j]
			var p:=path[i]+normal*.055*corner.x+b*.046*corner.y
			var n:=normal*pow(absf(corner.x),5.)*signf(corner.x)+b*pow(absf(corner.y),5.)*signf(corner.y)
			f._v(p,n.normalized(),Vector2(corner.y,i*.046),f.pivot)
			if i==0:continue
			var a:=k+8*(i-1)+j
			var c:=k+8*(i-1)+(j+1)%8
			f._idx.append_array(PackedInt32Array([a,a+8,c,c,a+8,c+8]))
	if far:return
	for sign_z:float in [-1.,1.]:
		var seat:=Vector3(.758*side,1.559,.22*sign_z)
		var frame:=Basis(Y,side*(PI*.5-.275*sign_z))
		_bronze(FOOT)
		f.bevel(seat,Vector3(.174,.081,.148),frame,.014)
		_bronze(FILET,true)
		f.bevel(seat+Y*.027,Vector3(.181,.021,.151),frame,.006)
		f.bevel(seat-Y*.022,Vector3(.193,.017,.163),frame,.006)
		var lug:=seat+frame.z*.081
		f.ring(lug,frame.z,.026,.007,16,6)
		_boss(lug,Vector3(.021,.021,.015),12 if near else 8,6 if near else 4,frame)
	if near:
		_bronze(FILET,true)
		for i:float in [-1.,0.,1.]:
			var centre:=path[path.size()/2]+Z*.072*i
			f.bevel(centre,Vector3(.126,.107,.017),Basis.IDENTITY,.005)

func _radius(y:float)->float:
	for i in range(1,SHELL.size()):
		var hi:Vector2=SHELL[i]
		if y>hi.y:continue
		var lo:Vector2=SHELL[i-1]
		return lerpf(lo.x,hi.x,inverse_lerp(lo.y,hi.y,y))
	return SHELL[-1].x

func _rounded(line:Array)->Array[Vector3]:
	var curve:Array[Vector3]=[]
	for j in line.size()-1:
		var a:Vector3=line[j]
		var b:Vector3=line[j+1]
		curve.append(a)
		curve.append(a.cubic_interpolate(b,line[maxi(j-1,0)],line[mini(j+2,line.size()-1)],.5))
	curve.append(line[-1])
	return curve

# Conform the chased ribbons directly to the shoulder. Path vertices are
# (azimuth in radians, height, half-width); the two skirts sink into the wall.
func _relief(angle:float,side:float,path:Array,depth:=1.):
	var mask:=[Vector2(-1.,-.23),Vector2(-.92,.34),Vector2(-.65,.78),
		Vector2(.65,.78),Vector2(.92,.34),Vector2(1.,-.23)]
	if near:path=_rounded(path)
	else:mask=[mask[0],Vector2(0,.94),mask[-1]]
	var k:=f._pos.size()
	var arc:=0.
	for i in path.size():
		var p:Vector3=path[i]
		var delta:Vector3=path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
		var t:=Vector2(delta.x*side*.836,delta.y).normalized()
		if i>0:arc+=p.distance_to(path[i-1])
		var tip:=i==0 or i==path.size()-1
		for j in mask.size():
			var section:Vector2=mask[j]
			var across:=section.x*p.z
			var y:=p.y+t.x*across
			var r:=_radius(y)
			var frame:=Basis(Y,angle+side*p.x-t.y*across/r)
			var slope:=(_radius(y+.006)-_radius(y-.006))/.012
			var n:=(frame.z-Y*slope).normalized()
			var out:=n.cross(frame.x*t.x+Y*t.y).normalized()
			var ridge:=section.y*p.z*depth
			var pos:=frame.z*r+Y*y+n*(ridge if not tip else -.004)
			var norm:=(n+out*section.x*pow(absf(section.x),4.)*2.).normalized()
			f._v(pos,norm,Vector2(section.x,arc),f.pivot)
			if i==0 or j==0:continue
			var a:=k+(i-1)*mask.size()+j-1
			var b:=a+mask.size()
			f._idx.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b]))

func _mask(angle:float):
	# The split flanges mark six mould joins. Three are the central ridges
	# of the confronting masks; the others divide the coiling tails.
	_bronze(RIDGE,true)
	for j in 2:
		_relief(angle+j*PI/3.,1.,[Vector3(0,.832,.013),Vector3(0,.874,.02),
			Vector3(0,.919,.031),Vector3(0,.966,.029),Vector3(0,1.06,.036),
			Vector3(0,1.158,.031),Vector3(0,1.215,.038),Vector3(0,1.254,.022),
			Vector3(0,1.284,.01)],1.97 if j==0 else 1.37)
	for s:float in [-1.,1.]:
		# Almond eyes in raised rims, with a second, darker bearing inside.
		var frame:=Basis(Y,angle+s*.194)
		var eye:=frame.z*.851+Y*1.073
		_bronze(FOOT)
		_boss(eye,Vector3(.106,.062,.026),18 if near else 10,7 if near else 5,frame)
		_bronze(EYE,true)
		f.ring(eye+frame.z*.022,frame.z,.044,.011,22 if near else 11,6)
		_boss(eye+frame.z*.021,Vector3(.033,.033,.028),14 if near else 9,7 if near else 5,frame)
		_bronze(RIDGE,true)
		_relief(angle,s,[Vector3(.024,1.095,.008),Vector3(.081,1.153,.026),
			Vector3(.143,1.187,.03),Vector3(.211,1.194,.033),Vector3(.298,1.174,.027),
			Vector3(.382,1.14,.025),Vector3(.456,1.137,.023),Vector3(.498,1.171,.025),
			Vector3(.474,1.21,.02),Vector3(.392,1.219,.014),Vector3(.36,1.185,.007)])
		_relief(angle,s,[Vector3(.039,1.058,.012),Vector3(.097,1.01,.024),
			Vector3(.18,.991,.019),Vector3(.253,.997,.017),Vector3(.321,1.037,.019),
			Vector3(.39,1.074,.027),Vector3(.477,1.082,.032),Vector3(.544,1.046,.027),
			Vector3(.626,.995,.026),Vector3(.696,.982,.029),Vector3(.758,.996,.021),
			Vector3(.786,1.046,.023),Vector3(.755,1.083,.016),Vector3(.701,1.067,.01)])
		if not near:continue
		_relief(angle,s,[Vector3(.028,.904,.01),Vector3(.076,.934,.02),
			Vector3(.171,.943,.019),Vector3(.255,.941,.016),Vector3(.331,.95,.014),
			Vector3(.428,1.005,.013),Vector3(.486,.993,.016),Vector3(.51,.952,.015),
			Vector3(.468,.93,.011),Vector3(.4,.933,.008)])
		_relief(angle,s,[Vector3(.536,1.228,.01),Vector3(.557,1.172,.016),
			Vector3(.595,1.13,.019),Vector3(.656,1.119,.021),Vector3(.74,1.147,.019),
			Vector3(.813,1.207,.017),Vector3(.883,1.219,.014),Vector3(.954,1.18,.007)])
		_relief(angle,s,[Vector3(.807,1.093,.012),Vector3(.867,1.137,.019),
			Vector3(.926,1.114,.021),Vector3(.951,1.049,.022),Vector3(.928,.973,.016),
			Vector3(.848,.925,.009)])

func _incense():
	f.paint(Color("716658"),.9,0.,0.,2)
	f.rod(Y*1.38,Y*1.412,.696,.704,segments)
	f.turned(Vector3.ZERO,[Vector2(.704,1.412),Vector2(.49,1.427),Vector2(.31,1.423),Vector2(.008,1.417)],segments)
	if far:return
	for i in 17:
		var ang:=i*2.39996
		var spoke:=Vector3(cos(ang),0.,sin(ang))
		var p:=spoke*(.065+.018*i)+Y*1.38
		var tip:=p+Y*(.51+.17*sin(3.39*i)+.061*cos(5.*i))+spoke*(.045+.113*absf(cos(i*3.61)))
		f.paint(Color("6f4329"))
		f.rod(p,tip,.008,.008,6,false)
		f.paint(Color("ea5620"),.76,0.,1.9)
		f.rod(tip,tip+Y*.013,.008,.008,6)
		f.paint(Color("a7a19a"),.94)
		f.rod(tip+Y*.013,tip+Y*(.034+.018*cos(ang))+spoke*.007,.008,.006,5)
