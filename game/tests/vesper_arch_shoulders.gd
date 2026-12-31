extends SceneTree
## Check the outer paint against real mesh vertices, not just the nominal
## deck width. Check both 36 m tapers and the two streaming seams as well.
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Bridge=Flow.Bridge
const Cars=preload("res://scripts/vesper/motor_body.gd")
const EDGE:=Bridge.EDGE_LINE+.076+.011
var errors:=0
var narrowest:=INF
var body_gap:=INF
var passes:=0

func check(ok:bool,id:String):
	if not ok:
		if errors<6:printerr(id)
		errors+=1

func _mesh(mesh:ArrayMesh):
	for point:Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var h:=point.y-Bridge._knot(absf(point.x))
		if h<-.015 or h>2.4:continue
		if absf(point.z)-EDGE<minf(.55,narrowest):print("Pinch at ",point)
		narrowest=minf(narrowest,absf(point.z)-EDGE)

func _drive(flow:Flow,d:int,outer:bool):
	var cell:=Vector2i.ONE
	var enter:=flow._open(cell-Flow.DIR[d],d,outer)
	var leave:=flow._open(cell,d,outer)
	var through:=Flow.Driver.new()
	var abeam:=Flow.Plan.offset(cell)
	var first:=Flow.planar(enter,through,0.)
	var last:=Flow.planar(leave,through,Flow.B)
	check(first.origin==enter.base and last.origin==leave.base+leave.ahead*Flow.B,"turn handoff")
	check(first.basis==last.basis,"end tangent")
	var join:=Flow.planar(enter,through,Flow.B)
	var next:=Flow.planar(leave,through,0.)
	check(join.is_equal_approx(next),"centre seam")
	var prev:=first
	for lane in [enter,leave]:
		for i in 769:
			var s:=i*.25
			var pose:=Flow.planar(lane,through,s)
			check(pose.origin.distance_to(prev.origin)<.251 and pose.basis.z.dot(prev.basis.z)>.99999,"taper continuity")
			prev=pose
			if absf(pose.origin.x-abeam.x)>Bridge.RUN:continue
			var centre:=absf(pose.origin.z-abeam.z)
			var out:=Bridge.EDGE_LINE if outer else Bridge.DECK_DIVIDER
			var inside:=Bridge.DECK_DIVIDER if outer else .144
			check(absf(centre-.5*(out+inside))<.001,"lane centred")
			for span:Vector3 in Cars.BOUNDS:
				var mirror:=centre+span.x*.5
				check(mirror<out-.087 and centre-span.x*.5>inside+.087,"mirror over paint")
				body_gap=minf(body_gap,Bridge.SEAT-Bridge.TOE-mirror)
				passes+=1
	# A pedestrian on the newly inset edge of the path should still be
	# protected. The same offset applies to fresh arrivals.
	if outer:
		through.s=95.
		through.length_half=2.77
		var position:=Flow.planar(enter,through,102.).origin-enter.right*1.61
		position.y=Bridge.height(position.x,cell.y)
		check(Flow._player_limit(enter,through,position,INF)<INF,"missed pedestrian")

func _initialize():
	var flow:=Flow.new(Cars)
	for d in [0,2]:
		for outer in [false,true]:_drive(flow,d,outer)
	for lod in 3:
		Bridge._prepare(lod)
		_mesh(Bridge._frames[lod])
		for variant in [1,2]:_mesh(Bridge._span(variant,lod))
	check(narrowest>.549,"shoulder too narrow")
	check(body_gap>1.12,"vehicle clearance")
	print("Arterial body samples ",passes," minimum shoulder ",narrowest," mirror to barrier ",body_gap," issues ",errors)
	quit(int(errors>0))
