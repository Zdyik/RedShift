extends RefCounted
## A single shared extrusion for both the loading bays and shop shutters.
## Local z=0 is the existing full-door print, left in place for the far view.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK=Color("182022")
const BLUE=Color("39627b")
const ALLOY=Color("828176")
const IRON=Color("55504b")

static func prepare()->Array:
	var f:=F.new()
	var pitch:=4.1/18.
	var ribs:=[Vector2(.0,.012),Vector2(.016,.036),Vector2(.061,.046),
		Vector2(.106,.041),Vector2(.174,.022),Vector2(.211,.025),
		Vector2(.256,.039),Vector2(.313,.045),Vector2(.77,.046),
		Vector2(.882,.043),Vector2(.944,.029),Vector2(1.,.012)]
	f.paint(Color.WHITE,.32,.56,.0,1)
	# The low apron takes trolley dents. A shallow bow is baked into the
	# pressed profile, leaving the ends completely captured in the guides.
	const N:=22
	for j in range(1,18):
		var first:=f._pos.size()
		for i in ribs.size():
			var section:Vector2=ribs[i]
			var tangent:Vector2=ribs[mini(i+1,ribs.size()-1)]-ribs[maxi(i-1,0)]
			var n:=Vector3(0.,-tangent.y,tangent.x*pitch).normalized()
			for k in N+1:
				var x:=(k/float(N)-.5)*5.758
				var y:=(j+section.x)*pitch-.02
				var bow:=.0042*sin(x*1.051)*cos(y*3.48)
				var p:=Vector3(x,y,section.y+bow)
				f._v(p,n,Vector2(x,y),Vector2(section.x,float(j)))
				if k==N or i==ribs.size()-1:continue
				var a:=first+i*(N+1)+k
				f._idx.append_array(PackedInt32Array([a,a+N+1,a+1,a+1,a+N+1,a+N+2]))
	# Flexible contacting edge and folded stainless kick plate.
	f.paint(DARK,.69,.11,.0,2)
	f.bevel(Vector3(0.,.047,.04),Vector3(5.69,.098,.061),Basis(X,-.19),.011)
	f.paint(Color("3c423e"),.51,.21,.0,2)
	f.rod(Vector3(-2.796,.019,.076),Vector3(2.796,.019,.076),.01,-1.,9)
	for j in 19:
		f.box(Vector3((j-9)*.296,.047,.071),Vector3(.008,.063,.005),Basis(X,-.19))
	f.paint(IRON,.37,.57,.0,3)
	f.bevel(Vector3(0.,.145,.029),Vector3(5.71,.146,.043),Basis.IDENTITY,.009)
	f.paint(ALLOY,.34,.72,.0,3)
	f.bevel(Vector3(0.,.199,.052),Vector3(5.707,.029,.019),Basis.IDENTITY,.008)
	for s:float in [-1.,1.]:
		# Inner liner, a thick rolled outer channel, and a shoe bolted
		# through a replaceable bracket into the floor.
		var jamb:=X*s*2.847
		f.paint(DARK,.48,.43)
		f.bevel(jamb+Y*2.037+Z*.04,Vector3(.143,4.083,.128),Basis.IDENTITY,.009)
		f.paint(BLUE,.36,.49,.0,4)
		f.soft_box(jamb+Y*2.04+Z*.062,Vector3(.119,4.08,.169),.017)
		f.paint(IRON,.46,.58)
		f.bevel(jamb-X*s*.069+Y*2.04+Z*.079,Vector3(.032,4.079,.065),Basis.IDENTITY,.008)
		f.paint(ALLOY,.29,.76)
		f.rod(jamb-X*s*.053+Z*.138,jamb-X*s*.053+Y*4.08+Z*.138,.009,-1.,8)
		f.paint(IRON,.54,.49,.0,4)
		f.bevel(jamb+Z*.083+Y*.032,Vector3(.22,.064,.228),Basis.IDENTITY,.014)
		for h:float in [.216,1.514,2.904]:
			var pin:=jamb+Z*.149+Y*h
			f.paint(IRON,.51,.49,.0,4)
			f.bevel(pin,Vector3(.101,.295,.023),Basis.IDENTITY,.005)
			for t:float in [-1.,1.]:_bolt(f,pin+Z*.011+Y*t*.086,.021)
		f.paint(Color("a18c72"),.39,.53,.0,3)
		var patch:=Vector3(s*2.509,.135,.054)
		f.bevel(patch,Vector3(.518,.121,.01),Basis.IDENTITY,.003)
		for tx:float in [-1.,1.]:
			for ty:float in [-1.,1.]:_bolt(f,patch+X*tx*.214+Y*ty*.034+Z*.005,.013)
		for i in 3:_bolt(f,Vector3(s*(.31+i*.875),.143,.05),.013)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/shutter_tracks.gdshader")
	mat.set_shader_parameter("roller",preload("res://assets/patina/vesper_2.png"))
	mat.set_shader_parameter("metal",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	mat.set_shader_parameter("scale",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	mat.set_shader_parameter("pores",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	return [Batch.near_mesh(f),mat]

static func _bolt(f:F,p:Vector3,r:float):
	f.paint(DARK,.52,.37)
	f.rod(p-Z*.001,p+Z*.002,r*1.41,-1.,12)
	f.paint(ALLOY,.36,.73)
	f.rod(p+Z*.002,p+Z*.005,r*1.22,-1.,12)
	f.paint(IRON,.46,.61)
	f.rod(p+Z*.005,p+Z*(r*.81),r,-1.,6)
	f.rod(p+Z*(r*.81),p+Z*(r*.93),r,r*.79,6)
	f.paint(DARK,.53,.43)
	f.rod(p+Z*(r*.93),p+Z*(r*.946),r*.37,-1.,6)
