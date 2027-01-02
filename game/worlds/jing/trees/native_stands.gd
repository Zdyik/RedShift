extends "whole_tree.gd"
## River terraces, mixed hardwood slopes and wind-pruned crests. The leader
## and buttresses share the old tree builder. All scales use the same forks.
const TYPES := ["dawn_redwood","hackberry","juniper"]

# Stable coordinates are important here. A streamed ground triangle can move
# vertically at a tile transition, but it must never change the tree species.
static func choose(original: String,at: Vector2,elevation: float,slope: Vector2,woodland: float,choice: float) -> String:
	var grove := .49+.22*sin(at.x*.051+at.y*.037)+.21*cos(at.y*.092-at.x*.034)
	var exposure := clampf(.31*slope.length()+.22*slope.x-.16*slope.y,0.,.55)
	if elevation<.34: return original
	if elevation<8.7 and slope.length()<.57:
		if choice<.26+.46*grove+.18*woodland: return "dawn_redwood"
	elif elevation>105. or exposure>.29:
		if choice<.14+.23*grove+.48*exposure+.24*smoothstep(105.,264.,elevation): return "juniper"
	elif elevation<97. and choice<.15+grove*.33+.12*woodland:
		return "hackberry"
	return original

func profile(kind: String,age: int) -> int:
	style=age
	seed=age*2.13+TYPES.find(kind)*1.41
	var river := kind=="dawn_redwood"
	var crag := kind=="juniper"
	pine=river or crag
	var count := 12
	if river:
		height=[14.6,12.8,11.4][age]
		width=.265+.038*age
		wood=Color("834c36")
		buds=[Color("6b863c"),Color("738747"),Color("ac6937")][age]
		count=19
	elif crag:
		height=[5.7,6.4,4.95][age]
		width=.235+.047*age
		wood=Color("785c49")
		buds=[Color("3f5740"),Color("435d4e"),Color("515f3e")][age]
		count=10
	else:
		height=[7.2,8.43,6.69][age]
		width=.244+.036*age
		wood=Color("796e56")
		buds=[Color("71813e"),Color("516934"),Color("94803b")][age]
	return count

func build(builder,kind: String,age: int,level: int) -> void:
	host=builder
	lod=level
	var count:=profile(kind,age)
	var river:=kind=="dawn_redwood"
	var crag:=kind=="juniper"
	_leader()
	if lod==0: _base()
	var lee := _dir(seed+1.3)
	for j in count:
		var q := j/float(count-1)
		# Opposite, slightly drooping branches taper to a narrow leader.
		var angle := seed+((j>>1)*TURN+j%2*PI if river else j*TURN)+.24*sin(j+seed)
		var d := _dir(angle)
		var start := _pick(lerpf(4.3 if river else 5.8,19.54,q)+.25*sin(j*4.71+seed)*(1.-q))
		var run := (3.34 if river else (2.54 if crag else 3.27))*(.91+.21*sin(j*4.3+seed))
		run *= pow(1.-.97*q,.84 if river else .45)
		var lift := 1.78+1.69*(1.-q)+.63*cos(angle)
		if river: lift=.21+.87*q+.31*sin(j*1.78+seed)
		if crag: lift=.35+.64*q+.41*sin(j+seed)
		var tip := start+d*run+UP*lift
		if crag: tip+=lee*(1.89-.97*q)
		if j==count-1: tip=trunk[20]+UP*.16
		var turn := UP.cross(d)
		var load_drop := -.28-.29*(1.-q)+.20*cos(3.62*j+seed) if river else .28+.24*sin(j*2.64+seed)
		var fork := start.lerp(tip,.51)+(UP*load_drop+turn*.38*sin(seed+j))*(1.-.69*q)
		if j==count-1: fork=start.lerp(tip,.52)+d*.051
		var tone := buds.darkened(.14-.18*q+.081*cos(j*3.91))
		if lod>0:
			_outer(j,count,angle,start,fork,tip,tone)
			continue
		var first: int = host._indices.size()
		var bend := fork.lerp(tip,.58)+(turn*.165*cos(angle*2.31)-UP*.126)*(1.-q)
		var arm := _scaffold(start,fork,bend,tip,angle,width*(.42-.29*q))
		_keep(first)
		var branches := 6 if river else 9
		for k in branches:
			var r := k/float(branches)
			var joint := _on_arm(arm,1.-r*.60)
			var a := angle+(.19+r*1.32)*(1. if k%2 else -1.)+sin(k*1.37+j)*.24
			var ray := _dir(a)
			var arc := (ray+UP*(.42+.4*sin(a*2.63+k)))*(.68+.37*sin(j+k*1.3+seed))
			if not pine: arc*=1.49
			if crag: arc+=lee*.53
			var end := joint+arc
			var mid := joint.lerp(end,.53)+UP*(-.12 if river else .19)
			first=host._indices.size()
			var lateral := _lateral(joint,mid,end,a,.041-.017*q)
			_keep(first)
			for n in (5 if river else 6):
				var phase := seed+3.2*j+5.1*k+TURN*n
				var root := _on_arm(lateral,1.-n*.105)
				var direction := (ray*.67+_dir(phase)*.74+UP*(.41+.53*cos(phase))).normalized()
				var v := direction*(.64+.18*cos(a+phase))
				var wing := UP.cross(ray)+UP*(.83*sin(phase))
				var c := tone.lightened(.066*cos(phase)+.025)
				first=host._indices.size()
				host._shoot(pine,root,v,wing,c,sin(phase))
				_keep(first)
				var support := wing.slide(direction).normalized().cross(direction)
				if support.y<0.: support=-support
				for m in 3:
					var bud := _on_shoot(root,v,support,.16+.23*m)
					var side := direction.cross(wing).normalized().rotated(direction,m*TURN+phase)
					var ext := (direction*.56+side*.74)*(.49+.18*cos(m+phase))
					first=host._indices.size()
					host._shoot(pine,bud,ext,side.cross(direction),c,cos(phase+m),pine and m!=0)
					if m==0: _keep(first)
					if not pine and m==1:
						var normal := side.cross(direction).normalized().cross(ext.normalized())
						if normal.y<0.: normal=-normal
						_lamina(_on_shoot(bud,ext,normal,.61),ext.normalized(),c,phase+m)
					elif river and m==1:
						_feather(bud,ext,side.cross(direction).normalized(),c)
					elif crag and m!=0:
						host._needles(bud,ext,side.cross(direction),c,phase+m,10)
	host._lod_indices=simplified

