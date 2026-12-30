extends RefCounted
## Cloth cut in metres, deformed once when the room and pickup meshes are
## cached. Keep the weave attached to the pattern around the hanging edges.
const Forge=preload("res://scripts/relay_forge.gd")
const BAG:=Vector3(.508,.727,-.72)
const YAW:=-.32
const ROLL:=.089
const SHOULDER:=1.04
const FOOT:=.303
const WEAVE:=24

static func _bell(s:float)->float:
	return exp(-s*s)

# Radius in the plane of the cut, measured from the mattress shoulder.
# One radial turn at the foot corners avoids crossing two independent folds.
static func _fold(u:float,v:float)->Vector2:
	return Vector2(signf(u)*maxf(absf(u)-SHOULDER,0.),maxf(v-FOOT,0.))

static func _bag_distance(u:float,v:float)->float:
	var p:=Vector2(u-BAG.x,v-BAG.z).rotated(YAW).abs()-Vector2(.26,.115)
	return p.max(Vector2.ZERO).length()-.025

static func _quilt(u:float,v:float,seam:float,clearance:float)->Vector3:
	var fold:=_fold(u,v)
	var r:=fold.length()
	var turn:=minf(r/ROLL,PI*.5)
	var hang:=maxf(r-ROLL*PI*.5,0.)
	var pull:=sin(5.1*u+6.3*v+.93*sin(8.2*v))
	var ridges:=sin(24.*u+6.*v+2.9*pull)+.59*cos(13.*u-18.*v)
	var gather:=sin(21.*v+7.*u+.8*pull)+.53*cos(38.*v-4.*u)
	var outward:=fold.normalized()
	var slack:=lerpf(ridges,gather,absf(outward.x))
	var reach:=ROLL*sin(turn)+hang*(.033+.081*slack)
	var q:=Vector2(u,v)-fold+outward*reach
	# More linen gathers at the head. Creases shorten at the loaded corners.
	var cuff:=smoothstep(.99,1.23,-v)
	q.y+=cuff*(.023*sin(4.6*u)+.017*u)
	var loft:=.013*pull+.006*ridges+.006*gather-.015*seam
	loft+=.024*_bell((u+.53*v+.23+.022*gather)*13.)*_bell((v+.78)*2.6)
	loft+=.014*cuff+.026*_bell((v+1.252)*15.)-.014*_bell((v+1.099)*21.)
	loft-=.103*smoothstep(1.393,1.462,-v)
	# Flatten under the woven runner, but keep the front skirt gathered.
	loft*=1.-.9*smoothstep(-.48,-.31,v)*(1.-smoothstep(.25,.45,v))
	var y:=.748-ROLL*(1.-cos(turn))-hang+loft
	y+=sin(turn)*.009*slack
	y=lerpf(BAG.y+.001,y,smoothstep(.023,.145,clearance))
	# The timber rail is wider than the mattress. Its corners push the
	# two hanging folds farther out than the straight sections.
	var radius:=.109+.044*absf(outward.x)*outward.y
	q+=outward*maxf(0.,radius-reach)*(1.-smoothstep(.455,.524,y))
	return Vector3(q.x,y,q.y)

# Grid winding follows the face. Normals come from adjacent displaced
# samples, including the hanging skirt and the pressure around the bag.
static func _grid(f:Forge,points:PackedVector3Array,tones:PackedColorArray,nx:int,nz:int,
		half:Vector2,finish:int,under:=false,pattern:=-1.):
	var start:=f._pos.size()
	var stride:=nx+1
	f.paint(Color.WHITE,.83,pattern if pattern>=0. else (.8 if finish==WEAVE else 0.),0.,finish)
	for j in nz+1:
		for i in stride:
			var k:=j*stride+i
			var dx:=points[k+int(i<nx)]-points[k-int(i>0)]
			var dz:=points[k+stride*int(j<nz)]-points[k-stride*int(j>0)]
			var n:=dz.cross(dx).normalized()
			f._c=tones[k]
			f._v(points[k],-n if under else n,half*Vector2(2.*i/nx-1.,2.*j/nz-1.),half)
			if i<nx and j<nz:
				var a:=start+k
				var b:=a+stride
				if under:f._idx.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
				else:f._idx.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b]))

