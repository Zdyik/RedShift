extends RefCounted
## Profiles cut into Jing's foreground joinery. Metres in the local bay
## frame. Always emit into the building's existing indexed surface.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# A broad face for the adze, four narrower shoulders at the arrises. The
# width, front projection and height of each station need not agree.
const OCT := [Vector2(-.47,1.),Vector2(.47,1.),Vector2(1.,.47),Vector2(1.,-.47),
		Vector2(.47,-1.),Vector2(-.47,-1.),Vector2(-1.,-.47),Vector2(-1.,.47)]

static func _turned(k,p: Vector3,stations: Array,cap := false) -> void:
	var last := PackedVector3Array()
	var seed := p.dot(Vector3(7.31,1.9,17.5))
	for level: Vector4 in stations:
		var ring := PackedVector3Array()
		var mat := int(level.w)
		for i in 8:
			var corner: Vector2 = OCT[i]
			var draw := 1.+.021*sin(seed+2.94*i+level.x*5.2)
			ring.append(p+Vector3(corner.x*level.y*draw,level.x,corner.y*level.z*draw))
		if not last.is_empty():
			for i in 8:
				var j := (i+1)%8
				k._quad(last[i],last[j],ring[j],ring[i],mat)
		last = ring
	if cap:
		var finish := int(stations[-1].w)
		for i in 3:
			k._quad(last[i],last[i+1],last[6-i],last[7-i],finish)

# Engaged columns sit on a flared, battered foot. Rear and front posts
# share a centreline at a corner, so the front assembly replaces both.
static func jamb(k,p: Vector3,h: float,stone: bool) -> void:
	var base: int = k.ASHLAR if stone else k.TIMBER
	var course: int = k.COPING if stone else k.POST
	var ankle := .52 if stone else .28
	_turned(k,p,[
		Vector4(.0,.238,.211,base),
		Vector4(ankle*.19,.238,.211,base),
		Vector4(ankle*.31,.196,.189,course),
		Vector4(ankle*.61,.179,.168,base),
		Vector4(ankle*.79,.211,.206,course),
		Vector4(ankle*.9,.205,.206,course),
		Vector4(ankle,.174,.168,base),
		Vector4(ankle+.048,.166,.16,k.TIMBER),
		Vector4(h*.46,.155,.149,k.POST),
		Vector4(h-.94,.134,.132,k.POST),
		Vector4(h-.864,.169,.171,k.TIMBER),
		Vector4(h-.817,.17,.17,k.POST),
		Vector4(h-.774,.153,.151,k.TIMBER),
		Vector4(h-.61,.247,.232,k.POST),
		Vector4(h-.53,.253,.239,k.TIMBER)])

static func door_jamb(k,p: Vector3,h: float) -> void:
	# The base fits within the projecting sill abutment. Draw the shaft
	# back towards the leaf so the strike and strap remain unobstructed.
	_turned(k,p+Z*.235,[
		Vector4(-.006,.219,.259,k.ASHLAR),
		Vector4(.065,.219,.259,k.ASHLAR),
		Vector4(.103,.187,.213,k.COPING),
		Vector4(.27,.167,.184,k.ASHLAR),
		Vector4(.323,.188,.214,k.ASHLAR),
		Vector4(.378,.204,.236,k.COPING),
		Vector4(.411,.203,.235,k.COPING),
		Vector4(.481,.149,.16,k.ASHLAR),
		Vector4(.482,.096,.085,k.ASHLAR)],true)
	_turned(k,p+Z*.132,[
		Vector4(.415,.114,.133,k.TIMBER),
		Vector4(.502,.119,.141,k.POST),
		Vector4(.568,.102,.127,k.TIMBER),
		Vector4(h*.49,.098,.113,k.POST),
		Vector4(h-.319,.085,.11,k.POST),
		Vector4(h-.252,.114,.139,k.TIMBER),
		Vector4(h-.193,.111,.147,k.POST),
		Vector4(h-.114,.163,.193,k.POST),
		Vector4(h+.03,.166,.195,k.TIMBER)])

# Shorter profiles for the gallery seen across the roofs. One shaft serves
# both sides of the corner. The taper clears the open shutters above it.
static func high_post(k,p: Vector3,h: float) -> void:
	_turned(k,p,[
		Vector4(0.,.201,.2,k.TIMBER),
		Vector4(.56,.182,.185,k.TIMBER),
		Vector4(.664,.151,.155,k.POST),
		Vector4(h-1.1,.135,.136,k.POST),
		Vector4(h-1.03,.164,.167,k.TIMBER),
		Vector4(h-.964,.168,.168,k.POST),
		Vector4(h-.88,.154,.156,k.TIMBER),
		Vector4(h-.653,.244,.245,k.POST),
		Vector4(h-.571,.257,.257,k.TIMBER)])

