extends "res://scripts/relay_forge.gd"
## Shop-fitted steel around the original two metre cast posts. The inner
## rail, diagonal, fluted column and expansion screws remain in place.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const HAND := Y*1.07
const ALONG := Basis(-Y,X,Z)
# Vertex paint carries rubbing, water retention and deposited weld metal.
const CAST := Color(.16,.19,.0)
const RUB := Color(.8,.13,.0)
const JOINT := Color(.24,.79,.0)
const INSERT := Color(.95,.26,.0)
const BEAD := Color(.35,.22,1.)
var _distant := PackedInt32Array()
var _medium := PackedInt32Array()

static func install(stock: Dictionary) -> void:
	if stock.has("rook_steel"): return
	var skin := ShaderMaterial.new()
	skin.shader = preload("rook_steel.gdshader")
	for scan in ["flaking","flaking_n","flaking_arm","scraped","scratches","deposits"]:
		skin.set_shader_parameter(scan,stock.surface.get_shader_parameter(scan))
	stock.rook_steel=skin
	stock.meshes.rook_splice=new()._hardware()

# Indices for a coarser turning. Pin the outside edges, the neck of
# the finial and intermediate points along the set of the handrail.
func _steps(base: int, count: int, rings: Array, stride: int) -> PackedInt32Array:
	var order := PackedInt32Array()
	for i in range(1,rings.size()):
		for j in range(0,count,stride):
			var a: int = base + rings[i-1]*(count+1)+j
			var b: int = base + rings[i]*(count+1)+j
			order.append_array([a,a+stride,b,a+stride,b+stride,b])
	return order

func _handrail() -> void:
	# A slip jacket over the old tube. The collars at each end stop
	# short of the screw head on the original expansion joint.
	var base := _pos.size()
	paint(RUB)
	turned(HAND,[Vector2(.045,.074),Vector2(.066,.082),Vector2(.067,.093),
		Vector2(.064,.101),Vector2(.064,.146),Vector2(.058,.159),
		Vector2(.058,.314),Vector2(.057,.535),Vector2(.058,.76),
		Vector2(.057,1.),Vector2(.058,1.26),Vector2(.057,1.51),
		Vector2(.058,1.749),Vector2(.058,1.841),Vector2(.064,1.854),
		Vector2(.064,1.899),Vector2(.067,1.907),Vector2(.066,1.918),
		Vector2(.045,1.926)],24,ALONG)
	# At medium range twelve sides still clear the core even where
	# the handrail dips. Beyond that the original tube carries the line.
	_medium.append_array(_steps(base,24,[0,1,4,5,7,9,11,13,14,17,18],2))
	# The fillet crown wanders in and out along each burn. Wet scale
	# collects in the small undercut where the bead meets the jacket.
	for s: float in BOTH:
		var x := 1.-s*.847
		var start := _pos.size()
		paint(BEAD)
		turned(HAND,[Vector2(.057,x-.012*s),Vector2(.065,x-.006*s),
			Vector2(.0656,x),Vector2(.061,x+.007*s),Vector2(.056,x+.012*s)],36,ALONG)
		for j in range(start,_pos.size()):
			var a := TAU*((j-start)%37)/36.
			var drift := .0019*sin(6.*a+s)+.0008*sin(13.*a)
			var melt := .0008*sin(14.*a+s)+.0006*sin(5.*a)
			_pos[j]+=X*drift+(-Y*cos(a)+Z*sin(a))*melt

func _head() -> void:
	var base := _pos.size()
	paint(CAST)
	turned(Vector3.ZERO,[Vector2(.038,1.096),Vector2(.061,1.129),
		Vector2(.056,1.143),Vector2(.043,1.145),Vector2(.035,1.162),
		Vector2(.042,1.171),Vector2(.052,1.178),Vector2(.062,1.199),
		Vector2(.063,1.218),Vector2(.054,1.241),Vector2(.039,1.257),
		Vector2(.021,1.265),Vector2(.001,1.268)],24)
	_medium.append_array(_steps(base,24,[0,1,2,4,6,7,8,10,12],3))
	_distant.append_array(_steps(base,24,[0,1,4,8,10,12],6))
	paint(INSERT)
	ring(Y*1.151,Y,.044,.005,24,5)
	paint(JOINT)
	turned(Vector3.ZERO,[Vector2(.047,.418),Vector2(.065,.432),
		Vector2(.064,.445),Vector2(.058,.454)],12)
	turned(Vector3.ZERO,[Vector2(.051,.537),Vector2(.065,.541),
		Vector2(.068,.552),Vector2(.041,.564)],12)

func _foot() -> void:
	# Bed plate, two clamping studs and captured nuts on the kerb.
	paint(JOINT)
	bevel(Y*.057,Vector3(.276,.049,.194),Basis.IDENTITY,.009)
	for s: float in BOTH:
		var bolt := X*.101*s+Y*.079
		rod(bolt,bolt+Y*.008,.027,-1.,9,false)
		paint(CAST)
		rod(bolt+Y*.008,bolt+Y*.028,.021,-1.,6)
		paint(INSERT)
		rod(bolt+Y*.028,bolt+Y*.034,.012,.011,7)
		paint(JOINT)

func _tie() -> void:
	# Lower safety bar, paired cheeks and a hot pin where the diagonal
	# meets each stringer. The original brace rises 763 mm in 1934 mm.
	paint(CAST)
	var start := _idx.size()
	rod(Y*.273+X*.033,Y*.273+X*1.966,.022,.023,6,false)
	_medium.append_array(_idx.slice(start))
	_distant.append_array(_idx.slice(start))
	paint(JOINT)
	turned(Vector3.ZERO,[Vector2(.044,.22),Vector2(.057,.232),
		Vector2(.056,.31),Vector2(.048,.321),Vector2(.039,.337)],10)
	for h: float in [.273,.492]:
		var p := Y*h+X*(.037+1.934*(h-.191)/.763)
		for s: float in BOTH:
			paint(CAST)
			var cheek := p+Z*s*.029
			bevel(cheek,Vector3(.14,.084,.024),Basis(Z,.187),.007)
			paint(INSERT)
			rod(cheek+Z*s*.01,cheek+Z*s*.026,.021,.015,7)
		paint(JOINT)
		for sign_x: float in BOTH:
			var stem := p+X*sign_x*.086
			rod(stem,stem-X*sign_x*.029,.035 if h<.4 else .041,.039 if h<.4 else .045,8)

func _hardware() -> ArrayMesh:
	_handrail()
	_head()
	_tie()
	_foot()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{.012:_medium,.047:_distant},FORM)
	return out

static func fit(b: Batch, foot: Vector3, size: Vector3, axes: Basis) -> void:
	install(b.palette)
	b.part("rook_splice",foot,size,Color.WHITE,"rook_steel",axes)
