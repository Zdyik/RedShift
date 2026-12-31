extends RefCounted
## Pelagic's dry museum model. All coordinates are relative to the top of
## the 1.37 m plinth. The suite caches the completed, opaque mesh.
const F = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const IRON := Color("283438")
const BRASS := Color("c28d59")
const BONE := Color("f5e4ba")

static func exhibit(f:F, at:Vector3) -> void:
	# Rolled brass catches the plinth light. A darker inner bank and a
	# sliver of exposed sand separate the cast from the polished setting.
	f.paint(IRON,.39,.58)
	f.turned(at,[Vector2(1.24,-.005),Vector2(1.29,.012),Vector2(1.285,.049),
			Vector2(1.242,.063),Vector2(1.239,.139),Vector2(1.206,.15),
			Vector2(1.174,.145),Vector2(1.156,.081)],72)
	f.paint(BRASS,.31,.72)
	for h:float in [.059,.134]:
		f.ring(at+Y*h,Y,1.242,.009,72,5)
	f.paint(Color("484539"),.74)
	f.rod(at+Y*.019,at+Y*.101,1.177,-1.,64)
	var previous:=f.pivot
	# The existing fired-mineral stock has a continuous 3D pore field.
	# It crosses radial seams without streaking around either pole.
	f.pivot=Vector2(999.,989.)
	f.paint(Color("997b52"),.86)
	f.rod(at+Y*.101,at+Y*.109,1.131,-1.,64)
	f.pivot=previous
	# Three cable attachments sit beneath actual battens, at z=-.458 and
	# -1.628 m in suite space. The lamp is clear of the highest tip.
	var lamp := at+Y*2.206
	f.paint(IRON,.35,.57)
	f.ring(lamp,Y,1.132,.059,72,8)
	f.paint(BRASS,.32,.69)
	f.ring(lamp-Y*.021,Y,1.184,.008,72,5)
	f.paint(Color("ffdaa3"),.34,.17,.86)
	f.ring(lamp-Y*.053,Y,1.129,.017,72,6)
	for lug in [Vector3(1.129,0,.082),Vector3(-1.129,0,.082),Vector3(0,0,-1.088)]:
		var p:Vector3=lamp+lug
		var q:=Vector3(p.x,3.355,p.z)
		f.paint(IRON,.41,.57)
		f.rod(p,q,.008,-1.,7)
		f.rod(q-Y*.049,q+Y*.006,.024,.044,12)
		f.paint(BRASS,.29,.67)
		f.rod(p+Y*.011,p+Y*.097,.052,.024,12)
		f.rod(q-Y*.08,q-Y*.045,.013,.026,8)
	# One large reef crest on the left, two younger fans and a low shelf.
	# A local seed isolates the shared suite's loose items and other rooms.
	var rng:=RandomNumberGenerator.new()
	rng.seed=92181
	f.pivot=Vector2(999.,989.)
	for i in 86:
		var theta:=i*2.4
		var r:=.56+.481*sqrt((i+.5)/86.)
		var p:=at+Vector3(cos(theta)*r,.106,sin(theta)*r)
		var h:=rng.randf_range(.009,.077)
		f.paint(Color("554733").lerp(Color("d6ba89"),rng.randf()),.82)
		f.ball(p,Vector3(h*1.31,h*.62,h*.86),6,4,Basis(Y,theta*.7))
	for i in 9:
		var theta:=2.4*i
		var r:=.712*sqrt((i+.5)/9.)
		var base:=at+Vector3(cos(theta)*r,.093,sin(theta)*r)
		var h:=.27-.016*i
		_outcrop(f,base,h,theta)
		var trunk:Vector3=base+Y*(.62*h)
		var spread:=Vector3(cos(theta),0,sin(theta))
		var tint:Color=[Color("ce6944"),Color("ce8155"),Color("638b83")][i%3]
		var rise:float=[1.47,1.31,1.06,1.27,.75,.81,.91,.47,.39][i]
		var run:=spread*(.129+.094*rng.randf())+Y*rise
		var radius:=.035+.036*rise
		var bend:=spread.cross(Y)*rng.randf_range(-.178,.178)*rise
		_branch(f,trunk,run,bend,tint,radius,9,9,theta)
		for j in (4 if i<4 else 2):
			var t:=.19+.179*j+rng.randf_range(-.048,.043)
			var fork:=trunk+run*t+bend*sin(PI*t)
			var out:=spread.rotated(Y,(-1. if j%2==0 else 1.)*rng.randf_range(.48,1.88))
			var arm:=(out*.79+Y*(.53+t*.73))*minf(.414,rise*.347)
			var arc:=(out*.7-Y)*arm.length()*.151
			_branch(f,fork,arm,arc,tint,radius*(.56-.19*t),6,7,theta+j)
			for k in (2 if i<6 else 1):
				var u:=.36+.296*k
				var root:=fork+arm*u+arc*sin(PI*u)
				var spur:=out.rotated(Y,1.62 if k==0 else -1.35)
				var length:=rng.randf_range(.31,.54)*arm.length()
				_branch(f,root,(spur*.71+Y)*length,-Y*.19*length,
						tint,radius*.238,4,6,theta-u)
	f.pivot=previous

