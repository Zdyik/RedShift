extends Node
## One hold per chapter session. World keys use the original unit / floor /
## shelf, so unloading an interior never resets or duplicates its contents.
const C=preload("res://scripts/cargo_list.gd")
const Models=preload("res://scripts/cargo_models.gd")
const Fragile=preload("res://scripts/cargo_fragile.gd")
const Screen=preload("res://scripts/cargo_screen.gd")
const Terminal=preload("res://scripts/personal_terminal.gd")
var guidance:=preload("res://scripts/terminal_route.gd").new()
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var models:=Models.new()
var material:Material
var contact_mat:ShaderMaterial
var contact_plane:PlaneMesh
const Response=preload("res://scripts/relay_response.gd")
var drops:={}
var drop_revision:=0
var room_time:=0.
var water_marks:={}
var shadow_tick:=0.
var close_rooms:Array[Dictionary]=[]
var offer_seat:={}
var beam_feedback:=preload("res://scripts/beam_feedback.gd").new()
var sh
var ch
var game
var p:PlayerTP
var station:Node3D
var vessel:Node3D
var stock:=C.START.duplicate()
var consumed:={}
var groups:={}
var next_drop:=0
var hand:=-1
var held:MeshInstance3D
var liquid_motion := Slosh.new()
var lamp:SpotLight3D
var enabled:={}
var boost:=0.
var vendor:=false
var menu
var hud:Control
var nearby:=[]
var marks:=[]
var target:={}
var locked:=""
var cycle:=0.
var sample:=0.
var banner:=""
var fade:=0.
var pending:=-1
var pickup:=""
var grasp:=false
var delay:=0.
var starting:=true
var combat
var fragile:=Fragile.new()
var toss:=-1

# Deck bags and repair gear beside the bridge, well outside the centre aisle.
const BRIDGE_STOCK = [
		[C.BOX,Vector3(2.48,4.017,-28.52),-.23],[C.TOOL,Vector3(2.59,4.024,-29.04),.49],
		[C.COIL,Vector3(2.04,4.027,-28.8)],[C.LENS,Vector3(2.15,4.028,-29.15),.25],
		[C.CAMERA,Vector3(-2.46,4.02,-28.1),-.38],[C.LOG,Vector3(-2.3,4.02,-28.49)],
		[C.TABLET,Vector3(-2.77,4.02,-28.13)],[C.CIRCUIT,Vector3(2.46,4.02,-29.34)],
		[C.ORBIT,Vector3(-2.71,4.02,-28.49),.28],[C.ROTOR,Vector3(2.04,4.02,-29.54)],
		[C.WATER,Vector3(-2.12,4.02,-28.12)],[C.SCOPE,Vector3(-2.58,4.02,-28.8),-.7]]

# Stock is attached to the actual shelf so paths, tokens and breakable
# shape owners are the same whether we preload or board directly.
func prepare_stock(shore, loading, staged: bool) -> void:
	sh=shore
	ch=sh.ch
	game=ch.game
	station=ch.station
	vessel=ch.vessel
	material=Mats.sm("cargo_finish")
	contact_mat=Mats.sm("cargo_contact")
	contact_plane=PlaneMesh.new()
	contact_plane.size=Vector2(2.,2.)
	add_child(fragile)
	fragile.bag=self
	# Stock staged by scene builders (bar, stalls, gardens and ship).
	for node in get_tree().get_nodes_in_group("cargo_stock"):
		if ch.is_ancestor_of(node):
			if loading: await loading.step()
			_stock(node,str(ch.get_path_to(node)),node.get_meta("cargo_stock"),staged,node.get_meta("checkout",Vector3.INF))
	_stock(vessel,"bridge",BRIDGE_STOCK,staged)
	for box in get_tree().get_nodes_in_group("recovery"):
		if not ch.is_ancestor_of(box):continue
		var key:=str(ch.get_path_to(box))
		var pt:=Vector3(0,.31,.51)
		var slot:={"group":key,"token":key,"host":box,"id":C.BOX,"pt":pt,"locker":true}
		groups[key]={"node":box,"slots":[slot],"centre":pt,"radius":1.,"trade":Vector3.INF,"ship":false}

	_prepare_equipment()

func _stock(host: Node3D, key: String, rows: Array, staged: bool, trade := Vector3.INF):
	var first := host.get_child_count()
	mount(host,key,rows,trade)
	if staged:
		# Only the new meshes, case bodies and fragile areas are ours.
		# Do not hide or disable the shelf, which may be part of the ship.
		for i in range(first,host.get_child_count()):
			sh.stage_branch(host.get_child(i))

func equip():
	process_mode=Node.PROCESS_MODE_PAUSABLE
	hud.show()

func _prepare_equipment():
	var layer:=CanvasLayer.new()
	layer.layer=10
	add_child(layer)
	hud=Control.new()
	hud.hide()
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.draw.connect(_draw)
	combat=preload("res://scripts/crew_combat.gd").new()
	add_child(combat)
	combat.setup(self)

