extends RefCounted
## The local origin is the centre of the display plane. Steel to the
## rear spans the service gap back to the curtain wall at z = -distance.
const Forge=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const STEEL:=Color("495d6e")
const ZINC:=Color("9baeb8")
const IRON:=Color("344453")
const SEAL:=Color("161e26")
const LAMP:=Color("ffcd91")
const PAINT:=[Color("ab5739"),Color("32979a"),Color("ce973f")]
const CLADDING:=[Color("6b757e"),Color("46556a"),Color("737478")]
const BOUNCE:=[Color("ff98a4"),Color("8bd8ff"),Color("ffbf75")]
const CASE:=2
const LOUVRE:=3
const GRATE:=4
const LIP:=5
static var _kits:Dictionary={}
static var _finish:ShaderMaterial

static func kit(size:Vector2,distance:float,trim:int,lod:int)->ArrayMesh:
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=preload("res://shaders/vesper/sky_rig.gdshader")
		_finish.set_shader_parameter("sheet",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		_finish.set_shader_parameter("abrasion",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_finish.set_shader_parameter("oxide",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	var key:=Vector4i(roundi(size.x*100.),roundi(size.y*100.),roundi(distance*100.),lod*3+trim)
	if not _kits.has(key):
		var f:=Forge.new()
		_case(f,size*.5,trim,lod)
		_cantilevers(f,size*.5,distance,trim,lod)
		_gallery(f,size*.5,trim,lod)
		_kits[key]=Batch.near_mesh(f)
	return _kits[key]

static func build(parent:Node3D,frame:Transform3D,size:Vector2,distance:float,style:int,lod:int,spill:=Color.TRANSPARENT)->MeshInstance3D:
	if lod>=2:return null
	var trim:=posmod(style,PAINT.size())
	var item:=MeshInstance3D.new()
	item.name="Suspended display rig"
	item.transform=frame
	item.mesh=kit(size,distance,trim,lod)
	item.material_override=_finish
	item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if lod:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.set_instance_shader_parameter("screen_spill",BOUNCE[trim] if spill.a<=.0 else spill)
	parent.add_child(item)
	return item

static func _strut(f:Forge,a:Vector3,b:Vector3,width:float,depth:float):
	var along:=(b-a).normalized()
	var side:=along.cross(Y if absf(along.y)<.98 else Z).normalized()
	f.box((a+b)*.5,Vector3(width,a.distance_to(b)+.085,depth),Basis(side,along,side.cross(along)))

static func _case(f:Forge,half:Vector2,trim:int,lod:int):
	var w:=half.x
	var h:=half.y
	f.paint(IRON,.45,.68,0.,CASE)
	f.box(-Z*.372,Vector3(2.*w+.35,2.*h+.37,.62))
	for s:float in SIDES:
		var lip:=X*(w+.16)*s-Z*.14
		f.paint(CLADDING[trim],.39,.61,0.,LIP)
		f.box(lip,Vector3(.316,2.*h+.588,.501))
		f.box(Y*(h+.152)*s-Z*.137,Vector3(2.*w,.3,.479))
		f.paint(STEEL,.51,.53,0.,LOUVRE)
		f.box(X*(w+.244)*s-Z*.52,Vector3(.14,2.*h-.51,.58))
		f.paint(IRON,.41,.61)
		f.box(Y*(h+.12)*s-Z*.83,Vector3(2.*w+(.464 if s>0. else 1.431),.59,.489))
		f.paint(PAINT[trim],.43,.4,0.,LIP)
		f.box(lip+X*.135*s+Z*.175,Vector3(.088,2.*h+.39,.185))
		if lod:continue
		# Segmented cap flashing over a recessed perimeter gasket.
		f.paint(SEAL,.65,.12)
		f.box(lip+Z*.243-X*.077*s,Vector3(.146,2.*h,.062))
		var segments:=ceili(h/1.93)
		var span:=2.*h/segments
		for i in segments:
			var at:=lip+Y*((i+.5)*span-h)
			f.paint(CLADDING[trim].lightened(.068*float(i%3)),.37,.68,0.,LIP)
			f.box(at+Z*.281-X*.009*s,Vector3(.206,span-.041,.046))
			f.paint(IRON,.51,.45)
			f.box(at+Y*span*.5+Z*.223,Vector3(.303,.049,.21))
			f.paint(ZINC,.41,.56)
			var point:=at+Y*(span*.5-.122)+Z*.301
			f.rod(point,point+Z*.03,.037,.036,6)
		for j in 2:
			var high:=(h+.16)*(1. if j else -1.)
			var at:=Vector3((w-.216)*s,high,-.267)
			f.paint(STEEL,.38,.57)
			f.bevel(at,Vector3(1.03,.303,.746),Basis.IDENTITY,.057)
			f.paint(PAINT[trim],.45,.41)
			f.box(at+Z*.373,Vector3(.693,.152,.034))
	# Convex drip nose at the top of the cabinet.
	f.paint(ZINC,.35,.63)
	f.box(Y*(h+.305)-Z*.347,Vector3(2.*w+.82,.101,1.18),Basis(X,-.045))
	if lod:return
	# Rear rails take the weight of the modular weatherproof cabinets.
	var bays:=ceili(2.*w/3.6)
	for i in bays+1:
		var axis:=X*lerpf(-w+.12,w-.12,float(i)/bays)
		f.paint(STEEL,.47,.52)
		f.box(axis-Z*.751,Vector3(.163,h*2.,.191))
		f.paint(ZINC,.41,.51)
		f.box(axis-Z*.851,Vector3(.225,h*2.,.042))
	for j in ceili(h/2.):
		var at:=Y*(-h+2.+4.*j)
		if at.y>h-.6:break
		f.paint(IRON,.51,.58)
		f.box(at-Z*.91,Vector3(w*2.,.157,.115))
		for s:float in SIDES:
			var p:=at+X*(w-.81)*s
			f.paint(STEEL,.46,.46,0.,LOUVRE)
			f.box(p-Z*.869,Vector3(1.12,1.59,.351))
			f.paint(CLADDING[trim],.48,.42)
			f.box(p+Y*.824-Z*1.029,Vector3(1.22,.071,.308))

static func _cantilevers(f:Forge,half:Vector2,distance:float,trim:int,lod:int):
	var w:=half.x
	var h:=half.y
	var count:=2+int(w>=12.)+int(w>=17.)+int(trim==1)
	for i in count:
		var x:=lerpf(-w+1.46,w-1.46,float(i)/(count-1))
		var wall:=Vector3(x,h+.94,-distance)
		var end:=Vector3(x,h+.94,-.18)
		var tie:=wall+Y*2.12+Z*.164
		# Two clevises suspend the header from each cantilever nose.
		f.paint(IRON,.48,.57)
		f.box(wall+Y*1.05,Vector3(.945,2.91,.318))
		f.box((wall+end)*.5,Vector3(.529,.398,distance+.38))
		f.paint(ZINC,.36,.69)
		f.rod(tie,end,.097,.097,8,false)
		f.paint(STEEL,.42,.6)
		f.box(end-Y*.451-Z*.431,Vector3(.434,.982,.318))
		if trim==2:
			f.paint(PAINT[trim],.43,.57)
			_strut(f,wall-Y*.51,end-Y*.14,.253,.268)
		f.box(Vector3(x,.0,-.969),Vector3(.304,h*2.+.42,.366))
		for s:float in SIDES:
			var base:=Vector3(x,s*(h-1.32),-distance)
			var bridge:=Vector3(x,base.y,-.955)
			f.paint(IRON,.48,.57)
			f.box(base,Vector3(.86,1.236,.32))
			f.box((base+bridge)*.5,Vector3(.351,.388,distance-.883))
			f.paint(STEEL,.43,.46)
			_strut(f,base-Y*.38*s,bridge-Y*1.43*s,.229,.267)
			if lod:continue
			# Gussets and M-series anchor heads at the wall end.
			f.paint(PAINT[trim],.47,.44)
			f.bevel(bridge,Vector3(.496,.751,.575),Basis.IDENTITY,.048)
			f.paint(ZINC,.34,.64)
			for v:float in SIDES:
				var pin:=base+Vector3(.304*v,.438*s,.15)
				f.rod(pin,pin+Z*.115,.068,.061,6)
		if lod:continue
		var axis:=(tie-end).normalized()
		for s:float in SIDES:
			var anchor:=tie if s>0. else end
			var line:=-axis*s
			f.paint(IRON,.39,.49)
			f.rod(anchor-X*.39,anchor+X*.39,.199,.199,10)
			f.paint(PAINT[trim],.43,.51)
			f.rod(anchor+line*.188,anchor+line*.559,.164,.129,9)
			f.paint(ZINC,.35,.68)
			f.rod(anchor+line*.55,anchor+line*.636,.16,.157,9)
			f.box((wall+end)*.5+Y*.211*s,Vector3(.659,.086,distance+.257))
			f.rod(end-X*.416*s,end-X*.449*s,.107,.103,6)
		f.paint(IRON,.44,.61)
		f.rod(Vector3(x+.289,-h,-1.023),Vector3(x+.289,h,-1.023),.067,.067,7,false)
		if i==0 or i==count-1:
			# Armoured feeds drop into the receiving box, with slack
			# between the building and display for wind and expansion.
			var socket:=Vector3(x-.267,-h+.984,-distance+.09)
			var input:=Vector3(x-.267,-h+.162,-1.082)
			f.paint(STEEL,.39,.52)
			f.box(socket,Vector3(.579,.62,.284))
			f.box(input,Vector3(.464,.448,.246))
			f.paint(SEAL,.54,.063)
			var previous:=socket
			for j in range(1,9):
				var t:=j/8.
				var p:=socket.lerp(input,t)-Y*(3.33*t*(1.-t))
				f.rod(previous,p,.066,.066,7,false)
				previous=p
		if i==0:continue
		var last:=lerpf(-w+1.46,w-1.46,float(i-1)/(count-1))
		var levels:=ceili(h*.288)
		for j in levels:
			var low:=lerpf(-h,h,float(j)/levels)
			var high:=lerpf(-h,h,float(j+1)/levels)
			var a:=Vector3(last if j%2 else x,low,-1.165)
			var b:=Vector3(x if j%2 else last,high,-1.165)
			f.paint(STEEL,.47,.62)
			_strut(f,a,b,.167,.18)

static func _gallery(f:Forge,half:Vector2,trim:int,lod:int):
	var w:=half.x
	var h:=half.y
	var floor_at:=-Y*(h+1.622)
	f.paint(ZINC,.55,.47,0.,GRATE)
	f.box(floor_at-Z*.146,Vector3(w*2.+1.4,.127,1.37))
	f.paint(IRON,.44,.58)
	for s:float in SIDES:
		f.box(floor_at+Z*(.682*s-.146),Vector3(w*2.+1.51,.25,.099))
	f.paint(STEEL,.36,.68,0.,LIP)
	f.box(floor_at+Z*.534+Y*1.121,Vector3(w*2.+1.327,.09,.09))
	var bays:=ceili(w/(1.248 if not lod else 3.23))
	var pitch:=(2.*w+1.246)/bays
	for i in bays+1:
		var x:=-w-.623+pitch*i
		var p:=floor_at+X*x
		f.paint(IRON,.46,.61)
		f.box(p+Y*.572+Z*.531,Vector3(.071,1.156,.094))
		if i%2==0 or i==bays:
			f.box(p-Z*.751+Y*.778,Vector3(.117,1.63,.129))
			f.box(p-Y*.097-Z*.139,Vector3(.136,.143,1.556))
			if not lod:
				_strut(f,p+Z*.527-Y*.094,p-Z*.739-Y*.296,.115,.101)
				f.box(p-Z*.739-Y*.163,Vector3(.154,.351,.169))
		if lod or i==bays:continue
		f.paint(ZINC,.35,.67)
		f.rod(p+Y*.58+Z*.531,p+Y*.58+Z*.531+X*pitch,.024,.024,6,false)
		f.paint(STEEL,.53,.55)
		f.box(p+Y*.14+Z*.512,Vector3(.169,.226,.124))
		if i%3!=1:continue
		# Warm recessed maintenance fixtures and their split diffusers.
		var light:=p+X*pitch*.5+Z*.23-Y*.132
		f.paint(IRON,.48,.5)
		f.bevel(light,Vector3(1.122,.192,.414),Basis.IDENTITY,.042)
		f.paint(PAINT[trim],.39,.52)
		f.box(light+Z*.204,Vector3(.978,.085,.039))
		f.paint(LAMP,.29,.07,1.42)
		for s:float in SIDES:
			f.box(light+X*.225*s-Y*.099,Vector3(.428,.028,.249))
	for s:float in SIDES:
		var corner:=floor_at+X*((w+.623)*s)
		f.paint(STEEL,.44,.55)
		f.box(corner+Y*1.121-Z*.122,Vector3(.093,.093,1.361))
		f.box(corner+Y*.56-Z*.122,Vector3(.064,.066,1.361))
		f.paint(PAINT[trim],.46,.41)
		f.box(corner+Y*.271+Z*.558,Vector3(.19,.38,.107))
		if lod:continue
		var lead:=Vector3((w+.471)*s,.0,-.327)
		f.paint(IRON,.49,.41)
		f.rod(lead-Y*(h+1.611),lead+Y*h,.066,.066,7)
		for j in ceili(h*.5):
			var clip:=lead+Y*(-h+.66+4.*j)
			f.paint(STEEL,.44,.69)
			f.box(clip-X*.112*s,Vector3(.395,.13,.22))
		f.paint(LAMP,.28,.04,1.14)
		f.box(corner+Y*.271+Z*.615,Vector3(.083,.204,.021))
