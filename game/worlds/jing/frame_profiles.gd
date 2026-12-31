extends RefCounted
## Section sweeps for the street timber frame. Dimensions are metres.
## End sections bury into the member above or below unless capped here.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# Each section is (level, half-width, half-depth, corner cut). The four
# broad faces remain flat while the shoulders change pitch at each seat.
static func _pier(k,mat: int,p: Vector3,sections: Array,cap := false) -> void:
	var prev := PackedVector3Array()
	for s: Vector4 in sections:
		var c := p+Y*s.x
		var u := s.y
		var v := s.z
		var r := s.w
		var row := PackedVector3Array([c-X*(u-r)+Z*v,c+X*(u-r)+Z*v,
				c+X*u+Z*(v-r),c+X*u-Z*(v-r),c+X*(u-r)-Z*v,
				c-X*(u-r)-Z*v,c-X*u-Z*(v-r),c-X*u+Z*(v-r)])
		if not prev.is_empty():
			for j in 8:
				var n := (j+1)%8
				k._quad(prev[j],prev[n],row[n],row[j],mat)
		prev = row
	if cap:
		k._quad(prev[0],prev[1],prev[2],prev[7],mat)
		k._quad(prev[7],prev[2],prev[3],prev[6],mat)
		k._quad(prev[6],prev[3],prev[4],prev[5],mat)

# Sloped stone cheeks keep water away from the jamb. Carry the same
# bearing and clear door width as the former rectangular block.
static func jamb(k,p: Vector3) -> void:
	_pier(k,k.ASHLAR,p,[Vector4(-.012,.196,.247,.033),Vector4(.075,.196,.247,.042),
			Vector4(.128,.154,.21,.058),Vector4(.33,.158,.212,.054),
			Vector4(.401,.199,.247,.039)])
	_pier(k,k.COPING,p,[Vector4(.389,.194,.24,.037),Vector4(.418,.222,.269,.048),
			Vector4(.456,.222,.269,.043),Vector4(.484,.177,.23,.026)],true)

static func base(k,p: Vector3,r: float) -> void:
	_pier(k,k.COPING,p,[Vector4(-.012,r*1.68,r*1.68,r*.29),Vector4(.084,r*1.68,r*1.68,r*.31),
			Vector4(.151,r*1.32,r*1.32,r*.56),Vector4(.213,r*1.29,r*1.29,r*.6)])
	_pier(k,k.ASHLAR,p,[Vector4(.208,r*1.29,r*1.29,r*.6),Vector4(.253,r*1.55,r*1.55,r*.55),
			Vector4(.303,r*1.55,r*1.55,r*.59)],true)

# The shaft swells slightly at the foot, then draws in below the flared
# bearing block. In upper storeys this sits on timber, without a stone base.
static func post(k,p: Vector3,h: float,ground: bool,corner: bool) -> void:
	var phase := p.dot(Vector3(12.7,3.9,5.1))
	var cut := .043+.006*sin(phase)
	var foot := .34 if ground else .216
	if corner or ground:
		_pier(k,k.ASHLAR if ground else k.TIMBER,p,[
			Vector4(-.012,.204,.201,.044),Vector4(.069,.204,.201,.039),
			Vector4(foot*.62,.169,.17,.071),Vector4(foot,.191,.194,.052)],true)
	else:
		foot = .0
	_pier(k,k.POST,p,[Vector4(foot-.008,.164,.16,cut*1.27),
			Vector4(h*.35,.155,.158,cut),Vector4(h-.83,.137,.144,cut*.81),
			Vector4(h-.644,.194,.197,cut*1.31),Vector4(h-.36,.202,.203,cut)])