func mount(host:Node3D,key:String,rows:Array,trade:=Vector3.INF):
	var cells:={}
	var slots:=[]
	var center:=Vector3.ZERO
	var radius:=0.
	var ship:bool=host==vessel or vessel.is_ancestor_of(host)
	for j in rows.size():
		var row:Array=rows[j]
		var id:int=row[0]
		var token:=key+"#"+str(j)
		if consumed.has(token):continue
		var support:=Transform3D(Basis(Y,float(row[2]) if row.size()>2 else 0.),row[1])
		var tr:=support
		var flat:bool=id==C.BOOK and row.size()>3 and row[3]=="cover_up"
		var aabb:AABB=models.get_mesh(id).get_aabb()
		if flat:
			# Centre the closed atlas on its back board. The pickup follows
			# the binding, while the occlusion patch stays on the tabletop.
			tr*=Transform3D(Basis(X,-PI*.5),Vector3(0,-aabb.position.z,aabb.get_center().y))
		var pos:Vector3=tr*aabb.get_center()
		# Aim at the crown protruding above the quilt collision box.
		if id==C.PILLOW:pos.y+=.064
		# The bar's counter and four booths share one inventory, but a
		# pendant above one table should not draw every bottle in the room.
		var block:=Vector3i((pos/8.).round())
		if not cells.has(block):cells[block]={}
		var kinds:Dictionary=cells[block]
		if not kinds.has(id):kinds[id]=[]
		var slot:={"group":key,"token":token,"id":id,"tr":tr,"pt":pos,"index":kinds[id].size(),"host":host}
		if flat:slot.support=support
		if id==C.BOX:
			var body:=Kit.col_box(host,aabb.size,pos,tr.basis.get_euler()*180./PI)
			slot.solid=body
			body.set_meta("loose_case",true)
		kinds[id].append(slot)
		slots.append(slot)
		center+=pos
	center/=maxi(slots.size(),1)
	for slot in slots:radius=maxf(radius,center.distance_to(slot.pt))
	var casters:=[]
	for block in cells:
		casters.append(_mount_cell(host,cells[block],ship))
	fragile.mount(host,key,slots,models)
	shadow_tick=0.
	groups[key]={"node":host,"slots":slots,"centre":center,"radius":radius,"trade":trade,"ship":ship,"casters":casters}

func bind_room(unit:Node3D,clad:MeshInstance3D,props:MeshInstance3D,wash:SpotLight3D,sleep:bool):
	var g:Dictionary=groups[str(unit.name)]
	var response:=Response.new(clad,props,wash,sleep)
	g.response=response
	if water_marks.has(str(unit.name)):
		var mark:Vector3=water_marks[str(unit.name)]
		response.leave_ring(mark,room_time-mark.y)
	# Initialise both halves before the first frame, including a re-stream
	# after collection or a replacement left on the bed.
	if sleep:response.update(g,drops,models,0,Vector3.ZERO,drop_revision)

func _mount_cell(host:Node3D,kinds:Dictionary,ship:bool)->Dictionary:
	var slots:=[]
	var meshes:Array[MultiMeshInstance3D]=[]
	var bounds:=AABB()
	for id in kinds:
		var batch:MultiMesh=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=models.get_mesh(id)
		batch.use_custom_data=not C.ARMS.has(id)
		var sole:=batch.mesh.get_aabb().position
		batch.instance_count=kinds[id].size()
		for slot in kinds[id]:
			batch.set_instance_transform(slot.index,slot.tr)
			if batch.use_custom_data:
				# A flat atlas rests on its back board, not the page edge.
				var plane:=Color(0.,0.,1.,-sole.z) if slot.has("support") else Color(0.,1.,0.,-sole.y)
				batch.set_instance_custom_data(slot.index,plane)
			slot.mm=batch
			if slots.is_empty():bounds.position=slot.pt
			bounds=bounds.expand(slot.pt)
			slots.append(slot)
		batch.visible_instance_count=batch.instance_count
		var instances:=MultiMeshInstance3D.new()
		instances.name="Loose_"+C.code(id)
		instances.multimesh=batch
		instances.material_override=Models.finish(id,material)
		instances.visibility_range_end=32.
		instances.layers=4 if ship else 1
		instances.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(instances)
		meshes.append(instances)
	_mount_contacts(host,slots,ship)
	return {"meshes":meshes,"point":bounds.get_center(),"radius":bounds.size.length()*.5,"active":false}

# Real silhouettes nearby, with hysteresis outside the close-up range.
# Keep the cheap contact pass at all quality levels. No duplicate meshes.
func _update_shadows():
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var quality:int=0 if game.targs.has("noshadow") else game.quality
	var distance:=14. if quality>=2 else 8.
	close_rooms.clear()
	for id in groups:
		var group:Dictionary=groups[id]
		if not group.has("casters") or not is_instance_valid(group.node):continue
		var host:Node3D=group.node
		var lit:bool=quality>0 and host.is_visible_in_tree()
		if group.has("response"):
			var r:Response=group.response
			var near:=eye.distance_squared_to(host.global_position)<100.
			if is_instance_valid(p):near=near or p.global_position.distance_squared_to(host.global_position)<36.
			if near:close_rooms.append(group)
			elif r.foam:r.foam.reset(r)
			r.update(group,drops,models,quality if near and lit and not game.targs.has("nogi") else 0,eye,drop_revision,lamp,p)
		for cell in group.casters:
			var reach:float=distance+cell.radius+(1.75 if cell.active else 0.)
			var active:bool=lit and eye.distance_squared_to(host.to_global(cell.point))<reach*reach
			if cell.active==active:continue
			cell.active=active
			for mesh in cell.meshes:
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if active else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_instance_valid(lamp) and lamp.shadow_enabled!=(quality>=2):
		lamp.shadow_enabled=quality>=2

