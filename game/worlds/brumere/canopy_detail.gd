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
		conifer: bool,deciduous: bool,drape: bool,proxy:=false) -> void:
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
		if j<sections:
			if proxy:
				var k:int=h.v.size()
				h.distant.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			else:h._quad(h.v.size(),2)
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
static func bough(h, p:Vector3, d:Vector3, side:Vector3, depth:float, tint:Color, seed:float, paired:=false) -> void:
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
				bud(h,foot,tip,twist,tone,10,paired)
	# The last pair of shoots rise past the broken tip of this year's leader.
	for sign_:float in [-1.,1.]:
		var tip:=axis*(.36+.18*depth)+side*sign_*.22+UP*(.11+.19*sin(seed*sign_))
		shoot(h,end,tip,side,tint,seed+sign_*.77)
		if depth>.52:bud(h,end,tip,side,tint,13,paired)

# Unroll a helix of independent needles around each lit terminal shoot. Only
# these very fine details leave the index stream at small projected sizes.
static func bud(h,foot:Vector3,shoot:Vector3,wing:Vector3,hue:Color,density:int,paired:=false) -> void:
	var axis:=shoot.normalized()
	var radial:=wing.slide(axis).normalized()
	var curl:=foot.z*7.05+foot.y*11.24+shoot.x*6.2
	var max_length:=minf(.123,shoot.length()*.26)
	for j in density:
		var joint:=j-(j%2) if paired else j
		var f:=(joint+.34)/density
		var facing:=radial.rotated(axis,curl+joint*TURN+(.35 if paired and j%2 else 0.))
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

# Atlas bounds include the petiole but exclude the neighbouring islands.
# x / y are the midrib at the foot, z / w at the tip. Half-width tracks
# the actual scan; three leaves have markedly off-centre midribs.
const BLADES := [
	Vector4(.091,.403,.089,.016),Vector4(.277,.394,.275,.016),
	Vector4(.414,.363,.400,.027),Vector4(.595,.364,.593,.044),
	Vector4(.752,.416,.705,.016),Vector4(.091,.976,.083,.624),
	Vector4(.314,.983,.281,.571),Vector4(.493,.983,.505,.598)
]
const RADIUS := [.071,.094,.069,.075,.079,.092,.079,.081]
const MID := [.080,.251,.420,.582,.755,.100,.286,.493]
enum { MAPLE, BIRCH, ALDER, WILLOW }

# The two sides of a single blade twist in opposite directions. On longer
# blades a third pair of vertices bends the midrib. Normals follow both
# the rib and the cupped cross section, never the parent branch's plane.
static func _blade(h,p:Vector3,reach:Vector3,tint:Color,angle:float,form:int,extra:bool,curl:bool) -> void:
	var axis:=reach.normalized()
	var width:=reach.length()*([.51,.43,.49,.153][form] as float)*(.96+.108*sin(angle*5.2))
	var side:=UP.cross(axis).normalized().rotated(axis,sin(angle)*1.24)
	var normal:=axis.cross(side)
	var id:=posmod(roundi(angle*4.21),BLADES.size())
	var xy:Vector4=BLADES[id]
	var code:float=[13.,14.,14.5,12.][form] if extra else [10.125,10.25,10.25,10.375][form]
	var sections:=2 if curl else 1
	var turn:=.69*sin(angle*.91)
	var twist:=side.rotated(axis,turn)
	var lift:=normal*reach.length()*(.083+.043*cos(angle))
	var tone:=tint.darkened(.067+.102*sin(angle*1.87))
	for i in sections+1:
		var f:=float(i)/sections
		var centre:=p+reach*f
		# A simple quad has no middle row to realign the scan. Shear its
		# chart so the broadest part lies at MID, away from adjacent leaves.
		var u:=lerpf(xy.x,xy.z if curl else 2.*MID[id]-xy.x,f)
		var spread:float=RADIUS[id]
		var radial:=side.lerp(twist,f)
		if curl:
			if i==1:
				centre+=lift
				u=MID[id]
			else:
				spread*=.80
		u=maxf(u,spread+.001)
		if form==BIRCH:radial*=1.24-.48*f
		elif form==ALDER:radial*=.89+.23*f
		var across:=radial*width*(.8 if curl and i!=1 else 1.)
		var n:=axis.cross(radial)+axis*(f-.5)*.62
		var rgb:=tone.lightened(.063*f)
		var uv:=Vector2(u,lerpf(xy.y,xy.w,f))
		var offset:=Vector2(spread,0.)
		var wind:=.21*f
		var k:int=h.v.size()
		# Preserve the signed margin in vertex alpha. Scanned leaf charts
		# are asymmetric, so deriving torsion from texture U flips some tips.
		h._point(centre-across,n-radial*.35,Color(rgb,0.),uv-offset,code,wind)
		h._point(centre+across,n+radial*.35,Color(rgb,1.),uv+offset,code,wind)
		if i<sections:
			if extra:
				h.fine.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			else:h._quad(k,2)