func _feather(p: Vector3,v: Vector3,wing:Vector3,c:Color) -> void:
	# Two ranks of opposite flat needles attached along one spray.
	var normal := wing.cross(v.normalized())
	if normal.y<0.: normal=-normal
	for i in 9:
		var t := i*.096+.09
		var foot := _on_shoot(p,v,normal,t)
		for s: float in [-1.,1.]:
			var width_m := (.026+.049*sin(PI*t))*s
			var n := (UP+wing*s*.44).normalized()
			var k: int = host._v.size()
			host._point(foot,n,c,Vector2.ZERO,9.,t)
			host._point(foot+v*.022,n,c,Vector2(1.,0.),9.,t)
			host._point(foot+wing*width_m+v*.047+UP*.011,n,c,Vector2(.5,1.),9.,t)
			host._indices.append_array(PackedInt32Array([k,k+1,k+2]))

func _lamina(p: Vector3,d: Vector3,c: Color,a: float) -> void:
	# Three columns meet at an actual spine. Rotate a different scanned blade
	# onto each petiole, preserving the irregular border and insect bites.
	var i := posmod(roundi(a*12.9),5)
	var base: Vector2 = [Vector2(.093,.394),Vector2(.276,.392),Vector2(.414,.355),Vector2(.593,.362),Vector2(.753,.414)][i]
	var tip: Vector2 = [Vector2(.088,.017),Vector2(.276,.019),Vector2(.398,.02),Vector2(.574,.044),Vector2(.704,.017)][i]
	var mid: Vector2 = [Vector2(.083,.069),Vector2(.25,.089),Vector2(.424,.064),Vector2(.582,.072),Vector2(.754,.067)][i]
	var len := .196+.049*cos(a)
	var side := d.cross(UP).normalized().rotated(d,sin(a)*.92)
	var normal := side.cross(d)
	if normal.y<0.: normal=-normal
	for j in 4:
		var t := j/3.
		var axis := side.rotated(d,t*.8*sin(a))
		var rib := p+d*len*t+normal*len*.134*sin(t*PI)-UP*.036*t*t
		var uv := base.lerp(tip,t)
		uv.x+=(mid.x-.5*(base.x+tip.x))*sin(t*PI)
		for sign_x: float in [-1.,0.,1.]:
			if j<3 and sign_x<1.: host._join(host._v.size(),3)
			var point := rib+axis*(len*sign_x*.223)-normal*(absf(sign_x)*.012*sin(PI*t))
			var n := normal+axis*sign_x*.45+UP*.37
			host._point(point,n,Color(c,.5+.5*sign_x*t),uv+Vector2(sign_x*mid.y,0.),14.,.48+t*.37)
