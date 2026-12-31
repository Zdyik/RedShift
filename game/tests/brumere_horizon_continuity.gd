extends SceneTree
## Run with --headless --path game -s res://tests/brumere_horizon_continuity.gd
## Check geometry from actual constructors before upload. No GPU readback.
const Districts=preload("res://worlds/brumere/districts.gd")
const Batch=preload("res://worlds/brumere/batch.gd")
var errors:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<12:printerr("FAIL ",label)

func _initialize()->void:
	var d:=Districts.new()
	terminals(d)
	streets(d)
	boundaries(d)
	d.free()
	print("BRUMERE CONTINUITY ",checks," checks, ",errors," failures")
	quit(int(errors>0))

func terminals(d:Districts)->void:
	var t:=d.terminal
	for city in 5:
		t.city=city
		t.roof=t.ROOFS[city]
		t.wall=t.FACADE[city]
		var reference:={}
		for level in 4:
			var b:=Batch.new(d.palette)
			b.collision=level==0
			t.b=b
			t.lod=level
			t._shed()
			t._hall()
			check((b.body!=null)==(level==0),"terminal collision tier")
			for key in ["pipe/leaded","box/leaded","box/roof_glass"]:
				var data:PackedFloat32Array=b.buffers.get(key,PackedFloat32Array())
				check(data.size()==20*(20 if key=="box/roof_glass" else 76),"station count "+key)
				if not level:reference[key]=data
				else:check(data==reference[key],"station pose or tint "+key+str(city))
			b.root.free()
		t.b=null
	print("STATIONS 5 cities x 4 tiers, 76 windows, 76 heads, 20 glazed bays each")

func streets(d:Districts)->void:
	var oriels:=0
	var dormers:=0
	for city in 5:
		for offset in 24:
			var key:=Vector2i(offset%8-4,2+int(offset/8.))
			var expected:=PackedFloat32Array()
			var casements:=PackedFloat32Array()
			for level in [1,2,3]:
				var b:=Batch.new(d.palette)
				b.collision=false
				d.streets.build(b,city,key,level)
				var fronts:PackedFloat32Array=b.buffers.get("box/facade",PackedFloat32Array())
				var glass:=PackedFloat32Array()
				var boxes:PackedFloat32Array=b.buffers.get("box",PackedFloat32Array())
				for i in range(0,boxes.size(),20):
					if is_equal_approx(boxes[i+5],1.25) and boxes[i+16]==7.:
						glass.append_array(boxes.slice(i,i+20))
				if level==1:
					expected=fronts
					casements=glass
					dormers+=int(glass.size()/20.)
					for i in range(0,fronts.size(),20):
						if int(round(fronts[i+15]*256.)) in range(40,48):oriels+=1
				else:
					check(fronts==expected,"street shell "+str([city,key,level]))
					check(glass==casements,"dormer pose "+str([city,key,level]))
				b.root.free()
	check(oriels>0 and dormers>0,"test addresses include both types")
	for physics in [true,false]:
		var drum:=Batch.new(d.palette)
		drum.collision=physics
		drum.part("cylinder",Vector3.ZERO,Vector3(14,11.5,14),Color.WHITE,"brass")
		drum.part("sphere",Vector3.ZERO,Vector3(6.2,8.,6.2),Color.WHITE,"brass")
		check(drum.buffers.has("pipe") and drum.buffers.has("sphere"),"domes and cisterns stay round")
		drum.root.free()
	print("STREETS 120 addresses x 3 visual tiers, ",oriels," projecting bays and ",dormers," dormers")

func boundaries(d:Districts)->void:
	var node:=Node3D.new()
	for spec in [Vector4i(0,280,650,1400),Vector4i(1,145,330,700),
			Vector4i(2,195,410,925),Vector4i(3,275,575,920),Vector4i(4,275,575,920)]:
		var key:=Vector4i(spec.x,0,0,0)
		check(d._tier(key,spec.z+1,spec.y,spec.z,spec.w)==2,"inbound")
		d.active[key]=node
		for prior in 4:
			node.set_meta("lod",prior)
			check(d._tier(key,spec.y-1,spec.y,spec.z,spec.w)==0,"enter gameplay")
			check(d._tier(key,spec.y+1,spec.y,spec.z,spec.w)==1,"exit gameplay")
			for ring in [1,2]:
				var boundary:int=spec[ring+1]
				var hold:=36 if ring==1 else 56
				check(d._tier(key,boundary+1,spec.y,spec.z,spec.w)==(ring if prior<=ring else ring+1),"hold")
				check(d._tier(key,boundary+hold+1,spec.y,spec.z,spec.w)==ring+1,"release")
		d.active.erase(key)
	node.free()
