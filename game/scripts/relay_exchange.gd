extends RefCounted
## Trade Canyon. Parts are merged into the existing structure and rotor.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BLUE := Color("253545")
const STEEL := Color("85949b")
const BRASS := Color("ba7947")
const TEAL := Color("77dec2")
const AMBER := Color("ffc476")

static func vessel(f:F,o:Vector3,side:float,k:int,hot:bool) -> void:
	if f.is_cached(): return
	var band:=AMBER if hot else TEAL
	var turn:=Basis(Y,-side*PI*.5+.09*(k-2))
	var front:=turn.z
	var shell:=Color("82614d") if hot else Color("477c75")
	f.paint(shell.lightened(.06*(k%3)),.43,.36)
	f.turned(o,[Vector2(.88,.18),Vector2(1.07,.33),Vector2(1.15,.6),
		Vector2(1.15,4.19),Vector2(1.1,4.4),Vector2(.76,4.73),Vector2(.36,4.79)],24)
	f.paint(BLUE,.37,.63)
	f.rod(o,o+Y*.36,1.18,1.12,20)
	f.rod(o+Y*4.64,o+Y*4.86,.79,.65,20)
	for h:float in [.57,3.94]:
		f.paint(STEEL,.34,.67)
		f.rod(o+Y*(h-.086),o+Y*(h+.086),1.19,1.19,24,false)
		f.paint(BLUE,.44,.61)
		f.ring(o+Y*(h-.116),Y,1.147,.032,24,4)
	for j in 3:
		var b:=turn*Basis(Y,(j-1)*.84)
		var p:=o+b.z*1.154
		f.paint(BLUE,.42,.61)
		f.box(p+Y*2.26,Vector3(.125,3.78,.116),b)
		f.paint(BRASS if hot else STEEL,.31,.62)
		f.rod(p+Y*.47+b.z*.081,p+Y*4.12+b.z*.081,.041,-1.,7)
		for y:float in [.57,3.94]:
			f.box(p+Y*y+b.z*.055,Vector3(.203,.163,.194),b)
	var gauge:=o+front*1.305
	f.paint(BLUE,.38,.4)
	f.bevel(gauge+Y*2.18,Vector3(.319,1.97,.13),turn,.032)
	f.paint(STEEL,.39,.56)
	f.box(gauge+Y*2.18+front*.074,Vector3(.204,1.77,.032),turn)
	f.paint(band,.31,.1,.66)
	var level:=.68+.17*((k*3+int(side)+5)%5)
	f.box(gauge+Y*(1.32+level*.5)+front*.099,Vector3(.085,level,.029),turn)
	f.paint(BRASS,.28,.6)
	f.rod(gauge+Y*3.42-front*.24,gauge+Y*3.42+front*.031,.19,.172,14)
	f.paint(BLUE,.41,.29)
	f.rod(gauge+Y*3.42+front*.032,gauge+Y*3.42+front*.045,.141,-1.,14)
	f.paint(band,.45,.2,.53)
	f.box(gauge+Y*3.42+front*.058,Vector3(.026,.205,.016),turn*Basis(Z,k*.49-.84))
	if hot: return
	f.paint(Color("67523b"),.66)
	f.rod(o+Y*4.73,o+Y*6.22,.147,.092,9)
	for j in 8:
		var b:=Basis(Y,j*2.4+k*.81)
		var p:=o+Y*(5.36+.11*j)
		for i in 5:
			var u:=i*.2
			var v:=u+.2
			var a:=p+b.z*(u*1.9)+Y*(u*(2.2+.11*j)-u*u*2.38)
			var c:=p+b.z*(v*1.9)+Y*(v*(2.2+.11*j)-v*v*2.38)
			var w:=b.x*(.032+.31*sin(u*PI))
			var t:=b.x*(.032+.31*sin(v*PI))
			for s:float in [-1.,1.]:
				f.paint(Color("537e4f").lightened(.11*v+.04*s),.53)
				_quad(f,a,c,c+s*t-Y*t.length()*.38,a+s*w-Y*w.length()*.38,Y)
				f.paint(Color("37644b").lightened(.12*v),.61)
				_quad(f,a,c,c+s*t-Y*t.length()*.38,a+s*w-Y*w.length()*.38,-Y)