# Footprints are the actual flat bases, not the silhouette of the goods.
# The tea handle, book ornament and vessel shoulders do not touch the table.
# Half width, half depth, corner radius, strength. Skip hanging/irregular items.
static func _footprint(id:int)->Color:
	match id:
		C.BOOK,C.MAP:return Color(.064,.0345,.005,.86)
		C.TEA:return Color(.054,.054,.054,.87)
		C.PLATE,C.MEAL:return Color(.062,.062,.062,.82)
		C.JAR:return Color(.091,.091,.091,.81)
		C.POT:return Color(.095,.095,.095,.81)
		C.FRUIT:return Color(.031,.031,.031,.74)
		C.PILLOW:return Color(.299,.216,.077,.74)
		C.GUIDE,C.MENU,C.SKETCH:return Color(.061,.011+.005*(id-C.GUIDE),.003,.76)
		C.BOX:return Color(.26,.195,.009,.79)
		C.BOTTLE,C.TONIC:return Color(.053,.053,.053,.81)
		C.SEED,C.REEF,C.CELL:return Color(.058,.058,.058,.77)
		C.TIN:return Color(.076,.076,.076,.77)
		C.COIL:return Color(.096,.096,.096,.78)
		C.GYRO:return Color(.114,.114,.114,.76)
	if id>=C.COFFEE and id<=C.BREW:
		var r:float=[.032,.031,.037,.034,.034,.030][id-C.COFFEE]
		return Color(r,r,r,.79)
	if id>=C.SOUP and id<=C.SALTS:
		var r:float=[.049,.061,.045,.054,.056,.040][id-C.SOUP]
		return Color(r,r,r,.74)
	if id>=C.COCOA and id<=C.NUTS:return Color(.05,.019,.003,.73)
	return Color.TRANSPARENT

func _mount_contacts(host:Node3D,slots:Array,ship:bool):
	var feet:=[]
	for slot in slots:
		var base:Dictionary=models.bases.get(slot.id,{})
		var flat:bool=slot.has("support")
		var foot:=Color(.064,.1435,.003,.89) if flat else _footprint(slot.id)
		var offset:=Vector3.ZERO
		if foot.a<=0. and base.has("foot"):
			foot=base.foot
			offset=base.offset
		if foot.a>0.:
			feet.append([slot,foot,offset,base.get("pigment",Color(.11,.075,.055))])
	if feet.is_empty():return
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.mesh=contact_plane
	# The fixed ceiling wash is in the same local frame as the furniture.
	# Do not invent a key direction on unlit shelves or the ship.
	var wash:SpotLight3D
	if host.name.begins_with("Suite_"):
		for child in host.get_children():
			if child is SpotLight3D:
				wash=child
				break
	batch.instance_count=feet.size()
	for i in feet.size():
		var slot:Dictionary=feet[i][0]
		var foot:Color=feet[i][1]
		var tr:Transform3D=slot.get("support",slot.tr)
		var margin:=clampf(minf(foot.r,foot.g)*1.18,.026,.168)
		var pigment:Color=feet[i][3]
		if wash:
			var ray:=tr.origin-wash.position
			var cosine:float=-wash.basis.z.dot(ray.normalized())
			if ray.y<-.12 and cosine>cos(deg_to_rad(wash.spot_angle)) and ray.length()<wash.spot_range:
				var local:=tr.basis.transposed()*ray
				var size:=models.get_mesh(slot.id).get_aabb().size
				var height:float=size.z if slot.has("support") else size.y
				var projected:=Vector2(local.x,local.z)*height/maxf(.1,-local.y-height)
				margin+=minf(.128,projected.length())*(1.-smoothstep(wash.spot_range*.83,wash.spot_range,ray.length()))
				pigment.a=(projected.angle()+PI)/TAU
		var plane:=tr.translated_local(feet[i][2]+Y*.0009).scaled_local(Vector3(foot.r+margin,1.,foot.g+margin))
		batch.set_instance_color(i,pigment)
		batch.set_instance_transform(i,plane)
		batch.set_instance_custom_data(i,foot)
		slot.contact_mm=batch
		slot.contact_index=i
	var patches:=MultiMeshInstance3D.new()
	patches.name="CargoContacts"
	patches.multimesh=batch
	patches.material_override=contact_mat
	patches.visibility_range_end=18.
	patches.layers=4 if ship else 1
	patches.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(patches)

func unmount(key:String):
	if is_same(offer_seat,groups.get(key)):offer_seat={}
	groups.erase(key)
	shadow_tick=0.
	if target.get("group","")==key:target={}
	sample=0.

func weight()->int:
	# Weapons ride on their own sling rig. Only what is in the pack counts.
	var total:=0
	for id in stock:
		if not C.ARMS.has(id):total+=C.weight(id)*int(stock[id])
	return total

func limit()->int:return C.LIMIT+(10000 if enabled.has(C.HARNESS) else 0)
func can_release(id:int)->bool:
	return id!=C.HARNESS or stock.get(id,0)>1 or weight()-C.weight(id)<=C.LIMIT

func can_fit(id:int)->bool:return C.ARMS.has(id) or weight()+C.weight(id)<=limit()

func awake()->bool:
	return is_instance_valid(p) and p==ch.pl and p.control and not p.passenger and p.mantle_t<0. and not ch.busy and not ch.finished and not game.hud.dialogue_active() and game.hud.mode=="tp" and not sh.lift_busy and sh.carry==null and not game.transitioning and not game.paused and not game.chart and not game.directory

func _aboard()->bool:
	if not is_instance_valid(p):return false
	var v:=vessel.to_local(p.global_position)
	return absf(v.x)<5.6 and v.y>-.6 and v.y<12. and v.z> -32. and v.z<41.

func _can_sit()->bool:
	return not offer_seat.is_empty() and is_instance_valid(offer_seat.node) and hand<0 and combat.weapon<0

