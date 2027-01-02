extends SceneTree
## --headless --fixed-fps 60 --path game -s res://tests/brumere_threshold_check.gd
## Real hinged collisions in both directions, including a stalled closing
## leaf and a block rebuilt at a different floating origin.
const Threshold:=preload("res://worlds/brumere/threshold.gd")
const Batch:=preload("res://worlds/brumere/batch.gd")
var failures:=0
var checks:=0
var world

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",reason)

func run()->void:
	var palette:=Batch.make_palette()
	var player:=CharacterBody3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=PlayerTP.RADIUS
	capsule.height=PlayerTP.HEIGHT
	var shape:=CollisionShape3D.new()
	shape.shape=capsule
	shape.position.y=capsule.height*.5
	player.add_child(shape)
	palette.threshold_walker=player
	root.add_child(player)
	for large in [true,false]:
		var out:=Vector3.FORWARD if large else Vector3.RIGHT
		var along:=Vector3.UP.cross(out)
		var w:=5.4 if large else 2.03
		var h:=4.69 if large else 2.65
		var duration:=240 if large else 96
		var b:=Batch.new(palette)
		b.district_key=100 if large else 101
		var door=Threshold.install(b,Vector3.ZERO,out,w,h,large)
		b.solid(Vector3.DOWN*.1,Vector3(16.,.2,16.))
		var block:=b.finish()
		root.add_child(block)
		player.position=out*1.4+Vector3.UP*.02
		for j in 42:
			await physics_frame
			player.velocity=-out*3.+Vector3.DOWN
			player.move_and_slide()
		check(not door.opening_clear() and door.fraction==0.,"rests closed")
		check(player.position.dot(out)>.29,"solid to approaching player")
		door.toggle()
		player.position=out*1.46
		for j in duration:
			await physics_frame
			if j==duration/2:
				check(door.fraction>.28 and door.fraction<.82,"animated opening")
				for leaf in door.leaves:
					check((leaf.transform*leaf.get_child(0).position).z<-.27,"inward travel")
		check(door.fraction==1. and door.opening_clear(),"opens fully")
		for j in 90:
			await physics_frame
			player.velocity=Vector3.DOWN-out*3.
			player.move_and_slide()
		check(player.position.dot(out)<-2.7,"pass through")
		player.position=Vector3.ZERO
		door.toggle()
		for j in duration+64:await physics_frame
		check(door.target and door.opening_clear(),"reopens for occupant")
		var shift:=along*512.
		var key:=b.district_key
		block.free()
		b=Batch.new(palette)
		b.district_key=key
		door=Threshold.install(b,Vector3.ZERO,out,w,h,large)
		b.solid(Vector3.DOWN*.1,Vector3(16.,.2,16.))
		block=b.finish()
		block.position=shift
		root.add_child(block)
		player.position=shift-out*2.32
		await physics_frame
		check(door.opening_clear(),"restores state on district rebuild")
		for j in 80:
			await physics_frame
			player.velocity=Vector3.DOWN+out*3.
			player.move_and_slide()
		check((player.position-shift).dot(out)>1.2,"pass back through")
		door.toggle()
		for j in duration:await physics_frame
		check(door.fraction==0. and not door.target,"seats at stop")
		player.position=shift-out*.41+along*w*.27
		door.toggle()
		for j in duration:await physics_frame
		check(door.blocked and door.fraction<.3,"swing pauses for an interior occupant")
		player.position=shift-out*3.33
		for j in duration:await physics_frame
		check(not door.blocked and door.opening_clear(),"resumes after obstacle clears")
		block.free()
	player.free()
	if "world" in OS.get_cmdline_user_args():await check_world()
	print("BRUMERE THRESHOLDS ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func key(k:Key)->void:
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	world._input(ev)

# Optional end-to-end pass via -- world. Keep gameplay audio enabled under
# the Dummy driver to check real clips and pitch without changing the mixer.
func check_world()->void:
	world=load("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless=false
	root.add_child(world)
	for i in 900:
		if not world.arriving:break
		await process_frame
	for j in 20:await physics_frame
	check(not world.arriving,"arrival")
	var checked:={}
	for door in get_nodes_in_group(Threshold.GROUP):
		var use:String="minster" if door.cathedral else door.get_meta("use","")
		if checked.has(use) or absf(door.global_position.x)>63. or door.global_position.z<40.:continue
		checked[use]=true
		var out:Vector3=door.global_basis.z
		var inside:Vector3=door.global_position-out*2.
		var cover:float=world.sky.canopy_height(Vector2(inside.x,inside.z)+world.offset)
		check(cover>inside.y+2.,"weather cover "+use)
		check(not door._receivers.is_empty(),"aperture receiver "+use)
		if use!="shop":
			var room:Node=door.get_parent()
			if door.cathedral:room=room.get_node("Sanctuary")
			var wax:MultiMeshInstance3D=room.get_node("Beeswax")
			var fire:MultiMeshInstance3D=room.get_node("Flames")
			var bodies:=wax.multimesh.instance_count
			var lights:=fire.multimesh.instance_count
			print(use," candles ",bodies," lit ",lights)
			check(lights>250 and bodies>lights if door.cathedral else lights==5 and bodies==5,"wick count "+use)
			check(wax.layers==fire.layers and wax.layers!=1,"separate interior lights "+use)
		world.walker.position=door.global_position+out*1.57+Vector3.UP*.05
		world.walker.velocity=Vector3.ZERO
		var yaw:=rad_to_deg(atan2(out.x,out.z))
		world.walker.face(yaw)
		for i in 12:await physics_frame
		print(use," at ",door.global_position, " yaw ",yaw, " hint ",world.overlay.door_hint)
		check(Threshold.nearby(world.walker)==door,"picked "+use)
		check(world.overlay.door_hint.contains("Open"),"hint "+use)
		world.walker.face(yaw+180.)
		key(KEY_E)
		check(not door.target,"off-camera")
		world.walker.face(yaw)
		key(KEY_M)
		key(KEY_E)
		check(not door.target,"map suppresses action")
		key(KEY_M)
		key(KEY_E)
		check(door.target,"E target "+use)
		for i in 38:await physics_frame
		check(door._groan and door._groan.stream!=null and door._groan.bus==Sfx.FX,"positional FX "+use)
		if door._groan:
			print(" FX ",door._groan.stream.resource_path," pitch ",door._groan.pitch_scale," length ",door._groan.stream.get_length())
		for i in 202:await physics_frame
		check(door.opening_clear(),"opened "+use)
		check(door._skylight.visible and door._spill.visible,"transmitted sky and warm light "+use)
		check(door._skylight.light_energy>0. and door._spill.light_energy>0.,"flux "+use)
		for floor_mesh in door._receivers:
			var ends:Vector4=floor_mesh.get_instance_shader_parameter("leaf_edges")
			check(ends.x>.88 and ends.z>.88,"fully open floor "+use)
		check(world.overlay.door_hint.contains("Close"),"close cue "+use)
		key(KEY_E)
		for i in 240:await physics_frame
		check(not door.opening_clear(),"closed "+use)
		check(not door._skylight.visible and not door._spill.visible,"no borrowed light "+use)
		for floor_mesh in door._receivers:
			check(floor_mesh.get_instance_shader_parameter("leaf_edges")==Vector4.ZERO,"closed floor "+use)
	check(checked.size()>=3,"all three entry kinds")
	world.queue_free()
	await process_frame
	# The dummy mixer drains the street and wind loops in real time.
	# Four accelerated scene frames can end before its first mix.
	for i in 8:
		OS.delay_msec(18)
		await process_frame
	print("Key/FX ",checked," failures ",failures)
