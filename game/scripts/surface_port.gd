extends CanvasLayer
## The boarding fix is stored in planetary coordinates. Streamed chunks
## can rebase many times without moving the port to follow the player.
const Plan = preload("res://scripts/planet_routes.gd")
const City = preload("res://scripts/vesper/plan.gd")
var world
var source := -1
var target := -1
var anchor := Vector3.ZERO
var walker: PlayerTP
var overlay:=Control.new()
var sfx: Sfx
var quality := 2
var handoff := false
var arriving := false
var elapsed := .0
var view: Camera3D
var craft: Vessel
var departing := false

func _ready() -> void:
	name="SurfacePort"
	layer=8
	Ui.init()
	world=get_parent()
	source=Plan.SCENES.find(world.scene_file_path)
	if world.scene_file_path.ends_with("jinglan_photo.tscn"):source=1
	walker=world.player if source==0 else world.walker
	sfx=world.sfx
	anchor=walker.global_position+_shift()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw)
	var root:=get_tree().root
	arriving=root.get_meta("planet_entry",-1)==source
	if arriving:
		root.remove_meta("planet_entry")
		handoff=true
	set_process(arriving)
	overlay.visible=arriving

func _shift() -> Vector3:
	if source==0:return City.offset(world.origin)
	return Vector3(world.offset.x,0,world.offset.y)

func _open() -> bool:
	return world.hud.open if source==0 else world.overlay.show_map

func _range() -> float:
	return walker.global_position.distance_to(anchor-_shift())

func _can_board() -> bool:
	if target<0 or _open() or _range()>8. or not walker.control:return false
	if source==0:return not world.visits.inside and not world.hud.aerial
	if source==1 and (world.mounts.mode!="foot" or world.skylife.flying):return false
	return not world.overhead

func route_origin() -> int:return source
func route_target() -> int:return target
func allow_clear() -> bool:return true

func plot_course(id:int) -> void:
	target=id
	if source==0:
		if world.hud.aerial:world._aerial(false)
		world.hud.show_map(false)
	elif world.overlay.show_map:world._toggle_map()
	overlay.visible=id>=0
	set_process(id>=0)
	sfx.play("select",-6.)

func _input(e:InputEvent) -> void:
	if handoff:
		get_viewport().set_input_as_handled()
		return
	if target<0 or not e is InputEventKey or not e.pressed or e.echo:return
	if e.keycode!=KEY_F and e.physical_keycode!=KEY_F:return
	if not _can_board():return
	get_viewport().set_input_as_handled()
	handoff=true
	elapsed=.0
	walker.control=false
	sfx.play("lock",-4.)
	_camera()

func _camera() -> void:
	# Keep the original street visible below the climb. The port's orbital
	# scene takes over once the launch camera has cleared the skyline.
	view=Camera3D.new()
	view.far=4400.
	view.fov=58.
	world.add_child(view)

func _lift() -> void:
	craft=Vessel.new()
	await craft.build(self,false)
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
		if (world.loading if source==0 else world.arriving):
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
			set_process(false)
		return
	overlay.visible=handoff or not _open()
	if handoff and not departing:
		elapsed+=minf(dt,.09)
		if elapsed>=.56:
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
		if elapsed>=4.26:
			departing=true
			Plan.launch(get_tree(),source,target)
	overlay.queue_redraw()

func _draw() -> void:
	if target<0 and not arriving:return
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
	if not camera:return
	var pt:=anchor-_shift()+Vector3.UP*2.1
	var dist:=_range()
	var label:="F    BOARD KESTREL" if _can_board() else ("RETURN ON FOOT" if dist<=8. else "KESTREL    %d M"%int(dist))
	var pos:=Vector2(frame.x*.5,151.)
	if dist>8.:
		var p:=camera.unproject_position(pt)/k
		if camera.is_position_behind(pt):
			p=frame*.5+(frame*.5-p).normalized()*frame.length()
		pos=p.clamp(Vector2(200,150),frame-Vector2(200,238))
	var ink:=Color(.005,.012,.028,.8)
	Ui.hgrad(overlay,Rect2(pos-Vector2(181,34),Vector2(181,72)),Color(ink,0),ink)
	Ui.hgrad(overlay,Rect2(pos-Vector2(0,34),Vector2(181,72)),ink,Color(ink,0))
	Ui.text(overlay,pos-Vector2(171,7),label,22,Ui.TXT,Ui.head,HORIZONTAL_ALIGNMENT_CENTER,342)
	Ui.text(overlay,pos+Vector2(-171,22),"TO  "+Plan.WORLDS[target],16,Ui.ACC_HI,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,342)
	overlay.draw_arc(pos+Vector2(0,48),6,0,TAU,4,Ui.ACC,1.8,true)