func handle(event:InputEvent)->bool:
	if menu!=null:
		menu.handle(event)
		return true
	if awake() and not game.ui_mouse and delay<=0. and combat.handle(event):return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if combat.weapon<0 and Fragile.can_break(hand) and combat.active and awake() and delay<=0. and not combat.ring.open and not game.ui_mouse:
			toss=hand
			return true
	if not event is InputEventKey or not event.pressed or event.echo:return false
	if not awake() or game.ui_mouse or delay>0.:return false
	match event.keycode if event.keycode else event.physical_keycode:
		KEY_J:
			if combat.ring.open or combat.recovery>0.:return false
			if not event.shift_pressed and is_instance_valid(p.rest_target):
				p.rest_target=null
			elif not event.shift_pressed and _can_sit():
				return offer_seat.response.foam.sit(offer_seat.node,p)
			else:
				_refresh()
				_open(true)
		KEY_K:
			_refresh()
			_open()
			menu._act("tab7")
		KEY_I:
			_refresh()
			_open()
		KEY_C:
			_refresh()
			if hand>=0 or target.is_empty() or target.has("locker"):return false
			_open()
			menu.inspect_nearby()
		KEY_E:
			if hand>=0:hold(-1)
			else:_collect(false)
		KEY_Q:
			if hand>=0:hold(-1)
			else:_collect(true)
		KEY_X:
			_refresh()
			if nearby.size()>1:
				var index:=0
				for j in nearby.size():
					if nearby[j].token==target.get("token",""):index=j+1
				target=nearby[index%nearby.size()]
				locked=target.token
				cycle=2.65
		KEY_G:
			if hand>=0:pending=hand
			else:return false
		KEY_Z:
			if stock.has(C.SCAN):notify(activate(C.SCAN))
			else:return false
		_:return false
	return true

func _open(terminal:=false):
	game.sfx.play("tablet" if terminal else "bag",-5.)
	var layer:=CanvasLayer.new()
	layer.layer=26
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	menu=Terminal.new() if terminal else Screen.new()
	menu.bag=self
	layer.add_child(menu)
	get_tree().paused=true
	game.hud.hide()
	combat.panel.hide()
	guidance.hide()
	game.set_ui_mouse(true)
	game.take_mouse()
	hud.hide()
	menu.closed.connect(func():
		game.sfx.play("lock",-7.)
		menu=null
		combat.wait_release=true
		layer.queue_free()
		game.set_ui_mouse(false)
		game.take_mouse()
		game.hud.show()
		get_tree().paused=false
		delay=.14
		sample=0.)

# The slow scan only finds nearby hosts. Light and pressure feedback stay
# on the render clock, and never iterate the city's full inventory here.
func _feedback(dt:float):
	var high:bool=game.quality>=2 and not game.targs.has("noshadow") and not game.targs.has("nogi")
	beam_feedback.tick(self,dt,high)
	var cam:=get_viewport().get_camera_3d()
	var free:bool=awake() and hand<0 and combat.weapon<0
	if is_instance_valid(p):
		p.soft_depth=0.
		if not free:p.rest_target=null
	offer_seat={}
	for g:Dictionary in close_rooms:
		if not is_instance_valid(g.node) or g.node.is_queued_for_deletion():continue
		var unit:Node3D=g.node
		var r:Response=g.response
		if r.foam:
			r.foam.advance(r,unit,p,dt)
			if free and r.foam.can_sit(unit,p):offer_seat=g
		if cam:
			r.update(g,drops,models,2 if high and unit.is_visible_in_tree() else 0,cam.global_position,drop_revision,lamp,p)

# The first gravity mode of a cylindrical cup. Keep the motion in world
# space so turning on the spot does not turn the wave with the handle.
# Integrate the damped oscillator analytically for variable frame times.
class Slosh:
	var last := Vector3.INF
	var speed := Vector3.ZERO
	var slope := Vector3.ZERO
	var rate := Vector3.ZERO

	func sample(pose:Transform3D,dt:float,bowl:bool,bottle_radius:=0.) -> Vector2:
		var delta := pose.origin-last
		last=pose.origin
		if dt<.0001 or dt>.16 or delta.length_squared()>1.:
			speed=Vector3.ZERO
			slope=Vector3.ZERO
			rate=Vector3.ZERO
			return Vector2.ZERO
		var dv := (delta/dt-speed)*(1.-exp(-23.*dt))
		speed+=dv
		var up := pose.basis.y.normalized()
		var target := (-dv.slide(up)/(9.8*dt)).limit_length(.054)
		var radius := .136 if bowl else .0622
		if bottle_radius>0.: radius=bottle_radius
		var k := 1.841/radius
		var omega2 := 9.8*k*tanh(k*(.081 if bowl else .14))
		var damping := 4.7 if bowl else 3.64
		var w := sqrt(omega2-damping*damping)
		var c := cos(dt*w)
		var s := sin(dt*w)/w
		var attenuation := exp(-damping*dt)
		var offset := slope-target
		slope=target+attenuation*(offset*c+(rate+damping*offset)*s)
		rate=attenuation*(rate*c-(omega2*offset+damping*rate)*s)
		var local := pose.basis.orthonormalized().transposed()*slope
		# The lip pins the contact line. Leave clearance above the
		# underside of the inner glaze even when the courier sprints.
		return Vector2(local.x,local.z).limit_length(.064)

	func apply_to(item:MeshInstance3D,dt:float,bowl:bool,radius:float):
		var pose:=item.global_transform
		var tilt:=sample(pose,dt,bowl,radius)
		# Slope velocity is a quarter-cycle ahead of displacement. Keep
		# short returning waves moving as the main surface passes level.
		var recoil:=pose.basis.orthonormalized().transposed()*rate
		item.set_instance_shader_parameter(&"vessel_tilt",tilt)
		item.set_instance_shader_parameter(&"vessel_rate",Vector2(recoil.x,recoil.z).limit_length(1.4))

