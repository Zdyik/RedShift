extends RefCounted
## Forged in the plane of the bay. The same dies run around the two
## platforms and across the nave, without columns in the transfer aisle.
const Forge = preload("res://scripts/relay_forge.gd")
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDES := [-1.,1.]
const BLACK := Color("202829")
const GREEN := Color("42524b")
const GUN := Color("62655e")
const METAL := Color("957451")
const SPAN := 5.6
const EAVE := 8.4
const HALF := 33.6

static func _bar(f:Forge,a:Vector3,c:Vector3,width:float,depth:float) -> void:
	var d := c-a
	var t := d.normalized()
	f.box((a+c)*.5,Vector3(d.length()+width*.16,width,depth),Basis(t,Z.cross(t),Z))

# The curved flanges sit on the plate. Each half starts tangent to the
# post, turns under the tie, and meets the opposite flange in a point.
static func _head(f:Forge,foot:Vector3,w:float,rise:float,depth:float,web:float,steps:int,
		subdivide:=false) -> void:
	for s:float in SIDES:
		var prev := foot+X*s*w
		for k in range(1,steps+1):
			var theta := (PI/3.)*k/steps
			var next := foot+X*(s*w*(2.*cos(theta)-1.))+Y*rise*(sin(theta)/.8660254)
			_bar(f,prev,next,web,depth)
			if subdivide and k%2==0 and k<steps and (k*4<steps or k*3>=2*steps):
				_bar(f,next,Vector3(next.x,foot.y+rise,next.z),web*.46,depth*.42)
			prev=next

static func _arcade(wide:bool,fine:bool) -> ArrayMesh:
	var f := Forge.new()
	var r := SPAN if wide else SPAN*.5
	var spring := 4.25 if wide else 4.9
	var rise := 8.055-spring
	var p := Y*spring
	var n := (12 if wide else 8) if fine else 6
	f.paint(BLACK.srgb_to_linear())
	_head(f,p,r,rise,.286,.243,n,true)
	f.box(Y*8.261,Vector3(r*2.,.18,.314))
	f.paint(GREEN.srgb_to_linear())
	_head(f,p,r-.173,rise-.209,.349,.119,n)
	if fine:
		f.paint(METAL.srgb_to_linear())
		_head(f,p,r-.099,rise-.118,.304,.033,n)
		f.paint(GUN.srgb_to_linear())
		f.box(Y*8.171,Vector3(r*2.,.067,.347))
	# Two cast shoulder panels sit between the braces. Leave the web
	# pierced so the steam behind reads through it at eye level.
	for side:float in SIDES:
		var boss := Vector3(side*(r-(1.19 if wide else .74)),7.387,0)
		var wheel := .602 if wide else .467
		f.paint(GUN.srgb_to_linear())
		f.ring(boss,Z,wheel,.061,16 if fine else 10,4)
		if fine:
			f.paint(METAL.srgb_to_linear())
			for j in 4:
				var ray := Y.rotated(Z,j*PI*.5)
				f.ring(boss+ray*wheel*.529,Z,wheel*.384,.027,9,4)
			f.paint(BLACK.srgb_to_linear())
			f.rod(boss-Z*.105,boss+Z*.105,wheel*.152,-1.,8)
		f.paint(BLACK.srgb_to_linear())
		f.box(boss+Y*((8.23-boss.y+wheel)*.5),Vector3(.131,8.23-boss.y-wheel,.223))
		f.box(boss+X*(side*(r-absf(boss.x)+wheel)*.5),Vector3(r-absf(boss.x)-wheel,.119,.184))
	f.paint(METAL.srgb_to_linear())
	f.turned(Y*8.015,[Vector2(.009,-.562),Vector2(.122,-.349),Vector2(.081,-.256),
		Vector2(.097,-.176),Vector2(.209,-.099),Vector2(.175,.189)],10 if fine else 6)
	return f.mesh()

static func _post(fine:bool) -> ArrayMesh:
	var f := Forge.new()
	# The platform surface is at +.20 m. Wrap a new socket over the post
	# and turn its rim into the first existing brass band, clear of seats.
	f.paint(BLACK.srgb_to_linear())
	f.turned(Vector3.ZERO,[Vector2(.381,.192),Vector2(.404,.25),Vector2(.398,.321),
		Vector2(.308,.493),Vector2(.315,1.232),Vector2(.355,1.318),Vector2(.262,1.482)],12)
	f.paint(GREEN.srgb_to_linear())
	for h:float in [4.348,6.942,7.886]:
		f.turned(Y*h,[Vector2(.24,-.265),Vector2(.296,-.128),
			Vector2(.382,-.063),Vector2(.385,.047),Vector2(.312,.11),
			Vector2(.248,.14)],12)
	f.box(Y*4.61,Vector3(.622,.406,.564))
	if fine:
		f.paint(GUN.srgb_to_linear())
		for j in 8:
			var ray := X.rotated(Y,(j+.5)*PI*.25)
			f.rod(ray*.243+Y*1.523,ray*.243+Y*4.145,.033,-1.,5,false)
			f.rod(ray*.315+Y*.514,ray*.315+Y*1.267,.025,-1.,5,false)
		f.paint(METAL.srgb_to_linear())
		for s:float in SIDES:
			f.rod(Z*s*.251+Y*4.61,Z*s*.323+Y*4.61,.129,.091,8)
	return f.mesh()

