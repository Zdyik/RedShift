extends SceneTree
## Headless checks on the actual mesh payload, after colour quantization.
## Godot --headless --path game -s res://tests/station_air_anchors.gd
const Power=preload("res://scripts/vesper/street_power.gd")
const Quarters=preload("res://scripts/relay_quarters.gd")
const Garden=preload("res://scripts/relay_garden.gd")
const Arcade=preload("res://scripts/relay_promenade.gd")
var failures:=0

func check(ok:bool,why:String):
	if ok:return
	if failures<10:printerr(why)
	failures+=1

func check_span(tier:int,variant:int):
	var mesh:=Power._alley_kit(tier,variant)
	var data:=mesh.surface_get_arrays(0)
	var tags:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var groups:={}
	for i in tags.size():
		var tag:=roundi(tags[i].a*255.)
		if not groups.has(tag):groups[tag]=[]
		groups[tag].append(pos[i])
	var lines:=2+int(tier>0)+int(tier>=2)
	check(groups.size()==1+lines*19+(5 if variant==0 else 0),"Missing ring, bracket or pendant marker")
	for j in lines:
		for k in 19:
			check(groups.get(1+j*20+k,[]).size()==6,"Split wire ring")
	if variant!=0:return
	var a:=Vector3(0.,7.92,-4.66)
	var b:=Vector3(2.4,7.92,4.66)
	for i in range(1,6):
		var hook:=Power._point(a,b,Power._alley_sag(tier,variant),.112,i/6.)
		# Average the independent samples, not the duplicated UV seam.
		var ring:Array=groups.get(1+i*3,[])
		if ring.size()!=6:continue
		var centre:=Vector3.ZERO
		for k in 5:centre+=ring[k]/5.
		check(centre.distance_to(hook)<.00001,"Suspension point differs from the matching cable ring")
		var pendant:Array=groups.get(100+i,[])
		check(pendant.size()>100,"Missing lens or hardware")
		for point:Vector3 in pendant:
			check(point.distance_to(hook)<.36,"A lantern vertex uses its neighbour's pivot")

func check_batch():
	var batch:=Power.Batch.new({"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}})
	Power.alley(batch,{0:[Transform3D.IDENTITY]},0)
	var item:MultiMeshInstance3D=batch.root.get_child(0)
	check(item.multimesh.use_custom_data,"Lost catenary data in alley batch")
	# The headless dummy rendering server discards every instance buffer.
	# The GPU run additionally checks the resulting custom-data stride.
	if DisplayServer.get_name()!="headless" || not item.multimesh.buffer.is_empty():
		var curve:=item.multimesh.get_instance_custom_data(0)
		check(is_equal_approx(curve.r,Power._alley_sag(Power.MAIN[0],0)),"Incorrect catenary parameter")
	batch.root.free()

func check_banner():
	var host:=Node3D.new()
	Quarters._banners(host,3,[Transform3D.IDENTITY])
	var grid:=host.get_node("StreetDetailGrid")
	var batch:Array=grid._pages.values()[0].batches[0]
	var item:MultiMeshInstance3D=batch[0].call(host,batch[1],batch[2])
	var pos:PackedVector3Array=item.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON && item.extra_cull_margin>=.17,"Missing dynamic cloth shadow bounds")
	var rows:={}
	for p in pos:rows[roundi(p.y*1000.)]=true
	check(rows.size()==11 && rows.has(2780) && rows.has(4720),"Banner is not aligned to both fixing bars")
	host.free()

func check_turf():
	var mesh:=Garden.tuft(32,.164,.89,.264,1)
	var data:=mesh.surface_get_arrays(0)
	var flex:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var roots:=0
	var free:=0
	for w in flex:
		if is_zero_approx(w.y):roots+=1
		if w.y>.7:free+=1
	check(roots>0 && free>0,"Turf needs fixed roots and flexible tips")

func check_garland():
	var mesh:=Arcade.festoon(3)
	var data:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var binds:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var parts:={}
	for k in binds.size():
		var i:=roundi(binds[k].x)
		var part:=roundi(binds[k].y)
		parts[Vector2i(i,part)]=true
		if part<0:continue
		var t:=(i-12)/12.
		var pivot:=Vector3(0.,6.53+t*t*1.83,8.48*t)
		if part==0:
			check(pos[k].distance_to(pivot)<.025,"Steel cable assigned to wrong joint")
		else:
			check(absf(pos[k].z-pivot.z)<.31,"Pendant assigned to wrong joint")
	for i in 25:
		check(parts.has(Vector2i(i,0)),"Missing lantern cable joint")
		if i==0 || i==24:continue
		var large:=(i-2)%4==0
		check(parts.has(Vector2i(i,2 if large else 1)),"Missing lamp")
		check(parts.has(Vector2i(i,3))==large,"Missing tassel")

func _initialize():
	for path in ["relay_leaf","relay_waterplants","relay_banner","relay_exchange_lantern","vesper/rain_arbor","vesper/rain_bed","vesper/sky_garden","vesper/bridge_roses","vesper/pole_gear"]:
		var shader:Shader=load("res://shaders/%s.gdshader"%path)
		check(shader!=null && not shader.get_shader_uniform_list().is_empty(),"Missing shader or failed compilation: "+path)
	for tier in 4:
		for variant in 4:check_span(tier,variant)
	check_batch()
	check_banner()
	check_garland()
	check_turf()
	print("16 span kits, 20 alley lamps, 23 deck lamps, textile and turf anchors. Failures: ",failures)
	quit(int(failures>0))