# A stepped and flared capital turns the round free-standing post into
# the wider flat bearing required by the transverse beam.
static func bearing(k,p: Vector3,r: float) -> void:
	_turned(k,p,[
		Vector4(-.738,r*.87,r*.87,k.POST),
		Vector4(-.695,r*1.21,r*1.21,k.POST),
		Vector4(-.65,r*1.24,r*1.24,k.TIMBER),
		Vector4(-.596,r*1.06,r*1.06,k.POST),
		Vector4(-.455,r*1.19,r*1.19,k.POST),
		Vector4(-.324,r*1.57,r*1.53,k.POST),
		Vector4(-.27,r*1.75,r*1.64,k.TIMBER),
		Vector4(-.178,r*1.75,r*1.64,k.POST),
		Vector4(-.098,r*1.66,r*1.51,k.TIMBER)])

# Pierced apron below a balcony beam. A concave cut in the lower edge
# leaves a deeper pendant at either end, splayed towards the newel.
static func apron(k,p: Vector3,width: float,depth: float) -> void:
	var prev := PackedVector3Array()
	var pattern := PackedVector2Array([Vector2(0.,.5),Vector2(.021,.82),Vector2(.056,1.),
			Vector2(.088,.87),Vector2(.106,.54),Vector2(.16,.45),Vector2(.24,.27),
			Vector2(.4,.26),Vector2(.45,.4),Vector2(.5,.46)])
	for i in 2*pattern.size()-1:
		var sample := pattern[mini(i,2*pattern.size()-2-i)]
		var t := sample.x if i<pattern.size() else 1.-sample.x
		var q := p+X*(width*(t-.5))
		var tip := q-Y*(depth*sample.y)
		var row := PackedVector3Array([q-Z*.079,tip-Z*.079,tip+Z*.037,
				tip+Z*.058+Y*.021,q+Z*.058+Y*.052])
		if i:
			for j in 4:
				k._quad(prev[j],row[j],row[j+1],prev[j+1],k.POST if j==2 else k.TIMBER)
		prev = row

# Jointed coping stones, sloping shoulders and a narrow drip groove. Mitre
# the first and last stones around each corner instead of crossing strips.
static func coping(k,w: float,d: float,h: float) -> void:
	var old: Basis = k._rot
	for side in 4:
		k._rot = old*k.ROT[side]
		var span := w if side%2==0 else d
		var front := (d if side%2==0 else w)*.5
		var n := maxi(3,roundi(span/1.54))
		var left := -span*.5
		for i in n:
			var seed := 7.41*i+side*3.71+span
			var right := span*((i+1.)/n-.5)
			if i+1<n: right += .084*sin(seed)
			var prev := PackedVector3Array()
			for t: float in [0.,.055,.58,.956,1.]:
				var end := t==0. or t==1.
				var notch := .013 if end else .0
				var cut := .036 if t==.58 and cos(seed)>.24 else 0.
				var at := lerpf(left+.0021,right-.0021,t)
				var mx := lerpf(-1. if i==0 else .0,1. if i+1==n else .0,t)
				var ledge := .289+.009*sin(seed+t*5.32)-notch
				var y := h+.011-.003*cos(seed+t*2.1)-notch
				var p := Vector3(at,y,front)
				var axis := Vector3(mx,0.,1.)
				var row := PackedVector3Array([p+axis*.127-Y*.196,
						p+axis*(ledge-.053)-Y*.179,p+axis*(ledge-.034)-Y*.126,
						p+axis*ledge-Y*.105,p+axis*(ledge-cut*.46)-Y*(.026+cut),
						p+axis*(ledge-.027-cut),p+axis*.118])
				if not prev.is_empty():
					for j in 6:
						k._quad(prev[j],row[j],row[j+1],prev[j+1],k.ASHLAR if j>=3 else k.COPING)
				if end:
					if t==1.: row.reverse()
					k._quad(row[0],row[1],row[2],row[6],k.COPING)
					k._quad(row[2],row[3],row[4],row[5],k.ASHLAR)
					k._quad(row[2],row[5],row[6],row[6],k.ASHLAR)
				prev = row
			left = right
	k._rot = old

# A pair of concave spandrels, each with a rolled leading arris and a
# deeply inset web behind the lip. Outer joints end inside the lintel.
static func knee(k,p: Vector3,sign_x: float,scale: float) -> void:
	var prev := PackedVector3Array()
	for v: Vector2 in [Vector2(.061,.643),Vector2(.164,.638),Vector2(.222,.568),
			Vector2(.235,.429),Vector2(.291,.324),Vector2(.39,.235),
			Vector2(.543,.169),Vector2(.75,.141),Vector2(.817,.083),Vector2(.836,.005)]:
		var at := p+X*(sign_x*v.x*scale)
		var heel := at-Y*(v.y*scale)
		var row := PackedVector3Array([at-Z*.08,heel-Z*.08,heel+Z*.076,
				heel+Z*.101+Y*.026,heel+Z*.101+Y*.062,heel+Z*.067+Y*.081,
				at+Z*.067+Y*.111])
		if not prev.is_empty():
			for j in 6:
				var mat: int = k.POST if j in [2,3] else k.TIMBER
				if sign_x>0.:
					k._quad(prev[j],row[j],row[j+1],prev[j+1],mat)
				else:
					k._quad(row[j],prev[j],prev[j+1],row[j+1],mat)
		prev = row

