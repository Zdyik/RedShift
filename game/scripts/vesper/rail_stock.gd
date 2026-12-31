extends RefCounted
## Sealed city rolling stock. The station and its walkable cars still use
## the original jig, glass pass, motor registration and interior lighting.
const F = preload("res://scripts/relay_forge.gd")
const Die = preload("res://scripts/relay_train_shell.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Wires = preload("res://scripts/vesper/rail_wires.gd")
const Labels = preload("res://scripts/vesper/typecase.gd")
const Saloon = preload("res://scripts/vesper/rail_interior.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDES := [-1.,1.]
const IRON := Color("8e999e")
const BLACK := Color("14212a")
const RUBBER := Color("191f26")
const GUN := Color("4d5961")
const BRASS := Color("ba895a")
const ORANGE := Color("dc6729")
const LABELS := ["03   CENTRAL", "M7   MERIDIAN", "VESPER   //   RAIL", "MERIDIAN   //   RAPID",
		"03", "M7", "KEEP CLEAR", "EMERGENCY", "VX 4903 - 14", "MR 7207 - 09"]
const GRID := Vector2(1.,10.)
static var _coat: ShaderMaterial

static func material() -> ShaderMaterial:
	if _coat: return _coat
	_coat=ShaderMaterial.new()
	_coat.shader=preload("res://shaders/vesper/rail_stock.gdshader")
	_coat.set_shader_parameter("patina",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	_coat.set_shader_parameter("brushing",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	_coat.set_shader_parameter("grit",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	_coat.set_shader_parameter("upholstery",preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg"))
	_coat.set_shader_parameter("frontage",preload("res://assets/vesper/facades/ribbons.png"))
	_coat.set_shader_parameter("instruments",preload("res://assets/ui/panel_faces.png"))
	_coat.set_shader_parameter("placards",_lettering())
	return _coat

# All headsigns, warning stickers and transfers share one small mip chain.
# The condensed face also appears on trackside service panels.
static func _lettering() -> Texture2D:
	var face:=Labels.SERIAL
	var server:=TextServerManager.get_primary_interface()
	var rid:RID=face.get_rids()[0]
	const SIZE:=Vector2i(50,0)
	var page:=Image.create_empty(512,64*LABELS.size(),false,Image.FORMAT_LA8)
	for row in LABELS.size():
		var words:String=LABELS[row]
		var pitch:=mini(34,492/words.length())
		var advance:=240 if words.length()==2 else pitch
		for i in words.length():
			if words[i]==" ":continue
			var glyph:=server.font_get_glyph_index(rid,SIZE.x,words.unicode_at(i),0)
			face.render_glyph(0,SIZE,glyph)
			var index:=face.get_glyph_texture_idx(0,SIZE,glyph)
			var rect:=Rect2i(face.get_glyph_uv_rect(0,SIZE,glyph))
			var mask:=face.get_texture_image(0,SIZE,index).get_region(rect)
			mask.convert(Image.FORMAT_LA8)
			if advance>100:
				mask.resize(mask.get_width()*7,mask.get_height(),Image.INTERPOLATE_BILINEAR)
			var centre:=Vector2i(256+(2*i+1-words.length())*advance/2,32+row*64)
			page.blit_rect(mask,Rect2i(Vector2i.ZERO,mask.get_size()),centre-mask.get_size()/2)
	page.generate_mipmaps()
	return ImageTexture.create_from_image(page)

static func coach(length:float, high:bool) -> ArrayMesh:
	var f:=F.new()
	var panes:=F.new()
	var die:=Die.new()
	die.f=f
	die.glass=panes
	var end:=length*.5-.15
	die._roof(0.,end*2.)
	if high:Wires.collector(f)
	for s:float in SIDES:
		die._end_wall(end*s,s,false)
	# Both platforms get real jambs and door leaves. Always build against
	# -Z, then turn the tooling for the opposite side, preserving winding.
	for yaw:float in [0.,PI]:
		f.at=Transform3D(Basis(Y,yaw),Vector3.ZERO)
		panes.at=f.at
		die._windows(.12-end,-4.685,-1.,2)
		die._windows(-2.635,2.635,-1.,3)
		die._windows(4.685,end-.12,-1.,2)
		for x:float in [-3.66,3.66]:die._door(x)
		_side_fittings(f,high)
	f.at=Transform3D.IDENTITY
	_underframe(f,high,end)
	Saloon.fit(f,panes,high,end)
	# Both surfaces use the same MultiMesh transform. Keep the fittings
	# in the opaque shell and only the 22 glass pieces in the blend pass.
	var result:=Batch.near_mesh(f)
	result.surface_set_material(0,material())
	var glass:=F.new()
	glass.paint(BLACK,.115,.12,0.,F.WINDOWS)
	for first in range(0,panes._pos.size(),16):
		var dims:=Vector2.ZERO
		for i in range(first,first+16):dims=dims.max(panes._uv[i].abs())
		for i in range(first,first+16):
			glass._v(panes._pos[i],panes._nor[i],panes._uv[i],dims)
	for i in range(0,panes._idx.size(),3):
		glass._idx.append_array([panes._idx[i],panes._idx[i+2],panes._idx[i+1]])
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,Batch.near_mesh(glass).surface_get_arrays(0),[],{},
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	result.surface_set_material(1,Saloon.glazing())
	return result

static func _side_fittings(f:F,high:bool):
	var face:=Basis(Y,PI)
	var row:=int(high)
	var plaque:=Vector3(.0,.395,-1.518)
	f.paint(GUN,.41,.6)
	f.bevel(plaque,Vector3(1.58,.296,.046),Basis.IDENTITY,.015)
	f.paint(BLACK,.42,.23)
	f.box(plaque-Z*.024,Vector3(1.524,.254,.012))
	f.paint(Color("c5dcdf"),.34,.27,.23,F.ART)
	f.panel(plaque-Z*.032,Vector2(1.42,.205),face,2+row,GRID)
	for s:float in SIDES:
		var x:=s*3.66
		for leaf:float in SIDES:
			var p:=Vector3(x+leaf*.467,1.209,-1.581)
			f.paint(GUN,.35,.49)
			f.bevel(p+Y*.856,Vector3(.592,.113,.032),Basis.IDENTITY,.009)
			f.paint(BLACK,.42,.26)
			f.box(p+Y*.856-Z*.02,Vector3(.558,.099,.012))
			f.paint(Color("e8d3a5"),.35,.1,.47,F.ART)
			f.panel(p+Y*.856-Z*.028,Vector2(.552,.093),face,6,GRID)
			var btn:=Vector3(x+leaf*.807,.643,-1.589)
			f.paint(RUBBER,.38,.13)
			f.rod(btn+Z*.036,btn-Z*.006,.058,-1.,10)
			f.paint(IRON,.29,.72)
			f.rod(btn-Z*.006,btn-Z*.015,.05,-1.,10)
			f.paint(Color("8cdfa4"),.28,.27,.74)
			f.rod(btn-Z*.015,btn-Z*.019,.031,-1.,10)
		var board:=Vector3(x,2.618,-1.362)
		f.paint(BLACK,.39,.32)
		f.bevel(board,Vector3(2.19,.305,.158),Basis(X,-.21),.039)
		f.paint(Color("ffc276") if high else Color("bbede3"),.32,.24,1.89,F.SCREEN)
		f.panel(board-Z*.082-Y*.017,Vector2(2.11,.242),face*Basis(X,.21),row,GRID)
		var transfer:=Vector3(6.338*s,.267,-1.503)
		f.paint(BLACK,.48,.15,0.,F.ART)
		if s<0.:f.panel(transfer,Vector2(.91,.103),face,8+row,GRID)
		# Cable trough and inter-car jumper, with bolted end glands.
		var top:=Vector3(6.847*s,2.674,-1.344)
		f.paint(RUBBER,.63,.15)
		f.pipe([top,top+Vector3(.12*s,.202,.097),top+Vector3(.255*s,.217,.141),
			top+Vector3(.353*s,.189,.232)],.037,7)
		f.paint(IRON,.38,.63)
		f.rod(top-Y*.139,top+Y*.06,.067,-1.,9)

# Full wheelsets sit directly on the two railhead heights. The outriggers
# leave daylight over the springs instead of a painted axle on a solid box.
static func _underframe(f:F,high:bool,end:float):
	var rail:=(.296-1.29)/1.16 if high else 12.4065-13.56
	var gauge:=1.18/1.16 if high else 1.071/1.09
	var radius:=.306 if high else .371
	var y:=rail+radius
	f.paint(BLACK,.45,.41)
	f.bevel(Vector3(0.,-.145,0.),Vector3(end*2.,.358,2.855),Basis.IDENTITY,.079)
	f.paint(GUN,.43,.54)
	f.bevel(Vector3(0.,-.393,0.),Vector3(6.921,.416,2.638),Basis.IDENTITY,.056)
	for s:float in SIDES:
		f.paint(Die.BLUE,.34,.32)
		f.box(Vector3(0.,-.122,s*1.441),Vector3(2.*end,.257,.146))
		f.paint(IRON,.36,.58)
		f.box(Vector3(0.,-.259,s*1.448),Vector3(2.*end,.033,.132))
		for i in 5:
			var panel:=Vector3((i-2)*1.36,-.443,s*1.376)
			f.paint(GUN if i%2 else IRON,.39,.49)
			f.bevel(panel,Vector3(1.339,.314,.142),Basis(X,-s*.17),.023)
			f.paint(BLACK,.44,.37)
			for j in 8:
				f.box(panel+Vector3((j-3.5)*.121,.0,.075*s),Vector3(.081,.163,.016),Basis(X,-s*.17)*Basis(Z,.33))
		for end_sign:float in SIDES:
			var axle:=Vector3(end_sign*4.9,y,s*gauge)
			var normal:=s*Z
			# Reservoirs, brake hoses and the cast web under the body pivot.
			f.paint(GUN,.44,.52)
			f.bevel(axle-Y*(y+.353)-normal*.373,Vector3(2.87,.197,1.159),Basis.IDENTITY,.031)
			var tank:=axle-Y*(y+.42)-normal*.332
			f.paint(BLACK,.42,.36)
			f.rod(tank-X*1.192,tank+X*1.192,.135,-1.,10)
			for x:float in [-.831,.831]:
				f.paint(IRON,.37,.62)
				f.rod(tank+X*x,tank+X*(x+.039),.142,-1.,10,false)
			var elbow:=Vector3(end_sign*5.934,-.276,s*1.344)
			f.paint(RUBBER,.67,.06)
			f.pipe([elbow,elbow+Vector3(.19*end_sign,-.049,.036*s),
					elbow+Vector3(.182*end_sign,y+.279,.041*s),
					axle+X*.764*end_sign+normal*.245],.031,7)
			f.paint(GUN,.39,.63)
			f.bevel(axle+Y*.045+normal*.252,Vector3(2.215,.181,.144),Basis.IDENTITY,.041)
			for bearing:float in SIDES:
				var wheel:=axle+X*.72*bearing
				f.paint(GUN,.35,.77)
				f.rod(wheel-normal*gauge,wheel,.085,-1.,8,false)
				f.paint(GUN,.29,.69)
				f.rod(wheel-normal*.095,wheel+normal*.095,radius,-1.,16)
				f.paint(IRON,.26,.74)
				f.rod(wheel-normal*.066,wheel+normal*.063,radius+.001,-1.,16,false)
				f.paint(BLACK,.42,.61)
				f.rod(wheel+normal*.095,wheel+normal*.195,radius*.85,radius*.74,14)
				f.paint(GUN,.4,.61)
				f.rod(wheel+normal*.154,wheel+normal*.342,.174,-1.,12)
				f.paint(IRON,.36,.65)
				f.rod(wheel+normal*.341,wheel+normal*.377,.137,-1.,12)
				f.paint(BRASS,.39,.55)
				f.rod(wheel+normal*.378,wheel+normal*.399,.077,-1.,8)
				var spring:=axle+X*.334*bearing+normal*.274
				f.paint(RUBBER,.65,.09)
				f.rod(spring+Y*.119,spring-Y*(y+.249),.117,-1.,9)
				f.paint(GUN,.43,.66)
				for i in 4:f.ring(spring+Y*lerpf(.139,-y-.263,i/3.),Y,.113,.018,9,4)
			var damper:=axle+normal*.311
			f.paint(BLACK,.48,.42)
			f.rod(damper-X*.381,damper+X*.152+Y*(-y-.319),.057,-1.,7)
			f.paint(IRON,.31,.71)
			f.rod(damper+X*.142+Y*(-y-.325),damper+X*.267+Y*(-y-.254),.034,-1.,7)
		f.paint(GUN,.43,.54)
		f.bevel(Vector3(6.548*s,-.346,0.),Vector3(.94,.315,2.395),Basis.IDENTITY,.061)

# The two lines share structural rings. Meridian keeps a longer rake over
# the coupler. The local line has a straighter screen and a shorter brow.
static func cab(high:bool, distant:=false) -> ArrayMesh:
	var f:=F.new()
	var die:=Die.new()
	die.f=f
	for band in Die.SECTIONS.size()-1:
		match band:
			0,1,4,8,14,21:f.paint(BLACK,.37,.47)
			2,10,22:f.paint(IRON,.254,.79)
			3,11,6,7,23:f.paint(Die.BLUE,.29,.31)
			5:f.paint(BRASS,.29,.59)
			9:f.paint(RUBBER,.26,.24)
			12:f.paint(Die.GOLD,.27,.57)
			15,16,17,18,19,20:f.paint(Color("0c202b"),.115,.25,0.,F.GLASS)
			_:f.paint(Die.PEARL,.33,.31)
		if not distant:die._band(f,band,0.)
		else:_low_band(f,band)
	# The curved roof and undertray terminate on the same extrusion as
	# the side panels, including when seen through the gap between rails.
	var segments:=10 if distant else Die.SEG
	for section:int in [0,Die.SECTIONS.size()-1]:
		var first:=f._pos.size()
		var normal:=Y if section else -Y
		f.paint(Die.PEARL if section else GUN,.4,.35)
		f._v(Y*Die.SECTIONS[section].x,normal,Vector2.ZERO,Die.RAW)
		for j in segments+1:
			var point:=Die._point(section,j*2./segments-1.)
			f._v(point,normal,Vector2(point.x,point.z),Die.RAW)
			if j==0:continue
			var k:=first+j
			if section:f._idx.append_array(PackedInt32Array([first,k,k+1]))
			else:f._idx.append_array(PackedInt32Array([first,k+1,k]))
	for s:float in SIDES:
		_optics(f,s,distant)
		if distant:continue
		for j in range(14,22):
			f.paint(RUBBER,.32,.26)
			f.rod(Die._point(j,s*.72),Die._point(j+1,s*.72),.031,-1.,7,false)
		var hub:=Die._point(14,s*.406)+X*.042
		var tip:=Die._point(16,s*.257)+X*.055
		f.paint(GUN,.31,.69)
		f.rod(hub-X*.061,hub+X*.052,.053,-1.,10)
		f.paint(RUBBER,.42,.2)
		f.rod(hub,tip,.021,-1.,7)
		f.rod(hub+Z*s*.047,tip+Z*s*.037,.013,-1.,6)
		f.paint(IRON,.28,.68)
		f.rod(tip-X*.042,tip+X*.031,.032,-1.,8)
		for j in 8:
			var t:=s*(.057+j*.054)
			var a:=Die._point(16,t)
			var b:=Die._point(16,t+s*.054)
			f.paint(RUBBER,.47,.17)
			f.rod(a+X*.037,b+X*.037,.02,-1.,6,false)
			f.paint(GUN,.33,.63)
			f.rod(a+X*.061,b+X*.061,.011,-1.,5,false)
		for i in 9:
			var t:=s*(.482+i*.046)
			f.paint(BLACK,.44,.28)
			f.rod(Die._point(6,t),Die._point(7,t+.024*s),.029,-1.,7)
		var mount:=Die._point(19,.849*s)
		f.paint(GUN,.31,.62)
		f.rod(mount-Z*.056*s,mount+Z*.117*s,.072,.064,9)
		f.paint(BLACK,.29,.47)
		f.bevel(mount+Z*.122*s,Vector3(.279,.129,.122),Basis.IDENTITY,.047)
		f.paint(Color("c14323"),.27,.31,.55)
		f.rod(mount+Z*.122*s+X*.125,mount+Z*.122*s+X*.154,.033,-1.,9)
	var face:=Basis(Y,PI*.5)*Basis(X,-.127)
	f.paint(IRON,.29,.63)
	f.bevel(Vector3(2.701,.379,0),Vector3(.673,.273,.052),face,.021)
	f.paint(BLACK,.31,.18)
	f.box(Vector3(2.734,.381,0),Vector3(.599,.251,.027),face)
	f.paint(Color("ffbd68") if high else Color("d2ebe3"),.3,.15,1.43,F.SCREEN)
	f.panel(Vector3(2.753,.386,0),Vector2(.439,.266),face,4+int(high),GRID)
	# Recessed anti-climber, steel ribs and an exposed rescue coupler.
	f.paint(BLACK,.45,.4)
	f.bevel(Vector3(2.562,-.212,0),Vector3(.206,.354,.936),Basis(Z,.32),.048)
	f.paint(GUN,.43,.61)
	f.rod(Vector3(2.483,-.271,0),Vector3(2.779,-.271,0),.117,-1.,9)
	f.bevel(Vector3(2.792,-.266,0),Vector3(.149,.245,.474),Basis.IDENTITY,.032)
	if not distant:
		for s:float in SIDES:
			var p:=Vector3(2.836,-.269,.117*s)
			f.paint(IRON,.27,.67)
			f.rod(p,p+X*.056,.097,-1.,12)
			f.paint(RUBBER,.49,.1)
			if s>0.:
				f.rod(p+X*.056,p+X*.062,.078,-1.,12)
			else:
				f.rod(p+X*.056,p+X*.142,.083,.049,12)
				f.paint(IRON,.36,.59)
				f.rod(p+X*.142,p+X*.153,.047,-1.,12)
			for i in 4:
				f.paint(GUN,.43,.65)
				f.box(Vector3(2.399+i*.049,-.502+i*.061,s*.757),Vector3(.118,.033,.609),Basis(Y,-.144*s))
			f.paint(RUBBER,.63,.12)
			f.pipe([p-X*.102-Z*.153*s,p-X*.112-Y*.246,p-X*.207-Y*.252+Z*.117*s,
				p-X*.424-Y*.17+Z*.241*s],.026,7)
	# Shear the loft and all its fittings together. Apply inverse transpose
	# to the normals so the reflected city bends continuously at each ring.
	var a:=1.185 if high else .926
	var b:=-.135 if high else .122
	for i in f._pos.size():
		var p:=f._pos[i]
		var n:=f._nor[i]
		var k:=a+p.y*b
		f._nor[i]=Vector3(n.x/k,n.y-n.x*p.x*b/k,n.z).normalized()
		f._pos[i].x*=k
	return Batch.near_mesh(f)

static func _low_band(f:F,row:int):
	var start:=f._pos.size()
	for j in 11:
		var t:=j*.2-1.
		for k:int in [row,row+1]:
			var p:=Die._point(k,t)
			f._v(p,Die._normal(k,t),Vector2(t*2.47,p.y),Die.RAW)
		if j==0:continue
		var i:=start+(j-1)*2
		f._idx.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))

static func _optics(f:F,s:float,distant:bool):
	for j in 4:
		var t:=s*(.228+j*.105)
		var p:=Die._point(9,t).lerp(Die._point(10,t),.5)
		var n:=Die._normal(9,t)
		var u:=Y.cross(n).normalized()
		var turn:=Basis(u,n.cross(u),n)
		var span:=Die._point(9,t+.051).distance_to(Die._point(9,t-.051))
		if not distant:
			f.paint(GUN,.25,.67)
			f.bevel(p+n*.017,Vector3(span,.233,.053),turn,.019)
			f.paint(RUBBER,.32,.12)
			f.box(p+n*.047,Vector3(span-.016,.191,.021),turn)
		if j<2:
			if not distant:
				f.paint(IRON,.24,.77)
				f.rod(p+n*.053,p+n*.078,.094,.084,12)
				f.paint(BLACK,.24,.19)
				f.rod(p+n*.078,p+n*.084,.068,-1.,12)
			f.paint(Color.WHITE,.23,.16,4.05,F.TINT)
			f.rod(p+n*.084,p+n*.101,.062,.047,10)
		else:
			f.paint(ORANGE,.29,.28,1.05)
			f.panel(p+n*.062,Vector2(span*.86,.053),turn)
		f.paint(Color.WHITE,.24,.1,1.28,F.TINT)
		f.panel(p+n*.061+turn.y*.093,Vector2(span,.021),turn)
