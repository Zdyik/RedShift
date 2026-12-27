extends RefCounted
## Supper club fittings. Furniture, crockery and lighting use the two
## existing room batches. Coordinates are in the suite's local metres.
const F = preload("res://scripts/relay_forge.gd")
const RoomKit = preload("res://scripts/relay_block_kit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("8b9390")
const BRASS := Color("bb8954")
const DARK := Color("222935")
const CHERRY := Color("8f522e")
const COPPER := Color("bc603b")
const CREAM := Color("dbd3b6")
const JADE := Color("235152")
const GLAZE := 26
const WALL := -2.2515
var f:F

func fit(kit:RoomKit,timber:Color,tone:Color,pale:Color,light:Color):
	f=kit.shell
	_backsplash(pale,tone)
	_diffusers(light)
	_pot_rail()
	# Match the existing six-millimetre fillet at the foot of the tiles.
	kit.contact(Vector3(0,.9,WALL),Vector2(5.842,.012),.046,.66,.12,Basis.IDENTITY,.9007,STEEL)
	_paddle(kit)
	_canisters(tone,kit)
	_table(kit,timber)

func _metal(c:Color):
	f.paint(c,.39,.78,0.,32)

# Front bevel and a mortar return only. The bed closes the unseen rear
# of every tile. The slight kiln variation stops on the rim of each tile.
func _tile(p:Vector3,size:Vector2,tint:Color,seed:float):
	var half_size:=size*.5
	var k:=f._pos.size()
	var r:=.0052+.0015*seed
	f.paint(tint,.26,seed,0.,GLAZE)
	for ring in 3:
		var inset:float=[0.,.00086,r][ring]
		var face:float=[-.011,-.003,.00078*seed][ring]
		for corner in [Vector2(-1.,-1.),Vector2(-1.,1.),Vector2(1.,1.),Vector2(1.,-1.)]:
			var uv:Vector2=corner*(half_size-Vector2.ONE*inset)
			var slope:float=[1.3,.44,0.][ring]
			var n:=Vector3(corner.x*slope,corner.y*slope,1.).normalized()
			f._v(p+Vector3(uv.x,uv.y,face),n,uv,half_size)
	for ring in 2:
		for x in 4:
			var a:=k+ring*4+x
			var b:=k+ring*4+(x+1)%4
			f._idx.append_array(PackedInt32Array([a,b,a+4,a+4,b,b+4]))
	f._idx.append_array(PackedInt32Array([k+8,k+9,k+10,k+8,k+10,k+11]))

func _backsplash(pale:Color,tone:Color):
	f.paint(Color("827966"),.74,.04,0.,25)
	f.box(Vector3(0,1.38,WALL-.044),Vector3(5.87,.96,.068))
	# Half bond, with cut tiles against both end stops. Individual faces
	# retain their local UVs to distinguish the glaze pool from the joint.
	const WIDTH:=5.87
	const PITCH:=WIDTH/24.
	for row in 8:
		var stagger:=(row%2)*.5
		for col in 24+row%2:
			var start:=maxf(0.,(col-stagger)*PITCH)
			var end:=minf(WIDTH,(col+1.-stagger)*PITCH)
			var seed:=fposmod((row*53.+col*1.634)*.723+sin(col*2.1+row*5.17),1.)
			var c:=CREAM.lerp(pale,.29).lerp(tone,.089+seed*.235)
			var centre:=Vector3((start+end-WIDTH)*.5,.96+.12*row,WALL)
			_tile(centre,Vector2(end-start-.003,.117),c,seed)
	_metal(STEEL)
	f.rod(Vector3(-2.921,.904,WALL),Vector3(2.921,.904,WALL),.006,-1.,8)
	for side:float in [-1.,1.]:
		f.box(Vector3(side*2.932,1.38,WALL-.004),Vector3(.011,.96,.017))

func _diffusers(light:Color):
	# Leave the lamp at the former strip position for the ambient bake.
	# Each channel is screwed to a cupboard, not continuous over the seams.
	for i in 8:
		var p:=Vector3((i-3.5)*.73,1.845,-1.961)
		_metal(DARK)
		f.bevel(p,Vector3(.717,.057,.093),Basis.IDENTITY,.004)
		f.paint(light,.53,.02,0.,10)
		f.bevel(p+Vector3(0,-.009,.014),Vector3(.655,.039,.072),Basis.IDENTITY,.004)
		_metal(BRASS)
		for side:float in [-1.,1.]:
			var edge:=p+X*side*.337
			f.box(edge,Vector3(.016,.06,.098))
			_metal(STEEL)
			f.rod(edge+Z*.049,edge+Z*.052,.0054,-1.,8)
			_metal(BRASS)

func _pot_rail():
	var p:=Vector3(.926,1.644,WALL+.087)
	_metal(STEEL)
	f.rod(p-X*.957,p+X*.957,.012,-1.,14)
	for i:int in [-1,0,1]:
		var mount:=p+X*i*.903
		_metal(DARK)
		f.rod(mount-Z*.09,mount-Z*.08,.032,.03,14)
		_metal(BRASS)
		f.rod(mount-Z*.08,mount,.009,-1.,10)
		f.rod(mount-X*.021,mount+X*.021,.019,-1.,12)
	for i in 5:
		var hook:Vector3=p+X*[-.779,-.575,-.377,.175,.644][i]
		_metal(BRASS)
		f.ring(hook,X,.017,.0036,14,5)
		f.rod(hook-Y*.013,hook-Y*.044,.0034,-1.,7,false)
		var eye:=hook-Y*.047
		f.ring(eye,Z,.012,.003,12,5)
		# The storage eyes, handles and bowls share their hanging axes.
		var axis:=Basis(Z,sin(i*4.4)*.034)*Basis(Y,sin(i*2.69)*.27)
		if i>=3:_pan(eye,axis,.146 if i==3 else .117,i==3)
		else:_tool(eye,axis,i)

func _pan(eye:Vector3,turn:Basis,r:float,copper:bool):
	var body:=eye-turn.y*(r+.198)
	_metal(STEEL)
	f.rod(eye-turn.y*.009,body+turn.y*(r-.019),.009,.014,9)
	f.paint(CHERRY if copper else DARK,.51,.09,0.,23)
	f.rod(eye-turn.y*.025,eye-turn.y*.151,.018,.014,12)
	_metal(BRASS)
	f.rod(eye-turn.y*.151,eye-turn.y*.16,.017,-1.,12)
	var spin:=turn*Basis(X,PI*.5)
	_metal(COPPER if copper else STEEL)
	f.turned(body,[Vector2(r*.76,-.011),Vector2(r*.83,-.008),Vector2(r*.87,0.),
		Vector2(r,.048),Vector2(r,.053),Vector2(r-.006,.054)],28,spin)
	_metal(Color("3a3735"))
	f.turned(body,[Vector2(r*.82,-.005),Vector2(r-.006,.054)],28,spin,true)
	f.rod(body-turn.z*.011,body-turn.z*.005,r*.824,-1.,28)
	_metal(STEEL)
	f.ring(body+turn.z*.054,turn.z,r-.003,.0036,28,5)
	for side:float in [-1.,1.]:
		var rivet:=body+turn.y*(r*.93)+turn.x*(side*.013)+turn.z*.031
		f.rod(rivet-turn.y*.013,rivet+turn.y*.01,.006,-1.,8)

func _tool(eye:Vector3,turn:Basis,i:int):
	_metal(STEEL)
	f.rod(eye-turn.y*.01,eye-turn.y*.26,.006,-1.,9)
	f.paint(CHERRY.darkened(.14*i),.5,.06,0.,23)
	f.rod(eye-turn.y*.021,eye-turn.y*.166,.015,.012,12)
	_metal(BRASS)
	f.rod(eye-turn.y*.165,eye-turn.y*.18,.013,-1.,12)
	_metal(STEEL)
	var tip:=eye-turn.y*.286
	if i==0:
		# Slotted turner cut right through the blank.
		for side:float in [-1.,1.]:
			f.bevel(tip+turn.y*(side*.049),Vector3(.083,.022,.006),turn,.002)
		for bar in 6:
			f.box(tip+turn.x*((bar-2.5)*.0147),Vector3(.009,.077,.005),turn)
	elif i==1:
		var rot:=turn*Basis(X,PI*.5)
		f.turned(tip,[Vector2(.002,-.038),Vector2(.026,-.032),Vector2(.046,-.02),
			Vector2(.054,-.001),Vector2(.054,.005)],20,rot)
		f.turned(tip,[Vector2(.002,-.036),Vector2(.024,-.03),Vector2(.044,-.018),
			Vector2(.052,-.001),Vector2(.052,.005)],20,rot,true)
		f.ring(tip+turn.z*.005,turn.z,.053,.002,20,4)
	else:
		f.paint(Color("bc7e48"),.52,.08,0.,23)
		f.ball(tip,Vector3(.04,.063,.013),15,8,turn)

func _paddle(kit:RoomKit):
	# Edge rests on the worktop. Tilt the handle back against the tiles.
	var tilt:=Basis(X,-.205)
	var foot:=Vector3(-.208,.902,WALL+.144)
	kit.contact(foot,Vector2(.269,.053),.031,.51,.31,Basis.IDENTITY,.9006)
	var o:=foot+tilt.y*.212
	f.paint(Color("b97745"),.54,.03,0.,23)
	f.soft_box(o,Vector3(.313,.424,.028),.013,tilt)
	f.soft_box(o+tilt.y*.269,Vector3(.066,.136,.026),.012,tilt)
	f.paint(Color("71361e"),.5,.03,0.,23)
	for x:float in [-.132,-.11,.11,.132]:
		f.box(o+tilt.z*.0142+tilt.x*x,Vector3(.007,.396,.0006),tilt)
	var stud:=o+tilt.y*.304+tilt.z*.013
	_metal(BRASS)
	f.ring(stud,tilt.z,.013,.002,12,4)
	_metal(DARK)
	f.rod(stud,stud+tilt.z*.00075,.012,-1.,12)

func _canisters(tone:Color,kit:RoomKit):
	# A shallow wall shelf and a brass retaining rail behind the cooktop.
	var centre:=Vector3(2.372,1.287,WALL+.097)
	f.paint(CHERRY,.48,.09,0.,23)
	f.bevel(centre-Y*.013,Vector3(.767,.026,.191),Basis.IDENTITY,.005)
	for sign_x:float in [-1.,1.]:
		var post:=centre+X*.334*sign_x
		_metal(DARK)
		f.box(post-Y*.084-Z*.091,Vector3(.034,.176,.016))
		f.rod(post-Y*.162-Z*.086,post-Y*.026+Z*.064,.01,-1.,9)
		_metal(BRASS)
		f.rod(post+Z*.087,post+Y*.065+Z*.087,.006,-1.,9)
	_metal(BRASS)
	f.rod(centre+Vector3(-.337,.063,.087),centre+Vector3(.337,.063,.087),.005,-1.,10)
	for i in 4:
		var p:=centre+X*(i-1.5)*.161
		var h:float=[.234,.176,.19,.16][i]
		var c:Color=[tone,CREAM,COPPER,JADE][i]
		kit.contact(p,Vector2(.108,.108),.041,.72,1.,Basis.IDENTITY,p.y+.00071,c)
		f.paint(c,.31,0.,0.,17)
		f.turned(p,[Vector2(.053,0.),Vector2(.063,.016),Vector2(.064,h-.033),
			Vector2(.059,h-.019),Vector2(.046,h-.015),Vector2(.046,h)],20)
		f.paint(CHERRY.darkened(.38),.56,.13,0.,23)
		f.rod(p+Y*(h-.005),p+Y*(h+.009),.05,.047,20)
		_metal(BRASS)
		f.ball(p+Y*(h+.014),Vector3(.016,.014,.016),10,5)
		f.ring(p+Y*(h-.039),Y,.064,.0015,20,4)

func _table(kit:RoomKit,timber:Color):
	# Flush breadboard ends and through pegs. The plate, fruit, napkin and
	# picking plane all share the original 871 mm top datum.
	var top:=Vector3(0,.871,.48)
	var core:=top-Y*.054
	f.paint(CHERRY.darkened(.56),.61,.08,0.,23)
	f.box(core,Vector3(2.931,.099,1.133))
	const CUTS:=[-.57,-.357,-.119,.093,.369,.57]
	for j in 5:
		var z0:float=CUTS[j]
		var z1:float=CUTS[j+1]
		var stain:=timber.lerp(CHERRY,.07+.081*(1.+sin(j*2.7)))
		f.paint(stain,.49,.06,0.,23)
		f.soft_box(core+Z*(z0+z1)*.5,Vector3(2.694,.108,z1-z0-.0013),.0026)
	for s:float in [-1.,1.]:
		var end:=core+X*(s*1.409)
		f.paint(timber.lerp(CHERRY,.31),.48,.03,0.,23)
		f.soft_box(end,Vector3(.122,.108,1.14),.0058)
		for z:float in [-.418,0.,.418]:
			var peg:=end+Z*z
			f.paint(Color("713d25"),.51,.05,0.,23)
			f.rod(peg+Y*.053,peg+Y*.05424,.011,.0096,12)
		for x:float in [-1.12,1.12]:
			var pin:=core+Vector3(x,0,s*.57)
			_metal(DARK)
			f.rod(pin-Z*s*.002,pin+Z*s*.0015,.016,-1.,14)
			_metal(BRASS)
			f.rod(pin+Z*s*.0015,pin+Z*s*.003,.013,.012,10)
	_mills(kit,top+Vector3(.722,0,.004))

func _mills(kit:RoomKit,centre:Vector3):
	var turn:=Basis(Y,-.176)
	kit.contact(centre,Vector2(.231,.117),.022,.61,.23,turn,.8716)
	f.paint(CHERRY.darkened(.34),.5,.08,0.,23)
	f.soft_box(centre+Y*.009,Vector3(.247,.018,.125),.005,turn)
	for i in 2:
		var o:=centre+Y*.018+turn.x*((i-.5)*.108)
		var h:=.148+.045*i
		var c:=CREAM if i==0 else Color("4c2714")
		kit.contact(o,Vector2(.081,.081),.014,.54,1.,turn,.8896)
		f.paint(c,.43,.06,0.,17 if i==0 else 23)
		f.turned(o,[Vector2(.041,0.),Vector2(.043,.008),Vector2(.037,.019),
			Vector2(.037,.027),Vector2(.042,.04),Vector2(.044,.063),
			Vector2(.038,.078),Vector2(.031,.093),Vector2(.022,h-.031),
			Vector2(.024,h-.019),Vector2(.037,h-.01),Vector2(.038,h-.004)],24)
		f.ball(o+Y*(h+.03),Vector3(.041,.035,.041),22,10,turn)
		_metal(BRASS)
		f.rod(o+Y*(h-.005),o+Y*(h+.005),.038,.037,24)
		f.rod(o+Y*(h+.064),o+Y*(h+.07),.011,.008,12)
		f.ring(o+Y*.024,Y,.037,.0016,20,4)