static func leaf(h,p:Vector3,reach:Vector3,tint:Color,angle:float,evergreen:bool) -> void:
	_blade(h,p,reach,tint,angle,WILLOW if evergreen else MAPLE,true,true)

# A very thin, tapered stem with a three-sided section. Use the same elbow
# for the mesh, secondary shoots, and the leaf attachment coordinates.
static func _stem(h,p:Vector3,m:Vector3,q:Vector3,t:Vector3) -> void:
	var v:=(q-p).normalized()
	var radial:=t.slide(v).normalized()
	var k:int=h.v.size()
	for i in 3:
		var n:=radial.rotated(v,i*TAU/3.)
		h._point(p+n*.0055,n,Color("715a38"),Vector2(.01*i,.01),0.)
		# Keep a finite collar under the terminal leaves. A cone ending
		# at zero radius disappeared several internodes before the tip.
		h._point(m+n*.0037,n,Color("695932"),Vector2(.01*i,.34),0.)
		h._point(q+n*.00185,n,Color("84673e"),Vector2(.01*i,.69),0.)
		var a:=k+i*3
		var b:=k+(i+1)%3*3
		h.fine.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1,a+1,a+2,b+1,b+1,a+2,b+2]))

# Shaded short shoots arise inside an older branch collar. They carry a
# shorter internode and smaller, less sun-bleached leaves than the leader.
static func spur(h,foot:Vector3,reach:Vector3,side:Vector3,tint:Color,a:float,form:int) -> void:
	var d:=reach.normalized()
	var across:=side.slide(d).normalized()
	var elbow:=foot+reach*.49+UP*.061+across*.037*sin(a*4.83)
	var tip:=foot+reach
	_stem(h,foot,elbow,tip,across)
	var count:=8+roundi(2.6*sin(a))
	var size:=.087 if form==BIRCH else .11
	for i in count:
		var t:=(i+.86)/count
		var p:=foot.lerp(elbow,t*2.) if t<.5 else elbow.lerp(tip,2.*t-1.)
		var angle:=a+TURN*i
		var ray:=(d*(.51+.21*t)+across.rotated(d,angle)+UP*.15*sin(a+t)).normalized()
		_blade(h,p,ray*size*(1.+.24*cos(angle*2.7)),tint,angle,form,true,i%4==0)