static func dais(f:F,hot:bool) -> void:
	if f.is_cached(): return
	f.paint(BLUE,.37,.52)
	f.turned(Vector3.ZERO,[Vector2(3.37,.0),Vector2(3.38,.22),Vector2(3.21,.31),
		Vector2(3.21,.89),Vector2(3.36,.94),Vector2(3.32,1.075),Vector2(3.22,1.12),Vector2(.0,1.12)],48)
	f.paint(BRASS,.34,.7)
	f.ring(Y*.93,Y,3.32,.048,48,5)
	f.ring(Y*1.12,Y,2.62,.036,48,5)
	f.rod(Y*1.12,Y*1.28,.97,.81,32)
	f.paint(STEEL,.32,.6)
	f.rod(Y*1.28,Y*1.32,.68,.69,28)
	for i in 16:
		var b:=Basis(Y,i*TAU/16.)
		f.paint(STEEL,.39,.64)
		f.box(b.z*3.19+Y*.582,Vector3(.145,.55,.121),b)
		f.rod(b.z*2.86+Y*1.113,b.z*2.86+Y*1.14,.055,.046,6)
		if i%2==0:
			f.paint(AMBER if hot else TEAL,.38,.12,.85)
			f.ring(Y*1.124,Y,1.63,.027,5,5,i*PI/8.,(i+1.4)*PI/8.)

# Flat-cut facets with explicit winding and physical-scale surface UVs.
static func _quad(f:F,a:Vector3,b:Vector3,c:Vector3,d:Vector3,outward:Vector3) -> void:
	var n:=(b-a).cross(d-a).normalized()
	var flipped:=n.dot(outward)<.0
	if flipped:n = -n
	var k:=f._pos.size()
	var end:=Vector2(a.distance_to(b),a.distance_to(d))
	var span:=Vector2(1e3,1e3)
	f._v(a,n,Vector2.ZERO,span)
	f._v(b,n,Vector2(end.x,0.),span)
	f._v(c,n,end,span)
	f._v(d,n,Vector2(0.,end.y),span)
	f._idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3] if flipped else [k,k+2,k+1,k,k+3,k+2]))

static func _blade(b:Basis,t:float,x:float,j:int) -> Vector3:
	var r:=.215+1.03*sin(t*PI*.71)+.18*t*cos(4.*j)
	var w:=.046+.259*pow(maxf(.0,sin(PI*t)),.8)
	var reach:=3.36+.24*sin(j*4.15)
	return b*(Vector3(x*w+.16*t*t,-2.+t*reach,r-w*.39*absf(x)+.076*cos(t*6.1)))

static func pod(f:F) -> void:
	f.paint(Color("44532b"),.57)
	f.turned(Vector3.ZERO,[Vector2(.092,-2.36),Vector2(.335,-2.09),
		Vector2(.64,-1.74),Vector2(.58,-1.38),Vector2(.0,-1.33)],24)
	for j in 9:
		var b:=Basis(Y,j*TAU/9.)
		for i in 9:
			var u:=i/9.
			var v:=(i+1)/9.
			var a:=_blade(b,u,.0,j)
			var c:=_blade(b,v,.0,j)
			for s:float in [-1.,1.]:
				var left:=_blade(b,u,s,j)
				var right:=_blade(b,v,s,j)
				var tone:=Color("1b6453").lerp(Color("9ebf59"),v*.56+.11*s+.1*cos(j*4.))
				f.paint(tone,.43,.02)
				_quad(f,a,c,right,left,b.z)
				f.paint(tone.lightened(.16),.51)
				_quad(f,a,c,right,left,-b.z)
				if i>1 and i<8:
					f.paint(Color("8fb362"),.45)
					f.rod(a+b.z*.008,right+b.z*.008,.013,.005,4,false)
			f.paint(Color("cedb92"),.44,.01)
			f.rod(a,c,.025,.021,5,false)
	f.paint(Color("ffdb8b"),.32,.08,.68,F.PULSE)
	f.ball(Y*.43,Vector3(.73,1.18,.73),21,12)
	for i in 13:
		var b:=Basis(Y,i*2.4)
		var p:=b.z*.62+Y*(.35+.77*sin(i*2.4))
		f.paint(Color("ef9b43"),.41,.13)
		f.ball(p,Vector3(.143,.273,.144),8,6,b)

