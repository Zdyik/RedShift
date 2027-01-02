extends RefCounted
## Patterns are shared across the station, including all four faces of the clock.
const Forge = preload("res://scripts/relay_forge.gd")
const Slate = preload("rook_slate.gd")
const Copper = preload("belfry_copper.gd")
const Lantern = preload("belfry_lantern.gd")
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]

class SlateGate extends Node:
	# Projected courses keep the standing seams in a distant zoom. The
	# matching solid, textured support remains present at every scale.
	var group:Node3D
	var extent:=0.
	var course_pixels:=0.
	func _ready()->void:
		group=get_parent() as Node3D
		for child in group.get_children():
			if child is MultiMeshInstance3D:
				var scale_m:Vector3=child.multimesh.get_instance_transform(0).basis.get_scale()
				child.lod_bias=maxf(scale_m.x,scale_m.y)
		_process(0.)

	func _process(_dt:float)->void:
		var lens:=get_viewport().get_camera_3d()
		if not lens:return
		var f:=get_viewport().get_visible_rect().size.y*.5*lens.get_camera_projection().y.y
		var z:float=-lens.to_local(group.global_position).z
		var depth:=1. if lens.projection==Camera3D.PROJECTION_ORTHOGONAL else maxf(.01,z-extent*.52)
		course_pixels=Slate.EXPOSURE*f/depth
		group.visible=z>-extent and course_pixels>=(1.45 if group.visible else 1.85)

static func roofs(stock: Dictionary) -> void:
	if stock.has("tower_slate"): return
	var slate := ShaderMaterial.new()
	slate.shader = preload("belfry_copper.gdshader")
	slate.set_shader_parameter("scale_map",stock.surface.get_shader_parameter("flaking"))
	slate.set_shader_parameter("pits",stock.surface.get_shader_parameter("flaking_n"))
	slate.set_shader_parameter("residue",stock.surface.get_shader_parameter("deposits"))
	stock.tower_slate = slate
	stock.meshes.tower_roof = Copper.new().skin(Copper.TOWER)
	stock.meshes.hip_roof = Copper.new().skin(Copper.HIP)
	stock.meshes.crown_pane = stock.meshes.box
	stock.meshes.copper_hood = Copper.new().dormer()
	stock.meshes.long_hood = Copper.new().dormer(3.27)
	stock.meshes.blind_lancet = Copper.new().lancet()
	stock.meshes.rail_crown = Copper.new().cresting()
	stock.meshes.crown_pin = Copper.new().spindle()
	stock.meshes.pier_tip = Copper.new().pinnacle()
	stock.meshes.oxeye = preload("foundry/oxeye.res")
	stock.meshes.weather_tip = preload("foundry/weather_tip.res")

static func _courses(b:Batch,p:Vector3,size:Vector3,profile:Array,label:String,pose:=Basis.IDENTITY,tint:=Copper.LIP)->void:
	var edge := label+"_hip"
	if not b.palette.meshes.has(edge):
		b.palette.meshes[edge]=Copper.new().folds(size,profile,false)
		b.palette.meshes[label]=Copper.new().folds(size,profile,true)
	b.part(edge,p,Vector3.ONE,tint,"brass",pose)
	var detail:Batch=b.detail(p+Y*size.y*.42,0.)
	var gate := SlateGate.new()
	gate.extent=maxf(size.x,maxf(size.z,size.y))
	detail.root.add_child(gate)
	detail.part(label,p,Vector3.ONE,tint,"iron",pose)

static func _hood(b:Batch,p:Vector3,face:Basis,scale_m:float,vent:bool)->void:
	b.part("copper_hood",p,Vector3.ONE*scale_m,Color.WHITE,"iron",face)
	if vent:
		b.part("oxeye",p+face.z*.116*scale_m,Vector3.ONE*scale_m,Color.WHITE,"brass",face)
	else:
		b.part("blind_lancet",p+face.z*.054*scale_m,Vector3.ONE*scale_m,Color.WHITE,"iron",face)

static func _crest(b:Batch,p:Vector3,face:Basis,length:float,height:float)->void:
	var count := maxi(3,roundi(length/height))
	var pitch := length/count
	for i in count:
		var x := (i+.5)*pitch-length*.5
		b.part("rail_crown",p+face.x*x,Vector3(pitch,height,height),Color.WHITE,"iron",face)

