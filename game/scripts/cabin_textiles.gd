extends RefCounted
## Stitched soft goods in metres, emitted into the furniture's existing mesh.
## The knit and hide use the two reserved relay_prop charts.
const F=preload("res://scripts/relay_forge.gd")
const LINEN:=Vector2(999.,996.)
const HIDE:=Vector2(999.,995.)
const Y:=Vector3.UP
enum {SEAT,PILLOW,QUILT,MAT,POUCH}

static func _bell(t:float)->float:
	return exp(-t*t)

# The top is a rectangular pattern. Pressure marks, channels and bunched
# folds displace the geometry before normals and the bound edge are built.
static func _surface(u:float,v:float,h:Vector3,kind:int,phase:float)->Vector3:
	var au:=absf(u)
	var av:=absf(v)
	var fold:=sin(7.3*u+3.4*v+phase)
	var wrinkle:=sin(16.*v+4.*u+phase+fold*1.36)
	var edge:=maxf(au,av)
	var tuck:=smoothstep(.75,1.,edge)
	var rounding:=.045 if kind==MAT else .102
	var x:=h.x*u*(1.-rounding*pow(av,6.))
	var z:=h.z*v*(1.-rounding*pow(au,6.))
	var y:=1.-.37*tuck
	match kind:
		SEAT:
			# Two button pulls and a well worn area in the centre. The
			# seams run lengthwise, turning down at the rounded shoulder.
			y-=.235*_bell(1.75*u+.08*fold)*_bell(1.42*v)
			y-=.165*_bell((au-.62)*11.)
			y-=.187*_bell((av-.39)*7.)*_bell(u*6.)
			y+=.042*wrinkle*tuck+.046*fold
		PILLOW:
			var loft:=sqrt(maxf(0.,(1.-au*au*au)*(1.-av*av*av)))
			y=.261+.767*loft-.182*_bell(2.6*u+.43)*_bell(2.3*v-.24)
			y+=.043*fold+.029*wrinkle*(1.-loft)
			x+=h.x*(.021*wrinkle*tuck+.053*v)
			z+=h.z*(.022*fold-.034*u)
		QUILT:
			# Crosswise quilting fades into a loose turned-over cuff.
			# The two edges roll down past the mattress onto the rails.
			var pleat:=u+.077*sin(4.2*v+phase)+.086*v
			var flap:=smoothstep(.49,.68,u)
			# Keep the sheet above both mattress cores through 96% of
			# the span. Three close rows turn the hem down.
			var drape:=smoothstep(.96,1.,av)
			x+=h.x*(.067*flap*v+.034*sin(4.2*v+phase)*au)
			z=h.z*(v*(1.-.014*pow(au,6.))+.004*fold)
			y=.903+.148*fold+.084*wrinkle+.097*sin(13.*pleat)
			y-=.241*_bell(3.46*sin(PI*2.87*pleat))*(1.-flap)
			y+=.471*_bell((u-.68)*10.)+.22*flap
			y=maxf(.23,y-.159*tuck-.17*smoothstep(.86,1.,-u))
			y=lerpf(y,-.396+.196*fold+.111*wrinkle,drape)
		MAT:
			y=.81+(.13*fold+.12*wrinkle)*edge
			x+=h.x*.009*v
			z+=h.z*.016*fold
		POUCH:
			y=.821+.188*(1.-u*u)-.277*tuck+.041*wrinkle
			y-=.126*_bell((au-.696)*13.)
	return Vector3(x,y*h.y,z)

static func make(f:F,kind:int,p:Vector3,size:Vector3,tint:Color,phase:=0.,b:=Basis.IDENTITY):
	var old:=f.at
	f.at=old*Transform3D(b,p)
	var h:=Vector3(size.x*.5,size.y,size.z*.5)
	var marker:=HIDE if kind==SEAT else LINEN
	var nx:=30 if kind==QUILT else (16 if kind==PILLOW else 12)
	var nz:=22 if kind==QUILT else (8 if kind==MAT else 14)
	var stride:=nx+1
	var grid:=PackedVector3Array()
	for j in nz+1:
		var v:=2.*j/nz-1.
		if kind==QUILT:
			var lane:=mini(j,nz-j)
			if lane<3:
				v=signf(v)*[1.,.983,.959][lane]
			else:
				v=.874*(2.*(j-3)/(nz-6)-1.)
		for i in stride:
			grid.append(_surface(2.*i/nx-1.,v,h,kind,phase))
	var start:=f._pos.size()
	for j in nz+1:
		for i in stride:
			var k:=j*stride+i
			var du:=grid[k+int(i<nx)]-grid[k-int(i>0)]
			var dv:=grid[k+stride*int(j<nz)]-grid[k-stride*int(j>0)]
			var n:=dv.cross(du).normalized()
			var t:Color=tint
			if kind==QUILT:
				if i>=24:t=tint.lerp(Color("eadcca"),.46)
				elif i in [3,5]:t=tint.lerp(Color("d1a869"),.63)
			elif kind==MAT and i in [1,nx-1]:t=tint.lerp(Color("efe3be"),.76)
			elif kind==SEAT and i in [2,nx-2]:t=tint.darkened(.14)
			t=t.darkened(.15*clampf(.93-grid[k].y/size.y,0.,1.))
			f.paint(t,.61 if kind==SEAT else .828)
			f._v(grid[k],n,Vector2(size.x*i/nx,size.z*j/nz),marker)
			if i<nx and j<nz:
				var a:=start+k
				f._idx.append_array(PackedInt32Array([a,a+1,a+stride,a+1,a+stride+1,a+stride]))
	var loop:=PackedVector3Array()
	for i in nx:loop.append(grid[i])
	for j in nz:loop.append(grid[j*stride+nx])
	for i in nx:loop.append(grid[nz*stride+nx-i])
	for j in nz:loop.append(grid[(nz-j)*stride])
	_bind(f,loop,tint,kind,size.y,marker)
	f.at=old

# Five rings follow the deformed silhouette. The raised cord catches
# grazing light. The lower return rolls inwards and meets the support.
static func _bind(f:F,loop:PackedVector3Array,tint:Color,kind:int,height:float,marker:Vector2):
	const LIP:=[-1.,.37,1.49,.29,0.]
	const T:=[1.,.61,.49,.37,0.]
	const SLOPE:=[-.63,-.23,0.,.18,.86]
	var count:=loop.size()
	var cord:=minf(.005,height*.173)
	var distance:=0.
	var start:=f._pos.size()
	var minimum:=height*.36 if kind==QUILT else .002
	for i in count+1:
		var q:=loop[i%count]
		var prev:=loop[(i+count-1)%count]
		var dir:=Y.cross(loop[(i+1)%count]-prev).normalized()
		if i>0:distance+=q.distance_to(prev)
		var drop:=maxf(minimum,q.y+.002)
		for j in 5:
			var lip:float=LIP[j]
			var t:float=T[j]
			var slope:float=SLOPE[j]
			var col:=tint.lightened(.29) if j==2 else tint.darkened(.24 if j<2 else .071)
			f.paint(col,.57 if kind==SEAT else .82)
			f._v(q+dir*lip*cord-Y*drop*t,(dir+Y*slope).normalized(),Vector2(distance,drop*t),marker)
			if i>0 and j>0:
				var k:=start+i*5+j
				f._idx.append_array(PackedInt32Array([k-6,k-1,k-5,k-1,k,k-5]))