# Each spray forks into several unequal shoots. Silhouettes, pendulous
# tips and pockets between shoots follow one skeleton at all distances.
static func spray(h,root:Vector3,elbow:Vector3,tip:Vector3,tint:Color,phase:float,form:int,
		spine:=PackedVector3Array()) -> void:
	var near:bool=h.level==0 and h.high_detail
	var far:bool=h.level==2
	var axis:=(tip-root).normalized()
	var side:=UP.cross(axis).normalized()
	var count:=5+roundi(1.31*sin(phase*3.16))
	for j in count:
		if far and j%2==0 and j<count-1:continue
		var a:=phase+TURN*j
		var progress:=j/float(count-1)
		var f:=.19+.81*progress+.064*sin(a*2.02)*(1.-progress)
		var p:=root.lerp(elbow,f*2.) if f<.5 else elbow.lerp(tip,f*2.-1.)
		if not spine.is_empty():
			var u:=f*(spine.size()-1)
			var k:=mini(floori(u),spine.size()-2)
			p=spine[k].lerp(spine[k+1],u-k)
		var hand:=1. if j%2 else -1.
		var out:=side*hand*(.58+.32*cos(a*2.74))*(1.-.63*progress)
		var rise:=.18+.41*sin(a*1.71)
		var fall:=.27+.32*cos(phase+j*3.01)
		if form==BIRCH:
			fall=.56+.23*cos(a)+.32*progress
		elif form==WILLOW:
			fall=1.04+.48*sin(a*4.31)+.41*progress
		var size:=.72+.19*sin(a*3.67)+.13*progress
		var launch:=(axis*(.46+.31*progress)+out+UP*rise).normalized()
		var q:=p+(launch*(.75 if form!=WILLOW else .41)-UP*fall)*size
		var m:=p.lerp(q,.47)+UP*(.073+.13*fall)+side*.061*cos(a)
		var rgb:=tint.darkened(.088*cos(a*3.12)+.05*(1.-progress))
		if near:_stem(h,p,m,q,side)
		# Below blade resolution a small scanned sprig replaces just this
		# shoot. Its base and tip never cross the neighbouring fork.
		var wing:=side.rotated(axis,a*.84)
		var span:=.21+.039*sin(a*2.93)+(.107 if far else .0)
		if form==WILLOW:
			tuft(h,p,m-p,wing*span,rgb,.51,false,false,true,near)
			tuft(h,m,q-m,wing.rotated(axis,1.1)*span,rgb,.68,false,false,true,near)
		else:
			tuft(h,p,q-p+launch*.109,wing*span,rgb,.55,false,form==MAPLE,false,near)
		if far:continue
		var leaves:=18+roundi(3.4*sin(a))+(9 if form==WILLOW else 0)
		var radius:float=[.163,.132,.146,.181][form]
		var tangent:=(q-m).normalized()
		var radial:=side.slide(tangent).normalized()
		for i in leaves:
			var extra:=i!=leaves-1 and i!=leaves-4
			if extra and not near:continue
			var s:=(i+.7+.26*sin(i*2.2+a))/leaves
			var joint:=p.lerp(m,s*2.) if s<=.5 else m.lerp(q,s*2.-1.)
			var phi:=a+i*TURN+.33*sin(a*4.39+i)
			var neck:=(m-p).normalized() if s<.5 else tangent
			var ray:=radial.rotated(tangent,phi)
			var leaf_axis:=(ray+neck*(.31+.27*sin(phi*3.14)+.49*s)+UP*(.21*sin(phi*2.7)-.15)).normalized()
			var length:=radius*(1.+.21*sin(phi*1.47)-.09*s)
			_blade(h,joint,leaf_axis*length,rgb,phi,form,extra,i%3==0)

# A full whorl becomes a series of angled short forks on the horizon.
static func whorl(h,p:Vector3,limb:Vector3,wing:Vector3,tint:Color,phase:float) -> void:
	var axis:=limb.normalized()
	var length:=limb.length()
	var far:bool=h.level==2
	var count:=clampi(roundi(length*1.63),3,7) if far else clampi(roundi(length*2.74),5,11)
	for i in count:
		var t:=(i+.6)/count
		var a:=phase+i*TURN
		var hand:=1. if i%2==0 else -1.
		var span:=(.31+.19*length)*(1.18-.46*t)
		var lateral:=wing*hand*(.61+.27*cos(a)) + UP*.43*sin(a*1.71)
		var ray:=(axis*.79+lateral).normalized()
		var w:=wing.rotated(axis,a)*span*(.63 if far else .46)
		tuft(h,p+limb*t,ray*span,w,tint.darkened(.07*sin(a)),.61,true,false,false)