static func pinnacle(b:Batch,p:Vector3,dia:float,h:float)->void:
	roofs(b.palette)
	b.part("pier_tip",p,Vector3(dia,h,dia),Color.WHITE,"iron")
	var tip := p+Y*h*.856
	b.part("weather_tip",tip,Vector3.ONE*clampf(h*.249,.29,1.38),Copper.LIP,"brass")

static func _tower_size(dia:float,h:float)->Vector3:
	# The inner pair flanks the entrance. The broader turrets beside
	# the clock are lower so that the side dial clears their coping.
	var rise := h
	if dia>13.: rise=17.46
	elif dia<6.: rise=h*1.219
	elif dia>10.: rise=9.41
	return Vector3(dia,rise,8.23 if dia<6. else dia)

static func courses(b:Batch,p:Vector3,dia:float,h:float,colour:Color)->void:
	var size := _tower_size(dia,h)
	var id := Slate.SIZES.find(Vector2(dia,h))
	var label := "slate_%d"%id if id>=0 else "sheets_"+str(size)
	_courses(b,p,size,Copper.TOWER,label,Basis.IDENTITY,colour.lerp(Copper.LIP,.87))

static func tower(b:Batch,p:Vector3,dia:float,h:float,colour:Color)->void:
	roofs(b.palette)
	var clock := dia>13.
	var corner := dia<6.
	var size := _tower_size(dia,h)
	var rise := size.y
	b.part("tower_roof",p,size,colour.lerp(Copper.INK,.79),"tower_slate")
	courses(b,p,dia,h,colour)
	for trim:Vector3 in [Vector3(1.065,-.071,.181),Vector3(1.014,-.243,.183),
			Vector3(.467,rise-.107,.244),Vector3(.486,rise+.027,.095)]:
		b.box(p+Y*trim.y,Vector3(size.x*trim.x,trim.z,size.z*trim.x),Copper.LIP if trim.x>1.05 else Copper.INK,"iron")
	var cap := p+Y*(rise+.056)
	var finial := 5.27 if clock else 2.69
	if corner: finial=3.24 if h>8. else 2.36
	for i in 4:
		var face := Basis(Y,i*PI*.5)
		var depth := size.z if i%2==0 else size.x
		var span := size.x if i%2==0 else size.z
		var scale_m := minf(1.61,minf(rise*.119,span*.13))
		var centre := p+Y*rise*.243+face.z*(depth*.421+.329*scale_m)
		_hood(b,centre,face,scale_m,not corner or i==0)
		_crest(b,cap+face.z*depth*.209,face,span*.418,minf(1.31,dia*.121))
		var post := cap+face.z*depth*.209+face.x*span*.209
		var mast := finial*(1. if i%2==0 else .817)
		var gauge := 1.612 if clock else 1.088
		b.part("crown_pin",post,Vector3(gauge,mast,gauge),Color.WHITE,"iron")
		if clock:
			# The four outboard pins sit on an angle shoe above the coping.
			b.part("cylinder",post+Y*.274,Vector3(.417,.731,.417),Copper.LIP,"iron")
			for axis:Vector3 in [face.x,face.z]:
				b.rod(post+Y*2.092,post-axis*1.236+Y*.016,.056,Copper.LIP,"iron")
			for s:float in BOTH:
				_hood(b,centre+face.x*s*3.719-Y*.97+face.z*.271,face,.784,false)
	if clock:
		if not b.palette.meshes.has("iron_vent"):
			b.palette.meshes.iron_vent=Lantern.new().vent()
		b.part("iron_vent",cap,Vector3.ONE,Color.WHITE,"iron")
		cap+=Y*Lantern.VENT
	var boss := Vector3(1.923 if clock else 1.15,finial*1.014,1.923 if clock else 1.15)
	b.part("crown_pin",cap,boss,Color.WHITE,"iron")
	b.part("weather_tip",cap+Y*boss.y*.841,Vector3.ONE*(1.43 if clock else .843),Copper.LIP,"brass")

