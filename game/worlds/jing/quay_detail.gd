extends RefCounted
## The open sides of the winch and the undersides of the sailcloth are visible
## from the lower wharf. Keep the fittings on the parent surface.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("4a3e30")
const HEMP := Color("ae8754")
const OAK := Color("60482e")

static func _join(f: Forge, k: int, stride: int, reverse := false) -> void:
	var a := k-stride-1
	f._idx.append_array(PackedInt32Array([a,k,a+1,a,k-1,k] if reverse else [a,a+1,k,a,k,k-1]))

# Forge UVs retain metre-scale linen normals. UV2 is the pattern coordinate
# with an unused unit between swatches so seams never select the next dye.
static func _roof_y(x: float, z: float, phase: float) -> float:
	var span := maxf(0.,1.-x*x/(3.84*3.84))
	var slack := maxf(0.,1.-z*z/(1.48*1.48))
	var fold := sin(x*9.11+phase+.41*z)+.62*sin(x*4.82-z*.32)
	return 3.214-.229*z+slack*(.018*fold-.116*span)

static func canopy(f: Forge, swatch: int) -> void:
	# Three sewn lengths on the same supports. Each uses a different
	# portion of the bolt, maintaining the pitch of the woven pattern.
	const ROWS := 13
	for panel in 3:
		for j in 25:
			var u := j/24.
			var x := (float(panel)+u-1.5)*2.76
			for i in ROWS:
				var v := float(mini(i,10))/10.
				var z := (v-.5)*3.342
				var h := _roof_y(x,z,swatch)
				var dx := _roof_y(x-.02,z,swatch)-_roof_y(x+.02,z,swatch)
				var dz := _roof_y(x,z-.02,swatch)-_roof_y(x,z+.02,swatch)
				var n := Vector3(dx,.04,dz).normalized()
				# Roll the front edge over the cane that carries the curtain.
				if i==10:
					n = Vector3(0.,.82,.57).normalized()
				elif i>10:
					h = 2.785 if i==11 else 2.748
					z = 1.675 if i==11 else 1.637
					n = Vector3(0.,-.24 if i==11 else -.82,1.).normalized()
					v += .014*(i-10)
				var cloth := Vector2(u*.81+.085*panel,v*.78+.096*((panel+1)%3))
				var k := f._pos.size()
				f.paint(Color.WHITE.darkened(.13 if j==0 or j==24 else .0),.82,0.,0.,9)
				f._v(Vector3(x,h,z),n,Vector2(x,(.5-v)*3.43),cloth+Vector2(2.*swatch,0.))
				if i and j: _join(f,k,ROWS,true)

# Scalloped openwork is sewn to the last row of the real drape. Material
# 3 shares the valance's cloth deformation in both depth and colour passes.
# Each pair of short loops is enclosed by one longer loop of dyed braid.
static func _loop(f: Forge, a: Vector3, b: Vector3, drop: float, half: float, steps: int) -> void:
	var span := b-a
	var normal := span.cross(Y).normalized()
	for i in steps+1:
		var t := PI*i/steps
		var u := .5-.5*cos(t)
		var p := a+span*u+Y*(.002-drop*sin(t))
		var along := (span*(.5*sin(t))-Y*(drop*cos(t))).normalized()
		var across := normal.cross(along)
		var k := f._pos.size()
		for sign_x: float in [-1.,1.]:
			var v := p+across*half*sign_x
			f._v(v,(normal+across*.28*sign_x).normalized(),Vector2(t*drop,sign_x*half),Vector2.ONE)
		if i: f._idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

# The full frontage is 15:1. Reserve the central four drops for a single
# 4:1 painting and use offcuts from the canopy for the two side wings.
static func drop(f: Forge, x: float, swatch: int, index: int) -> void:
	var shift := 5.81*index+swatch*2.17
	var height := .535+.022*sin(shift*2.7)
	var rows := [0.,.079,.31,.58,.8,.94,.98,1.]
	# The teahouse doorway sits to the right of the counter.
	var start := 5 if swatch==1 else 4
	var centre := index>=start and index<start+4
	var hem := PackedVector3Array()
	for j in 13:
		var u := j/12.
		var t := 2.*u-1.
		var wave := u*10.8+shift
		var ripple := sin(wave)+.34*sin(wave*1.72)
		var sag := .036*(1.-t*t)
		var wrinkle := .019*ripple+.014*cos(5.*u+shift)
		var h := height+sag+.01*t*sin(shift)+.009*ripple
		var slope := .304*(cos(wave)+.585*cos(wave*1.72))-.104*sin(5.*u+shift)
		for i in rows.size():
			var v: float = rows[i]
			var z := 1.632+wrinkle*(1.+v)+.036*sin(v*PI)+.016*v*cos(shift)
			var a := Vector3(x+.337*t+.012*v*sin(shift),2.756-v*h,z)
			if i==rows.size()-1: hem.append(a)
			var n := Vector3(-slope*(1.+v),(.113*cos(v*PI)+wrinkle+.016*cos(shift))/h,1.).normalized()
			var shade := .96+.024*ripple-.21*pow(absf(t),8.)-(.215 if i==rows.size()-1 else .0)
			f.paint(Color(shade,shade,shade),.77,0.,0.,7 if centre else 9)
			var art := Vector2((index-start+u)*.25,v)
			if index<start:
				art = Vector2(2.*swatch+(index+u)/start,.62+.21*v)
			elif not centre:
				art = Vector2(2.*swatch+(index-start-4+u)/(8-start),.17+.21*v)
			var k := f._pos.size()
			f._v(a,n,Vector2(x+.337*t,(.5-v)*height),art)
			if i and j: _join(f,k,rows.size(),true)
	if swatch in [1,3] or centre:
		f.paint(Color("dbc393"),.82,0.,0.,3)
		for j in 12:
			_loop(f,hem[j],hem[j+1],.032+.003*sin(j+shift),.0033,7)
		f.paint(Color("bb8a51"),.79,0.,0.,3)
		for j in range(0,12,2):
			_loop(f,hem[j],hem[j+2],.073+.004*sin(j+shift),.0045,12)
	# One narrow cane carrying the weight and two ties at the top.
	f.paint(OAK,.72,0.,0.,1)
	f.rod(Vector3(x-.34,2.746,1.623),Vector3(x+.34,2.746,1.623),.017,.014,7)
	f.paint(HEMP,.82,0.,0.,19)
	for side in [-1.,1.]:
		f.rod(Vector3(x+side*.281,2.823,1.509),Vector3(x+side*.267,2.728,1.644),.009,.008,5)

