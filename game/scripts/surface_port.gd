extends CanvasLayer
## The boarding fix is stored in planetary coordinates. Streamed chunks
## can rebase many times without moving the port to follow the player.
const Plan = preload("res://scripts/planet_routes.gd")
const City = preload("res://scripts/vesper/plan.gd")
const BOARD_RANGE := 8.
var site: Script
var beacon: Node3D
var time := .0
var local_action := false
var next_query := .0
var world
var source := -1
var target := -1
var anchor := Vector3.ZERO
var walker: PlayerTP
var overlay:=Control.new()
var sfx: Sfx
const Fleet = preload("res://scripts/ship_roster.gd")
var ship_index := 0
var quality := 2
var handoff := false
var arriving := false
var elapsed := .0
var view: Camera3D
var craft: Vessel
var departing := false
var _shell: Vessel
var _shell_ready := false
var _orbit: Node
var _orbit_ready := false
var _slice_start := 0
var _requested: Array[String] = []
var _fittings := {}
var _covered_view: Viewport

func _init(landmark:Script) -> void:
	site=landmark

func _ready() -> void:
	name="SurfacePort"
	layer=8
	Ui.init()
	world=get_parent()
	source=Plan.SCENES.find(world.scene_file_path)
	if world.scene_file_path.ends_with("jinglan_photo.tscn"):source=1
	walker=world.player if source==0 else world.walker
	sfx=world.sfx
	anchor=walker.global_position+_shift()+site.offset(world).rotated(Vector3.UP,deg_to_rad(walker.yaw))
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw)
	var root:=get_tree().root
	arriving=root.get_meta("planet_entry",-1)==source
	if arriving:
		root.remove_meta("planet_entry")
		if root.has_meta(&"relay_ship"):
			ship_index = root.get_meta(&"relay_ship")
			root.remove_meta(&"relay_ship")
		handoff=true
		# The approach card is opaque. Do not repeatedly render half-built
		# terrain or stall the text meshes on a GPU readback of that scene.
		if source in [1,2] and not root.disable_3d:
			_covered_view=root
			root.disable_3d=true
		_prepare_shell()
	overlay.visible=arriving
	# The art and lettering live with the streets that supply their materials.
	# Keep just this boarding point independent of the local streaming grid.
	beacon=site.build(world)
	beacon.name="KestrelBoarding"
	beacon.position=anchor-_shift()
	beacon.hide()
	world.add_child(beacon)

func _track_beacon(dt:float) -> void:
	var pos:=anchor-_shift()
	if not beacon.position.is_equal_approx(pos):beacon.position=pos
	beacon.visible=walker.global_position.distance_squared_to(pos)<110.*110.
	if source==1 and beacon.visible:
		beacon.get_meta("lamps").visible=world.district.lamps_on
	time+=dt

func _shift() -> Vector3:
	if source==0:return City.offset(world.origin)
	return Vector3(world.offset.x,0,world.offset.y)

func _open() -> bool:
	return world.hud.open if source==0 else world.overlay.show_map

func _range() -> float:
	if not is_instance_valid(walker) or not walker.is_inside_tree():return INF
	return walker.global_position.distance_to(anchor-_shift())

func _loading() -> bool:
	return world.loading if source==0 else world.arriving

func _can_board() -> bool:
	if handoff or _loading() or _open() or not is_instance_valid(walker):return false
	if _range()>BOARD_RANGE or not walker.control:return false
	if source==0:return not world.visits.inside and not world.hud.aerial and not world.visits.selecting
	if source==1 and (world.mounts.mode!="foot" or world.skylife.flying):return false
	return not world.overhead and not world.free_pointer

func _other_use() -> bool:
	# A plotted departure is explicit. Otherwise give nearby doors and
	# people priority outside the immediate reach of the boarding link.
	if target>=0 or _range()<2.:return false
	if source==0:return world.visits.ready_door or world.visits.ready_lift
	if source==1:return not world.folk.nearest(2.5).is_empty()
	return false