static func _wing(b:Batch,p:Vector3,size:Vector3,pose:Basis,colour:Color,label:String)->void:
	b.part("hip_roof",p,size,colour.lerp(Copper.INK,.72),"tower_slate",pose)
	_courses(b,p,size,Copper.HIP,label,pose)
	b.part("box",p+Y*.031,Vector3(size.x*1.024,.183,size.z*1.058),Copper.INK,"iron",pose)
	b.part("box",p+Y*size.y,Vector3(size.x*.684,.188,size.z*.067),Copper.LIP,"iron",pose)
	_crest(b,p+Y*(size.y+.048),pose,size.x*.637,.873)
	for j in range(-1,2):
		var hood := p+pose.x*(j*size.x*.237)+Y*size.y*.376+pose.z*size.z*.437
		var scale_m := .986 if j==0 else .724
		b.part("long_hood",hood,Vector3.ONE*scale_m,Color.WHITE,"iron",pose)
		b.part("blind_lancet",hood+pose.z*.055*scale_m,Vector3.ONE*scale_m,Color.WHITE,"iron",pose)
	for s:float in BOTH:
		var pin := p+Y*size.y+pose.x*(size.x*.324*s)
		b.part("crown_pin",pin,Vector3(.652,2.417,.652),Color.WHITE,"iron")

static func wings(b:Batch,city:int,colour:Color)->void:
	roofs(b.palette)
	for s:float in BOTH:
		_wing(b,Vector3(s*20.56,17.35,17.4),Vector3(15.49,5.24,11.12),Basis.IDENTITY,colour,"fore_hip")
		if city==0:
			_wing(b,Vector3(s*24.79,20.41,-22.2),Vector3(15.97,5.09,9.48),Basis(Y,s*PI*.5),colour,"rear_hip")

static func corner_base(b:Batch,p:Vector3)->void:
	b.box(p+Y*1.146,Vector3(4.96,2.419,7.718),Copper.INK,"iron")
	b.box(p+Y*2.058,Vector3(5.332,.279,8.084),Copper.STONE,"stone")
	for i in 4:
		var face:=Basis(Y,PI*i*.5)
		var m:=p+face.z*(3.897 if i%2==0 else 2.509)
		var count:=3 if i%2==0 else 5
		for j in count:
			var q:=m+face.x*(j-(count-1)*.5)*1.283+Y*.993
			b.part("crown_pane",q,Vector3(.739,1.333,.12),Color("68553e"),"leaded",face)
			b.part("box",q+face.z*.089,Vector3(.069,1.431,.112),Copper.INK,"iron",face)
			b.part("box",q+face.x*.631,Vector3(.207,1.963,.254),Copper.STONE,"stone",face)
		b.part("box",m+Y*.214,Vector3(count*1.29,.143,.297),Copper.LIP,"iron",face)

static func buttress(b:Batch,corner:Vector3,out:Vector3)->void:
	# The outer shafts stand just proud of the original bonded masonry.
	# They stop outside the corner spandrels and the clock hand envelope.
	for d:Vector3 in [X*out.x,Z*out.z,out*.813]:
		var axis:=corner+d*.616
		b.rod(axis-Y*9.396,axis+Y*9.449,.214,Copper.STONE,"stone")
		for h:float in [-7.206,7.204]:
			b.rod(axis+Y*h,axis+Y*(h+.26),.319,Copper.LIP,"iron")
	b.box(corner+Y*9.968,Vector3(1.777,1.287,1.777),Copper.STONE,"stone")
	b.box(corner+Y*10.415,Vector3(2.129,.191,2.129),Copper.LIP,"iron")

static func lookout(b:Batch,corner:Vector3,out:Vector3,lod:int)->void:
	var head := "belford_spur" if lod<=1 else "belford_spur_far"
	if not b.palette.meshes.has(head):
		b.palette.meshes[head] = Lantern.new().spur(lod<=1)
	var ray := out.normalized()
	b.part(head,corner,Vector3.ONE,Color.WHITE,"stone",Basis(Y.cross(ray),Y,ray))
	pinnacle(b,corner+ray*Lantern.SETOUT+Y*Lantern.SEAT,1.844,7.69 if out.z>0. else 6.18)

