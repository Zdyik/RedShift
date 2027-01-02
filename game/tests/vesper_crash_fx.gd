extends SceneTree
## --headless --script res://tests/vesper_crash_fx.gd
const FX=preload("res://scripts/vesper/crash_fx.gd")
var errors:=0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	printerr("FAIL ",label)

func _run()->void:
	var street:=Node3D.new()
	root.add_child(street)
	street.add_child(Sfx.new())
	var camera:=Camera3D.new()
	street.add_child(camera)
	camera.look_at_from_position(Vector3(0.,2.,5.),Vector3(0.,.7,0.))
	var fx:=FX.new()
	street.add_child(fx)
	var deck:=StaticBody3D.new()
	var plane:=WorldBoundaryShape3D.new()
	deck.shape_owner_add_shape(deck.create_shape_owner(deck),plane)
	street.add_child(deck)
	var car:=StaticBody3D.new()
	var proxy:=BoxShape3D.new()
	proxy.size=Vector3(40.,.15,40.)
	car.position.y=.32
	car.shape_owner_add_shape(car.create_shape_owner(car),proxy)
	street.add_child(car)
	car.add_to_group(&"vesper_vehicles")
	await physics_frame
	var at:=Vector3.UP*.65
	fx.burst(at,Vector3.RIGHT,.4,6.,false)
	_check(fx._voices.is_empty() and fx._pieces.is_empty(),"rest")
	fx.burst(at,Vector3.RIGHT,10.,3600.,true)
	_check(fx._voices.size()==2,"pedestrian cues")
	for bit in fx._pieces:_check(bit.kind==FX.WATER,"soft impact")
	var shift:=Vector3(192.,0.,-192.)
	var initial:=fx._pieces[0].pos
	fx.shift_origin(shift)
	_check(fx._voices[0].position.is_equal_approx(at+shift),"sound rebase")
	_check(fx._pieces[0].pos.is_equal_approx(initial+shift),"debris rebase")
	fx.clear()
	fx.burst(at,Vector3.RIGHT,15.,72500.,false)
	for i in 2:await physics_frame
	_check(fx._chips.visible_instance_count>0 and fx._glints.visible_instance_count>0,"hard impact")
	_check(fx._voices.size()>=3,"multiple layers")
	for i in 82:await physics_frame
	var resting:=0
	for p in fx._pieces:
		if p.bounces==2:
			_check(absf(p.pos.y-.006)<.001,"ground, not vehicle")
			resting+=1
	_check(resting>=4,"settled chips")
	for i in 20:fx.burst(at,Vector3.RIGHT,22.,170000.,false)
	_check(fx._pieces.size()==FX.CAP and fx._voices.size()<=FX.VOICES,"bounds")
	for i in 153:await physics_frame
	_check(fx._glints.visible_instance_count==0 and fx._chips.visible_instance_count==0 and not fx.is_physics_processing(),"idle")
	print("CRASH FX settled ",resting," voices ",fx._voices.size()," errors ",errors)
	fx.clear()
	street.queue_free()
	for i in 14:await process_frame
	quit(int(errors>0))