func route_origin() -> int:return source
func route_target() -> int:return target
func allow_clear() -> bool:return true

func _board_plan() -> void:
	if source==0:world.hud.show_map(true)
	else:world._toggle_map()
	var panel:=Plan.new()
	panel.director=self
	panel.begin_boarding(_launch)
	panel.cancelled.connect(_close_board)
	var hud:Control=world.hud if source==0 else world.overlay
	hud.add_child(panel)

func _close_board() -> void:
	if source==0:world.hud.show_map(false)
	elif world.overlay.show_map:world._toggle_map()

func plot_course(id:int) -> void:
	target=id
	next_query=0.
	if source==0:
		if world.hud.aerial:world._aerial(false)
	else:world.overhead=false
	_close_board()
	sfx.play("select",-6.)

func _input(e:InputEvent) -> void:
	if handoff:
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	if e.keycode!=KEY_F and e.physical_keycode!=KEY_F:return
	if not _can_board() or _other_use():return
	get_viewport().set_input_as_handled()
	if target<0:_board_plan()
	else:_launch()

func _launch() -> void:
	if target<0 or not _can_board():return
	handoff=true
	overlay.show()
	elapsed=.0
	walker.control=false
	sfx.play("lock",-4.)
	_camera()
	_prepare_shell()

# Reuse the chapter builder's yield points. Keep all node and viewport
# creation on the main thread and out of the active world until the cut.
func step(_fraction := 0., _caption := "") -> void:
	if Time.get_ticks_usec()-_slice_start >= 2000:
		await get_tree().process_frame
		_slice_start=Time.get_ticks_usec()

func _prepare_shell() -> void:
	_shell_ready=false
	# In a chapter excursion the suspended game already holds these
	# resources. Standalone ports can read them during the existing fade.
	var paths:=Vessel.flight_assets()
	if not arriving:paths.append(Plan.ORBIT)
	for path in paths:
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path)==OK:
			_requested.append(path)
	await get_tree().process_frame
	var held:Array[Resource]=[]
	while not _requested.is_empty():
		var path:=_requested.back() as String
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			continue
		held.append(ResourceLoader.load_threaded_get(path))
		_requested.pop_back()
	_slice_start=Time.get_ticks_usec()
	_shell=Vessel.new()
	await _shell.build(self,false,self,false)
	_shell_ready=true
	if arriving:return
	await get_tree().process_frame
	_slice_start=Time.get_ticks_usec()
	_orbit=load(Plan.ORBIT).instantiate()
	await _orbit.prepare_orbit(self)
	_orbit_ready=true

# RelayForge hands over a private ImporterMesh. No node or material is
# touched on a worker. Pack the reusable interior only after the last upload.
func schedule_lods(source_mesh:ImporterMesh, instance:MeshInstance3D, _slot:String) -> void:
	var job:=WorkerThreadPool.add_task(source_mesh.generate_lods.bind(55.,-1.,[]))
	_fittings[job]=[source_mesh,instance]

func finish_fittings() -> void:
	for job in _fittings.keys():
		if DisplayServer.get_name()!="headless":
			while not WorkerThreadPool.is_task_completed(job): await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(job)
		var entry:Array=_fittings[job]
		entry[1].mesh=entry[0].get_mesh()
		_fittings.erase(job)
		await step()

func _restore_view() -> void:
	if is_instance_valid(_covered_view):
		_covered_view.disable_3d=false
		_covered_view=null

func _exit_tree() -> void:
	_restore_view()
	for job in _fittings: WorkerThreadPool.wait_for_task_completion(job)
	_fittings.clear()
	for path in _requested:ResourceLoader.load_threaded_get(path)
	_requested.clear()
	if is_instance_valid(_shell): _shell.free()
	if is_instance_valid(_orbit): _orbit.free()

