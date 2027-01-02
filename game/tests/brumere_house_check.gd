extends SceneTree
## --headless --path game -s res://tests/brumere_house_check.gd
## Cross-check the register against the four-lot survey and walk through
## a selection of the doors with the same capsule as the player.
const Streets:=preload("res://worlds/brumere/streets.gd")
const Batch:=preload("res://worlds/brumere/batch.gd")
const Atlas:=preload("res://worlds/brumere/atlas.gd")
const Doors:=preload("res://worlds/brumere/threshold.gd")
const Register:=preload("res://worlds/brumere/street_register.gd")
const Y:=Vector3.UP
var errors:=0
var checks:=0
var visited:=0
var context:String

func _initialize()->void:
	run.call_deferred()

func expect(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<16:printerr("FAIL ",context," ",label)

func run()->void:
	var street:=Streets.new()
	var palette:=Batch.make_palette()
	street.atlas=Atlas.new()
	var survey:=street.register
	var every:="all" in OS.get_cmdline_user_args()
	for city in 5:
		survey.survey(city,street.atlas)
		var planned:Dictionary=survey.addresses[city]
		var houses:=0
		var public:=0
		var private:=0
		var samples:Array[Vector2i]=[Vector2i(1,1),Vector2i(-1,1)]
		for x in range(-23,24):
			for z in range(-23,24):
				var cell:=Vector2i(x,z)
				if x==0 and z in [0,1,2] or not street.atlas.occupied(cell,city):continue
				var key:=hash(Vector3i(x,city+361,z))
				var rows:=Register.rows(cell,key,Register.style_at(city,cell,key))
				if rows.x==2:houses+=2
				if rows.y==2:houses+=2
				if not planned.has(cell):continue
				context=str([city,cell])
				var address:Vector2i=planned[cell]
				expect(rows[address.x>>1]==2 and cell.y!=0,"warehouse or railway")
				if address.y==Register.SHOP:public+=1
				if address.y==Register.HOME:private+=1
				if samples.size()<6 and absi(x)<8 and cell not in samples and (hash(cell)&7)==1:
					samples.append(cell)
		expect(public+private==roundi(houses*.1),"share of houses")
		expect(public+private==planned.size(),"addresses outside city")
		expect(houses==survey.totals[city],"census")
		print(Atlas.NAMES[city],": ",houses," houses, ",public," shops, ",private," homes")
		if every:samples.assign(planned.keys())
		for cell in samples:
			context=str([city,cell])
			var b:=Batch.new(palette)
			b.district_key=hash(Vector3i(cell.x,city,cell.y))
			street.build(b,city,cell,0)
			var block:=b.finish()
			root.add_child(block)
			await physics_frame
			await physics_frame
			var door:=block.get_node_or_null("StreetDoors") as Doors
			expect(door!=null and b.open_facade!=null,"missing opening")
			if door:
				await inspect(b,door)
				visited+=1
			block.free()
	print("BRUMERE HOUSES ",visited," real entrances, ",checks," checks, ",errors," failures")
	quit(int(errors>0))

func inspect(b:Batch,door:Doors)->void:
	var t:=door.transform
	var f:=t.basis.z
	var c:=t.origin
	var box:AABB=b.root.get_meta("room_cover")[0]
	expect(box.has_point(c+Y-f*7.) and not box.has_point(c+Y+f),"shelter")
	expect(b.root.has_node("InstrumentRoom" if door.get_meta("use")=="shop" else "DrawingRoom"),"furniture")
	# The actual front face is split into returns and a lintel. Check
	# triangle coverage along the sightline, independently of physics.
	var data:PackedFloat32Array=b.buffers["box/facade"]
	var i:=b.facade_offset
	var at:=Vector3(data[i+3],data[i+7],data[i+11])
	var size:=Vector3(data[i],data[i+5],data[i+10])
	var tri:=b.open_facade.generate_triangle_mesh()
	var eye:=(c+Y*1.58-at)/size
	var step:=f*1.25/size
	expect(tri.intersect_segment(eye+step,eye-step).is_empty(),"opaque facade across doorway")
	var side:=eye+t.basis.x*1.21/size
	expect(not tri.intersect_segment(side+step,side-step).is_empty(),"missing jamb")
	var space:=b.root.get_world_3d().direct_space_state
	var start:=c+Y*(PlayerTP.HEIGHT*.5+.05)+f*1.16
	var end:=start-f*3.48
	expect(not clear(space,start,end),"closed door passable")
	door.fraction=1.
	await physics_frame
	await physics_frame
	expect(clear(space,start,end) and clear(space,end,start),"door obstructed")
	var rear:=c-f*7.24+Y
	var ray:=PhysicsRayQueryParameters3D.create(rear,rear-f*2.,1)
	expect(not space.intersect_ray(ray).is_empty(),"room has no back")
	door.fraction=0.
	await physics_frame
	await physics_frame
	expect(not clear(space,end,start),"reclosed door passable")

func clear(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->bool:
	var capsule:=CapsuleShape3D.new()
	capsule.radius=PlayerTP.RADIUS
	capsule.height=PlayerTP.HEIGHT
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.collision_mask=1
	query.margin=.012
	query.transform.origin=a
	if not space.intersect_shape(query,1).is_empty():return false
	query.motion=b-a
	var motion:=space.cast_motion(query)
	return motion.size()>0 and motion[0]>.999