static func lantern(f: Forge, p: Vector3, swatch: int) -> void:
	# Aim the plum branch and the nearer crane towards the waterfront.
	# The mountain panorama is centred. Keep the seam on the rear half.
	const SIDES := 24
	const RINGS := 12
	var at := f._pos.size()
	var turn := PI*.5+(.0 if swatch==2 else .89*signf(-p.x))
	f.ball(p,Vector3(.204,.308,.204),SIDES,RINGS,Basis(Y,turn))
	for i in RINGS+1:
		for j in SIDES+1:
			f._uv2[at+i*(SIDES+1)+j] = Vector2(2.*swatch+1.-float(j)/SIDES,float(i)/RINGS)

static func _band(f: Forge, y: float, r: float, h: float) -> void:
	f.paint(IRON,.65,.56)
	f.rod(Y*(y-h*.5),Y*(y+h*.5),r,r*.989,18,false)
	for j in 8:
		var dir := X.rotated(Y,TAU*j/8.+.25)
		f.rod(Y*y+dir*(r-.006),Y*y+dir*(r+.009),.015,.012,7)

static func winch(f: Forge, hub: Vector3) -> void:
	# Oak stave jacket with an iron hoop and transverse pins. Piece-local
	# metric grain avoids projecting the entire tree across the spindle.
	const SIDES := 13
	var levels := [-3.6,.06,.283,.54,.99,1.47,2.63,5.236]
	for i in SIDES:
		var a := TAU*i/SIDES
		var b := TAU*(i+1)/SIDES
		var tint := OAK.lightened(.059*sin(i*8.36))
		var phase := .042*sin(i*5.17)
		for j in levels.size():
			var y: float = levels[j]
			var r := .18+.004*cos(i*5.1)+.0028*sin(j*4.03+i)
			var bow := .003*sin(y*.96)+.004*cos(y*2.39)
			for side in 4:
				var inside := side==0 or side==3
				var angle: float = lerpf(a,b,[.0,.072,.928,1.][side])+bow
				var dir := X.rotated(Y,angle)
				var norm := X.rotated(Y,lerpf(.5*(a+b),angle,.92 if inside else .25))
				var p := dir*(.166 if inside else r)+Y*y+Z*bow
				var k := f._pos.size()
				f.paint(tint.darkened(.42) if inside else tint,.75,0.,0.,1)
				f._v(p,norm,Vector2(.18*(angle-.5*(a+b)),y+phase),Vector2(.043,6.))
				if j and side: _join(f,k,4,true)
	_band(f,.415,.192,.079)
	_band(f,1.183,.198,.135)
	_band(f,2.87,.19,.086)
	# A single winding line takes six turns. Each coil rests on the previous
	# one and has its own pitch. Use one connected sweep with a continuous UV.
	f.paint(HEMP,.8,0.,0.,19)
	for i in 145:
		var angle := i*TAU/24.
		var dir := X.rotated(Y,angle)
		var p := dir*(.207+.004*cos(3.*angle))+Y*(.548+i*.00268+.005*sin(angle*2.))
		var radius := .0346+.0019*sin(angle*5.17)
		for j in 9:
			var t := j*TAU/8.
			var n := dir*cos(t)+Y*sin(t)
			var k := f._pos.size()
			f._v(p+n*radius,n,Vector2(angle*.207,t*.0346),Vector2(1e3,1e3))
			if i and j: _join(f,k,9)
	# A timber boss, ferrules and the exposed end of the cotter.
	f.paint(OAK,.73,0.,0.,1)
	f.rod(hub-X*.183,hub+X*.138,.142,.134,14)
	f.paint(IRON,.46,.68)
	for d in [-.149,.106]:
		f.rod(hub+X*(d-.024),hub+X*(d+.024),.153,.149,14)
	f.rod(hub+X*.141,hub+X*.167,.074,.06,8)
	f.rod(hub+X*.154-Y*.088,hub+X*.154+Y*.094,.014,.012,5)
	# Spoke tips terminate inside the felloe. Cover its staggered scarfs
	# with iron straps instead of extending rectangles beyond the rim.
	for i in 12:
		var t := TAU*i/12.
		var dir := Z.rotated(X,t)
		f.paint(Color("8c5934").darkened(.09*sin(t*3.)),.66,0.,0.,1)
		f.ring(hub,X,.74,.072+.003*sin(6.34*i),5,9,t-.002,t+TAU/12.+.002)
		if i%2==0:
			f.paint(IRON,.57,.64)
			f.ring(hub,X,.74,.079,3,9,t-.055,t+.055)
			f.rod(hub+dir*.74-X*.088,hub+dir*.74+X*.088,.014,.013,7)
