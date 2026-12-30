extends RefCounted
## Reuse Jinglan's photographed shoot atlas, but grow each tuft on the cold
## forest's own whorls. Far branches have the same angles as the living tips.
const UP := Vector3.UP
const TURN := 2.39996323

static func bind(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("tufts",preload("../jing/trees/bough_atlas.res"))
	mat.set_shader_parameter("broad",preload("../jing/materials/forest/island_tree_02_leaves_diff_1k.jpg"))
	mat.set_shader_parameter("broad_a",preload("../jing/materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
	mat.set_shader_parameter("broad_n",preload("../jing/materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))

# Two or three rings give the needle fan a narrow woody base, bent midrib
# and independently twisting tip. This geometry never faces the camera.
static func tuft(h,p: Vector3,v: Vector3,side: Vector3,hue: Color,wind: float,
		conifer: bool,deciduous: bool,drape: bool) -> void:
	var seed := p.x*4.71+p.y*2.52+p.z*2.9+v.x*4.09+side.z
	var cell := posmod(roundi(seed*7.97),8)
	var row := cell>>2 if conifer else (3 if drape else 2)
	var tag := 8. if conifer else (9. if deciduous else 10.)
	var axis := v.normalized()
	var span := side.slide(axis).normalized()
	var width := side.length()
	var fall := UP*(.095 if conifer else -.046)*minf(2.,v.length())
	if drape: fall=axis.cross(span)*.143
	var sections := 2 if h.level==0 and (v.length_squared()>.41 or drape) else 1
	var outward := Vector3(p.x,0.,p.z).normalized()
	var normal := (UP*.72+outward*.49+axis*.39).normalized()
	for j in sections+1:
		var f := float(j)/sections
		var turn := span.rotated(axis,sin(seed)*.83*(f-.38))
		var center := p+v*f-fall*sin(PI*f)
		if j<sections: h._quad(h.v.size(),2)
		for sign_: float in [-1.,1.]:
			var w := width*(.79+.29*f)
			var n := normal+sign_*turn*.53+UP*(f-.5)*.61
			var tex := (Vector2(cell%4,row)+Vector2(.5+.484*sign_,.982-.961*f))*.25
			h._point(center+turn*sign_*w,n,hue.darkened(.24*(1.-f)),tex,tag,wind*f)

# The scan contains two different, nearly perpendicular shoots. Track the
# stem and the *safe* width at each ring so the bark/cones in neighbouring
# islands cannot fill a corner of a twig with a hard rectangular silhouette.
const SHOOT_UV := [
	[Vector3(.135,.438,.023), Vector3(.136,.294,.072), Vector3(.128,.156,.104), Vector3(.125,.039,.092)],
	[Vector3(.662,.463,.016), Vector3(.761,.436,.091), Vector3(.857,.437,.097), Vector3(.941,.443,.095)]
]

static func shoot(h, p:Vector3, reach:Vector3, wing:Vector3, tint:Color, phase:float, fine_only:=false) -> void:
	var axis:=reach.normalized()
	var id:=int(cos(phase*3.7)>.12)
	var hand:=1. if sin(phase*5.)>0. else -1.
	var tangent:=wing.slide(axis).normalized()
	var width:=reach.length()*(.238+.052*sin(phase*8.))
	for i in 4:
		var t:=i/3.
		var uv:Vector3=SHOOT_UV[id][i]
		var turn:=tangent.rotated(axis,phase*.63+t*.81*cos(phase))
		var center:=p+reach*t+UP*.054*sin(t*PI)
		if i<3:
			var k:int=h.v.size()
			if fine_only:
				h.fine.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			else:h._quad(k,2)
		for sign_:float in [-1.,1.]:
			var chart:=Vector2(uv.x,uv.y)+(Vector2.DOWN if id else Vector2.RIGHT)*uv.z*sign_*hand
			var n:=UP*.74+turn*sign_*.64+axis*(.33+.38*t)
			h._point(center+turn*sign_*width*uv.z*10.,n,tint.darkened(.18*(1.-t)),chart,4.,.08+.56*t)

# An arm carries a succession of secondary forks. At arm's length the opaque
# core is a short, narrow tuft, with individual twisted shoots reaching past
# it in three dimensions. No single alpha surface spans the entire bough.
static func bough(h, p:Vector3, d:Vector3, side:Vector3, depth:float, tint:Color, seed:float) -> void:
	var length:=d.length()
	var axis:=d.normalized()
	var curve:=minf(length,3.6)
	var path:=PackedVector3Array([p])
	for i in range(1,5):
		var s:=i*.25
		var bow:=sin(PI*s)*(.087+.036*cos(seed*3.))-.024*cos(seed+4.7*i)
		var kink:=.044*sin(3.8*i+seed*4.)
		path.append(p+d*s+curve*(side*kink-UP*bow))
	h._wood(path,.008+.044*depth,.006,4)
	var end:=path[4]
	var count:=clampi(roundi(2.4+.97*length),3,6)
	for j in count:
		var phase:=seed+TURN*j
		var t:=(.73+.16*sin(phase*4.)+j)/(count+.31)
		var k0:=int(t*4.)
		var root:=path[k0].lerp(path[k0+1],t*4.-k0)
		var across:=side*(1. if j%2 else -1.)
		var lateral:=across*(.43+.37*absf(sin(phase)))+axis*(.42+.26*t)
		lateral+=UP*(.42*sin(phase*2.73)-.34*depth)
		var span:=(.22+length*.25)*(.78+.33*sin(phase*5.74)+.25*(1.-t))
		var fork:=lateral.normalized()*span
		var twist:=axis.cross(fork).normalized().rotated(fork.normalized(),phase*.71)
		var tone:=tint.lightened(.05*sin(phase*4.)+.017)
		h._wood([root,root+fork],.012+.011*depth,.003,3)
		var core:=fork.normalized()*minf(.94,span*.89+.28)
		tuft(h,root+fork*.12,core,twist*(.142+.134*depth),tone,.63,true,false,false)
		# Stagger shorter sprays along the stem, leaving an open fork.
		if sin(phase*2.43)<.78:
			var curl:=(axis*.62+lateral*.58+UP*(.39*sin(phase))).normalized()
			var v:=curl*(.51+.23*depth+.14*cos(phase))
			var roll:=side.rotated(axis,phase*.89)
			tuft(h,root,v,roll*.237,tone.lightened(.048),.54,true,false,false)
		for k in 3:
			var theta:=phase+k*TURN
			var foot:=root+fork*(.32+.315*k)
			var v:=fork.normalized()+twist.rotated(fork.normalized(),theta)*.78+UP*(.21+.33*sin(theta))
			var tip:=v.normalized()*(.29+.14*depth+.12*sin(4.8*theta))
			shoot(h,foot,tip,twist,tone,theta,k==1)
			if k==2 and depth>.43:
				bud(h,foot,tip,twist,tone,10)
	# The last pair of shoots rise past the broken tip of this year's leader.
	for sign_:float in [-1.,1.]:
		var tip:=axis*(.36+.18*depth)+side*sign_*.22+UP*(.11+.19*sin(seed*sign_))
		shoot(h,end,tip,side,tint,seed+sign_*.77)
		if depth>.52:bud(h,end,tip,side,tint,13)

# Unroll a helix of independent needles around each lit terminal shoot. Only
# these very fine details leave the index stream at small projected sizes.
static func bud(h,foot:Vector3,shoot:Vector3,wing:Vector3,hue:Color,density:int) -> void:
	var axis:=shoot.normalized()
	var radial:=wing.slide(axis).normalized()
	var curl:=foot.z*7.05+foot.y*11.24+shoot.x*6.2
	var max_length:=minf(.123,shoot.length()*.26)
	for j in density:
		var f:=(j+.34)/density
		var facing:=radial.rotated(axis,curl+j*TURN)
		var across:=axis.cross(facing)*(.00114+.00076*sin(j+curl))
		var p:=foot+shoot*f+UP*.054*sin(f*PI)
		var q:=p+(axis*(.45+.37*f)+facing*.81+UP*.16)*max_length*(1.+.33*cos(j*2.43+curl))
		var wind:=.08+.56*f
		var n:=facing+UP*.83
		var k:int=h.v.size()
		h._point(p-across,n,hue.darkened(.13),Vector2.ZERO,11.,wind)
		h._point(p+across,n,hue,Vector2.RIGHT,11.,wind)
		h._point(q,n+axis*.26,hue.lightened(.13),Vector2(.5,1.),11.,wind+.056)
		h.fine.append_array(PackedInt32Array([k,k+1,k+2]))

# Long narrow river leaves and curled deciduous leaves share three scanned
# islands, with different widths, spine bends and attachment angles.
static func leaf(h,p:Vector3,reach:Vector3,tint:Color,angle:float,evergreen:bool) -> void:
	var axis:=reach.normalized()
	var width:=reach.length()*(.112 if evergreen else .217)
	var side:=UP.cross(axis).normalized().rotated(axis,sin(angle)*1.24)
	var normal:=side.cross(axis)
	if normal.y<0.:normal=-normal
	var id:=posmod(roundi(angle*4.21),3)
	var foot:Vector2=[Vector2(.091,.396),Vector2(.415,.358),Vector2(.593,.36)][id]
	var tip:Vector2=[Vector2(.089,.017),Vector2(.401,.021),Vector2(.575,.043)][id]
	for j in 3:
		var f:=j*.5
		var axis_here:=side.rotated(axis,.68*sin(angle*.9)*f)
		var centre:=p+reach*f+normal*reach.length()*.11*sin(f*PI)
		var uv:=foot.lerp(tip,f)
		if j<2:
			var k:int=h.v.size()
			h.fine.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
		for sign_:float in [-1.,1.]:
			var n:=normal+UP*.51+axis_here*.48*sign_
			h._point(centre+axis_here*width*sign_,n,tint.lightened(.05*f),
				uv+Vector2(sign_*.073,0.),12. if evergreen else 13.,.29+.28*f)
