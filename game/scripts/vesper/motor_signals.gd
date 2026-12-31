extends RefCounted
## Each approach sees a hooded three-aspect head on the far side.
## Clock, phase offsets and timing come from the simulation, including pauses.
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const CORNER:=9.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var pool:MultiMesh
var material:=ShaderMaterial.new()
var last:=Vector2i.MAX
var base:=Vector3.INF

static func collision(batch,cell:Vector2i):
	if not Flow.inside(cell) or Flow.Bridge.crossing(cell):return
	for d in 4:
		if not Flow.inside(cell-Flow.DIR[d]):continue
		var pole:Vector3=(Flow.AX[d]+Flow.AX[(d+1)&3])*CORNER
		batch.solid(pole+Y*2.89,Vector3(.3,5.78,.3))

func _init(make_group:Callable):
	material.shader=preload("res://shaders/vesper/motor_signals.gdshader")
	material.set_shader_parameter("wear",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	var f:=Forge.new()
	var p:=Vector3(CORNER,.08,-CORNER)
	var arm:=p+Y*5.48
	var box:=Vector3(Flow.OFFSET,5.46,-CORNER+.27)
	f.paint(Color("61737b"),.48,.72)
	f.rod(p,arm+Y*.16,.102,.082,10)
	f.rod(arm,arm-X*7.13,.093,.058,10)
	f.rod(arm-Y*.84,arm-X*2.32,.045,.035,7)
	f.paint(Color("243039"),.46,.41)
	f.rod(p,p+Y*1.12,.177,.144,8)
	f.rod(arm-Y*.18,arm+Y*.19,.132,.11,8)
	for h:float in [.18,.85,1.03]:
		f.paint(Color("fbba56"),.3,.15)
		f.rod(p+Y*h,p+Y*(h+.066),.179-h*.029,.177-h*.029,8)
	f.paint(Color("141f26"),.32,.48)
	f.bevel(box,Vector3(1.63,.62,.34),Basis.IDENTITY,.065)
	f.bevel(box+Y*.322+Z*.105,Vector3(1.72,.064,.63),Basis.IDENTITY,.019)
	for i in 3:
		var c:=box+X*(1-i)*.49+Z*.168
		f.paint(Color("69747a"),.28,.66)
		f.rod(c,c+Z*.049,.225,.21,18)
		f.paint(Color("13202a"),.31,.45)
		f.rod(c+Z*.05,c+Z*.11,.205,.2,18)
		f.paint([Color("41ffb0"),Color("ffaa1f"),Color("ff3421")][i],.17,.04,0.,i+1)
		f.rod(c+Z*.108,c+Z*.127,.174,.165,20)
	pool=make_group.call("IntersectionSignals",f.mesh(),material,100)

func update(flow:Flow,origin:Vector3):
	material.set_shader_parameter("signal_clock",fposmod(flow.clock,Flow.HALF_PERIOD*2.))
	if last==flow.center and base==origin:return
	last=flow.center
	base=origin
	var n:=0
	for x in range(-2,3):
		for z in range(-2,3):
			var cell:=last+Vector2i(x,z)
			if not Flow.inside(cell) or Flow.Bridge.crossing(cell):continue
			for d in 4:
				if not Flow.inside(cell-Flow.DIR[d]):continue
				var frame:=Basis(Flow.AX[(d+1)&3],Y,-Flow.AX[d])
				pool.set_instance_transform(n,Transform3D(frame,Flow.Plan.offset(cell)-origin))
				pool.set_instance_custom_data(n,Color(Flow.offset(cell,d),Flow.GREEN,Flow.AMBER,2.*Flow.HALF_PERIOD))
				n+=1
	pool.visible_instance_count=n