# A curved haunch under the end of each beam. The shoulders are carved
# out of the support, leaving a clear arch above the window openings.
static func haunch(k,p: Vector3,direction: float,length: float) -> void:
	var prior := PackedVector3Array()
	for step: Vector2 in [Vector2(.12,1.054),Vector2(.25,1.008),Vector2(.30,.877),
			Vector2(.42,.784),Vector2(.68,.69),Vector2(.91,.68),Vector2(1.,.59)]:
		var q := p+X*(direction*length*step.x)
		var front := q+Z*(.222-.038*step.x)
		var toe := front-Y*step.y
		var row := PackedVector3Array([front-Y*.485,toe+Y*.033,toe-Z*.034,q-Y*step.y+Z*.045])
		if not prior.is_empty():
			for j in 3:
				if direction>0.:
					k._quad(prior[j+1],row[j+1],row[j],prior[j],k.TIMBER)
				else:
					k._quad(prior[j],row[j],row[j+1],prior[j+1],k.TIMBER)
		prior = row
	if direction>0.: prior.reverse()
	k._quad(prior[0],prior[1],prior[2],prior[3],k.TIMBER)

# Use the recessed beam behind the fascia as the continuous structural
# member. The exposed lower lip drops into the corbel at each post.
static func beam(k,p: Vector3,width: float) -> void:
	var prev := PackedVector3Array()
	for t: float in [-1.,-.8,-.63,-.32,.16,.6,.81,1.]:
		var seat := smoothstep(.52,1.,absf(t))
		var q := p+X*(t*width*.5)+Z*(.206+.044*seat)
		var lo := q-Y*(.576+.093*seat+.008*cos(p.x+t*5.3))
		var row := PackedVector3Array([q-Y*.334,lo+Y*.052,lo-Z*.035,lo-Z*.111])
		if not prev.is_empty():
			for j in 3:
				k._quad(prev[j+1],row[j+1],row[j],prev[j],k.TIMBER)
		prev = row

# A broad convex crown and a narrow lower rebate carry rain past the rail.
static func handrail(k,p: Vector3,length: float) -> void:
	var prev := PackedVector3Array()
	var phase := p.dot(Vector3(17.3,9.3,6.6))
	for t: float in [-1.,-.92,-.79,-.59,-.21,.12,.46,.72,.87,1.]:
		var lift := smoothstep(.62,1.,absf(t))
		var sag := (.008+.006*sin(phase))*(1.-t*t)
		var q := p+X*(t*length*.5)+Y*(.036*lift-sag)
		var sweep := .097+.013*lift+.004*cos(t*7.+phase)
		var lip := q+Z*sweep
		var seat := q-Y*(.052+.039*lift)
		var row := PackedVector3Array([q+Y*.064,lip+Y*.04-Z*.022,
				lip+Y*.014,lip-Y*.015,seat+Z*.056,seat-Z*.063,
				q-Z*.09+Y*.019,q-Z*.072+Y*.049])
		if not prev.is_empty():
			for j in 8:
				var n := (j+1)%8
				k._quad(prev[n],row[n],row[j],prev[j],k.TIMBER)
		prev = row

static func newel(k,p: Vector3) -> void:
	_pier(k,k.POST,p,[Vector4(-.105,.09,.088,.017),Vector4(-.018,.09,.088,.023),
			Vector4(.039,.126,.126,.044),Vector4(.106,.126,.126,.045)])
	_pier(k,k.TIMBER,p,[Vector4(.096,.125,.125,.044),Vector4(.141,.1,.1,.038),
			Vector4(.181,.047,.047,.024)],true)

# Thick shoulders lock into both rails. The narrower waist makes light
# visible between balusters even at the oblique view down the street.
static func baluster(k,p: Vector3,h: float,tall: bool) -> void:
	var width := .046 if tall else .036
	var prev := PackedVector3Array()
	for s: Vector2 in [Vector2(.0,1.05),Vector2(.169,1.05),Vector2(.276,.64),
			Vector2(.695,.58),Vector2(.827,1.),Vector2(1.,1.)]:
		var q := p+Y*(s.x*h)
		var a := width*s.y
		var row := PackedVector3Array([q-X*(a*.63)+Z*a,q+X*(a*.63)+Z*a,
				q+X*a+Z*(a*.53),q+X*a-Z*a,q-X*a-Z*a,q-X*a+Z*(a*.53)])
		if not prev.is_empty():
			for j in 6:
				var n := (j+1)%6
				k._quad(prev[j],prev[n],row[n],row[j],k.TIMBER)
		prev = row
