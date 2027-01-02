extends "res://scripts/relay_forge.gd"
## Saltwater Bay pipe railing and lantern gallery. Dimensions remain in
## deck metres. X is chainage, Z is normal to the panel.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BAY := 102./36.
const BOTH := [-1.,1.]
const BODY := Color("3f4d50")
const ENAMEL := Color("274443")
const BRONZE := Color("80664a")
const EDGE := Color("837665")
const FILLET := Color("786451")
const RAILS := [.172,.739,1.155]
const SOCKET := [.035,.035,.052]

static func bind(b:Batch,near:bool) -> void:
	var m: Dictionary = b.palette.meshes
	if not b.palette.has("salt_iron"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("salt_iron.gdshader")
		for scan in ["deposits","flaking","flaking_n","flaking_arm","scraped","scratches"]:
			mat.set_shader_parameter(scan,b.palette.surface.get_shader_parameter(scan))
		b.palette.salt_iron = mat
		m.quay_panel = new()._panel(false)
		m.quay_pier = new()._post(false)
	if near and not m.has("quay_pin"):
		m.quay_pin = new()._post(true)
		m.quay_sleeve = new()._panel(true)
		m.quay_throw_ring = new()._lifebelt()

# Group only the socket, anchor and weld details into short lengths.
# Keep the pipes, knees and all posts intact across detail transitions.
static func span(b:Batch,finish:Batch,p:Vector3,along:Vector3,height:=1.) -> void:
	var x:=along.normalized()
	var axes:=Basis(x,Y,x.cross(Y))
	var scale:=Vector3(along.length()/BAY,height,1.)
	b.part("quay_panel",p,scale,Color.WHITE,"salt_iron",axes)
	if finish:
		finish.part("quay_sleeve",p,scale,Color.WHITE,"salt_iron",axes)

static func post(b:Batch,finish:Batch,p:Vector3,axis:Vector3,height:=1.) -> void:
	var axes:=Basis(axis,Y,axis.cross(Y))
	var scale:=Vector3(1.,height,1.)
	b.part("quay_pier",p,scale,Color.WHITE,"salt_iron",axes)
	if finish:
		finish.part("quay_pin",p,scale,Color.WHITE,"salt_iron",axes)
		b.footprint(p,.56,.56,.65,.88,0.,Vector2(.289,.289))

func _stock(tone:Color,kind:=0.) -> void:
	paint(tone.srgb_to_linear())
	pivot=Vector2(kind,0.)

func _seal(far:=PackedInt32Array()) -> ArrayMesh:
	var result:=ArrayMesh.new()
	var levels:Dictionary={} if far.is_empty() else {.034:far}
	var arrays:=_arrays()
	arrays[Mesh.ARRAY_CUSTOM0]=null
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
	return result

# The reduced index stream samples the same rings as the full casting.
# It preserves the seats, silhouette and deflection of every length.
func _reduce(far:PackedInt32Array,start:int,width:int,rows:Array,stride:int) -> void:
	for j in rows.size()-1:
		for k in range(0,width-1,stride):
			var a:int=start+rows[j]*width+k
			var c:int=start+rows[j+1]*width+k
			far.append_array([a,a+stride,c,a+stride,c+stride,c])

# Canvas-covered cork with bound wraps. Both lower hooks have a
# clamp at the same eighth-bay centres as the short uprights behind them.
func _lifebelt() -> ArrayMesh:
	_stock(Color("943b2a"),3.)
	var far:=PackedInt32Array()
	_reduce(far,_pos.size(),15,range(0,81,2),2)
	ring(Vector3.ZERO,Z,.481,.064,80,14)
	var brackets:=_idx.size()
	for s:float in BOTH:
		var q:=X*s*(BAY*.125)-Y*.388
		_stock(BODY)
		bevel(q-Z*.019,Vector3(.054,.022,.222),Basis.IDENTITY,.004)
		bevel(q+Z*.081+Y*.044,Vector3(.05,.102,.021),Basis(X,.131),.005)
		rod(q-Z*.142-Y*.039,q-Z*.142+Y*.081,.039,-1.,10)
		_stock(EDGE)
		rod(q-Z*.118+Y*.047,q-Z*.092+Y*.047,.017,-1.,6)
		rod(q+Z*.088+Y*.058,q+Z*.099+Y*.058,.012,.01,10)
	far.append_array(_idx.slice(brackets))
	for i in 4:
		var a:float=(2*i+1)*PI*.25
		_stock(Color("b5a17f"),3.)
		_reduce(far,_pos.size(),15,range(0,9,2),2)
		ring(Vector3.ZERO,Z,.481,.069,8,14,a-.145,a+.145)
		for s:float in BOTH:
			var angle:=a+.147*s
			var axis:=-X.rotated(Z,angle)
			_stock(Color("927553"),3.)
			ring(axis*.481,Z.cross(axis),.066,.0049,16,5)
		# A loose grab line dips between each of the four grips.
		_stock(Color("89704e"),3.)
		var p:=-X.rotated(Z,a)*.538+Z*.016
		for j in range(1,15):
			var t:=j/14.
			var slack:=sin(PI*t)
			var next:=-X.rotated(Z,a+PI*.5*t)*(.538+.059*slack)-Y*.026*slack+Z*(.016+.013*slack)
			rod(p,next+(next-p).normalized()*.0015,.011,-1.,7,false)
			p=next
	return _seal(far)

func _post(fittings:bool) -> ArrayMesh:
	if not fittings:
		_stock(BODY)
		var far:=PackedInt32Array()
		_reduce(far,_pos.size(),21,[0,1,3,6,7,8,10,11,12,14],2)
		turned(Vector3.ZERO,[Vector2(.15,-.009),Vector2(.15,.036),Vector2(.142,.044),
			Vector2(.091,.044),Vector2(.091,.081),Vector2(.082,.109),Vector2(.082,.216),
			Vector2(.062,.259),Vector2(.06,.656),Vector2(.078,.689),Vector2(.078,.784),
			Vector2(.061,.811),Vector2(.059,1.033),Vector2(.086,1.079),Vector2(.086,1.218)],20)
		_stock(BRONZE,1.)
		_reduce(far,_pos.size(),25,[0,2,5,6,9],3)
		turned(Y*1.197,[Vector2(.091,.0),Vector2(.107,.02),Vector2(.109,.038),
			Vector2(.096,.049),Vector2(.077,.053),Vector2(.065,.071),Vector2(.073,.101),
			Vector2(.057,.127),Vector2(.024,.144),Vector2(.002,.148)],24)
		return _seal(far)
	_stock(BRONZE,1.)
	for h:float in [.24,.688,.785,1.076]:
		var radius:=.086 if h>1. else .078
		turned(Y*h,[Vector2(radius-.008,-.013),Vector2(radius+.006,-.008),
			Vector2(radius+.007,.004),Vector2(radius-.007,.013)],18)
	# Plate, four slightly off-axis nuts and an exposed end of the stud.
	for i in 4:
		var q:=Y*.044+X.rotated(Y,(i+.5)*PI*.5)*.117
		_stock(BODY)
		rod(q-Y*.003,q+Y*.006,.026,-1.,12)
		_stock(EDGE)
		turned(q,[Vector2(.019,.005),Vector2(.022,.008),Vector2(.022,.022),
			Vector2(.018,.025),Vector2(.008,.025)],6,Basis(Y,.69*i))
		rod(q+Y*.023,q+Y*(.033+.002*cos(7.*i)),.011,.009,10)
	# Domed heads on the through-pins sit over a weathered washer.
	for s:float in BOTH:
		for h:float in RAILS:
			var n:=Z*s
			var q:=Y*h+n*(.08 if h<1. else .086)
			_stock(BRONZE,1.)
			rod(q-n*.012,q+n*.005,.036,-1.,16)
			_stock(EDGE)
			turned(q,[Vector2(.02,.005),Vector2(.023,.009),Vector2(.02,.019),
				Vector2(.013,.024),Vector2(.001,.026)],10,Basis(X,s*PI*.5))
	_seam(Y*.048,Basis.IDENTITY,.091,.009,52)
	return _seal()

func _panel(fittings:bool) -> ArrayMesh:
	if fittings:
		for s:float in BOTH:
			var basis:=Basis(Z,-s*PI*.5)
			for i in 3:
				var p:Vector3=Y*RAILS[i]+X*(BAY if s<0. else 0.)
				var r:float=SOCKET[i]
				_stock(ENAMEL)
				turned(p,[Vector2(r+.018,.034),Vector2(r+.013,.116),
					Vector2(r+.019,.125),Vector2(r+.019,.146),
					Vector2(r+.011,.152),Vector2(r-.004,.152)],16,basis)
				_seam(p+X*.155*s,basis,r,.008 if i==2 else .006,42 if i==2 else 30)
				_stock(BRONZE,1.)
				turned(p,[Vector2(r+.012,.123),Vector2(r+.02,.128),
					Vector2(r+.02,.137),Vector2(r+.015,.14)],16,basis)
		for j in range(1,8):
			var q:=X*(j*BAY/8.)
			_stock(BODY)
			for h:float in [.172,.739]:
				# The short pickets stop inside the upper sockets.
				var lip:=[Vector2(.021,-.058),Vector2(.035,-.044),
					Vector2(.036,.031),Vector2(.02,.054)]
				if h<.2: lip.push_front(Vector2(.001,-.059))
				elif j%2==1: lip.append(Vector2(.001,.061))
				turned(q+Y*h,lip,8)
		return _seal()
	var far:=PackedInt32Array()
	for i in 3:
		_stock(BRONZE if i==2 else BODY,1. if i==2 else 0.)
		# Subdivided lengths let each span take up its own camber.
		var profile: Array=[]
		for k in 9: profile.append(Vector2(SOCKET[i],k*BAY/8.))
		var sides:=16 if i==2 else 10
		_reduce(far,_pos.size(),sides+1,range(0,9,2),2)
		turned(Y*RAILS[i],profile,sides,Basis(Z,-PI*.5))
	for j in range(1,8):
		var q:=X*(j*BAY/8.)
		_stock(ENAMEL)
		_reduce(far,_pos.size(),2,range(0,11,2),1)
		rod(q+Y*.172,q+Y*(1.155 if j%2==0 else .739),.023,.021,10,false)
	# Paired curved knees and an open eye support each end. The life
	# belts fit between them and keep their original attachment points.
	for s:float in BOTH:
		var q:=Y*.739+X*(BAY if s<0. else 0.)
		_stock(BODY)
		var turn:=PI*.5 if s<0. else 0.
		ring(q+Y*.409+X*s*.447,Z,.374,.024,11,6,turn,turn+PI*.5)
		_stock(ENAMEL)
		ring(q+Y*.227+X*s*.269,Z,.113,.022,22,7)
	return _seal(far)

# The bead follows the sleeve around its full circumference. A narrow
# chart carries the overlap pattern around the return without a seam.
func _seam(p:Vector3,axes:Basis,r:float,t:float,count:int) -> void:
	_stock(FILLET,2.)
	var start:=_pos.size()
	turned(p,[Vector2(r-.002,-t),Vector2(r+t*.72,-t*.82),Vector2(r+t,-t*.48),
		Vector2(r+t*.82,t*.46),Vector2(r+.002,t*.87),Vector2(r-.001,t*1.07)],count,axes)
	var ripples:=roundf(TAU*r/.0083)
	for i in range(start,_pos.size()):
		var j:=i-start
		var turn:=float(j%(count+1))/count
		var a:=turn*TAU
		var h:=_uv[i].y/t
		var n:=axes*Vector3(cos(a),0.,sin(a))
		var flow:=sin(a*7.+h)+.42*sin(a*13.-h)
		_pos[i]+=n*(.00109*flow)+axes.y*(.00171*cos(a*5.)+.00065*flow)
		_uv[i]=Vector2(turn*ripples,h)
