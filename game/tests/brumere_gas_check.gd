extends SceneTree
## Walk the actual hanging, wall and standing fixtures through a pressure loss.
const Batch:=preload("res://worlds/brumere/batch.gd")
const Gas:=preload("res://worlds/brumere/gas_pool.gd")
const Streets:=preload("res://worlds/brumere/streets.gd")
var failures:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if failures<10:printerr("FAIL ",label)
	failures+=1

func run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var eye:=Camera3D.new()
	world.add_child(eye)
	var library:=Batch.make_palette()
	var streets:=Streets.new()
	var gas:=Gas.new()
	var high_lines:={}
	for high in [true,false]:
		library["gas_shadows"]=high
		var b:=Batch.new(library)
		b.district_key=hash(Vector4i(1,2,-1,2))
		b.shift=Vector3(-80.,0.,-80.)
		streets.build(b,2,Vector2i(-1,2),0)
		world.add_child(b.root)
		eye.position=b.shift
		gas.advance(world,eye,library.chimney,.24)
		var values:={}
		for key:String in b.buffers:
			if not key.ends_with("/chimney"): continue
			var data:PackedFloat32Array=b.buffers[key]
			for k in range(19,data.size(),20):
				if data[k]<0.:values[-1-roundi(data[k])]=true
		var posts:=0
		for fixture:Gas.Burner in gas.active:
			check(values.has(fixture.line),"glass on wrong supply")
			if fixture.position.y>4.9:
				posts+=1
				check((fixture.shade!=null)==high,"post shadow budget")
				if high:high_lines[fixture.position]=fixture.line
				else:check(high_lines.get(fixture.position)==fixture.line,"quality shifted pressure")
			if fixture.shade:check(fixture.shade.shadow_enabled and high,"leaking shadow")
		check(posts>=8 and values.size()>10,"lost street fixtures")
		var min_gain:=1.
		var max_gain:=1.
		for j in 400:
			gas.advance(world,eye,library.chimney,1./30.)
			for fixture in gas.active:
				var gain:=fixture.light_energy/fixture.nominal
				check(absf(1.+gas.supply[fixture.line]-gain)<.0001,"glass and light disagree")
				if fixture.shade:
					check(absf(fixture.shade.light_energy/fixture.down-gain)<.0001,"shade is out of phase")
				min_gain=minf(min_gain,gain)
				max_gain=maxf(max_gain,gain)
		print("Shadow tier ",high,", fixtures ",gas.active.size(),", pressure range ",min_gain," to ",max_gain)
		check(min_gain>=.205 and min_gain<.48 and max_gain>1.103 and max_gain<=1.181,"unexpected pulse")
		var prior:=gas.supply.duplicate()
		eye.position.x+=1024.
		b.root.position.x+=1024.
		gas.advance(world,eye,library.chimney,0.)
		check(prior==gas.supply and gas.active.size()>=posts,"origin shift restarted clock")
		eye.position.y+=500.
		gas.advance(world,eye,library.chimney,.2)
		check(gas.active.is_empty(),"distant fixtures still ticking")
		eye.position.y-=500.
		gas.advance(world,eye,library.chimney,.2)
		b.root.free()
		gas.advance(world,eye,library.chimney,.016)
		gas.advance(world,eye,library.chimney,.25)
		check(gas.active.is_empty(),"released fixture retained")
	world.free()
	print("BRUMERE GAS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
