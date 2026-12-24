extends CharacterBody3D
const Hull=preload("res://scripts/traffic_hull.gd")
const Models=preload("res://scripts/traffic_models.gd")
var hull:=Hull.new()
var kind:=0
var air:=true
var deck:int
var chassis:MeshInstance3D
var lid:=Node3D.new()
var shape:=BoxShape3D.new()
var driver:Actor
var dock:={}
var bridge:MeshInstance3D
var clearance:=0.
var batch:Dictionary
var distant_pose:Transform3D
var lane:={}
var speed:=0.
var timer:=0.
var mode:="park"
var blinker:MeshInstance3D
var lamps:MeshInstance3D
var beam:MeshInstance3D
var next_stop:=0.
var stop_time:=0.
var run:=0.
var driver_id:=0
var facing:=1.
var owner_label:=""

func init(models:Models,profile:int,level:int,index:int):
	kind=profile
	deck=level
	driver_id=index
	add_to_group("city_vehicle")
	air=kind<4
	name="Traffic_%d_%d"%[deck,index]
	add_child(lid)
	var mesh:=models.build(kind,posmod(index,4))
	var paints:=models.finish(deck)
	chassis=Kit.mi(lid,mesh[0],paints[0])
	Kit.mi(lid,mesh[1],paints[1]).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hit:=CollisionShape3D.new()
	shape.size=Vector3(2.774 if air else 2.165,1.36 if air else 1.559,4.422)
	hit.shape=shape
	hit.position=Vector3.UP*(.054 if air else -.085)
	add_child(hit)
	collision_mask=1
	collision_layer=1
	motion_mode=MOTION_MODE_FLOATING
	bridge=Kit.mi(self,models.bridge,models.material)
	bridge.hide()
	var f:=Models.F.new()
	for x in [-.942,.942]:
		f.paint(Models.RED,.24,.1,3.5)
		f.box(Vector3(x,.037,1.609),Vector3(.048,.083,.597))
	lamps=f.place(lid,"Brake",models.material,95.,false)
	lamps.hide()
	f=Models.F.new()
	f.paint(Models.HONEY,.3,.18,2.6)
	for x in [-.902,.902]:f.box(Vector3(x,.027,-1.53),Vector3(.052,.095,.407))
	blinker=f.place(lid,"Signal",models.material,100.,false)
	blinker.hide()
	if air:
		f=Models.F.new()
		for x in [-1.025,1.025]:
			for z in [-1.362,1.382]:
				f.paint(Color("65c9ff"),.17,.32,.93)
				f.rod(Vector3(x,-.594,z),Vector3(x,-.751,z),.169,.053,8)
		beam=f.place(lid,"Jets",models.material,120.,false)
	owner_label=Models.NAMES[kind]

func light(t:float,brake:bool,flashing:bool):
	lamps.visible=brake
	blinker.visible=(flashing or hull.integrity<35.) and fmod(t,.74)<.37
	if beam:beam.visible=mode not in ["park","moored"] and (hull.integrity>24. or sin(t*19.)>.1)

func seat(active:bool,captain:Actor=null):
	if not active:
		if driver:driver.queue_free()
		driver=null
		return
	if not driver:
		var clothes:Dictionary={"resident":true,"height":1.58,"female":driver_id%2==0,"top":Models.COLORS[(kind+1)%6],"pants":Models.BLACK}
		if captain:
			clothes=captain.spec.duplicate()
			clothes.height=1.58
		driver=Actor.make("Pilot"+str(driver_id),clothes)
		lid.add_child(driver)
	driver.state="sit"
	driver.position=Vector3(-.268,-.494,.101)
	driver.rotation=Vector3.ZERO

func extend(amount:float):
	bridge.visible=amount>.002
	if bridge.visible:
		bridge.scale.z=2.76*maxf(.002,amount)
		bridge.position=Vector3(0,-.761,-1.82-1.38*amount)

func pose_driver(frame:Transform3D,pt:Vector3,outward:bool,moving:bool):
	if not driver:return
	driver.state="walk" if moving else "idle"
	driver.speed=1.75 if moving else 0.
	driver.transform=lid.global_transform.affine_inverse()*get_parent().global_transform*frame*Transform3D(Basis(Vector3.UP,PI if outward else 0.),pt)
