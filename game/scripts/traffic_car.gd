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
var contact:Decal
var last_height:=-1.
var last_ground_mode:=""
var running:=false
var next_stop:=0.
var stop_time:=0.
var run:=0.
var driver_id:=0
var paint_id:=0
var facing:=1.
var owner_label:=""

func init(models:Models,profile:int,level:int,index:int):
	kind=profile
	deck=level
	driver_id=index
	# Adjacent cars repeat every four or six places on a route. Fold in
	# the cycle index to avoid locking each lane/model pair to one tint.
	paint_id=posmod(index+floori(index/(6. if Models.flies(profile) else 4.)),4)
	add_to_group("city_vehicle")
	air=Models.flies(kind)
	name="Traffic_%d_%d"%[deck,index]
	add_child(lid)
	var mesh:=models.build(kind,paint_id)
	var paints:=models.finish(deck)
	chassis=Kit.mi(lid,mesh[0],paints[0])
	chassis.set_instance_shader_parameter("fleet_paint",Models.livery(kind,paint_id))
	chassis.lod_bias=.63
	chassis.set_instance_shader_parameter("design",kind)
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
	for x in [-.471,.471]:
		f.paint(Models.RED,.24,.1,2.43)
		f.box(Vector3(x,-.076,2.188),Vector3(.524,.022,.012))
	lamps=f.place(lid,"Brake",models.material,95.,false)
	lamps.hide()
	f=Models.F.new()
	f.paint(Models.HONEY,.3,.18,2.6)
	for side:float in [-1.,1.]:
		f.rod(Vector3(side*1.121,.214,-.859),Vector3(side*1.193,.214,-.819),.012,-1.,6)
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
	contact=Decal.new()
	contact.texture_albedo=models.footprint(air)
	contact.size=Vector3(4.8,.367,6.4)
	contact.normal_fade=.68
	contact.distance_fade_enabled=true
	contact.distance_fade_begin=22.
	contact.distance_fade_length=8.
	add_child(contact)
	ground(1.04 if air else .926)

func ground(height:float):
	if mode==last_ground_mode and is_equal_approx(height,last_height):return
	last_height=height
	last_ground_mode=mode
	contact.visible=height<2.69 and mode not in ["visit","moored","approach","crossing","returning","undock"]
	if contact.visible:
		contact.position.y=-height+.022
		contact.modulate.a=1.-smoothstep(1.12,2.69,height)
	if not air:lid.position.y=.903-height

func light(t:float,brake:bool,flashing:bool):
	if mode=="route":ground(clearance)
	elif mode=="visit" or mode=="moored":ground(clearance)
	if not air and visible:
		chassis.set_instance_shader_parameter("axle",fposmod(run*facing/.421,TAU))
	elif air and visible and running!=(mode not in ["park","moored"]):
		running=not running
		chassis.set_instance_shader_parameter("fan_rate",16. if running else 0.)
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