static func reveal(b:Batch,sill:Vector3,face:Basis,lod:int)->void:
	var label := "belford_reveal" if lod<=1 else "belford_reveal_far"
	if not b.palette.meshes.has(label):
		b.palette.meshes[label]=Lantern.new().reveal(lod<=1)
	b.part(label,sill,Vector3.ONE,Color.WHITE,"stone",face)

static func gallery(b:Batch,p:Vector3,face:Basis)->void:
	var foot:=p+face.z*6.034+Y*9.537
	_crest(b,foot+face.z*1.133,face,13.752,1.162)
	# Each corner key bonds two returns of the lantern. Brace the
	# projecting copper eaves but keep daylight through the gallery.
	var key:=foot+face.x*6.034
	b.box(key+Y*2.347,Vector3(.759,4.892,.759),Copper.STONE,"stone")
	for h:float in [.231,3.054,4.489]:
		b.box(key+Y*h,Vector3(.953,.217,.953),Copper.LIP,"iron")
	for direction:Vector3 in [face.x,face.z]:
		var shaft:=key+direction*.379
		b.rod(shaft-Y*.089,shaft+Y*3.154,.142,Copper.STONE,"stone")
		b.beam(shaft+Y*2.972,shaft+direction*1.203+Y*4.829,.172,.238,Copper.LIP,"iron")
		b.beam(shaft+Y*3.647,shaft+direction*1.568+Y*4.816,.126,.21,Copper.INK,"iron")
	for j in range(-2,3):
		var head:=foot+face.x*(j*2.5)+Y*3.967
		for s:float in BOTH:
			var point:=head+face.x*(s*.804)
			b.beam(point-Y*4.046,point,.186,.191,Copper.STONE,"stone")
			b.beam(point,head+Y*.758,.182,.212,Copper.STONE,"stone")
			b.part("box",point,Vector3(.327,.17,.328),Copper.LIP,"iron",face)
		b.part("box",head+Y*.69,Vector3(.289,.292,.35),Copper.STONE,"stone",face)

static func spandrel() -> ArrayMesh:
	# One quarter of the dial frame, in metres, centred on the clock arbor.
	# Leave openings through the quatrefoil to reveal the backing brick.
	var f := Forge.new()
	var centre := Vector3(5.94,5.94,.31)
	f.paint(Color("47655f").srgb_to_linear())
	f.ring(Vector3.ZERO,Z,7.33,.125,15,6,PI,1.5*PI)
	f.box(Vector3(6.89,4.79,0),Vector3(.15,4.29,.32))
	f.box(Vector3(4.79,6.89,0),Vector3(4.29,.15,.32))
	f.rod(centre-Z*.53,centre-Z*.09,.35,.25,12)
	f.paint(Color("c19b66").srgb_to_linear())
	f.ring(centre-Z*.14,Z,.91,.082,20,6)
	for i in 4:
		var j := Basis(Z,i*PI*.5)
		f.ring(centre+j.y*.469,Z,.328,.069,12,5)
		f.rod(centre+j.y*.66+j.x*.66-Z*.12,centre+j.y*.91+j.x*.91-Z*.12,.13,.042,6)
	f.ball(centre,Vector3(.236,.236,.19),10,5)
	return f.mesh()

static func frieze() -> ArrayMesh:
	# The projecting ledge bears on paired console blocks above a recessed
	# metal frieze. Separate coping stones leave real shadow gaps.
	var f := Forge.new()
	f.paint(Color("58615c").srgb_to_linear())
	f.box(-Z*.53,Vector3(15.83,.65,.64))
	for i in range(-5,6):
		var p := X*i*1.46
		f.paint(Color("b4a48e").darkened(.034*((i+5)*7%4)).srgb_to_linear())
		f.bevel(p+Y*.365+Z*.023,Vector3(1.445,.19,.69),Basis.IDENTITY,.037)
		for s: float in [-1.,1.]:
			var foot := p+X*s*.39
			f.box(foot+Y*.17-Z*.02,Vector3(.255,.24,.58))
			f.box(foot-Y*.088-Z*.156,Vector3(.202,.43,.32),Basis(X,.37))
		f.paint(Color("bc8758").srgb_to_linear())
		f.ball(p-Z*.21,Vector3(.116,.116,.101),8,4)
	return f.mesh()