func _process(dt:float):
	room_time+=dt
	shadow_tick-=dt
	if shadow_tick<=0.:
		shadow_tick=.125
		_update_shadows()
	delay=maxf(delay-dt,0.)
	if not is_instance_valid(p) or p!=ch.pl:
		if fragile.is_physics_processing():fragile.clear()
		p=ch.pl
		held=null
		lamp=null
		if p:
			_make_light()
			_show_hand()
	var free:=awake()
	hud.visible=free
	if guidance.tracked:guidance.tick(self,free,dt)
	if is_instance_valid(p):p.actor.cargo_grip=(2 if hand in [C.BOX,C.PILLOW] else 1) if free and hand>=0 else 0
	if is_instance_valid(held):
		held.visible=free
		if not free: liquid_motion.last=Vector3.INF
		if free:
			var layer:=4 if _aboard() else 1
			if held.layers!=layer:held.layers=layer
			var wrist:Vector3=p.actor.prop_r.global_position
			var wide:=p.actor.cargo_grip==2
			if wide:wrist=(wrist+p.actor.J.wr_l.global_position)*.5
			var forward:Vector3=-p.actor.global_basis.z
			var bounds:=held.mesh.get_aabb()
			var at:Vector3=wrist+forward*.036+p.global_basis.y*.019
			held.position=p.actor.to_local(at)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
			var bottle:=hand==C.BOTTLE or hand==C.TONIC or (hand>=C.COFFEE and hand<=C.BREW)
			if hand==C.TEA or hand==C.MEAL or bottle:
				liquid_motion.apply_to(held,dt,hand==C.MEAL,bounds.size.x*.47 if bottle else 0.)
			# Retract when a bulkhead would intersect the freight.
			var reach:=.5*bounds.size.z
			if not _clear(at+forward*reach):
				held.visible=false
	if is_instance_valid(lamp):lamp.visible=free and enabled.has(C.LAMP)
	_feedback(dt)
	if not free:
		pending=-1
		toss=-1
		pickup=""
		target={}
		sample=0.
		return
	if starting:
		starting=false
		notify("J   Terminal      /      I   Backpack      /      K   Arsenal      /      Z   Survey      /      E   Collect",6.)
	boost=maxf(0.,boost-dt)
	p.cargo_pace=1.+(.12 if enabled.has(C.DRIVE) else 0.)+(.08 if boost>0. else 0.)
	if pickup!="":
		locked=pickup
		cycle=2.65
		_collect(grasp,pickup)
		pickup=""
	if pending>=0:
		_place(pending)
		pending=-1
	if toss>=0:
		if toss==hand and stock.has(hand) and menu==null and combat.weapon<0 and combat.active and not game.ui_mouse:
			if fragile.launch(hand):
				hold(-1)
				remove(toss)
				notify("Thrown   /   "+C.title(toss),.8)
			else:notify("Make room to throw   /   Item kept")
		toss=-1
	cycle-=dt
	fade=maxf(0.,fade-dt)
	sample-=dt
	if sample<=0.:_refresh()
	hud.queue_redraw()

func _clear(v:Vector3,own:StaticBody3D=null)->bool:
	var head:=p.global_position+p.global_basis.y*1.47
	# Stop just short of the prop. A wall, shelf back or shut door
	# between the captain and the object must still block the pickup.
	var ray:=PhysicsRayQueryParameters3D.create(head,v.move_toward(head,.025),1,[p.get_rid()])
	var hit:=p.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or (own!=null and hit.collider==own)

func _inside_drawer(slot:Dictionary)->bool:
	# The shallow backing collider stays on the freight crate.
	# Only the open face gives access, with the same obstruction test.
	if not slot.host.has_meta("drawer") or slot.has("locker"):return false
	var front:Vector3=slot.host.to_local(p.global_position)
	if front.z<.42:return false
	return _clear(slot.host.to_global(Vector3(slot.pt.x,slot.pt.y,.472)))

func _refresh():
	sample=.1
	nearby.clear()
	marks.clear()
	vendor=false
	target={}
	var scan:=enabled.has(C.SCAN)
	var eye:=p.global_position+p.global_basis.y*1.12
	var forward:Vector3=-p.cam.global_basis.z
	var reach:=(14. if enabled.has(C.ARRAY) else 9.) if scan else 2.75
	var candidates:=[]
	for key in groups:
		var cluster:Dictionary=groups[key]
		var node:Node3D=cluster.node
		if not is_instance_valid(node):continue
		var d2:=eye.distance_squared_to(node.to_global(cluster.centre))
		var extent:float=reach+cluster.radius+5.
		if d2>extent*extent or not node.is_visible_in_tree():continue
		if cluster.trade!=Vector3.INF:
			var till:=node.to_global(cluster.trade)
			if eye.distance_to(till)<2.88 and _clear(till):vendor=true
		var rad:float=reach+cluster.radius
		if d2>rad*rad:continue
		for slot in cluster.slots:
			var pos:=node.to_global(slot.pt)
			var dist:=eye.distance_to(pos)
			if dist>reach or p.cam.is_position_behind(pos):continue
			var direction:=pos-p.cam.global_position
			var aim:=forward.dot(direction.normalized())
			if aim<.56 or not p.cam.is_position_in_frustum(pos):continue
			if (pos-eye).normalized().dot(forward)<-.38 and dist>1.4:continue
			slot.score=dist+(1.-aim)*12.
			slot.dist=dist
			slot.pos=pos
			candidates.append(slot)
	candidates.sort_custom(func(a,b):return a.score<b.score)
	for slot in candidates:
		if not scan and slot.dist>2.75:continue
		if not _clear(slot.pos,slot.get("solid")) and not _inside_drawer(slot):continue
		if slot.dist<=2.75:nearby.append(slot)
		if scan and marks.size()<18:marks.append(slot)
	if not nearby.is_empty():target=nearby[0]
	if cycle>0.:
		for slot in nearby:
			if slot.token==locked:target=slot