static func duvet(f:Forge,tint:Color,trim:Color):
	const NX:=68
	const NZ:=65
	# Extra rows wrap the doubled cloth back under the lip. Offsets are
	# measured along the cloth normal, so the cuff continues down the sides.
	const CUFF:=[Vector2(0,.032),Vector2(.012,.028),Vector2(.016,.019),
		Vector2(.014,.009),Vector2(.01,.002),Vector2(.011,-.004)]
	var points:=PackedVector3Array()
	var tones:=PackedColorArray()
	for j in NZ+1:
		var row:=j-clampi(j-10,0,5)
		var v:=-1.462+row*.035
		for i in NX+1:
			var u:=(i-NX*.5)*.04
			var dx:=u+.026*sin(v*6.+u)+.018*cos(9.*v)
			var dz:=v+.021*sin(4.*u+v)-.019*u
			# Sewn-through cells lose loft at the baffle lines.
			var seam:=_bell(3.6*sin(dx*PI/.431))*smoothstep(-1.11,-1.02,v)
			seam=maxf(seam,_bell(3.6*sin((dz+.682)*PI/.39)))
			var clearance:=_bag_distance(u,v)
			var p:=_quilt(u,v,seam,clearance)
			var c:=tint.lerp(Color("efe6d9"),.42) if j<=13 else tint
			if j==8:c=c.lerp(trim,.38)
			if j<=15:
				var offset:Vector2=CUFF[j-10] if j>=10 else Vector2(0,.032*smoothstep(4.,10.,j))
				var angle:=clampf((absf(u)-SHOULDER)/ROLL,0.,PI*.5)
				p+=Vector3(signf(u)*sin(angle)*offset.y,cos(angle)*offset.y,offset.x)
			var crease:=.083*seam+.28*(1.-smoothstep(.0,.082,clearance))
			crease+=.08*_bell((v+.307)*31.)
			if j>=13:crease+=.25*_bell((v+1.103)*27.)
			var hem:=mini(mini(i,NX-i),NZ-j)
			if hem==1:crease+=.155
			if hem==0:c=c.lerp(trim,.28)
			points.append(p)
			tones.append(c.darkened(crease))
	_grid(f,points,tones,NX,NZ,Vector2(1.36,1.05),WEAVE)

# Draw the face of each upholstered channel into two covered buttons.
# The perimeter sinks back inside the rounded bolster behind the panel.
static func tuft(f:Forge,centre:Vector3,tint:Color,phase:float):
	const NX:=16
	const NZ:=26
	var points:=PackedVector3Array()
	var tones:=PackedColorArray()
	for j in NZ+1:
		var y:=(13-j)*.036
		for i in NX+1:
			var x:=(i-8)*.028
			var outer:=maxf(absf(x)/.224,absf(y)/.468)
			var inset:=smoothstep(.78,1.,outer)
			var distance:=Vector2(x,absf(y)-.18).length()
			var socket:=_bell(distance/.075)
			var pleat:=sin(6.*atan2(absf(y)-.18,x)+phase+distance*8.)
			var z:=.041-.027*socket-.084*inset
			z+=.006*pleat*_bell((distance-.078)/.048)
			z+=.002*sin(18.*x+phase)*cos(22.*y-phase)
			points.append(centre+Vector3(x,y,z))
			tones.append(tint.darkened(.19*socket+.21*inset))
	_grid(f,points,tones,NX,NZ,Vector2(.224,.468),WEAVE)
	for side:float in [-1.,1.]:
		var p:=centre+Vector3(0,side*.18,.019)
		f.paint(tint.darkened(.29),.79,0.,0.,WEAVE)
		f.ring(p,Vector3.BACK,.017,.0028,16,4)
		f.paint(tint.lightened(.08),.84,0.,0.,WEAVE)
		f.ball(p,Vector3(.016,.016,.007),12,6)