# Angular fracture planes with dark, undercut feet and calcified crests.
static func _outcrop(f:F,base:Vector3,h:float,phase:float) -> void:
	var mark:=f._pos.size()
	for row in 6:
		var level:float=[.011,.269,.479,.712,.838,.959][row]
		var radius:float=[.95,1.03,.936,.828,.607,0.][row]
		for j in 14:
			var angle:=j*TAU/14.
			var chip:=sin(31.7*j+phase+row*2.84)
			var ridge:=.155*chip+.095*sin(2.73*j+phase*.63)
			var horizontal:=Vector3(cos(angle),0,sin(angle))
			var dir:=horizontal.rotated(Y,phase)
			var shape:=Vector3(.399,1.,.304)*horizontal*radius*(1.+ridge)
			var pos:=base+shape.rotated(Y,phase)+Y*h*level*(1.+ridge*radius)
			var shade:=Color("362c26").lerp(Color("af9167"),level*(.79+.28*chip))
			f.paint(shade,.82)
			var n:=(dir*radius+Y*(level+.35*chip)).normalized()
			f._v(pos,n,Vector2(angle,level),Vector2.ONE*1e3)
			if not row:continue
			var low:=mark+(row-1)*14+j
			var other:=mark+(row-1)*14+(j+1)%14
			f._idx.append_array(PackedInt32Array([low,other,low+14]))
			if row<5:f._idx.append_array(PackedInt32Array([other,other+14,low+14]))

# A continuous tapered sweep. Each ring carries a different enamel colour,
# and the rounded pale growth edge folds into a shallow terminal calyx.
static func _branch(f:F, p:Vector3, run:Vector3, curve:Vector3, tint:Color,
		r:float, steps:int, sides:int, phase:float) -> void:
	var x:=run.cross(curve).normalized()
	if x.length_squared()<.5: x=run.cross(Vector3.RIGHT).normalized()
	var index:=f._pos.size()
	for j in steps+3:
		var t:=minf(1.,j/float(steps))
		var center:=p+run*t+curve*sin(t*PI)
		var up:=(run+curve*PI*cos(t*PI)).normalized()
		var y:=up.cross(x)
		var radius:=r*(.248+.752*pow(1.-t,.81))*(1.+.122*cos(phase+t*14.))
		var pigment:=tint.darkened(.38*(1.-t))
		pigment=pigment.lerp(BONE,.95*smoothstep(.64,1.,t))
		if j==steps+1:
			center+=up*r*.146
			radius*=.61
		elif j==steps+2:
			pigment=tint.darkened(.23)
			radius=0.
		for a in sides:
			var angle:=a*TAU/sides
			var dir:=x*cos(angle)+y*sin(angle)
			var fold:=sin(3.*angle+phase+t*7.1)
			f.paint(pigment.darkened(.109+.084*fold+.05*cos(j*2.44+a*3.16)),.61,.036)
			var normal:=(dir+up*(.11 if j<steps else .39 if j==steps else 1.6)).normalized()
			f._v(center+dir*radius*(1.+.142*fold),normal,Vector2(angle*r,t*run.length()),Vector2.ONE*1e3)
			if j==0: continue
			var low:=index+(j-1)*sides+a
			var other:=index+(j-1)*sides+(a+1)%sides
			f._idx.append_array(PackedInt32Array([low,low+sides,other]))
			if j<steps+2:
				f._idx.append_array(PackedInt32Array([other,low+sides,other+sides]))
	# Small staggered corallites emerge at grazing angles from the older
	# stem of the cast. Avoid regular bands or a bead on every branch.
	if sides==9:
		for i in 17:
			var t:=.09+.043*i+.016*cos(phase+2.6*i)
			var middle:=p+run*t+curve*sin(t*PI)
			var along:=(run+curve*PI*cos(t*PI)).normalized()
			var dir:=x.rotated(along,i*2.4+phase)
			var radius:=r*(.248+.752*pow(1.-t,.81))*(1.+.122*cos(phase+t*14.))
			var point:=middle+dir*radius*1.28+along*.043
			f.paint(tint.lerp(BONE,.19+.24*t),.73)
			f.rod(middle+dir*radius*.71,point,.016,.007,5,false)