static func newel(k,p: Vector3) -> void:
	_turned(k,p,[
		Vector4(.0,.086,.078,k.TIMBER),Vector4(.108,.085,.078,k.TIMBER),
		Vector4(.16,.061,.061,k.POST),Vector4(.611,.052,.054,k.POST),
		Vector4(.659,.081,.071,k.TIMBER),Vector4(.753,.079,.074,k.POST),
		Vector4(.787,.099,.107,k.TIMBER),Vector4(.912,.099,.107,k.POST),
		Vector4(.936,.079,.083,k.TIMBER),Vector4(.974,.11,.111,k.TIMBER),
		Vector4(1.,.11,.111,k.TIMBER),Vector4(1.049,.065,.061,k.POST),
		Vector4(1.058,.031,.03,k.POST)],true)

static func baluster(k,p: Vector3,tall: bool) -> void:
	var r := 1.+.054*sin(p.x*9.4+p.z*13.2)
	var foot := (.064 if tall else .048)*r
	var waist := (.029 if tall else .021)*r
	var bead := (.066 if tall else .04)*r
	if tall:
		# Lathe work alternates with flat-sawn cutouts. The shoulder
		# continues through the upper crosspiece as a pegged tenon.
		_turned(k,p,[Vector4(.0,foot,.041,k.TIMBER),Vector4(.046,foot,.042,k.TIMBER),
			Vector4(.074,foot*.83,.034,k.POST),Vector4(.094,waist,.028,k.TIMBER),
			Vector4(.141,waist*.88,.026,k.TIMBER),Vector4(.196,bead*.71,.041,k.TIMBER),
			Vector4(.233,bead,.048,k.TIMBER),Vector4(.263,bead*.96,.045,k.TIMBER),
			Vector4(.31,waist,.033,k.TIMBER),Vector4(.325,waist,.03,k.POST),
			Vector4(.337,bead*.73,.041,k.POST),Vector4(.358,bead*.72,.041,k.TIMBER),
			Vector4(.389,waist,.029,k.TIMBER),Vector4(.464,foot*.69,.04,k.TIMBER),
			Vector4(.506,.032,.03,k.TIMBER),Vector4(.648,.032,.03,k.POST)])
		return
	# Flat-sawn, with a waisted central cut and a broad square foot.
	# Six faces carry the chamfers through the changing cross-section.
	var prev := PackedVector3Array()
	for v: Vector2 in [Vector2(.0,foot),Vector2(.061,foot),Vector2(.108,waist),
			Vector2(.216,waist*.94),Vector2(.286,bead),Vector2(.335,bead),
			Vector2(.392,waist),Vector2(.465,foot*.79)]:
		var a := p+Y*v.x
		var b := v.y
		var d := .021+.31*b
		var row := PackedVector3Array([a+Vector3(-b+.009,0,d),a+Vector3(b-.009,0,d),
				a+Vector3(b,0,d-.009),a+Vector3(b,0,-d),
				a+Vector3(-b,0,-d),a+Vector3(-b,0,d-.009)])
		if not prev.is_empty():
			for j in 6:
				var n := (j+1)%6
				k._quad(prev[j],prev[n],row[n],row[j],k.TIMBER)
		prev = row

# The crest swells up over the tenons. The lower shoulder remains level
# where it beds on the backing rail. Preserve a continuous curved glint
# along the rolled crown rather than a flat bright strip.
static func grip(k,p: Vector3,width: float) -> void:
	var prev := PackedVector3Array()
	var count := maxi(6,ceili(width/.3))
	for i in count+1:
		var t := float(i)/count
		var arm := pow(1.-2.*minf(t,1.-t),4.)
		var h := .113+.074*arm+.005*sin(t*8.1+p.x*2.6)
		var d := .084+.014*arm+.003*cos(13.*t+p.z)
		var a := p+X*((t-.5)*width)
		var chip:=.008*maxf(0.,sin(p.x*11.41+p.z+t*31.)*5.-4.)
		var row := PackedVector3Array([a+Z*(d-.023),a+Z*d+Y*.023,a+Z*(d-chip)+Y*(h-.041-chip),
				a+Z*(d*.78-chip)+Y*(h-.013-chip),a+Y*h,a-Z*(d*.78)+Y*(h-.013),
				a-Z*d+Y*(h-.041),a-Z*d+Y*.023,a-Z*(d-.023)])
		if i:
			for j in 9:
				var n := (j+1)%9
				k._quad(prev[j],row[j],row[n],prev[n],k.TIMBER)
		prev = row