# The fitted sheet wraps around the reduced mattress core. The player can
# remove the two pillows independently. Keep this grid separate from the
# quilt so the cuff and the lower hanging corners stay put.
static func sheet(f:Forge,tint:Color):
	const NX:=92
	const NZ:=40
	var points:=PackedVector3Array()
	var tones:=PackedColorArray()
	for j in NZ+1:
		var z:=-2.21+float(j)*.026
		for i in NX+1:
			var x:=2.21*(float(i)/NX-.5)
			var edge:=minf(1.105-absf(x),z+2.21)
			var roll:=1.-smoothstep(0.,.081,edge)
			var slack:=sin(19.*x-11.*z+.6*sin(22.*z))+.74*cos(12.*x+27.*z)
			var y:=.645-.082*roll*roll-.047*smoothstep(-1.31,-1.17,z)
			y+=.0017*slack+.002*sin(61.*x+slack)*smoothstep(.75,1.02,absf(x))
			points.append(Vector3(x,y,z))
			tones.append(tint.darkened(.07+.11*roll))
	_grid(f,points,tones,NX,NZ,Vector2(1.105,.52),WEAVE,false,.36)

# Two panels pinch together at the perimeter. The lower panel flattens
# against the bed while the upper panel keeps a shallow head impression.
static func pillow(f:Forge,cloth:int):
	const NX:=40
	const NZ:=32
	var half:=Vector2(.349,.256)
	var tint:=Color("93abb2")
	for under:bool in [false,true]:
		var points:=PackedVector3Array()
		var tones:=PackedColorArray()
		for j in NZ+1:
			var v:=2.*j/NZ-1.
			for i in NX+1:
				var u:=2.*i/NX-1.
				var edge:=maxf(absf(u),absf(v))
				var puff:=sqrt(maxf(0.,(1.-u*u)*(1.-v*v)))
				var tuck:=smoothstep(.54,1.,edge)
				var pleat:=sin(18.*u-4.*v+.71*sin(8.*v))+.56*cos(15.*v+4.*u)
				var x:=half.x*u*(1.-.066*pow(v,4.))+.004*pleat*tuck
				var z:=half.y*v*(1.-.059*pow(u,4.))+.006*sin(6.*u+v)*tuck
				var y:=.076+.012*sin(3.*u+v)+.006*pleat*tuck
				var pull:=_bell((absf(u-.12*v)-.69)*16.)*smoothstep(.26,.88,absf(v))
				y+=.008*pow(absf(u*v),4.)
				var dent:=_bell(2.6*u+.53)*_bell(2.5*v-.31)
				var fill:=.144-.041*dent+.025*pleat*tuck-.031*pull
				y=maxf(0.,y-.109*puff) if under else y+fill*puff
				var c:=tint.darkened(.093*tuck+.065*pull+.08*dent)
				if edge==1.:c=tint.lerp(Color("e6d8bb"),.82)
				elif edge>.91:c=c.darkened(.14)
				points.append(Vector3(x,y,z))
				tones.append(c)
		_grid(f,points,tones,NX,NZ,half,cloth,under)
		if under:continue
		# A narrow welt on the stitched perimeter replaces the solid white
		# block that used to protrude from the middle of the pillow.
		f.paint(Color("d3c9b3"),.82,0.,0.,cloth)
		for j in [0,NZ]:
			for i in range(1,NX+1):
				var k:int=j*(NX+1)+i
				f.rod(points[k-1],points[k],.0027,-1.,5,false)
		for i in [0,NX]:
			for j in range(1,NZ+1):
				var k:int=j*(NX+1)+i
				f.rod(points[k-NX-1],points[k],.0027,-1.,5,false)