static func _facet(f:F,a:Vector3,b:Vector3,c:Vector3,outward:Vector3) -> void:
	var n:=(b-a).cross(c-a).normalized()
	var flipped:=n.dot(outward)<.0
	if flipped: n = -n
	var k:=f._pos.size()
	var span:=Vector2(1e3,1e3)
	f._v(a,n,Vector2.ZERO,span)
	f._v(b,n,Vector2(a.distance_to(b),.0),span)
	f._v(c,n,Vector2(.0,a.distance_to(c)),span)
	f._idx.append_array(PackedInt32Array([k,k+1,k+2] if flipped else [k,k+2,k+1]))

static func crystal(f:F) -> void:
	for i in 2:
		var axis:=Basis(Y,1.57*i+.37)*X
		f.paint(BRASS,.26,.73)
		f.ring(Vector3.ZERO,axis,2.24-.16*i,.073,48,7)
		f.paint(AMBER,.39,.04,.76)
		for j in 4:
			f.ring(Vector3.ZERO,axis,2.15-.16*i,.019,9,5,j*PI*.5,j*PI*.5+.78)
	f.paint(Color("ffc574"),.22,.07,1.26,F.PULSE)
	f.turned(Vector3.ZERO,[Vector2(.03,-1.52),Vector2(.53,-.87),Vector2(.65,.48),
		Vector2(.55,.84),Vector2(.24,1.29),Vector2(.03,1.68)],9)
	for j in 9:
		var b:=Basis(Y,j*TAU/9.)
		var lean:=.21*sin(4.76*j)
		# The opposing shoulder cuts expose a narrow window onto the core.
		var offset:=.06*cos(4.76*j)
		var profile:=[Vector3(.22,-1.52,.063),Vector3(.78,-.82+lean,.201),
			Vector3(.99,-.26+lean,.263),Vector3(.89,.58+lean,.196),Vector3(.41,1.31+lean,.073)]
		for i in 4:
			var p:Vector3=profile[i]
			var q:Vector3=profile[i+1]
			for s:float in [-1.,1.]:
				var a:=b.z*(p.x+.18)+Y*p.y+b.x*(offset if i==3 else .0)
				var c:=b.z*(q.x+.18)+Y*q.y+b.x*(offset if i==2 else .0)
				var left:=b.z*p.x+Y*p.y+b.x*p.z*s
				var right:=b.z*q.x+Y*q.y+b.x*q.z*s
				var tone:=Color("67273b").lerp(Color("f89346"),.19+.29*(s+1.)+.11*sin(3.5*j+i))
				f.paint(tone,.19+.048*(i%2),.27)
				if i>=2:
					_facet(f,a,c,left,b.z)
					f.paint(tone.lerp(Color("ffd591"),.22+.1*s),.15,.21)
					_facet(f,c,right,left,b.z)
				else:
					_quad(f,a,c,right,left,b.z)
				f.paint(Color("ce542a"),.26,.17,.29 if i>=2 else .15)
				_quad(f,left,right,right-b.z*.124,left-b.z*.124,b.x*s)
