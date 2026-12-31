extends SceneTree
## --headless --path game -s res://tests/local_air_city.gd
## Exercise the live anchors and pooled lights without building both cities.
const Air = preload("res://scripts/local_air.gd")
const Weather = preload("res://scripts/vesper/weather.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
var faults:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool, message:String)->void:
	if ok:return
	faults+=1
	printerr("FAIL ",message)

func pockets(count:int,region:float)->void:
	var all:=get_nodes_in_group(Air.GROUP)
	check(all.size()==count,"expected %d local media, got %d"%[count,all.size()])
	for volume:FogVolume in all:
		var material:=volume.material as ShaderMaterial
		check(volume.shape==RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID and material.shader==Air.MIST,"shaped local air")
		check(material.get_shader_parameter(&"region")==region,"wind profile")
		check(volume.size[volume.size.min_axis_index()]>0. and material.get_shader_parameter(&"concentration")>0.,"positive air volume")

func station()->void:
	var host:=Node3D.new()
	root.add_child(host)
	var garden=load("res://scripts/relay_garden.gd").new()
	garden.root=host
	garden._rill_air()
	pockets(11,2.)
	var street=load("res://scripts/relay_street.gd").new()
	street.host=host
	street._rain_air()
	var lamps := RingCity.StreetLights.new()
	host.add_child(lamps)
	street._market_lights(lamps)
	var eye := RingCity.Tf(0.,RingCity.TF,380.).origin
	lamps.view(eye,2,2)
	pockets(19,2.)
	check(lamps.active.size()==5,"two lantern keys and three road lights")
	var spots: Array[SpotLight3D] = []
	for lamp: SpotLight3D in lamps.active.values():
		if lamp.light_volumetric_fog_energy > 1.: spots.append(lamp)
	check(spots.size()==2 and spots[0].shadow_enabled!=spots[1].shadow_enabled,"one market key casts a shadow")
	check(host.get_node("MarketLights").cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"market cords cast shadows")
	for lamp:SpotLight3D in spots:
		check(lamp.basis.z.y>.9 and lamp.light_volumetric_fog_energy>1.,"lantern shines downward")
	lamps.view(eye,2,1)
	for lamp: SpotLight3D in lamps.active.values():
		check(not lamp.shadow_enabled,"medium lantern shadow budget")
	lamps.view(eye,-1,2)
	check(lamps.active.is_empty() and lamps.spare.size()==5,"leaving the market returns all lamps")
	for side:float in [-1.,1.]:
		var fore := side<0.
		var mount := Vector3(35. if fore else 123.,Station.HALL_Y1-4.,355. if fore else 475.)-Station.PAD3
		var aim := Vector3(-5.,5.,-16.) if fore else Vector3(5.,5.,14.)
		var beam := Transform3D(Basis.looking_at(aim-mount),mount)
		Station._pad_air(host,beam,side)
		var volume:=host.get_child(-1) as FogVolume
		check(volume.basis.z.dot((mount-aim).normalized())>.999,"bay dust aligned with spotlight")
		check(volume.position.is_equal_approx(beam*Vector3(0,0,-55.)) and volume.is_in_group(&"relay_high_fog"),"dust follows flood at high quality")
		# Project the tilted ellipsoid's three semiaxes onto the vertical.
		var extent := (volume.basis.transposed().y*volume.size*.5).length()
		check(volume.position.y-extent>9. and volume.position.y+extent<Station.HALL_Y1-Station.PAD3.y,"dust within pressure hull")
	pockets(21,2.)
	host.hide()
	for v:FogVolume in get_nodes_in_group(Air.GROUP):
		check(not v.is_visible_in_tree(),"hidden deck clears its local air")
	host.free()

func city(quality:int)->void:
	var block:=Node3D.new()
	root.add_child(block)
	var streets=load("res://scripts/vesper/streetscape.gd").new()
	streets.quality=quality
	streets._interchange_glow(block,0,0)
	pockets(2 if quality==2 else 0,3.)
	var shadows:=0
	for lamp:SpotLight3D in block.find_children("*","SpotLight3D",false,false):
		if lamp.shadow_enabled:shadows+=1
	check(shadows==(1 if quality==2 else 0),"ramp shadow budget")
	block.free()
	var weather:=Weather.new()
	weather.quality=quality
	weather.frontages=Image.create(384,72,false,Image.FORMAT_RGBAH)
	root.add_child(weather)
	var camera:=Camera3D.new()
	weather.add_child(camera)
	pockets(18 if quality==2 else 0,3.)
	var start:=Plan.spawn_at(Plan.STOPS[0])
	for origin:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT]:
		var offset:=Plan.offset(origin)
		camera.position=start+Vector3.UP*1.68-offset
		weather.follow(start-offset,camera,origin,.05,false)
		if quality<2:continue
		var found:=false
		for mist:FogVolume in get_nodes_in_group(Air.GROUP):
			var lamp:=mist.get_parent() as SpotLight3D
			check(mist.is_visible_in_tree()==lamp.visible,"lamp pool releases its air")
			if not lamp.visible:continue
			var center:=mist.global_position+offset
			var gap:=Vector2(absf(wrapf(center.x+96.,0.,192.)-96.),absf(wrapf(center.z+96.,0.,192.)-96.))
			check(minf(gap.x,gap.y)+mist.size.z*.5<10.8,"spray does not enter shop")
			if center.distance_to(Vector3(6.37,3.60,72.))<.01:
				found=lamp.shadow_enabled and lamp.light_volumetric_fog_energy>1.5
		check(found,"shadow and spray register through origin shift")
	weather.follow(start,camera,Vector2i.ZERO,4.,true)
	check(weather.env.volumetric_fog_density<.00013 and weather.shadow_sources.is_empty(),"sheltered air")
	camera.position=start+Vector3.UP*190.
	weather.follow(start,camera,Vector2i.ZERO,4.,false)
	check(weather.env.volumetric_fog_density<.0002,"thin rooftop air")
	weather.free()

func run()->void:
	station()
	for q in 3:city(q)
	pockets(0,3.)
	print("LOCAL AIR CITY faults=",faults)
	quit(int(faults>0))