func _collect(wield:bool,expected:=""):
	_refresh()
	if expected!="" and target.get("token","")!=expected:
		notify("Item no longer in reach")
		return
	if target.is_empty():
		notify("Move closer to a loose item   /   Z  Survey")
		return
	if target.has("locker"):
		_unlock(target)
		return
	var id:int=target.id
	if not can_fit(id):
		notify("Load limit reached   /   I  Manage backpack")
		return
	take_from_world(target)
	stock[id]=stock.get(id,0)+1
	if wield:hold(id)
	else:notify("+  "+C.title(id)+"     /     %d in pack"%stock[id])
	game.sfx.play("pickup",-6.)
	cycle=0.
	sample=0.
	target={}

# Picking up and shattering share the same persistent world transaction.
# Only a pickup credits the backpack.
func take_from_world(item:Dictionary):
	if item.has("solid"):
		item.solid.collision_layer=0
		item.solid.queue_free()
	if item.has("fragile_owner"):
		item.fragile_body.shape_owner_set_disabled(item.fragile_owner,true)
	var group:Dictionary=groups[item.group]
	if item.group.begins_with("drop/"):
		group.node.hide()
		group.node.queue_free()
		drops.erase(item.group)
		drop_revision+=1
		groups.erase(item.group)
	else:
		consumed[item.token]=true
		# Move the last visible instance into the gap. The inactive tail
		# contributes neither depth nor shadows, even at the host origin.
		var batch:MultiMesh=item.mm
		var last:=batch.visible_instance_count-1
		if item.index!=last:
			for slot in group.slots:
				if slot.mm==batch and slot.index==last:
					batch.set_instance_transform(item.index,slot.tr)
					if batch.use_custom_data:
						batch.set_instance_custom_data(item.index,batch.get_instance_custom_data(last))
					slot.index=item.index
					break
		batch.visible_instance_count=last
		if item.has("contact_mm"):
			item.contact_mm.set_instance_custom_data(item.contact_index,Color(0.,0.,0.,0.))
		if item.id==C.TEA and group.has("response"):
			var at:Vector3=item.tr.origin
			if absf(at.y-.47)<.002:
				water_marks[item.group]=Vector3(at.x,room_time,at.z)
				group.response.leave_ring(at,0.)
		group.slots.erase(item)
	if target.get("token","")==item.token:target={}
	nearby.erase(item)
	marks.erase(item)
	shadow_tick=0.
	sample=0.

func _unlock(slot:Dictionary):
	if not stock.has(C.TOOL):
		notify("Torque driver required   /   Check the bridge")
		return
	var box:Node3D=slot.host
	var data:Array=box.get_meta("drawer")
	var shutter:Node3D=data[0]
	var rows:=[]
	for i in 3:rows.append([data[1][i],Vector3((i-1)*.389,.036,.224)])
	var id:String=slot.group
	groups.erase(id)
	target={}
	locked=""
	sample=0.
	# Pull the shutter into the header. The loose parts can now be collected.
	var tween:=box.create_tween()
	tween.set_parallel()
	tween.tween_property(shutter,"scale:y",.01,.36)
	tween.tween_property(shutter,"position:y",.581,.36)
	tween.chain().tween_callback(func():
		shutter.hide()
		mount(box,id,rows)
		sample=0.)
	game.sfx.play("equip",-6.)
	notify("Drawer unlocked   /   E  Collect    X  Next")

func _make_light():
	lamp=SpotLight3D.new()
	lamp.light_color=Color("cce6ff")
	lamp.light_energy=6.
	lamp.spot_range=14.
	lamp.spot_angle=31.
	lamp.light_cull_mask=5
	lamp.shadow_caster_mask=5
	lamp.shadow_enabled=game.quality>=2 and not game.targs.has("noshadow")
	lamp.shadow_bias=.015
	lamp.shadow_normal_bias=.51
	lamp.shadow_blur=1.16
	lamp.light_size=.026
	lamp.light_volumetric_fog_energy=0.
	lamp.visible=false
	p.cam.add_child(lamp)
	lamp.position=Vector3(.22,.07,-.15)

func _show_hand():
	liquid_motion.last=Vector3.INF
	if is_instance_valid(held):
		held.hide()
		held.queue_free()
	held=null
	if hand<0 or not p:return
	var mesh:=models.get_mesh(hand)
	held=Kit.mi(p.actor,mesh,material)
	held.layers=4 if _aboard() else 1

func hold(id:int):
	if id>=0 and not stock.has(id):return
	if C.is_arm(id):
		notify(combat.equip(id))
		return
	if id>=0:combat.holster()
	hand=id
	game.sfx.play("equip" if id>=0 else "lock",-8.)
	_show_hand()
	notify("In hand   /   "+C.title(id) if hand>=0 else "Item stowed")

func remove(id:int,n:=1):
	stock[id]-=n
	if stock[id]<=0:
		stock.erase(id)
		if C.is_arm(id) and enabled.has(id):combat.unfit(id)
		enabled.erase(id)
		if hand==id:hold(-1)

func activate(id:int)->String:
	if not stock.has(id):return "Missing item"
	if C.is_arm(id):return combat.equip(id)
	if C.group(id)==1:
		if enabled.has(id):
			if id==C.HARNESS and weight()>C.LIMIT:return "Reduce load to 24 kg first"
			enabled.erase(id)
			game.sfx.play("power",-8.)
			return C.title(id)+" offline"
		enabled[id]=true
		game.sfx.play("scan" if id==C.SCAN else "equip",-7.)
		sample=0.
		return C.title(id)+" online"
	if C.group(id)==2:
		if boost>=300. and combat.hp>=100.:return "Boost already at maximum"
		combat.restore(healing(id))
		boost=minf(300.,boost+C.duration(id))
		remove(id)
		return "Sprint boost   /   %d s"%ceili(boost)
	hold(-1 if id==hand else id)
	return banner

