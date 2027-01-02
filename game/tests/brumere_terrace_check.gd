extends SceneTree
## --headless --path game -s res://tests/brumere_terrace_check.gd
## Use the actual street generator, uploaded instance layout and solid bodies.
const Streets:=preload("res://worlds/brumere/streets.gd")
const Batch:=preload("res://worlds/brumere/batch.gd")
const Arch:=preload("res://worlds/brumere/coach_arch.gd")
const Atlas:=preload("res://worlds/brumere/atlas.gd")
const Y:=Vector3.UP
const EPS:=.005
var checks:=0
var errors:=0
var rows:=0
var wings:=0
var context:String

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<=16:printerr("FAIL ",context," ",label)

func run()->void:
	var street:=Streets.new()
	var palette:=Batch.make_palette()
	for city in 5:
		var before:=Vector2i(rows,wings)
		var cells:=[Vector2i(1,1),Vector2i(-1,1),Vector2i(1,2),Vector2i(-1,2),Vector2i(3,0)]
		cells.append_array(coach_sites(street,palette,city))
		for cell:Vector2i in cells:
			var shell:=PackedFloat32Array()
			var arches:Array=[]
			for level in 4:
				context=str([city,cell,level])
				var b:=Batch.new(palette)
				b.collision=level==0
				street.build(b,city,cell,level)
				var fronts:PackedFloat32Array=b.buffers.get("box/facade",PackedFloat32Array())
				var spans:=portals(b,level)
				if cell.y==0:check(spans.is_empty(),"arch in rail clearance")
				if cell.length()<2.5:check(spans.is_empty(),"blocked daylight on the square")
				if level==0:
					shell=fronts
					arches=spans
					check(b.body!=null,"missing block collision")
					root.add_child(b.root)
					await physics_frame
					await physics_frame
					inspect(b,fronts,spans)
					if absi(cell.x)==1 and cell.y==1:inspect_square(b,fronts)
				else:
					check(fronts==shell,"roof or wall changed across tiers")
					check(spans.size()==arches.size(),"arch count changed")
					for j in mini(spans.size(),arches.size()):
						check(spans[j].is_equal_approx(arches[j]),"arch moved")
				b.root.free()
		check(rows>before.x and wings>before.y,"city needs both terrace types")
	print("BRUMERE LANES 5 cities x 7 blocks x 4 tiers, ",rows," shared roofs, ",wings," wings, ",checks," checks, ",errors," failures")
	if "survey" in OS.get_cmdline_user_args():survey(street,palette)
	quit(int(errors>0))

# Keep checking the two heritage passage types at their actual addresses
# without requiring any buildings around the exchange to share a roof.
func coach_sites(street:Streets,palette:Dictionary,city:int)->Array:
	var sites:={}
	for x in range(-14,15):
		for z in range(-14,15):
			var key:=hash(Vector3i(x,city+361,z))
			var coach:=(key>>16)%64
			if coach>=7 or (sites.has(false) and coach!=0):continue
			var cell:=Vector2i(x,z)
			if cell.length()<3. or cell.length()>14. or z==0:continue
			var b:=Batch.new(palette)
			b.collision=false
			street.build(b,city,cell,3)
			for t in portals(b,3):sites[t.basis.z.length()>18.]=cell
			b.root.free()
			if sites.size()==2:return sites.values()
	return sites.values()

func inspect_square(b:Batch,data:PackedFloat32Array)->void:
	var houses:Array[AABB]=[]
	var shop_count:=0
	var space:=b.root.get_world_3d().direct_space_state
	for i in range(0,data.size(),20):
		var mask:=roundi(data[i+19])
		var code:=roundi(data[i+15]*256.)
		if mask==Batch.STOREFRONT:shop_count+=1
		if code>=128 or code&8:continue
		var size:=Vector3(data[i],data[i+5],data[i+10])
		# Roof lanterns also use the facade material but start at eave height.
		var base:=position(data,i)-size*.5
		if absf(base.y)<EPS:houses.append(AABB(base,size))
	check(houses.size()==4 and shop_count>=2,"independent plots and recessed shop floors")
	if houses.size()!=4:return
	for i in 4:
		var row:=i<2
		var left:=houses[i*2 if row else i-2]
		var right:=houses[i*2+1 if row else i]
		var along:=Vector3.RIGHT if row else Vector3.BACK
		var f:=(Vector3.BACK if row else Vector3.RIGHT)*(-1. if i%2==0 else 1.)
		var gap:=along.dot(right.position-left.end)
		check(gap>3.59 and gap<5.34,"lane clear span "+str(gap))
		var line:=along*along.dot((right.position+left.end)*.5)
		var entrance:=Transform3D(Basis(Y.cross(f),Y,f),line+f*29.)
		check(can_walk(space,entrance),"blocked lane at "+str(entrance.origin))
		var start:=line+f*24.+Y
		var up:=PhysicsRayQueryParameters3D.create(start,start+Y*48.,1)
		check(space.intersect_ray(up).is_empty(),"roof over open lane")

