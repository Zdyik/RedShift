extends RefCounted
## Shared joinery, glass and sheet metal for the food stalls. Keep opaque
## hardware and the glass in the same instance, with independent surfaces.
const F=preload("res://scripts/relay_forge.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BRASS=Color("946738")
const STEEL=Color("908477")
const IRON=Color("473f34")
const SEAL=Color("1c1816")
const OAK=Color("4b311f")
const TRAY=Vector3(-.989,0,.071)
const WOOD=1
const END=2
const RUBBER=3
const SEED=4
const PANEL=5
const LOUVRE=6
const MESH=7
const SPOUT=8
const RAIL=9
var f:=F.new()
var glass:=F.new()
var far:=false
static var solids:ShaderMaterial
static var clear:ShaderMaterial

func build(part:Callable)->Array:
	if not solids:
		solids=ShaderMaterial.new()
		solids.shader=preload("res://shaders/vesper/stall_fittings.gdshader")
		solids.set_shader_parameter("wood",preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
		solids.set_shader_parameter("fibres",preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
		solids.set_shader_parameter("burnish",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		solids.set_shader_parameter("scratches",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
		clear=ShaderMaterial.new()
		clear.shader=preload("res://shaders/vesper/stall_glass.gdshader")
		clear.set_shader_parameter("smear",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	part.call()
	var count:=f._idx.size()
	var wall:=glass._idx.size()
	far=true
	part.call()
	var mesh:=ArrayMesh.new()
	_surface(mesh,f,count,solids)
	if wall>0: _surface(mesh,glass,wall,clear)
	# No instance override. Both fitted materials remain on the mesh.
	return [mesh,null]

static func _surface(mesh:ArrayMesh,forge:F,count:int,material:Material):
	var distant:=forge._idx.slice(count)
	forge._idx.resize(count)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,forge._arrays(),[],{.0075:distant},F.FORM)
	mesh.surface_set_material(mesh.get_surface_count()-1,material)

# Points are in millimetres. Real turned radii let a light travel smoothly
# around the waist, rolled lip and thick bottom as the player walks past.
func _turn(die:F,p:Vector3,axis:Vector3,mm:Array,cuts:int):
	var profile:=[]
	for i in range(0,mm.size(),2): profile.append(Vector2(mm[i],mm[i+1])*.001)
	die.turned(p,profile,mini(10,cuts) if far else cuts,Basis(Quaternion(Y,axis)))

func _screw(p:Vector3,normal:Vector3,r:float,angle:float):
	f.paint(SEAL,.59,.24)
	f.rod(p-normal*r*.14,p+normal*r*.15,r*1.17,-1.,10)
	f.paint(BRASS,.34,.72)
	f.rod(p+normal*r*.13,p+normal*r*.33,r,r*.83,12)
	f.paint(SEAL,.62)
	f.box(p+normal*r*.35,Vector3(1.53,.215,.086)*r,Basis(Quaternion(Z,normal))*Basis(Z,angle))

func cruets():
	f.paint(SEAL,.72,.0,.0,RUBBER)
	f.bevel(TRAY+Y*.003,Vector3(.458,.006,.316),Basis.IDENTITY,.002)
	f.paint(OAK,.47,.0,.0,WOOD)
	f.soft_box(TRAY+Y*.014,Vector3(.464,.016,.323),.004)
	# Purchased box joints. Alternating end grain is slightly proud
	# of the rails. Both rows of screws land clear of the fingers.
	for s:float in [-1.,1.]:
		f.paint(OAK,.43,.0,.0,WOOD)
		f.soft_box(TRAY+Vector3(0,.05,.153*s),Vector3(.429,.084,.018),.003)
		f.soft_box(TRAY+Vector3(.223*s,.05,0),Vector3(.018,.084,.288),.003)
		for z:float in [-1.,1.]:
			for i in (1 if far else 6):
				f.paint(OAK.darkened(.16 if i%2 else .0),.46,.0,.0,END)
				var h:=.084 if far else .014
				f.bevel(TRAY+Vector3(.223*s,.008+(i+.5)*h,.153*z),
						Vector3(.018+(i%2)*.001,h,.018+(1-i%2)*.001),Basis.IDENTITY,.0011)
			if far:continue
			for lift:float in [.026,.074]:
				var plate:=TRAY+Vector3(.189*s,lift,.162*z)
				f.paint(IRON,.39,.64)
				f.soft_box(plate,Vector3(.068,.02,.005),.002)
				for dx:float in [-.019,.019]:
					_screw(plate+Vector3(dx,0,.002*z),Z*z,.006,.31+12.*dx+s*lift*17.)
	# Each recess is bored into the carrier. The two cupboard models
	# both use the same worktop shadow and right-hand cash register.
	f.paint(OAK,.44,.0,.0,WOOD)
	f.soft_box(TRAY+Vector3(0,.057,-.011),Vector3(.428,.068,.016),.003)
	for i in 3:
		var bottle:=TRAY+Vector3((i-1)*.142,.022,.068)
		_socket(bottle)
		_bottle(bottle,i)
	# A few bamboo sticks in the narrower compartment behind the cruets.
	if not far:
		for i in 6:
			var p:=TRAY+Vector3(.018*sin(14.*i),.027,-.124+.016*i)
			var axis:=Basis(Y,.019*sin(7.13*i)).x
			f.paint(Color("b88853").darkened(i*.017),.59)
			f.rod(p-axis*.176,p+axis*.176-Y*.0025,.005,.0024,8)

func _socket(p:Vector3):
	f.paint(OAK,.43,.0,.0,WOOD)
	var segments:=16 if far else 40
	var first:=f._pos.size()
	for row in 5:
		for i in segments:
			var a:=TAU*i/segments
			var d:=Vector3(cos(a),0,sin(a))
			# Overhang the rounded perimeter by 2 mm. Centres of adjacent
			# bores meet on their shared cut, without overlapping top faces.
			var width:=.074 if absf(p.x-TRAY.x)>.1 and d.x*(p.x-TRAY.x)>0. else .071
			var edge:=d*Vector3(width,0.,.079 if d.z>0. else .074)/maxf(absf(d.x),absf(d.z))
			var r:float=[.0,.067,.062,.061,.061][row]
			var h:float=[.069,.069,.067,.064,-.001][row]
			var n:Vector3=[Y,Y,(Y-d).normalized(),-d,-d][row]
			var offset:=(edge if row==0 else d*r)+Y*h
			f._v(p+offset,n,Vector2(offset.x,offset.z),Vector2(.071,.071))
			if row==0:continue
			var k:=first+row*segments+i
			var j:=first+row*segments+(i+1)%segments
			f._idx.append_array(PackedInt32Array([k-segments,j-segments,k,k,j-segments,j]))

func _bottle(p:Vector3,i:int):
	# UV2 is the actual bottle axis in the counter frame. The shader
	# intersects the view ray with the selected free liquid surface.
	glass.pivot=Vector2(p.x,p.z)
	glass.paint(Color.WHITE,.1,0.,0.,i+1)
	var waist:=[51,0,56,1,59,4,59,9,57,16,51,36,48,53,49,69,55,91,57,102,
		56,116,52,129,43,148,34,166,29,184,27,198,27,216]
	if far:waist=[55,0,59,8,48,54,57,108,51,134,29,184,27,216]
	_turn(glass,p,Y,waist,42)
	glass.pivot=Vector2.INF
	if i==1 and not far:
		# Pepper skins and seeds are inside the lens, resting in a loose
		# sediment at the bottom. A few remain stuck to the wet wall.
		for j in 72:
			var a:=j*2.39996
			var wall:=j>=48
			var height:=.038+.068*absf(sin(4.18*j)) if wall else .028+.045*absf(cos(1.13*j))
			var r:=.041+.008*smoothstep(.068,.09,height) if wall else .038*absf(sin(1.46*j))
			var centre:=p+Vector3(sin(a)*r,height,cos(a)*r)
			var n:=(Vector3(sin(a),.55*cos(a*4.),cos(a))).normalized()
			f.paint(Color("cb8d36") if j%4==0 else Color("701f0e"),.39,.0,.0,SEED)
			f.rod(centre,centre+n*.0014,.002+.0024*absf(cos(a)),.0041,8)
	f.paint(SEAL,.45,.17,.0,RUBBER)
	f.rod(p+Y*.196,p+Y*.228,.026,.029,12 if far else 26)
	if not far:
		for j in 3:
			f.ring(p+Y*(.202+j*.009),Y,.028,.0032,24,6)
	var cap:=p+Y*.226
	f.paint(Color("776d60"),.38,.71,.0,SPOUT)
	_turn(f,cap,Y,[28,0,31,2,31,16,30,18,26,20,13,21,11,23,11,28],30)
	var side:=Basis(Y,[.29,-.28,.57][i])
	var tip:=cap+Y*.022
	var start:=f._pos.size()
	_turn(f,tip,Y,[10,0,10,24,11,33,12,38,11,39,9,38,8,33,8,20],22)
	# Shear the upper lip, including its inner wall. Rotate each pourer
	# independently about its own stopper, keeping the lever attached.
	for k in range(start,f._pos.size()):
		var v:=f._pos[k]-tip
		var n:=f._nor[k]
		var weight:=smoothstep(.012,.031,v.y)
		v.y-=.69*v.x*weight
		v.x-=.002*weight
		n.x+=.69*n.y*weight
		f._pos[k]=tip+side*v
		f._nor[k]=side*n.normalized()
	f.paint(SEAL,.56)
	f.rod(tip+Y*.011,tip+Y*.02,.0086,-1.,14)
	if far:return
	f.paint(IRON,.35,.71)
	var pin:=tip+Y*.024+side.x*.015
	f.rod(pin-side.z*.006,pin+side.z*.006,.003,-1.,10)
	f.rod(tip+side.x*.012-Y*.003,pin,.0018,-1.,7,false)
	var lever:=side*Basis(Z,-.55)
	var tab:=pin+lever.x*.013
	f.rod(tab-lever.y*.001,tab+lever.y*.001,.01,-1.,16)
	f.rod(pin,pin+lever.x*.006,.0023,-1.,7,false)
	var lid:=tip+Y*.0385-side.x*.002
	f.rod(lid-lever.y*.0008,lid+lever.y*.0008,.014,-1.,20)
	f.rod(pin,lid+lever.x*.012,.0016,-1.,7,false)

func rack():
	f.paint(IRON,.52,.53)
	f.soft_box(Vector3(0,.218,.006),Vector3(1.90,.113,.037),.014)
	f.paint(Color("53311d"),.38,.0,.0,WOOD)
	f.board(Vector3(0,.223,.272),Vector3(1.96,.074,.55))
	# Two rows. Pairs of rails leave a narrow opening for the stem.
	# The broad foot lies on both rails, 16 mm below the shelf.
	for row in 2:
		var z:=.135+.267*row
		for s:float in [-1.,1.]:
			var rail:=Vector3(0,.144,z+s*.036)
			f.paint(Color("5c4428"),.45,.62,.0,RAIL)
			f.rod(rail-X*.867,rail+X*.867,.008,-1.,8 if far else 14,false)
			for side:float in [-1.,1.]:
				var p:=rail+X*.865*side
				f.soft_box(p+Y*.016,Vector3(.014,.064,.037),.006)
				f.soft_box(p+Y*.037+X*.031*side,Vector3(.065,.01,.038),.004)
				if far:continue
				_screw(p+X*.006*side,X*side,.008,s*.36)
				_screw(p+Y*.033+X*.039*side,-Y,.008,.77*s)
		for i in 4:
			var x:float=[-.69,-.32,.247,.64][i] if row==0 else [-.565,-.146,.153,.59][i]
			var foot:=Vector3(x,.164,z)
			glass.pivot=Vector2(foot.x,foot.z)
			glass.paint(Color.WHITE,.13,.0,.0,4)
			var bowl:=[3,3,30,2,51,0,61,0,64,2,63,5,58,6,44,10,36,12,24,15,15,19,9,25,
				7,35,6,68,7,91,9,104,14,112,23,119,42,126,55,135,65,147,71,162,
				74,177,74,199,72,224,67,253,66.6,254,65.4,254,65,252,70,224,72,199,
				72,178,69,163,63,149,53,138,40,130,20,124,3,123]
			if far:bowl=[4,3,63,0,63,6,18,15,7,28,7,105,21,119,59,138,73,171,74,204,67,253,64,253,71,197,68,166,43,132]
			_turn(glass,foot,-Y,bowl,34)
			glass.rod(foot-Y*.12,foot-Y*.123,.0045,-1.,9)
			glass.pivot=Vector2.INF
			# Fill the centre of the foot, leaving the concave bowl open.
			glass.rod(foot-Y*.002,foot-Y*.005,.0045,-1.,9)

func hatch():
	var p:=Vector3(0,-.121,.0)
	# The 523 mm left projection includes the hinge knuckle. The
	# counter positions the mount relative to its nearest upright.
	var panel:=p+X*.061
	f.paint(IRON,.46,.62)
	f.soft_box(panel+Z*.008,Vector3(1.168,.433,.046),.016)
	f.paint(SEAL,.52,.14,.0,RUBBER)
	f.soft_box(panel+Z*.028,Vector3(1.134,.402,.035),.015)
	f.paint(Color("727373"),.46,.67,.0,PANEL)
	f.soft_box(panel+Z*.043,Vector3(1.098,.368,.024),.011)
	for x:float in [-.205,.203]:
		for j in 6:
			var vent:=p+Vector3(x,.124-.049*j,.055)
			f.paint(SEAL,.58,.28,.0,MESH)
			f.bevel(vent-Y*.008,Vector3(.352,.031,.003),Basis.IDENTITY,.0008)
			_slot(vent)
	for side:float in [-1.,1.]:
		var pin:=p+Vector3(-.479,side*.109,.063)
		f.paint(IRON,.44,.64)
		f.rod(pin-Y*.051,pin+Y*.051,.011,-1.,12)
		f.soft_box(pin-X*.014-Z*.019,Vector3(.042,.082,.015),.003)
		f.soft_box(pin+X*.021-Z*.004,Vector3(.042,.056,.012),.004)
		f.paint(STEEL,.36,.76)
		for j in 5:
			var hinge:=pin+Y*((j-2)*.02)
			f.rod(hinge-Y*.0095,hinge+Y*.0095,.013,-1.,10 if far else 18)
		if not far:
			_screw(pin+X*.03+Z*.002,Z,.005,.12*side)
		_lock(p+Vector3(.515,.109*side,.055),side)

# A pressed hood with a rolled lower edge. Taper its depth into the
# parent panel at either end and turn the lip back under the opening.
func _slot(p:Vector3):
	f.paint(Color("797979"),.43,.68,.0,LOUVRE)
	if far:
		f.bevel(p+Z*.01,Vector3(.375,.008,.034),Basis(X,.863),.003)
		return
	var profile:=[Vector2(17,-1),Vector2(17,2),Vector2(16,5),Vector2(13,9),Vector2(-2,24),
		Vector2(-5,26),Vector2(-8,26),Vector2(-9,25),Vector2(-9,22),Vector2(-7,22),
		Vector2(-5,22),Vector2(11,6),Vector2(11,-1)]
	var span:=[-.19,-.188,-.184,-.178,-.171,-.153,.153,.171,.178,.184,.188,.19]
	var first:=f._pos.size()
	var n:=profile.size()
	for i in span.size():
		var x:float=span[i]
		var scale:=smoothstep(.169,.191,absf(x))
		for j in n:
			var v:Vector2=profile[j]*.001
			var reach:=v.y*(1.-.965*scale)-.0012*scale
			var tang:Vector2=profile[mini(j+1,n-1)]-profile[maxi(j-1,0)]
			var perp:=Vector3(signf(x)*2.076*scale*(1.-scale)*tang.x*-4.,tang.y,-tang.x).normalized()
			f._v(p+Vector3(x,v.x,reach),perp,Vector2(x,v.x),Vector2(.218,.017))
			if i>0 and j>0:
				var k:=first+i*n+j
				f._idx.append_array(PackedInt32Array([k-n-1,k-1,k,k-n-1,k,k-n]))

func _lock(p:Vector3,side:float):
	f.paint(SEAL,.54,.28,.0,RUBBER)
	f.rod(p,p+Z*.006,.047,-1.,14 if far else 32)
	f.paint(STEEL,.34,.79)
	_turn(f,p,Z,[45,1,46,3,46,7,44,10,35,10,32,8,31,4],30)
	f.paint(IRON,.47,.58)
	f.rod(p+Z*.005,p+Z*.009,.03,-1.,14 if far else 30)
	f.paint(Color("aaa091"),.36,.78)
	f.soft_box(p+Z*.018,Vector3(.064,.021,.024),.006,Basis(Z,.053*side))
	if far:return
	for j in 3:
		var ring:=Basis(Z,.31+TAU*j/3.)
		_screw(p+ring.y*.039+Z*.01,Z,.0037,j*1.76)
