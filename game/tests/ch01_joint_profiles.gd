extends SceneTree
const Catalog=preload("res://scripts/cargo_list.gd")
const Models=preload("res://scripts/cargo_models.gd")
const Cargo=preload("res://scripts/cargo_hold.gd")
const Forge=preload("res://scripts/relay_forge.gd")
var failures:=0
func expect(ok:bool,name_:String):
	if not ok:
		print("FAIL ",name_)
		failures+=1
func _initialize():
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=PlaneMesh.new()
	mm.instance_count=1
	mm.set_instance_custom_data(0,Color(.065,.031,.032,.87))
	var original:=mm.get_instance_custom_data(0)
	mm.set_instance_custom_data(0,Color.TRANSPARENT)
	var now:=mm.get_instance_custom_data(0)
	print("Buffer readback ",original," -> ",now," device ",RenderingServer.get_rendering_device()!=null)
	if RenderingServer.get_rendering_device():
		expect(absf(original.a-.87)<.001 and now.a==0.,"Contact visibility")
	var models:=Models.new()
	var authored:=0
	var fitted:=0
	for id in Catalog.STOCK.size():
		if Catalog.group(id)==6 or Catalog.ARMS.has(id):continue
		var box:=models.get_mesh(id).get_aabb()
		var profile:Dictionary=models.bases.get(id,{})
		if Cargo._footprint(id).a>0.:
			authored+=1
		elif profile.has("foot"):
			var f:Color=profile.foot
			var delta:Vector3=profile.offset
			expect(f.r>0. and f.g>0. and f.b<=minf(f.r,f.g) and box.grow(.006).has_point(delta),"Base "+str(id))
			fitted+=1
	expect(fitted>0,"Auto fitted bases")
	var b:=Forge.new()
	b.paint(Color("9a452c"))
	b.box(Vector3(.048,.015,.093),Vector3(.029,.03,.08))
	b.box(Vector3(.048,.09,.10),Vector3(.5,.08,.4))
	var base:=Models.measure_base(b)
	expect(base.has("foot") and absf(base.foot.r-.0145)<.0001 and absf(base.foot.g-.04)<.0001,"Overhang excluded")
	expect(base.offset.is_equal_approx(Vector3(.048,0,.093)),"Offset measured")
	expect(base.pigment.r>base.pigment.b,"Lower rim colour")
	var other:=Forge.new()
	other.box(Vector3.UP*.32,Vector3.ONE*.1)
	expect(Models.measure_base(other).is_empty(),"Hanging object")
	var ink:=Forge.new()
	ink.support_patch(Vector3.ZERO,Vector2(.136,.008),Basis.IDENTITY,.009,.5,.48,Color("577f46"))
	expect(ink._uv2[0].is_equal_approx(Vector2(.068,.004)) and absf(absf(ink._uv[0].x)-.077)<.000001,"Thin patch in metres")
	print("Profiles authored ",authored," fitted ",fitted," faults ",failures)
	quit(1 if failures else 0)
