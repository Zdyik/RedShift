extends "res://tests/player_tp.gd"
## Run with --headless --fixed-fps 60 -s res://tests/jing_street_solids.gd
const District=preload("res://worlds/jing/districts.gd")
var district:=District.new()
var pieces:=StaticBody3D.new()
var batches:={}

func _put(k:String,x:float,z:float,y:=0.,scale:=Vector3.ONE,a:=0.):
	var pose:=Transform3D(Basis(Vector3.UP,a)*Basis.from_scale(scale),Vector3(x,y,z))
	district._append(batches,pieces,k,0,pose)

func _height(x:float,z:float)->float:
	var query:=PhysicsRayQueryParameters3D.create(Vector3(x,8,z),Vector3(x,-1,z),1,[pl.get_rid()])
	var hit:=root.world_3d.direct_space_state.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else -INF

func _audit_layouts(photo:bool):
	# Exercise each placement transform, not just one upright example. Paving,
	# drains, fields, loose leaves and overhead strings remain traversable.
	var instances:={}
	var missing:={}
	var place:=func(kind:String,style:int,p:Vector3,yaw:float,scale:Vector3):
		if not kind.begins_with("s_"):return
		if kind in ["s_alley","s_path","s_road","s_drain","s_plaza","s_leaves","s_field","s_swag"]:return
		if kind=="s_terrace" and scale.x!=64.:return # nine shared treads
		var body:=StaticBody3D.new()
		district._append({},body,kind,style,Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(scale),p))
		if body.get_child_count()==0:missing[kind]=true
		if kind in ["s_pond","s_canal"] and body.get_child_count()!=5:missing[kind]=true
		instances[kind]=instances.get(kind,0)+1
		body.free()
	district.settlements.set_photo(photo)
	for style in 3:
		district.settlements.city(style,place)
		for variant in 6:district.settlements.village(style,variant,place)
	print("STREET photo=",photo," placement counts ",instances)
	check(missing.is_empty() and instances.has("s_canal") and instances.has("s_pond"),"street coverage, missing "+str(missing.keys()))

func _run_across(x:float,z:float,span:float,bank:float,bed:float):
	pl.velocity=Vector3.ZERO
	pl.position=Vector3(x,.085,z+span+1.2)
	pl.face(0)
	for i in 10:await physics_frame
	Input.action_press("f")
	var crest:=0.
	var entered:=false
	var ticks:=ceili((2.*span+4.)*Engine.physics_ticks_per_second/pl.jog)+60
	for i in ticks:
		await physics_frame
		crest=maxf(crest,pl.position.y)
		if absf(pl.position.z-z)<.7 and absf(pl.position.y-bed)<.013:entered=true
		if pl.position.z<z-span-1.:break
	Input.action_release("f")
	check(entered,"feet on submerged bed" if bed<bank else "bridge crown")
	check(absf(crest-bank)<.02,"stepped onto coping" if bed<bank else "correct bridge height")
	check(pl.position.z<z-span-.9 and absf(pl.position.y)<.02,"walked out without jumping")

func run()->void:
	for action in ["l","r","f","b","sprint","jump","down"]:
		if not InputMap.has_action(action):InputMap.add_action(action)
	root.add_child(game)
	pl=PlayerTP.make(game)
	root.add_child(pl)
	box(Vector3(0,-.1,0),Vector3(230,.2,120))
	_put("s_pond",0.,0.)
	_put("s_canal",0.,35.)
	_put("s_pond",-30.,0.,0.,Vector3(1.32,1.,1.1),PI*.5)
	_put("s_pond",30.,0.,0.,Vector3.ONE*.6)
	_put("s_cart",10.,0.)
	_put("s_urn",14.,0.)
	_put("s_well",18.,0.)
	_put("s_sign",21.,0.)
	_put("s_court_seat",25.,15.)
	_put("s_stall",17.,15.)
	_put("s_lamp",12.,15.)
	_put("s_loading",8.,15.)
	_put("s_tea_rest",4.,15.)
	district.street_solids.fit(pieces,"censer",Transform3D(Basis.IDENTITY,Vector3(-15.,0.,0.)))
	district.street_solids.fit(pieces,"court_lamp",Transform3D(Basis.IDENTITY,Vector3(-19.,0.,0.)))
	for i in range(-6,7):
		_put("s_bridge",0.,35.+2.*i,(7.-absi(i))*.245-.24)
		for side in [-1.,1.]:
			_put("s_rail",side*3.55,35.+2.*i,(7.-absi(i))*.245,Vector3(.25,1.,1.),PI*.5)
	var quay:=preload("res://worlds/jing/quay.gd").new()
	quay._source=district
	quay.add_child(quay._body)
	quay._add("board",10.,0.,-12.)
	quay._add("bollard",15.,0.,-12.)
	quay._add("awning",23.,0.,-12.)
	root.add_child(quay)
	var cliff:=preload("res://worlds/jing/precipice.gd").new()
	cliff._district=district
	cliff._props=StaticBody3D.new()
	cliff.add_child(cliff._props)
	cliff._place("s_urn",Vector3(20.,0.,-22.),1.6)
	cliff._place("arch",Vector3(0.,0.,-22.),1.04)
	root.add_child(cliff)
	root.add_child(pieces)
	for i in 3:await physics_frame
	check(absf(_height(-30.,7.75)-.4)<.005 and absf(_height(-30.,0.)-.084)<.005,"rotated oblong pool")
	check(absf(_height(10.5,2.)-.32)<.03 and _height(10.,2.)<.01,"handcart shafts with open centre")
	check(_height(14.8,.8)<.01 and absf(_height(14.,0.)-1.548)<.003,"round vessel without square corners")
	check(_height(19.,0.)>2.3 and _height(18.,.9)>1.04 and absf(_height(18.,.47)-.081)<.005,"well frame, coping and open shaft")
	check(absf(_height(18.,.19)-.902)<.005,"well bucket")
	check(_height(-14.4,.6)<.01 and absf(_height(-15.,0.)-1.157)<.003,"round fire vessel")
	check(_height(-19.,0.)>2.1 and _height(-18.25,.0)<.01,"court lamp and open walkway")
	check(_height(21.66,0.)>2.7,"hanging sign")
	check(_height(25.,14.65)>1.89 and absf(_height(25.,15.)-.522)<.01,"seat back and usable bench")
	check(_height(17.,15.)>2.6 and _height(12.,15.)>4.1,"awning ridge and tall lamp shaft")
	check(_height(8.,14.7)>1.5 and _height(4.,14.383)>2.9,"loading stack and tea umbrella")
	check(_height(10.43,-12.)>2.72 and _height(15.,-12.)>.72 and _height(26.84,-10.52)>3.,"quay sign, bollard, canopy post")
	check(_height(20.,-22.)>2.4 and _height(6.6,-22.)>6.,"cliff urn and arch")
	await _run_across(0.,0.,10.,.4,.084)
	await _run_across(30.,0.,6.,.24,.0504)
	await _run_across(70.,35.,8.,.46,.084)
	await _run_across(0.,35.,13.,1.715,1.715)
	pieces.position.x+=50.
	await physics_frame
	check(_height(0.,0.)<.01 and absf(_height(50.,0.)-.084)<.004,"floating origin")
	pieces.queue_free()
	await physics_frame
	await physics_frame
	check(_height(50.,0.)<.01,"page unload")
	_audit_layouts(false)
	_audit_layouts(true)
	district.free()
	print("JING STREET SOLIDS ",failures," failures")
	quit(int(failures!=0))