# Curved bracket between a platform post and the transverse tie.
static func _knee(fine:bool) -> ArrayMesh:
	var f := Forge.new()
	var prev := Y*4.62
	var n := 9 if fine else 5
	for j in range(1,n+1):
		var a := PI*.5*j/n
		var t := Vector3(3.84*(1.-cos(a)),4.62+3.71*sin(a),0.)
		f.paint(BLACK.srgb_to_linear())
		_bar(f,prev,t,.228,.163)
		if fine:
			f.paint(GREEN.srgb_to_linear())
			_bar(f,prev+Y*.107-X*.109,t+Y*.107-X*.109,.086,.224)
		prev=t
	# A pierced triangle carries the point load into the upper collar.
	var eye := Vector3(.755,7.528,0.)
	f.paint(GUN.srgb_to_linear())
	f.ring(eye,Z,.482,.076,16 if fine else 10,4)
	f.box(eye+Y*.658,Vector3(.163,.379,.209))
	f.box(eye-X*.54,Vector3(.488,.111,.223))
	if fine:
		f.paint(METAL.srgb_to_linear())
		for j in 3:
			var dir := Y.rotated(Z,j*TAU/3.)
			f.ring(eye+dir*.235,Z,.202,.035,11,4)
	return f.mesh()

# Split saddle bolts the lantern cup to both cheeks of the tie. Keep the
# full light opening below its existing cap, 7.94 m above the datum.
static func _saddle() -> ArrayMesh:
	var f := Forge.new()
	f.paint(BLACK.srgb_to_linear())
	f.turned(Vector3.ZERO,[Vector2(.304,7.958),Vector2(.388,8.021),
		Vector2(.489,8.104),Vector2(.523,8.151),Vector2(.47,8.174)],14)
	f.box(Y*8.304,Vector3(1.02,.164,.426))
	for s:float in SIDES:
		f.paint(GREEN.srgb_to_linear())
		var cheek := X*.418*s
		f.box(cheek+Y*8.417,Vector3(.139,.321,.279))
		var low := Vector3(.434*s,8.081,0)
		var seat := Vector3(1.65*s,8.389,0)
		var prev := low
		for j in range(1,6):
			var t := j*.2
			var next := low.lerp(seat,t)-Y*(1.09*t*(1.-t))
			_bar(f,prev,next,.086,.101)
			prev=next
		f.paint(METAL.srgb_to_linear())
		f.rod(cheek+Y*8.449-Z*.166,cheek+Y*8.449+Z*.166,.052,-1.,6)
		f.ring(Vector3(.925*s,8.166,0),Z,.161,.028,12,4)
	return f.mesh()

# The end screen is stepped down following the curve of the actual rib.
# Light enters through six stained lancets. The central rose and upper
# ventilating space are open, as are the sweep and the apron below the tie.
const MULLIONS := [2.046,4.418,6.787,9.156]
const TOPS := [15.361,14.455,12.993]
const SILL := 9.272

