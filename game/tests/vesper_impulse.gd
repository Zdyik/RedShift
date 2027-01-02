extends SceneTree
## godot --headless --path game --script res://tests/vesper_impulse.gd
const I=preload("res://scripts/vesper/motor_impact.gd")
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Express=preload("res://scripts/vesper/motor_express.gd")
const Injury=preload("res://scripts/vesper/pedestrian_hit.gd")
const Contacts=preload("res://scripts/vesper/road_contacts.gd")
var failures:=0

func check(ok:bool,label:String):
	if ok:return
	failures+=1
	push_error(label)

func hull(kind:int,p:Vector3,v:Vector2,yaw:=0.)->I.Hull:
	var h:=I.Hull.new(kind)
	h.place(Transform3D(Basis(Vector3.DOWN,yaw),p),v)
	return h

func momentum(a:I.Hull,b:I.Hull)->Vector2:
	return a.vel/a.inv_mass+b.vel/b.inv_mass

func angular(a:I.Hull)->float:
	return a.spin/a.inv_inertia+a.pos.cross(a.vel)/a.inv_mass

func car_cases():
	var comparisons:=0
	check(I.MASS.size()==I.Models.NAMES.size(),"Every model has a laden mass")
	for i in I.Models.NAMES.size():
		for j in I.Models.NAMES.size():
			for offset:float in [0.,.37,-.84]:
				var a:=hull(i,Vector3.ZERO,Vector2(0.,-15.))
				var b:=hull(j,Vector3.ZERO,Vector2(0.,-3.))
				b.pos=Vector2(offset,.02-a.half.y-b.half.y)
				b.old=b.pos
				var p:=momentum(a,b)
				var l:=angular(a)+angular(b)
				var c:=I.overlap(a,b)
				check(c!=null,"Undetected rear-end impact")
				if not c:continue
				var before:=a.kinetic()+b.kinetic()
				I.resolve(a,b,c)
				check(momentum(a,b).distance_to(p)<.025,"Momentum")
				check(absf(angular(a)+angular(b)-l)<.08,"Angular momentum")
				check(a.kinetic()+b.kinetic()<before and c.joules>0.,"Energy")
				if offset==0.:
					var expected:float=12.*(1.+I.restitution(12.))*I.MASS[i]/(I.MASS[i]+I.MASS[j])
					check(absf(-3.-b.vel.y-expected)<.0001 and absf(a.spin)<.0001,"Centred bumper solution")
				else:check(absf(a.spin)+absf(b.spin)>.05,"Off-centre yaw")
				comparisons+=1
	var a:=hull(3,Vector3.ZERO,Vector2(0.,-13.))
	var b:=hull(4,Vector3(0.,0.,-3.),Vector2(8.,0.),PI*.5)
	var hit:=I.overlap(a,b)
	I.resolve(a,b,hit)
	check(hit.closing==13. and b.vel.x<8. and b.vel.y<0.,"Cross traffic and friction")
	b.place(Transform3D(Basis.IDENTITY,Vector3(0.,22.6,-2.)),Vector2.ZERO)
	check(I.overlap(a,b)==null,"Different decks")
	b.place(Transform3D(Basis.IDENTITY,Vector3(0.,0.,-4.)),Vector2(0.,-20.))
	var separating:=I.overlap(a,b)
	I.resolve(a,b,separating)
	check(separating.joules==0. and b.vel.y== -20.,"Separating contact")
	print("VEHICLE pairs ",comparisons," + side, grade and separating cases")

func load_cases():
	# Reuse a single physics body so stale cargo colliders are visible.
	var body:=Contacts.Car.new()
	var shapes:Array[BoxShape3D]=[]
	shapes.resize(Contacts.SHAPES_PER_KIND*I.MASS.size())
	var driver:=Flow.Driver.new()
	for kind in I.Models.NAMES.size():
		driver.kind=kind
		body.assign(driver,shapes)
		var car:=body.hull
		car.place(Transform3D.IDENTITY,Vector2.ZERO)
		var box:=car.freight
		if box!=Vector4.ZERO:
			var size:Vector3=body.freight.shape.size
			check(is_equal_approx(size.z,box.w-box.z) and is_equal_approx(body.freight.position.y+size.y*.5,box.y),"Cargo box dimensions")
			var p:=Vector3(box.x+.24,box.y-.05,(box.z+box.w)*.5)
			check(I.person(car,p,Vector3.ZERO,.016)!=null,"Hit side of load box")
			check(I.person(car,p+Vector3.UP*.1,Vector3.ZERO,.016)==null,"Clear top of load box")
			if box.y>car.cab_height:
				p=Vector3(0.,box.y-.05,-car.cab.y)
				check(I.person(car,p,Vector3.ZERO,.016)==null,"Clear lower cab ahead of load")
		else:
			check(not body.freight or not body.freight.shape,"Stale load on a pooled car")
		body.release()
	body.free()

func walker(kind:int,car_speed:float,walker_speed:=0.,x:=0.)->I.Contact:
	var a:=hull(kind,Vector3.ZERO,Vector2(0.,-car_speed))
	var v:=Vector3(0.,0.,-walker_speed)
	var p:=Vector3(x,.002,-a.half.y-.18)
	var c:=I.person(a,p,v,1./60.)
	check(c!=null,"Missed person")
	if c:
		var momentum0:=a.vel/a.inv_mass+I.flat(v)*I.HUMAN
		var start:=a.kinetic()+.5*I.HUMAN*v.length_squared()
		I.strike(a,v,c)
		var end:=v+c.delta_v
		check((a.vel/a.inv_mass+I.flat(end)*I.HUMAN-momentum0).length()<.02,"Pedestrian horizontal momentum")
		check(a.kinetic()+.5*I.HUMAN*end.length_squared()<=start+.05,"Pedestrian energy")
	return c

func walking_cases():
	var gt:=walker(1,13.)
	var van:=walker(2,13.)
	check(gt.delta_v.y>van.delta_v.y and gt.severity<van.severity,"Front profile")
	check(walker(1,13.,6.).severity<gt.severity and walker(1,13.,-4.).severity>gt.severity,"Relative motion")
	check(walker(1,13.,0.,1.24).severity<gt.severity,"Glancing contact")
	check(Injury.health_cost(walker(5,2.).severity)==0. and walker(2,0.,-6.).severity==0.,"Touch and parked car")
	var a:=hull(5,Vector3.ZERO,Vector2(0.,-24.))
	a.old=Vector2(0.,6.)
	check(I.person(a,Vector3(0.,0.,3.),Vector3.ZERO,.25)!=null,"Swept pedestrian")
	check(I.person(a,Vector3(0.,22.6,3.),Vector3.ZERO,.25)==null,"No hit through bridge")
	var ramp:=Express.layout(Vector2i(1,1),4)
	var t:=Express.pose(ramp,ramp.length*.5,I.Models.running_gear(4))
	a.place(t,-I.flat(t.basis.z)*17.)
	var at:=t*Vector3(0.,.03,-a.half.y-.16)
	check(I.person(a,at,Vector3.ZERO,.016)!=null,"Pitch of ramp")
	check(I.person(a,Vector3(at.x,0.,at.z),Vector3.ZERO,.016)==null,"Street below ramp")
	print("PERSON 13m/s GT ",gt.delta_v," van ",van.delta_v," severity ",gt.severity," / ",van.severity)

func _initialize():
	car_cases()
	load_cases()
	walking_cases()
	print("CONTACT SOLVER failures ",failures)
	quit(int(failures!=0))