# Optional whole-map audit of the actual distant batches. Match the city
# streaming limits, excluding the terminal and the cathedral precinct.
func survey(street:Streets,palette:Dictionary)->void:
	var atlas:=Atlas.new()
	var count:=0
	var totals:=Vector3i.ZERO
	for city in 5:
		var stats:=Vector3i.ZERO
		for x in range(-23,24):
			for z in range(-23,24):
				if x==0 and z in [0,1,2]:continue
				var cell:=Vector2i(x,z)
				if not atlas.occupied(cell,city):continue
				count+=1
				context=str([city,cell])
				var b:=Batch.new(palette)
				b.collision=false
				street.build(b,city,cell,3)
				var spans:=portals(b,3)
				var data:PackedFloat32Array=b.buffers["box/facade"]
				var rooms:=0
				var walls:=0
				var upper:=0
				var shops:=0
				for i in range(19,data.size(),20):
					var mask:=roundi(data[i])
					if mask&Batch.VAULT:rooms+=1
					elif mask==Batch.OVERHANG:upper+=1
					elif mask==Batch.STOREFRONT:shops+=1
					elif mask&15:walls+=1
				check(upper==shops,"missing inset shop or upper wall")
				var long_count:=0
				for t in spans:
					var width:=t.basis.x.length()
					check(width>=3.48 and width<=7.01,"passage width")
					if t.basis.z.length()>18.:long_count+=1
				check(spans.size()<=1 and ((z!=0 and cell.length()>2.5) or spans.is_empty()),"multiple links, square or rail intrusion")
				check(walls==long_count*2 and rooms==spans.size(),"unpaired upper walls")
				if rooms:stats+=Vector3i(1,long_count,rooms-long_count)
				b.root.free()
		print(Atlas.NAMES[city]," joined blocks / shared roofs / wings ",stats)
		totals+=stats
	print("TERRACE SURVEY ",count," street blocks, totals ",totals,", ",checks," checks including near tests, ",errors," failures")

func position(a:PackedFloat32Array,i:int)->Vector3:
	return Vector3(a[i+3],a[i+7],a[i+11])

# Normalize the two castings to physical width and depth before comparing LODs.
func portals(b:Batch,level:int)->Array[Transform3D]:
	var out:Array[Transform3D]=[]
	for long_cast in [false,true]:
		var key:="coach_arch_%d%s/coped"%[level,"_long" if long_cast else ""]
		var data:PackedFloat32Array=b.buffers.get(key,PackedFloat32Array())
		for i in range(0,data.size(),20):
			var u:=Vector3(data[i],0,data[i+8])*(2.*Arch.R)
			var v:=Vector3(data[i+2],0,data[i+10])*(25.5 if long_cast else Arch.RUN)
			out.append(Transform3D(Basis(u,Y,v),position(data,i)))
	out.sort_custom(func(a:Transform3D,c:Transform3D):return a.origin<c.origin)
	return out

func inspect(b:Batch,data:PackedFloat32Array,spans:Array[Transform3D])->void:
	var houses:Array[AABB]=[]
	var rooms:Array[AABB]=[]
	var roofs:Array[AABB]=[]
	for i in range(0,data.size(),20):
		var code:=roundi(data[i+15]*256.)
		var size:=Vector3(data[i],data[i+5],data[i+10])
		var box:=AABB(position(data,i)-size*.5,size)
		if code in [128,144]:roofs.append(box)
		elif code<128 and (roundi(data[i+19])&Batch.VAULT):rooms.append(box)
		elif code<128 and not (code&8):houses.append(box)
	check(rooms.size()==spans.size(),"upper room count differs from arch count")
	var space:=b.root.get_world_3d().direct_space_state
	for t:Transform3D in spans:
		var centre:=t.origin-t.basis.z*.5
		var footprint:=t.basis.x.abs()+t.basis.z.abs()
		var message:=str(t.origin)
		check(can_walk(space,t),"blocked sidewalk to courtyard "+message)
		var ray:=PhysicsRayQueryParameters3D.create(centre+Y,centre+Y*45.,1)
		var hit:=space.intersect_ray(ray)
		check(hit.get("collider")==b.body and absf(hit.position.y-5.2)<EPS,"missing solid vault "+message)
		var room:=AABB()
		for box in rooms:
			var expected:=AABB(centre-footprint*.5+Y*4.,footprint+Y*box.size.y)
			if box.is_equal_approx(expected):room=box
		check(room.size.y>=8.,"missing room over arch "+message)
		if t.basis.z.length()>18.:
			rows+=1
			check(shared_roof(t,room,houses,roofs),"misaligned party walls or roof "+message)
		else:wings+=1

func shared_roof(t:Transform3D,room:AABB,houses:Array[AABB],roofs:Array[AABB])->bool:
	var side:=t.basis.x.normalized().abs()
	var face:=t.basis.z.normalized().abs()
	var left:=AABB()
	var right:=AABB()
	for house in houses:
		if absf(house.end.y-room.end.y)>EPS:continue
		if absf(face.dot(house.position-room.position))>EPS or absf(face.dot(house.end-room.end))>EPS:continue
		if absf(side.dot(house.end-room.position))<EPS:left=house
		if absf(side.dot(house.position-room.end))<EPS:right=house
	if not left.has_volume() or not right.has_volume():return false
	var both:=left.merge(right)
	var eave:=Vector3(.22,0,.22)
	for roof in roofs:
		var corner:=both.position+Y*both.size.y-eave
		if corner.distance_to(roof.position)<EPS and (both.end+eave).distance_to(roof.end-Y*roof.size.y)<EPS:return true
	return false

# Try several straight lines past the kerb lamps. Sweep the whole route
# because sampling at the entrance alone misses the piers at the rear.
func can_walk(space:PhysicsDirectSpaceState3D,t:Transform3D)->bool:
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.72
	capsule.radius=.285
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.collision_mask=1
	query.margin=.012
	var f:=t.basis.z.normalized()
	for offset:float in [0.,-.8,.8,-1.42,1.42]:
		var end:=t.origin-f*t.origin.dot(f)+t.basis.x.normalized()*offset+Y
		var start:=end+f*33.42
		query.transform=Transform3D(Basis.IDENTITY,start)
		query.motion=Vector3.ZERO
		if not space.intersect_shape(query,1).is_empty():continue
		query.motion=end-start
		var travel:=space.cast_motion(query)
		if travel.size()>0 and travel[0]>=.999:return true
	return false
