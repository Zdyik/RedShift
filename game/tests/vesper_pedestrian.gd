extends SceneTree
## Headless, deterministic test of a real PlayerTP against walkable static geometry.
const Hit=preload("res://scripts/vesper/pedestrian_hit.gd")
class Fixture extends Node3D:
	var weather
	var sfx
	var hud
	func take_mouse()->Vector2:return Vector2.ZERO

var game:=Fixture.new()
var p:PlayerTP
var hit:=Hit.new()
var failures:=0
var side:Camera3D

func _pose_view()->void:
	var deck:=MeshInstance3D.new()
	deck.mesh=PlaneMesh.new()
	deck.mesh.size=Vector2(90.,90.)
	var matte:=StandardMaterial3D.new()
	matte.albedo_color=Color("64677c")
	deck.material_override=matte
	game.add_child(deck)
	var key:=DirectionalLight3D.new()
	key.shadow_enabled=true
	key.rotation_degrees=Vector3(-48.,-31.,0.)
	game.add_child(key)
	side=Camera3D.new()
	side.fov=46.
	game.add_child(side)
	side.make_current()

func _initialize()->void:
	_run.call_deferred()

func _box(at:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	collider.shape=shape
	body.add_child(collider)
	body.position=at
	game.add_child(body)

func _require(ok:bool,message:String)->void:
	if ok:return
	failures+=1
	push_error(message)

func _launch(speed:float,up:float,lane:float)->Dictionary:
	hit.reset()
	p.spawn_at(Vector3(0.,.004,lane),0.)
	p.velocity=Vector3.ZERO
	for j in 4:await physics_frame
	var impulse:=Vector3(speed,up,0.)
	hit.impact(impulse,speed,Vector3.RIGHT)
	var primary:=hit.last_damage
	hit.impact(impulse,speed,Vector3.RIGHT)
	_require(hit.last_damage==primary and is_equal_approx(p.velocity.x,speed),"Duplicate contact")
	var peak:=0.
	var reach:=0.
	var age:=0
	var hp_min:=hit.hp
	while age<660 and hit.active:
		await physics_frame
		if side and lane==0. and speed==13. and age in [4,10,16,24,32,40,48,55,82,126,163,180,186,192]:
			var track:=p.position.slide(Vector3.UP)
			side.look_at_from_position(track+Vector3(.24,1.3,2.86),track+Vector3.UP*.94)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../qa/vesper/pedestrian_%03d.jpg"%age),.95)
		if hit.active:
			peak=maxf(peak,p.position.y)
			reach=maxf(reach,p.position.x)
			hp_min=minf(hp_min,hit.hp)
		age+=1
	print("THROW v ",speed," upward ",up," peak ",peak," range ",reach," damage ",primary," + ",hit.last_damage-primary," ticks ",age," final ",p.position," HP ",hit.hp)
	_require(not hit.active and p.control and is_equal_approx(p.floor_snap_length,PlayerTP.SNAP),"Player did not recover")
	_require(absf(p.actor.rotation.x)<.01 and absf(p.actor.rotation.z)<.01,"Pose did not reset")
	return {"peak":peak,"reach":reach,"hp_min":hp_min,"loss":hit.last_damage}

func _run()->void:
	for key in ["f","b","l","r","sprint","jump","down"]:
		if not InputMap.has_action(key):InputMap.add_action(key)
	root.add_child(game)
	_box(Vector3(0,-1,0),Vector3(300,2,300))
	_box(Vector3(5.,3.,-10.),Vector3(.6,6.,4.))
	p=PlayerTP.make(game)
	p.minimum_y=-4.
	game.add_child(p)
	hit.attach(p)
	if OS.get_cmdline_user_args().has("poses") and DisplayServer.get_name()!="headless":_pose_view()
	var brush:=await _launch(1.8,0.,6.)
	_require(brush.loss==0. and brush.reach<.7,"Trivial contact caused wounds or launch")
	var moderate:=await _launch(8.,2.4,4.)
	var fast:=await _launch(13.,3.8,0.)
	_require(absf(fast.peak-3.8*3.8/(2.*9.81))<.06,"Unexpected ballistic height")
	_require(fast.loss>moderate.loss and fast.reach>moderate.reach and fast.loss<100.,"Speed did not scale throw")
	var wall:=await _launch(13.,3.8,-10.)
	_require(wall.reach<4.45 and wall.loss>fast.loss,"Wall should stop trajectory and add secondary damage")
	game.weather={"weather_cycle":{"front":Vector4(0.,1.,0.,0.)}}
	var wet:=await _launch(13.,3.8,-20.)
	_require(wet.reach>fast.reach and absf(wet.peak-fast.peak)<.02,"Wet pavement affects the slide, not the ballistic arc")
	game.weather=null
	var severe:=await _launch(21.,5.,0.)
	_require(severe.hp_min==0. and severe.peak>1. and severe.reach>fast.reach and hit.hp==100.,"Failed downed flight and recovery")
	_require(absf(p.position.x)>9.5 and absf(p.position.z)>9.5,"Rescued on a road")
	game.queue_free()
	for i in 3:await process_frame
	print("PEDESTRIAN ",failures," failures")
	quit(int(failures!=0))
