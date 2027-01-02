extends RefCounted
## Pressure-reduction stations on the return walls between loading shutters.
## Local Z = 0 is the wall, the pavement is at .12. Each block shares two dies.
const F=preload("res://scripts/relay_forge.gd")
const Facade=preload("res://scripts/vesper/avenue.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK=Color("161d20")
const NICKEL=Color("85847e")
const BRASS=Color("aa6531")
const PAINT=Color("284842")
const KIT=preload("res://assets/vesper/pressure_kit.res")
static var finishes:Dictionary={}
static var dies:Dictionary={}
static var feeds:Dictionary={}

static func install(b:Batch,frame:Transform3D,hue:Color,key:int,hand:float,run:float):
	var blue:=hue.b>hue.r
	if not dies.has(blue):
		dies[blue]=_forge(blue)
		var surface:=ShaderMaterial.new()
		surface.shader=preload("res://shaders/vesper/pressure_kit.gdshader")
		Facade.bind_wear(surface)
		surface.set_shader_parameter("iron",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
		surface.set_shader_parameter("cold",blue)
		finishes[blue]=surface
	var pose:=frame
	pose.basis=pose.basis.scaled_local(Vector3(hand,1.,1.))
	var kit:=Kit.mi(b.root,KIT,finishes[blue],pose.origin)
	kit.basis=pose.basis
	kit.lod_bias=.64
	kit.visibility_range_end=59.
	kit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pipe:=Kit.mi(b.root,dies[blue],finishes[blue],pose.origin)
	pipe.basis=pose.basis
	pipe.visibility_range_end=59.
	pipe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Slot lengths are quantised by the loading-door placement. The run
	# terminates at least 1.15 m short of the corner riser or the next bay.
	if run>3.8:
		var span:=floori((run-1.15)*2.)
		if not feeds.has(span):feeds[span]=_header(span*.5)
		var trunk:=Kit.mi(b.root,feeds[span],finishes[blue],pose.origin)
		trunk.basis=pose.basis
		trunk.visibility_range_end=51.
		trunk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var length:=span*.5-1.46
		var occupied:=Vector3(length,.38,.389)
		b.solid(pose*Vector3(1.46+length*.5,1.23,.2),occupied if absf(frame.basis.x.x)>.5 else Vector3(.389,.38,length))
	var light:=Kit.omni(b.root,pose*Vector3(0.,3.02,.67),hue,3.05 if blue else 4.32,5.8)
	light.light_size=.24
	light.light_specular=.093
	light.light_volumetric_fog_energy=1.12
	light.distance_fade_enabled=true
	light.distance_fade_begin=19.
	light.distance_fade_length=13.
	# The equipment projects less than a metre. Keep the service lane
	# clear and give both vertical runs their own solid footprints.
	for j:float in [-1.,1.]:
		var size:=Vector3(.74,2.55,.65 if j>0. else .806)
		var center:=pose*Vector3(j*1.16,1.395,size.z*.5)
		b.solid(center,size if absf(frame.basis.x.x)>.5 else Vector3(size.z,size.y,size.x))
	if b.ground:
		for foot:Vector3 in [Vector3(-1.185,.20,.314),Vector3(-.813,.126,.238),Vector3(1.197,.151,.28),Vector3(.924,.086,.436)]:
			b.ground.disc(pose*Vector3(foot.x,.12,foot.z),foot.y)
	if key%4!=0:
		var steam:=Kit.mi(b.root,FacadeCloud.mesh(),FacadeCloud.material(blue),frame*Vector3(-hand*1.28,.22,.77))
		steam.visibility_range_end=45.
		steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

class FacadeCloud:
	static var card:QuadMesh
	static var mist:Dictionary={}
	static func mesh()->QuadMesh:
		if not card:
			card=QuadMesh.new()
			card.size=Vector2(1.87,2.82)
			card.center_offset=Vector3(0.,1.41,0.)
		return card
	static func material(cold:bool)->ShaderMaterial:
		if not mist.has(cold):
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/vesper/vapor.gdshader")
			mat.set_shader_parameter("plume",Vector4(.36,.8,.95,1.54) if cold else Vector4(1.12,.53,.186,1.69))
			mist[cold]=mat
		return mist[cold]

# Two independent return runs, with expanding couplings, clamped to the
# masonry. The outer pipes roll back into wall sleeves at different points.
static func _header(end:float)->ArrayMesh:
	var f:=F.new()
	f.pivot=Vector2(.78,.69)
	for j in 3:
		var radius:float=[.088,.044,.11][j]
		var a:=Vector3(1.197,[1.116,1.34,2.72][j],.28)
		var reach:=end-j*.19-a.x-.179
		var plug:=a+X*(reach+.179)-Z*.28
		f.paint([BRASS,INK,Color("536964")][j],.425,.61,0.,[3,7,4][j])
		f.rod(a,a+X*reach,radius,-1.,24,false)
		f.ring(a+X*reach-Z*.179,Y,.179,radius,12,24,PI,PI*1.5)
		f.rod(plug-Z*.04,plug+Z*.103,radius,-1.,24,false)
		f.paint(INK,.44,.42)
		f.rod(plug,plug+Z*.086,radius+.073,radius+.042,24)
		for k in ceili((reach-.26)/1.86):
			var clamp_at:=a+X*(.26+k*1.86)
			f.paint(INK,.54,.32)
			f.box(clamp_at-Z*.174,Vector3(.116,2.*radius+.081,.232))
			f.rod(clamp_at-X*.091,clamp_at+X*.091,radius+.019,-1.,24)
			f.paint(NICKEL,.34,.71)
			for sign_x:float in [-1.,1.]:
				var collar:=clamp_at+X*sign_x*.069
				f.rod(collar-X*.017,collar+X*.017,radius+.037,-1.,24)
	# A sagging cable loom with secure wall clips. Short bays stop at the
	# first junction rather than stretching the same wire across all widths.
	var count:=maxi(1,roundi((end-1.24)/3.67))
	for k in count:
		var length:=(end-1.24)/count
		var top:=Vector3(1.24+k*length,3.787,.173)
		f.paint(Color("536362"),.45,.55)
		f.bevel(top+X*length-Z*.063,Vector3(.318,.429,.229),Basis.IDENTITY,.021)
		for wire in 4:
			f.paint(INK if wire<3 else BRASS,.49,.23)
			var bundle:=[]
			for i in 11:
				var t:=i*.1
				var sag:=4.*t*(1.-t)
				bundle.append(top+Vector3(t*length,wire*.052-.07-sag*length*(.051+.009*(wire+k%2)),sag*(.109+.043*wire)))
			f.pipe(bundle,.021 if wire<2 else .012,5)
	return Batch.near_mesh(f)

static func _forge(cold:bool)->ArrayMesh:
	var f:=F.new()
	f.pivot=Vector2(.72,.8)
	var enamel:=Color("264456") if cold else PAINT
	# Backplate, lapping joints, recessed access doors and intake fins.
	f.paint(INK,.45,.47)
	f.bevel(Vector3(.0,2.49,.018),Vector3(3.27,4.74,.086),Basis.IDENTITY,.037)
	for j in 5:
		f.paint(enamel.lightened(.035*(j%2)),.51,.33,0.,12)
		f.bevel(Vector3((j-2)*.64,2.49,.071),Vector3(.632,4.673,.05),Basis.IDENTITY,.011)
	for index in 2:
		var at:=Vector3(.18,1.31+index*2.86,.169)
		f.paint(INK,.53,.24,0.,7)
		f.bevel(at,Vector3(1.02,1.05,.251),Basis.IDENTITY,.043)
		f.paint(enamel.darkened(.39),.425,.51,0.,4)
		f.bevel(at+Y*.549+Z*.046,Vector3(1.13,.041,.296),Basis(X,.136),.007)
		f.bevel(at+Y*.514+Z*.193,Vector3(1.13,.039,.018),Basis(X,.19),.006)
		for j in 13:
			var axis:=Basis(X,.49+.022*sin(j*2.72)+(.084 if j==4 else .0))
			var vane:=at+Vector3(.0,(j-6)*.071,.137)
			f.paint(enamel.lightened(.019+.037*absf(sin(j*3.56))),.48,.39,0.,13)
			f.bevel(vane,Vector3(.936,.016,.102),axis,.005)
			f.paint(INK,.44,.36,0.,7)
			f.bevel(vane+axis*Vector3(.0,-.007,.051),Vector3(.93,.016,.008),axis,.003)
		for side:float in [-1.,1.]:
			var rail:=at+Vector3(side*.49,0.,.15)
			f.paint(NICKEL,.43,.72)
			f.bevel(rail,Vector3(.045,1.012,.094),Basis.IDENTITY,.008)
			for y:float in [-.45,0.,.45]:
				var fixing:=rail+Y*y+Z*.044
				f.paint(INK,.48,.68)
				f.rod(fixing,fixing+Z*.011,.015,-1.,12)
				f.paint(NICKEL,.34,.72)
				f.rod(fixing,fixing+Z*.018,.01,-1.,6)
	# Suspended coiled service cable and jammed conduit plugs.
	f.paint(INK,.53,.24,0.,7)
	for j in 4:
		var loop:=[]
		for i in 19:
			var t:=TAU*i/18.
			loop.append(Vector3(1.09+(.26+j*.009)*cos(t+j*.057),3.61+(.46+.039*j)*sin(t),.457+.039*j+.027*cos(t*2.)))
		f.pipe(loop,.017,5)
	# Chain hook carries the weight of the coiled hose.
	f.paint(BRASS,.36,.64)
	f.rod(Vector3(1.09,4.08,.085),Vector3(1.09,4.08,.665),.032,-1.,12)
	f.rod(Vector3(1.09,4.08,.665),Vector3(1.09,4.226,.675),.031,-1.,12)
	f.paint(NICKEL,.432,.66)
	for dx in [-1.,1.]:
		for y in [.262,1.772,2.825,4.703]:
			var bolt:=Vector3(dx*1.519,y,.096)
			f.rod(bolt,bolt+Z*.012,.032,-1.,20)
			f.rod(bolt,bolt+Z*.029,.022,-1.,6)
			f.paint(INK,.39,.48,0.,7)
			f.box(bolt+Z*.03,Vector3(.028,.004,.003),Basis(Z,1.7*y))
			f.paint(NICKEL,.432,.66)
	return Batch.near_mesh(f)