func _camera() -> void:
	# Keep the original street visible below the climb. The port's orbital
	# scene takes over once the launch camera has cleared the skyline.
	view=Camera3D.new()
	view.far=4400.
	view.fov=58.
	world.add_child(view)

func _lift() -> void:
	craft=_shell
	_shell=null
	world.add_child(craft)
	craft.set_mode("flight" if arriving else "hover",true)
	craft.set_engines(true)
	craft.set_mode("hover" if arriving else "flight")
	if source==0:
		world.hud.hide()
		world.hud.hide_hud=true
	else:world.overlay.hide()
	view.make_current()
	sfx.play("ignite",-4.,1.1)

func _process(dt:float) -> void:
	if arriving:
		# Render the last part under the card, including the first full
		# street frame. The descent and the walk camera are never skipped.
		if _covered_view and (not _loading() or world.overlay.progress>=.78):
			_restore_view()
			overlay.queue_redraw()
			return
		if _loading() or not _shell_ready:
			overlay.queue_redraw()
			return
		if not view:
			walker.control=false
			_camera()
			_lift()
		elapsed+=minf(dt,.09)
		var f:=clampf(elapsed/3.45,0.,1.)
		var port:=anchor-_shift()
		var level:=303. if source==0 else 134.
		var descend:=(1.-f)*(1.-f)
		craft.global_position=port+Vector3(0.,level+descend*137.,277.*descend)
		craft.rotation=Vector3(-.39*descend,.0,.19*sin(PI*f))
		craft.base_throttle=.87-.58*f
		var rise:=36. if source==0 else .0
		view.global_position=craft.global_position+Vector3(71.-101.*f,50.+11.*f+rise,79.+56.*f)
		view.look_at(craft.global_position+Vector3(0,0,-8.))
		overlay.show()
		overlay.queue_redraw()
		if elapsed>3.45:
			handoff=false
			arriving=false
			walker.cam.make_current()
			walker.control=true
			if source==0:
				world.weather.last=Vector2i.MAX
				world.hud.hide_hud=false
				world.hud.show()
			else:world.overlay.show()
			view.queue_free()
			craft.queue_free()
			view=null
			craft=null
			# Fade away over the walking camera, keeping the final cut hidden.
			overlay.hide()
			var reveal:=ColorRect.new()
			reveal.color=Ui.BG
			reveal.mouse_filter=Control.MOUSE_FILTER_IGNORE
			add_child(reveal)
			reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var fade:=create_tween()
			fade.tween_property(reveal,"modulate:a",.0,.55)
			fade.tween_callback(reveal.queue_free)
		return
	if not is_instance_valid(walker) or not walker.is_inside_tree():
		walker=world.player if source==0 else world.walker
	# A district jump can detach the previous walker before it is freed.
	# Keep the marker hidden until the replacement has a world transform.
	if not is_instance_valid(walker) or not walker.is_inside_tree() or _loading():
		overlay.hide()
		beacon.hide()
		return
	_track_beacon(dt)
	# The NPC query can sync the town. Keep it outside drawing and refresh
	# at low frequency for hints, then check again on the actual keypress.
	if beacon.visible and time>=next_query:
		next_query=time+.13
		local_action=_can_board() and _other_use()
	var hidden:bool=(world.hud.hide_hud or world.visits.selecting or world.visits.chart) if source==0 else not world.overlay.visible
	overlay.visible=handoff or (not hidden and not _open())
	if handoff and not departing:
		elapsed+=minf(dt,.09)
		if elapsed>=.56 and not _shell_ready:
			# The existing cover is fully opaque here on a slow disk.
			elapsed=.56
		elif elapsed>=.56:
			if not craft:_lift()
			var t:=clampf((elapsed-.56)/3.7,0.,1.)
			var port:=anchor-_shift()
			var height:=303. if source==0 else 126.
			craft.global_position=port+Vector3(0.,height+t*t*245.,-230.*t*t)
			craft.rotation=Vector3(.05+.82*smoothstep(.06,.83,t),.0,-.2*sin(PI*t))
			craft.base_throttle=.45+.55*t
			var camera_y:=height+44.-t*21.+t*t*165.
			if source==0:camera_y=height+93.+t*t*246.
			view.global_position=port+Vector3(-91.+62.*t,camera_y,91.-175.*t*t)
			view.look_at(craft.global_position)
		if elapsed>=4.26 and _orbit_ready:
			departing=true
			var next := _orbit
			_orbit=null
			if Plan.launch(get_tree(),source,target,next)!=OK:
				next.free()
				departing=false
				_orbit_ready=false
				walker.cam.make_current()
				walker.control=true
				if source==0:
					world.hud.hide_hud=false
					world.hud.show()
				else:world.overlay.show()
				view.queue_free()
				view=null
				craft.queue_free()
				craft=null
				handoff=false
				push_error("Unable to start orbital flight")
	overlay.queue_redraw()