func healing(id:int)->float:return C.healing(id)*(1.5 if enabled.has(C.TRIAGE) else 1.)
func offer(id:int)->int:return roundi(C.price(id)*(1.15 if enabled.has(C.BROKER) and not C.is_arm(id) else 1.))
func cost(id:int)->int:return ceili(C.price(id)*1.4)

func purchase(id:int)->String:
	if not vendor:return "Visit a shop counter to trade"
	if not C.group(id) in [2,3]:return "Out of stock"
	if not can_fit(id):return "Pack is full"
	if not sh._pay(cost(id)):return "Insufficient credits"
	stock[id]=stock.get(id,0)+1
	return "Purchased "+C.title(id)+"   /   -%d cr"%cost(id)

func sell(id:int)->String:
	if not vendor:return "Visit a shop counter to trade"
	if not stock.has(id):return "Missing item"
	if not can_release(id):return "Unload the frame first"
	var price:=offer(id)
	remove(id)
	sh._earn(price)
	game.sfx.play("trade",-6.)
	return "Sold "+C.title(id)+"   /   +%d cr"%price

func assemble(id:int)->String:
	if not C.FORMULAE.has(id):return "No blueprint"
	var plan:Dictionary=C.FORMULAE[id]
	var result:=weight()+C.weight(id)
	for item in plan:
		if stock.get(item,0)<plan[item]:return "Need "+C.title(item)
		result-=C.weight(item)*int(plan[item])
	if result>limit():return "Not enough space"
	for item in plan:remove(item,plan[item])
	game.sfx.play("repair",-4.)
	stock[id]=stock.get(id,0)+1
	return "Assembled   /   "+C.title(id)

func _placement(id:int)->Variant:
	if not p.is_on_floor() or p.passenger or p.mantle_t>=0.:return null
	var up:=p.global_basis.y
	var forward:=(-p.cam.global_basis.z).slide(up).normalized()
	if forward.length_squared()<.9:return null
	var basis:=Basis(forward.cross(up),up,-forward).orthonormalized()
	# Anything with a grip is laid down on its side.
	var lie:=Basis(Vector3.RIGHT,-PI*.5) if C.ARMS.has(id) else Basis.IDENTITY
	var aabb:=Transform3D(lie,Vector3.ZERO)*models.get_mesh(id).get_aabb()
	var space:=p.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1,[p.get_rid()])
	# Look down to place at your feet, forward to reach over a table.
	var distance:=clampf(1.52+p.cam.global_basis.z.dot(-up)*.89,.78,1.78)
	var aim:=p.global_position+forward*distance
	if sh.ops and not _aboard():
		var lp:=station.to_local(aim)
		if station.service.on_track(lp):return null
		for pad in sh.ops.PADS:
			if lp.distance_to(pad)<4.65:return null
		for stop in sh.lift.stops:
			if lp.distance_to(stop)<4.2:return null
	var height:float=-INF
	var low:float=INF
	var bed:Node3D
	var half:=aabb.size*.49
	for k in [Vector3.ZERO,Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1),Vector3(1,0,-1)]:
		ray.from=aim+basis*(half*k)+up*1.46
		ray.to=ray.from-up*1.89
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.dot(up)<.975 or not hit.collider is StaticBody3D:return null
		if hit.collider.has_meta("loose_case"):return null
		if id==C.PILLOW and k==Vector3.ZERO:
			var g:Dictionary=groups.get(str(hit.collider.name),{})
			if g.has("response") and g.response.bedroom and g.node==hit.collider:bed=g.node
		var h:float=(hit.position-aim).dot(up)
		height=maxf(height,h)
		low=minf(low,h)
	if height-low>.03:return null
	var centre:=aim+up*(height+.009+half.y)
	if not _clear(centre):return null
	var q:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=aabb.size+Vector3(.027,0,.027)
	q.shape=box
	q.transform=Transform3D(basis,centre)
	if not space.intersect_shape(q,1).is_empty():return null
	for g in groups.values():
		if not is_instance_valid(g.node) or centre.distance_to(g.node.to_global(g.centre))>g.radius+1.:continue
		for other in g.slots:
			var delta:Vector3=basis.inverse()*(centre-g.node.to_global(other.pt))
			var span:Vector3=half+models.get_mesh(other.id).get_aabb().size*.5
			if absf(delta.y)<span.y and Vector2(delta.x,delta.z).length()<maxf(span.x,span.z):return null
	# The collision box represents the top of the quilt. At the head of
	# the bed a returned pillow belongs on the lower, compressible sheet.
	if bed:
		var local:=bed.to_local(centre)
		var rest:=Response.rest(1. if local.x>=0. else -1.)
		if Vector2(local.x,local.z).distance_to(Vector2(rest.origin.x,rest.origin.z))<.34:
			var response:Response=groups[str(bed.name)].response
			if response.occupied[int(local.x>=0.)]>.5:return null
			return bed.global_transform*rest
	return Transform3D(basis*lie,centre-basis*aabb.get_center())

func _place(id:int):
	if not stock.has(id):return
	if not can_release(id):
		notify("Unload the frame first")
		return
	var tr:Variant=_placement(id)
	if tr==null:
		game.sfx.play("denied",-10.)
		notify("Find a clear, level surface   /   Item kept")
		return
	var holder:=Node3D.new()
	var parent:Node3D=vessel if _aboard() else station
	parent.add_child(holder)
	holder.global_transform=tr
	next_drop+=1
	game.sfx.play("place",-5.)
	var key:="drop/"+str(next_drop)
	mount(holder,key,[[id,Vector3.ZERO]])
	drops[key]=groups[key]
	drop_revision+=1
	if id==hand:hold(-1)
	remove(id)
	notify("Placed   /   "+C.title(id))
	sample=0.

