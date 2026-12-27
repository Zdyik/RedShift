extends SceneTree
## Run with --headless --script res://tests/ch01_task_lighting.gd.
const Keys=preload("res://scripts/task_lighting.gd")

class Room extends Node3D:
	var game:={"quality":2,"targs":{}}
	var shore:={"light_mode":0,"cargo":{"material":Mats.sm("cargo_finish")}}

var errors:=0

func expect(value:bool,reason:String):
	if not value:
		push_error(reason)
		errors+=1

func _initialize():
	call_deferred("verify")

func verify():
	var room:=Room.new()
	root.add_child(room)
	var camera:=Camera3D.new()
	room.add_child(camera)
	camera.position=Vector3(0,1.,1.)
	var kit:=Mats.sm("relay_prop")
	var cargo:ShaderMaterial=room.shore.cargo.material
	var keys:=Keys.new()
	var lights:=[]
	for i in 6:
		var target:=Vector3(.37*i,0.,0.)
		lights.append(Keys.mount(room,kit,target+Vector3.UP,target,Color.WHITE,1.,3.,
			46.,.052,Color("ba5425"),1.4,Vector3.UP,true))
	for q in [2,1,0,2]:
		room.game.quality=q
		keys.tick(room,camera,.016)
		var count:=0
		for light in lights:
			expect(light.visible==light.shadow_enabled,"inactive shadow slot")
			if not light.visible:continue
			count+=1
			expect(light.light_cull_mask==4 and light.shadow_caster_mask==4,"ship layer")
			expect((light.light_size>0.)==(q==2),"soft shadow quality")
		expect(count==q*2,"shadow budget")
		for mat in [kit,cargo]:
			expect(mat.get_shader_parameter("beam_count")==count,"shared receiver count")
	var packet:PackedVector4Array=kit.get_shader_parameter("beam_data")
	expect(packet.size()==16,"uniform capacity")
	var color:=packet[3]
	expect(color.x>color.y and color.y>color.z and color.z>0.,"warm return in linear space")
	room.shore.light_mode=2
	keys.tick(room,camera,.016)
	var alert:PackedVector4Array=cargo.get_shader_parameter("beam_data")
	expect(alert[3].y<color.y*.1 and alert[3].x>color.x*.7,"red emergency light")
	room.rotate_z(PI*.5)
	keys.tick(room,camera,.016)
	var rotated:PackedVector4Array=kit.get_shader_parameter("beam_data")
	expect(is_equal_approx(rotated[2].x,-1.),"reflector must rotate with deck")
	lights[0].free()
	for i in 15:keys.tick(room,camera,.016)
	expect(keys.active.size()==4,"replace deleted fixture")
	camera.position.z=80.
	keys.tick(room,camera,.016)
	expect(keys.active.is_empty() and kit.get_shader_parameter("beam_count")==0 and cargo.get_shader_parameter("beam_count")==0,"distant shared kit reset")
	camera.position.z=1.
	room.game.targs.noshadow=1
	keys.tick(room,camera,.016)
	expect(keys.active.is_empty(),"noshadow override")
	var shop:=Node3D.new()
	root.add_child(shop)
	var fixed_cam:=Camera3D.new()
	shop.add_child(fixed_cam)
	var key:=Keys.mount(shop,kit,Vector3.UP,Vector3.ZERO,Color.WHITE,1.,3.,45.,.05,Color.WHITE,1.)
	keys.tick_scene(shop,fixed_cam,.1,2,0,cargo)
	key.tint=Color("54b2ff")
	key.watts=.6
	key.position.x=.09
	keys.tick_scene(shop,fixed_cam,.01,2,0,cargo)
	packet=cargo.get_shader_parameter("beam_data")
	expect(is_equal_approx(packet[0].x,.09) and is_equal_approx(packet[3].z,.6) and packet[3].x<.1,"stationary camera key change")
	key.watts=0.
	keys.tick_scene(shop,fixed_cam,.01,2,0,cargo)
	packet=kit.get_shader_parameter("beam_data")
	expect(packet[3].z==0.,"unpowered fixture return")
	print("Task lighting checks, errors ",errors)
	quit(1 if errors else 0)