func _draw() -> void:
	var frame:=overlay.size
	var k:=minf(frame.x/1600.,frame.y/900.)
	if k<=0.:return
	overlay.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	frame/=k
	if arriving and not view:
		var progress:float=world.hud.level if source==0 else world.overlay.progress
		var point:=Vector2(84.,frame.y-115.)
		overlay.draw_rect(Rect2(Vector2.ZERO,frame),Ui.BG)
		Ui.text(overlay,point-Vector2(0,77),"FINAL APPROACH   /   "+Plan.WORLDS[source],19,Ui.ACC_HI,Ui.mono)
		Ui.text(overlay,point,Plan.PORTS[source].to_upper(),66,Ui.TXT,Ui.title)
		point.y+=42.
		overlay.draw_rect(Rect2(point,Vector2(356,2)),Color(Ui.TXT2,.31))
		overlay.draw_rect(Rect2(point,Vector2(356.*clampf(progress,0.,1.),2)),Ui.ACC)
		return
	if arriving:
		var veil:=1.-smoothstep(.0,.65,elapsed)+smoothstep(2.87,3.43,elapsed)
		overlay.draw_rect(Rect2(Vector2.ZERO,frame),Color(Ui.BG,veil))
		return
	if handoff:
		var mask:=1.-smoothstep(.57,1.13,elapsed) if elapsed>=.56 else smoothstep(.0,.54,elapsed)
		if elapsed>=3.5:mask=smoothstep(3.5,4.25,elapsed)
		overlay.draw_rect(Rect2(Vector2.ZERO,frame),Color(Ui.BG,mask))
		return
	var camera:=get_viewport().get_camera_3d()
	if not camera or not is_instance_valid(walker) or not walker.is_inside_tree():return
	var dist:=_range()
	var paper:=Color("ecf7f9")
	var accent:=Color("75e5f1")
	var ink:=Color("061520",.86)
	var face:Font=Ui.head
	if source==1:
		paper=world.overlay.IVORY
		accent=world.overlay.GOLD
		ink=Color(world.overlay.DARK,.84)
		face=world.overlay.chinese
	elif source==2:
		paper=world.overlay.PAPER
		accent=world.overlay.GOLD
		ink=Color(world.overlay.INK,.87)
		face=world.overlay.serif

	if dist<=BOARD_RANGE:
		# Leave the lettering, sightlines and sky clear at the boarding point.
		var action:=_instruction()
		var aux:="P   规划航线" if source==1 else "P   Flight plan"
		if target>=0:
			aux="前往  "+["维斯珀","镜岚","布鲁梅尔","中继站"][target] if source==1 else "To  "+Plan.WORLDS[target].capitalize()
		if source==0:aux=aux.to_upper()
		var mid:=Vector2(frame.x*.5,frame.y-168.)
		var px:=24 if source==1 else 22
		var a:=Ui.tw(action,px,face)
		var b:=Ui.tw(aux,px-2,face)
		var width:=a+b+60.
		var split:=mid+Vector2((a-b)*.5,0)
		Ui.band(overlay,Rect2(mid-Vector2(width*.5+111.,34.),Vector2(width+222.,68.)),ink,.22)
		if source==1:
			overlay.draw_rect(Rect2(split-Vector2(5.5,6.),Vector2(11,12)),world.overlay.RED)
			overlay.draw_rect(Rect2(split-Vector2(3.5,4.),Vector2(7,8)),accent,false,1.)
		elif source==2:
			for side:float in [-1.,1.]:
				var v:=mid+Vector2(0,side*21.)
				Ui.hgrad(overlay,Rect2(v-Vector2(width*.68,0),Vector2(width*.68,1.)),Color(accent,0),accent)
				Ui.hgrad(overlay,Rect2(v,Vector2(width*.68,1.)),accent,Color(accent,0))
			overlay.draw_arc(split,4.,0.,TAU,5,accent,1.5,true)
		else:
			overlay.draw_line(split-Vector2(0,10),split+Vector2(0,10),accent,1.5,true)
		_text(split-Vector2(30.+a*.5,-7.),action,px,paper,face)
		_text(split+Vector2(30.+b*.5,7.),aux,px-2,accent,face)
		return

	var pt:=beacon.to_global(site.MARK)
	var p:=camera.unproject_position(pt)/k
	var centre:=frame*.5
	if camera.is_position_behind(pt):
		var d:=(centre-p).normalized()
		p=centre+(Vector2.RIGHT if d.is_zero_approx() else d)*frame.length()
	var tip:=p.clamp(Vector2(166,204),frame-Vector2(166,185))
	var edge:=tip.distance_to(p)>3.
	for color in [ink,accent]:
		var weight:=5. if color==ink else 2.
		if edge:
			var dir:=(p-tip).normalized()
			var q:=tip+dir*6.
			overlay.draw_polyline(PackedVector2Array([q+dir.orthogonal()*6.,q+dir*13.,q-dir.orthogonal()*6.]),color,weight,true)
		else:overlay.draw_arc(tip,7.,0.,TAU,5,color,weight,true)
	var measure:="%.1f km"%(dist*.001) if dist>=1000. else "%d m"%ceili(dist)
	var label:=String(Fleet.SHIPS[ship_index].name)+"   "+measure
	if source==1:label="云舟驿   "+measure.replace("km","公里").replace(" m"," 米")
	elif source==0:label=label.to_upper()
	var pos:=tip-Vector2(0,42 if edge else 29)
	Ui.band(overlay,Rect2(pos-Vector2(148,22),Vector2(296,44)),ink,.3)
	_text(pos+Vector2(0,7),label,20,paper,face)

func _instruction() -> String:
	if _can_board():
		if local_action:return "靠近驿灯" if source==1 else "Move closer to the stop"
		var craft_name := String(Fleet.SHIPS[ship_index].name)
		return ["F   BOARD "+craft_name.to_upper(),"F   登上"+("红隼号" if ship_index==0 else craft_name),"F   Board "+craft_name][source]
	if source==0:return "B   RETURN TO STREET" if world.hud.aerial else "EXIT TO STREET"
	if world.free_pointer:return "点击继续" if source==1 else "Click to resume"
	if world.overhead:return "G   返回地面" if source==1 else "G   Return to street"
	if source==1:
		if world.skylife.flying:return "K   收起纸鸢"
		var mounts:={"horse":"H   下马","boat":"B   离舟","sword":"R   收剑"}
		return mounts.get(world.mounts.mode,"步行至驿灯")
	return "Return on foot"

func _text(at:Vector2, value:String, px:int, color:Color, font:Font) -> void:
	at.x-=Ui.tw(value,px,font)*.5
	overlay.draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("030915",.78))
	Ui.text(overlay,at,value,px,color,font,0,-1,0.)