func notify(text:String,seconds:=2.45):
	banner=text
	fade=seconds

func _draw():
	var k:=minf(hud.size.y/900.,hud.size.x/1440.)
	if k<=0. or not awake():return
	hud.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	var size:=hud.size/k
	var ice:=Color("b0d6ed")
	var red:=Color("ff4057")
	var ink:=Color("060f1ef2")
	for slot in marks:
		if not is_instance_valid(slot.host) or not groups.has(slot.group) or not slot.host.is_visible_in_tree():continue
		if target.get("token","")==slot.token:continue
		var point:=p.cam.unproject_position(slot.host.to_global(slot.pt))/k
		var d:=clampf(9.-slot.dist*.64,3.,7.)
		var diamond:=PackedVector2Array([point-Vector2.DOWN*d,point+Vector2.RIGHT*d,point+Vector2.DOWN*d,point-Vector2.RIGHT*d,point-Vector2.DOWN*d])
		hud.draw_polyline(diamond,Color("021224a1"),3.5,true)
		hud.draw_polyline(diamond,Color(ice,.86),1.35,true)
	var active:=hand<0 and not target.is_empty() and is_instance_valid(target.host)
	# Keep the aiming point clear when a small bottle fills the sights.
	if active and combat.weapon>=0 and Fragile.can_break(target.id):active=false
	if active or hand>=0:
		var id:int=target.id if active else hand
		var drawer:=active and target.has("locker")
		var label:="Service drawer" if drawer else C.title(id)
		var keys:="E  Take     Q  Hold     C  Inspect"+("     X  Next" if nearby.size()>1 else "")
		var point:=Vector2(size.x-432.,size.y-285.)
		var caption:="IN HAND     /     "+C.code(id)
		if active:
			var focus:=p.cam.unproject_position(target.host.to_global(target.pt))/k
			var left:=focus.x>size.x*.61
			point.x=clampf(focus.x+(-487. if left else 105.),50.,size.x-432.)
			point.y=clampf(focus.y-131.,197.,size.y-315.)
			var attach:=point+Vector2(382. if left else 0.,59.)
			var dir:=-1. if left else 1.
			var pipe:=PackedVector2Array([focus,Vector2(focus.x+dir*59.,attach.y),attach])
			hud.draw_polyline(pipe,Color("0b1426bd"),3.5,true)
			hud.draw_polyline(pipe,Color("ecf5ff"),1.45,true)
			hud.draw_circle(focus,8.,ink)
			hud.draw_circle(focus,5.,red)
			hud.draw_circle(focus,11.,Color.WHITE,false,1.4,true)
			caption=C.code(id)+"    /    %d G    /    %d CR"%[C.weight(id),offer(id)]
			if Fragile.can_break(id):caption=C.code(id)+"  /  %d G  /  %d CR  /  FRAGILE"%[C.weight(id),offer(id)]
			if drawer:
				caption="RECOVERY   /   LOCKED"
				keys="E   Unlock with torque driver" if stock.has(C.TOOL) else "Requires torque driver"
			elif not can_fit(id):keys="Pack full      C  Inspect      I  Manage"
		elif Fragile.can_break(hand):
			caption="IN HAND   /   "+C.code(id)+"   /   FRAGILE"
			keys="LMB  Throw      G  Place      E  Stow"
			hud.draw_circle(size*.5,3.,ink)
			hud.draw_circle(size*.5,1.7,Color.WHITE)
		else:keys="E  Stow      G  Place      I  Backpack"
		var end:=point+Vector2(382,111)
		hud.draw_colored_polygon([point,point+Vector2.RIGHT*382,end-Vector2.DOWN*13,end-Vector2.RIGHT*13,point+Vector2.DOWN*111],ink)
		hud.draw_rect(Rect2(point,Vector2(4,73)),red)
		hud.draw_string(Ui.mono,point+Vector2(19,24),caption,0,351,14,ice)
		hud.draw_string(Ui.head,point+Vector2(18,57),label.to_upper(),0,350,25,Color.WHITE)
		hud.draw_line(point+Vector2(18,71),point+Vector2(360,71),Color("345371"))
		hud.draw_string(Ui.body_m,point+Vector2(19,98),keys,0,351,18,Color("e3eef6"))
	var terminal_key := "Shift+J" if is_instance_valid(p.rest_target) or _can_sit() else "J"
	var info:="%s   TERMINAL     I   PACK    %05.2f kg"%[terminal_key,weight()*.001]
	if combat.weapon<0:info+="    K   ARSENAL"
	if boost>0.:info+="    +%ds"%ceili(boost)
	if enabled.has(C.SCAN):info+="    SCAN 14M" if enabled.has(C.ARRAY) else "    SCAN 9M"
	if vendor:info+="    TRADE"
	if is_instance_valid(p.rest_target):info+="    J  STAND"
	elif _can_sit():info+="    J  SIT"
	var w:=Ui.mono.get_string_size(info,0,-1,14).x
	var at:=Vector2(size.x-75.-w,size.y-115.)
	if combat.weapon<0:
		hud.draw_rect(Rect2(at,Vector2(w+30,32)),Color("07121ecf"))
		hud.draw_string(Ui.mono,at+Vector2(15,22),info,0,-1,14,ice)
	if fade>0.:
		var tw:=Ui.body_m.get_string_size(banner,0,-1,20).x
		var q:=Vector2((size.x-tw)*.5,155.)
		hud.draw_rect(Rect2(q-Vector2(16,25),Vector2(tw+32,36)),Color(.02,.05,.08,.88*minf(fade*3.,1.)))
		hud.draw_string(Ui.body_m,q,banner,0,-1,20,Color(ice,minf(fade*3.,1.)))
