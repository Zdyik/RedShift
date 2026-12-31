extends SceneTree
## Run headless. Exercise the same elapsed-time and world-space source code
## without reading a GPU texture or manually drawing any splash.
const Water = preload("res://scripts/water_entry.gd")
const DT := 1./60.
var failed := 0

class Probe extends "res://scripts/water_field.gd":
	var hits: Array[Vector4] = []
	var returns:=0
	func impact(at: Vector2, radius: float, height: float, returning:=false) -> void:
		if returning: returns+=1
		hits.append(Vector4(at.x,at.y,radius,height))

func check(ok: bool, note: String) -> void:
	if ok: print("PASS ",note)
	else:
		failed += 1
		printerr("FAIL ",note)

func _initialize() -> void:
	var water := Water.new()
	var field := Probe.new()
	var shader:=preload("res://shaders/water_entry.gdshader")
	check(not shader.get_shader_uniform_list().is_empty(),"Entry and return shader compiles")
	var surface:=water._mesh(12,3,4).surface_get_arrays(0)
	var layers:={}
	var valid:=true
	for point:Vector3 in surface[Mesh.ARRAY_VERTEX]:
		if point.z<5.: continue
		layers[int(point.z)]=true
		valid=valid and point.is_finite() and point.y>=0. and point.y<=1.
	for j in 3:
		for k in 11: valid=valid and layers.has(5+12*j+k)==(k!=3)
	check(valid and layers.size()==30,"Three distinct crowns, columns, tips and seven satellites per return")
	water.setup(field,.065)
	var p := Vector2(4.,11.)
	var flow := Vector2(.32,.19)
	var shift := Vector2(512.,0.)
	water.advance(DT,p,Vector2.ZERO,-.2,-8.,false,false,flow)
	water.advance(DT,p,Vector2.ZERO,-.024,-8.,true,false,flow)
	check(water._events.is_empty() and field.hits.is_empty(),"Ignore audible shoreline contact above the mean water level")
	water.advance(DT,p,Vector2.ZERO,.1,0.,true,false,flow)
	check(field.hits.size()==1 and field.hits[0].w<-.05,"One vertical entry after floor collision zeroes velocity")
	var first := water._events[0]
	var lift := first.lift
	for i in 90:
		water.advance(DT,p,shift,.84,0.,true,false,flow)
	check(field.hits.size()==4,"Three delayed returns. No new footfalls at rest")
	check(field.returns==3,"Only the three returning clumps request a secondary ring")
	var t := 2.*lift*.78/Water.GRAVITY
	var expected := p+first.forward.rotated(-1.14+first.seed*.67-.33)*(first.width+.52*lift*t)+(flow+first.forward*first.carry)*t
	check(expected.distance_to(Vector2(field.hits[1].x,field.hits[1].y))<.001,"Return follows the current in atlas space across rebase")
	check(water._events.is_empty() and not water.visible,"Foam expires at rest")
	water.reset()
	field.hits.clear()
	field.returns=0
	water._strike(p,Vector2.RIGHT,1.1,.1,6.,false)
	water._events[0].bed=Vector3(-.9,.0,.001)
	water._advance_spray(.93,shift)
	check(field.hits.size()==1 and field.returns==0 and water._events[0].landed==3,"Dry returns advance their clocks without injecting waves into the shore")
	water.reset()
	water.advance(DT,p,shift,.85,0.,true,false,flow)
	field.hits.clear()
	flow = Vector2(1.2,.19)
	water.advance(DT,p,shift,.85,0.,true,false,flow)
	check(field.hits.size()==3 and field.hits[0].x<p.x and field.hits[1].x>p.x and water._events.is_empty(),"Stationary obstruction in a fast stream sheds downstream waves without footfalls")
	field.hits.clear()
	for i in 100:
		p.x+=.1
		water.advance(DT,p,shift,-2.,0.,false,false,flow)
	check(field.hits.is_empty(),"No emission on dry bridge")
	water.advance(DT,p+Vector2(10.,0.),shift,.5,0.,true,false,flow)
	check(water._events.is_empty(),"Teleport suppressed")
	water.reset()
	for i in 45:
		p.x+=DT*1.9
		water.advance(DT,p,shift,.12,0.,true,false,Vector2.ZERO)
	check(water._events.size()==1 and water._events[0].lift<lift*.48,"Walking kicks lower spray than a falling entry")
	water.reset()
	for i in 180:
		p.x+=DT*16.
		water.advance(DT,p,shift,.28,0.,true,true,flow)
	check(water._events.size()<=Water.CAP and water._events.size()>=12,"Bounded galloping spray")
	check(water._events[0].lateral*water._events[1].lateral<0.,"Alternating hoof sources")
	water.reset()
	check(not water.visible and water._events.is_empty(),"Map transfer clears all particles")
	water.free()
	field.release()
	quit(1 if failed else 0)