static func _screen(fine:bool) -> ArrayMesh:
	var f := Forge.new()
	var center := Y*12.74
	f.paint(BLACK.srgb_to_linear())
	_head(f,Y*12.27,MULLIONS[0],3.648,.275,.181,10 if fine else 6)
	f.ring(center,Z,1.67,.133,40 if fine else 24,6)
	f.paint(METAL.srgb_to_linear())
	f.ring(center+Z*.096,Z,1.756,.041,40 if fine else 24,5)
	for i in 12:
		var ray := Y.rotated(Z,i*PI/6.)
		f.paint(GUN.srgb_to_linear())
		f.rod(center+ray*1.305,center+ray*1.65,.052,-1.,6,false)
		if fine:
			f.paint(METAL.srgb_to_linear())
			var pin := center+Z*.111+ray*1.671
			f.rod(pin,pin+Z*.063,.065,.045,7)
	f.paint(BLACK.srgb_to_linear())
	# One small, two-light opening below the illuminated dial.
	_head(f,Y*9.59,1.044,1.483,.138,.119,6)
	f.box(Y*9.786,Vector3(.111,2.493,.131))
	f.box(Y*(SILL-.12),Vector3(18.41,.212,.254))
	for s:float in SIDES:
		f.paint(GREEN.srgb_to_linear())
		for j in (3 if fine else 1):
			f.box(Vector3(s*5.298,8.697+j*.139,.0),
				Vector3(9.018,.077 if fine else .385,.236),Basis(X,.54 if fine else 0.))
		for j in MULLIONS.size():
			var x := s*float(MULLIONS[j])
			var head := EAVE+7.64*sqrt(1.-x*x/(10.34*10.34))
			var h := head-8.489
			f.paint(BLACK.srgb_to_linear())
			f.box(Vector3(x,head-.5*h,0.),Vector3(.177,h,.317))
			if fine:
				f.paint(GREEN.srgb_to_linear())
				f.rod(Vector3(x,SILL,.157),Vector3(x,head,.157),.045,-1.,6)
				f.paint(METAL.srgb_to_linear())
				for level:float in [SILL,head-.189]:
					f.box(Vector3(x,level,0.),Vector3(.278,.147,.394))
			if j==3: break
			var r := (float(MULLIONS[j+1])-float(MULLIONS[j]))*.5
			var rise := r*1.517
			var spring := X*(x+s*r)+Y*(float(TOPS[j])-rise)
			f.paint(GREEN.srgb_to_linear())
			_head(f,spring,r,rise,.201,.149,8 if fine else 5)
			var foot := Vector3(spring.x,SILL,0.)
			_bar(f,foot,spring+Y*.361,.133,.185)
			var lintel := spring-Y*.19
			_bar(f,lintel-X*r,lintel+X*r,.121,.191)
			if fine:
				f.paint(GUN.srgb_to_linear())
				for hand:float in SIDES:
					_head(f,lintel+X*(r*.5*hand),r*.5,.87,.139,.071,5)
					_bar(f,spring+X*(.51*hand)+Y*.679,spring+X*(.233*hand)+Y*.754,.063,.092)
				_bar(f,spring+Y*1.185,spring+Y*rise,.085,.128)
				f.paint(METAL.srgb_to_linear())
				f.ring(spring+Y*.91,Z,.293,.037,15,4)
		# Post pair under the rose resting on the same bottom tie.
		f.paint(GREEN.srgb_to_linear())
		f.box(Vector3(s*1.042,9.978,0.),Vector3(.129,2.974,.156))
	f.paint(BLACK.srgb_to_linear())
	f.box(Y*8.64,Vector3(21.624,.198,.38))
	return f.mesh()

static func _lights() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in SIDES:
		for j in 3:
			var r := (float(MULLIONS[j+1])-float(MULLIONS[j]))*.5
			var x := side*(float(MULLIONS[j])+r)
			var h := float(TOPS[j])-r*1.517
			var edge := PackedVector3Array([Vector3(x-r,SILL,0.)])
			for i in range(-8,9):
				var t := PI*(8-absi(i))/24.
				var y := h+r*1.517*sin(t)/.8660254
				edge.append(Vector3(x+signi(i)*r*(2.*cos(t)-1.),y,0.))
			edge.append(Vector3(x+r,SILL,0.))
			for i in edge.size():
				for s:int in [-1,1]:
					for p:Vector3 in [Vector3(x,h-.176,0.),edge[i],edge[posmod(i+s,edge.size())]]:
						st.set_normal(Z*s)
						st.add_vertex(p)
	return st.commit()

static func install(b:Batch,lod:int) -> void:
	var stock := b.palette.meshes as Dictionary
	var fine := lod==0
	var tag := "_close" if fine else "_distant"
	if not stock.has("shed_light"):
		stock.shed_light=_lights()
		var glass := b.palette.roof_glass.duplicate() as ShaderMaterial
		glass.set_shader_parameter("fanlight",true)
		b.palette.end_screen=glass
	if not stock.has("shed_screen"+tag):
		stock["shed_screen"+tag]=_screen(fine)
		stock["shed_nave"+tag]=_arcade(true,fine)
	if lod<=1 and not stock.has("shed_arch"+tag):
		stock["shed_arch"+tag]=_arcade(false,fine)
		stock["shed_knee"+tag]=_knee(fine)
		stock["shed_post"+tag]=_post(fine)
	if fine:
		if not stock.has("shed_saddle"): stock.shed_saddle=_saddle()
		for j in range(-6,7):
			b.part("shed_saddle",X*j*SPAN,Vector3.ONE,Color.WHITE,"iron",Basis(Y,PI*.5))
	for s:float in SIDES:
		var turn := Basis(Y,s*PI*.5)
		var end := X*(HALF+.124)*s
		b.part("shed_screen"+tag,end,Vector3.ONE,Color.WHITE,"iron",turn)
		b.part("shed_light",end-X*s*.038,Vector3.ONE,Color.WHITE,"end_screen",turn)
		var wall := Z*11.2*s
		b.part("shed_nave"+tag,wall,Vector3.ONE,Color.WHITE,"iron")
		if lod>1: continue
		for j in range(-6,7):
			if j==0: continue
			var p := X*j*SPAN+wall
			b.part("shed_post"+tag,p,Vector3.ONE,Color.WHITE,"iron")
			b.part("shed_knee"+tag,p,Vector3.ONE,Color.WHITE,"iron",turn)
			if absi(j)<6:
				b.part("shed_arch"+tag,p+X*signi(j)*SPAN*.5,Vector3.ONE,Color.WHITE,"iron")
