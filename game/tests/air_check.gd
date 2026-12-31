extends SceneTree
const Wake=preload("res://scripts/grass_wake.gd")
const Banks=preload("res://scripts/scatter_banks.gd")
const Jing=preload("res://worlds/jing/atlas.gd")
const Brumere=preload("res://worlds/brumere/atlas.gd")
var errors:=0
var checks:=0
func check(ok:bool,text:String):
	checks+=1
	if not ok:
		printerr("FAIL ",text)
		errors+=1

func _initialize()->void:call_deferred("test")

func test()->void:
	var wake:=Wake.new()
	for i in 91:wake.sample(Vector3(i*.1,2.,8.),1./60.,true)
	var before:=wake.values.duplicate()
	for i in 6:
		check(before[i].x>=before[i+1].x and before[i].x-before[i+1].x<.66,"gap")
	check(before[0].w>.98 and before[3].w<.0 and absf(before[6].w)<.03,"running response")
	var airborne:=Wake.new()
	for i in 24:airborne.sample(Vector3(i*.12,0.,0.),1./45.,true)
	var planted:=airborne.last
	for i in 7:airborne.sample(planted+Vector3(.12*i,.4,.0),1./45.,false)
	check(airborne.last==planted and airborne.awake and airborne.strength<.18,"recoil stays at takeoff")
	airborne.sample(planted+Vector3(1.7,0.,0.),1./45.,true)
	check(airborne.path[4]==airborne.last and airborne.force[4]==0.,"no trail across jump")
	wake.shift(Vector3(512.,0.,-512.))
	wake.sample(Vector3(521.,2.,-504.),0.,true)
	for i in 7:
		var v:=wake.values[i]-before[i]
		check(absf(v.x-512.)<.0001 and v.z==-512. and absf(v.w)<.001,"rebase")
	wake.sample(Vector3(0.,0.,0.),.016,true)
	check(wake.path[5].is_zero_approx(),"teleport")
	for i in 100:wake.sample(Vector3(.1*i,0.,0.),1./60.,false)
	check(not wake.awake,"airborne")
	for region in [0.,1.]:
		var bank:=Banks.new()
		var fixture:=Node3D.new()
		root.add_child(fixture)
		var atlas=Jing.new() if region<.5 else Brumere.new()
		var p:=Vector3(44.,5.,906.) if region<.5 else Vector3(1.,atlas.grade(0.)+2.,12.)
		var shift:=Vector3(512.,0.,512.)
		check(bank.update(fixture,atlas,Vector2.ZERO,p,region),"empty bank")
		var count:=bank.bank.size()
		var nodes:=bank.bank.duplicate()
		bank.update(fixture,atlas,Vector2(512.,512.),p-shift,region)
		for k:Vector3 in nodes:
			check(bank.bank[k]==nodes[k] and (nodes[k].position+shift).distance_to(k)<.001,"split volume at origin change")
		check(not bank.update(fixture,atlas,Vector2.ZERO,p+Vector3.UP*600.,region),"high altitude haze")
		for i in 90:
			bank.update(fixture,atlas,Vector2.ZERO,p+Vector3(i*9.,0.,0.),region)
			check(fixture.get_child_count()<32,"unbounded volume count")
		print("BANK region ",region," near ",count," pooled ",fixture.get_child_count())
		fixture.free()
	print("AIR ",checks," checks ",errors," failures")
	quit(1 if errors else 0)
