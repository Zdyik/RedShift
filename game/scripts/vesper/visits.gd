extends Control
## Door proximity, elevator and indoor streaming use the active block's frame.
## No second street scene, separate station state or permanent room per address.
const Access = preload("res://scripts/vesper/access.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Portal = preload("res://scripts/vesper/portal.gd")
const Interior = preload("res://scripts/vesper/interior.gd")
const BASE := Color("08141f")
const MUTED := Color("b2c9d8")
const LIFT_TIME := .76
var nearby := preload("res://scripts/vesper/nearby.gd").new()
var directory := preload("res://scripts/vesper/directory.gd").new()
var chart := false
var observer: PlayerTP
var origin: Vector2i
var portal: Portal
var storey: Interior
var cell: Vector2i
var corner := -1
var inside := false
var level := 1
var top := 1
var selecting := false
var chosen := 1
var typed := ""
var prompt := ""
var detail := ""
var tint := Color.WHITE
var ready_door := false
var ready_lift := false
var trip := 0.
var departure := 1
var fog := 0.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func reset(world) -> void:
	if is_instance_valid(portal):
		portal.slide(false,1.)
		portal.get_parent().get_node("Crown").visible = true
	if is_instance_valid(storey): storey.queue_free()
	if selecting or trip>0.: world.player.control = true
	_indoor(world,false)
	portal = null
	storey = null
	level = 1
	ready_door = false
	ready_lift = false
	selecting = false
	trip = 0.
	visible = false
	chart = false
	queue_redraw()

func _indoor(world, value: bool) -> void:
	if inside == value: return
	inside = value
	world.player.cam_dist = 2.78 if inside else 3.35
	world.hud.indoor = value
	world.hud.queue_redraw()
	world.crowd.indoor_y = Access.BASE if inside else -1.
	if inside: fog = world.weather.env.volumetric_fog_density
	world.weather.env.volumetric_fog_density = .0003 if inside else fog
	world.weather.last = Vector2i.MAX
	if world.capture:
		if inside: world.sfx.scene("nacre_interior","","bridge","")
		else: world.sfx.scene("vesper","","street","wind")

func _hint(title: String, info: String, color: Color) -> void:
	if title == prompt and info == detail and tint == color: return
	prompt = title
	detail = info
	tint = color
	queue_redraw()

func update(world, dt: float) -> void:
	var player: PlayerTP = world.player
	if chart:
		origin = world.origin
		if world.hud.open or world.hud.aerial or selecting: chart = false
		queue_redraw()
	if trip > 0.:
		var prev := trip
		trip = maxf(0.,trip-dt)
		if prev > LIFT_TIME*.5 and trip <= LIFT_TIME*.5: _change_floor(world,chosen)
		if trip == 0.: player.control = true
		queue_redraw()
	ready_door = false
	ready_lift = false
	visible = not (world.hud.open or world.hud.aerial or world.hud.hide_hud) or selecting or trip>0.
	if is_instance_valid(portal):
		var pos := portal.to_local(player.global_position)
		var close := level == 1 and pos.z >= 0. and Vector2(pos.x,pos.z).length() > 7.
		portal.slide(not close,dt)
		_indoor(world,level > 1 or pos.z < -.24)
		if close and portal.travel <= 0.:
			reset(world)
			return
		var local := storey.to_local(player.global_position)
		storey.suites.follow(local)
		var dist := local.distance_to(storey.lift_at)
		ready_lift = dist <= 2.35 and (local.z > -22. if level==1 else local.z < -26.5)
		var address := Access.address(cell,corner)
		var color: Color = Plan.INK[Plan.district(cell)]
		if ready_lift:
			_hint("[F]   Select floor",address+"    /    LIFT    %02d - %02d" % [1,top],color)
		elif inside:
			var target := "STREET" if level == 1 and local.z > -9. and absf(local.x)<11. else "LIFT"
			var distance := local.length() if target == "STREET" else dist
			var title := "%s    /    %02d" % [Access.title(cell),level]
			for id: int in storey.suites.active:
				var at: Vector3 = storey.suites.rooms[id].affine_inverse()*local
				if absf(at.x)<4.35 and absf(at.z)<4.3:
					title = "%d%02d    /    %s" % [level,id+1,storey.suites.Suite.NAMES[storey.suites.kinds[id]]]
					break
			_hint(title,"[TAB] PLAN    /    %s   %d M" % [target,roundi(distance)],color)
		else:
			_hint("Doors open",address+"    /    WALK IN",color)
		return
	cell = Plan.cell_at(player.position,world.origin)
	if Plan.valid(cell) and not Plan.square(cell):
		var pos := player.position - Plan.offset(cell-world.origin)
		corner = int(pos.x>Plan.MID)+2*int(pos.z>Plan.MID)
		var delta := (pos-Access.centre(corner)).abs()
		var edge := maxf(delta.x,delta.z)-Access.DEPTH
		var address := Access.address(cell,corner)
		if Access.is_open(cell,corner):
			var near := Access.entry(cell,corner).affine_inverse()*pos
			var distance := Vector2(near.x,near.z).length()
			ready_door = distance <= 4.5 and absf(near.x) < 3.7 and near.z >= -.3
			if distance < 18. or edge < 4.:
				var district := Plan.district(cell)
				var side: String = ["SOUTH","EAST","NORTH","WEST"][Access.side(cell,corner)]
				var info := "%s    /    %s ENTRY    %d M" % [address,side,roundi(distance)]
				_hint(("[F]   Open   " if ready_door else "")+Access.title(cell),info,Plan.INK[district])
				return
		elif edge <= 4.:
			_hint("No entry",address+"    /    PRIVATE    [TAB] MAP",Color("ffad71"))
			return
	_hint("","",Color.WHITE)

func _change_floor(world, target: int) -> void:
	if storey: storey.queue_free()
	level = target
	portal.get_parent().get_node("Crown").visible = level == 1
	if inside: world.crowd.indoor_y = Access.BASE+Access.level_y(level)
	storey = Interior.new()
	storey.build(world.street.palette,cell,corner,level)
	portal.add_child(storey)
	if trip <= 0.: return
	var p: PlayerTP = world.player
	p.global_position = storey.to_global(storey.lift_at+Vector3.UP*.01)
	p.velocity = Vector3.DOWN*.5
	p.pitch = -5.
	p.face(portal.global_rotation_degrees.y+(180. if level == 1 else 0.))
	p._reset_after_warp()
	world.mouse = Vector2.ZERO
	world.weather.last = Vector2i.MAX
	if world.capture: world.sfx.play("blip",-7.)

func handle(world, event: InputEvent) -> bool:
	if event is InputEventKey and event.physical_keycode == KEY_TAB:
		observer = world.player
		origin = world.origin
		chart = event.pressed and not (world.hud.open or world.hud.aerial or selecting or trip > 0.)
		queue_redraw()
		return true
	if trip > 0.: return true
	if selecting:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				chosen = clampi(chosen+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),1,top)
				typed = ""
				queue_redraw()
		if event is InputEventKey and event.pressed: _select(world,event.physical_keycode)
		return true
	if world.hud.open or world.hud.aerial: return false
	if not (event is InputEventKey and event.pressed and not event.echo): return false
	if event.physical_keycode == KEY_B and inside: return true
	if event.physical_keycode != KEY_F: return false
	if ready_lift and is_instance_valid(portal):
		chosen = 2 if level == 1 else 1
		selecting = true
		typed = ""
		world.player.control = false
		world.mouse = Vector2.ZERO
		if world.capture: world.sfx.play("tablet",-7.)
		queue_redraw()
	elif ready_door and not portal and world.blocks.has(cell):
		portal = world.blocks[cell].get_node_or_null("Portal")
		if portal:
			top = world.street.towers.levels(cell,corner)
			_change_floor(world,1)
			if world.capture: world.sfx.play("door",-5.)
	return true

func _select(world, key: Key) -> void:
	var number := -1
	if key >= KEY_0 and key <= KEY_9: number = key-KEY_0
	elif key >= KEY_KP_0 and key <= KEY_KP_9: number = key-KEY_KP_0
	if number >= 0:
		if (typed+str(number)).to_int() > top: typed = ""
		typed += str(number)
		chosen = clampi(typed.to_int(),1,top)
	else:
		typed = ""
		match key:
			KEY_UP,KEY_W: chosen += 1
			KEY_DOWN,KEY_S: chosen -= 1
			KEY_PAGEUP: chosen += 10
			KEY_PAGEDOWN: chosen -= 10
			KEY_HOME: chosen = 1
			KEY_END: chosen = top
			KEY_ENTER,KEY_KP_ENTER,KEY_F,KEY_ESCAPE:
				selecting = false
				if key != KEY_ESCAPE and chosen != level:
					departure = level
					trip = LIFT_TIME
					if world.capture: world.sfx.play("door",-6.)
				else:
					world.player.control = true
	chosen = clampi(chosen,1,top)
	queue_redraw()

func _text(at: Vector2, line: String, px: int, ink: Color, font: Font = Atlas.MONO) -> void:
	draw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func _draw() -> void:
	if trip>0.:
		var travel := smoothstep(0.,1.,1.-trip/LIFT_TIME)
		var floor_number := roundi(lerpf(departure,chosen,travel))
		var panel := size*.5-Vector2(94.,51.)
		draw_rect(Rect2(panel,Vector2(188.,102.)),Color(BASE,.94))
		draw_rect(Rect2(panel,Vector2(188.,3.)),tint)
		_text(panel+Vector2(18,33),"LIFT    /    %02d - %02d" % [departure,chosen],13,MUTED)
		_text(panel+Vector2(65,86),"%02d" % floor_number,52,tint,Atlas.TEXT)
		var tip := panel+Vector2(35.,64.)
		var slope := Vector2(0.,6. if chosen>departure else -6.)
		draw_polyline([tip+slope-Vector2(9,0),tip-slope,tip+slope+Vector2(9,0)],tint,3.,true)
		return
	if chart:
		if inside and is_instance_valid(storey):
			directory.draw(self,storey,observer,level,tint,Access.address(cell,corner))
		else:
			nearby.draw(self,observer,origin)
		return
	if not selecting:
		if prompt.is_empty(): return
		var p := Vector2(28.,size.y-102.)
		draw_rect(Rect2(p,Vector2(338,74)),Color(BASE,.9))
		draw_rect(Rect2(p,Vector2(3,74)),tint)
		_text(p+Vector2(17,32),prompt,26,Color.WHITE,Atlas.TEXT)
		_text(p+Vector2(17,57),detail,13,tint)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.032,.061,.54))
	var zoom := minf(1.,minf(size.x/550.,size.y/405.))
	draw_set_transform(size*.5-Vector2(245.,171.)*zoom,0.,Vector2.ONE*zoom)
	draw_rect(Rect2(0,0,490,342),Color(BASE,.98))
	draw_rect(Rect2(0,0,490,4),tint)
	_text(Vector2(28,42),Access.title(cell).to_upper(),25,Color.WHITE,Atlas.TEXT)
	_text(Vector2(350,39),Access.address(cell,corner),15,tint)
	draw_line(Vector2(28,62),Vector2(462,62),Color("284052"))
	_text(Vector2(28,95),"DESTINATION     /     FLOORS   01 - %02d" % top,15,MUTED)
	_text(Vector2(24,190),"%02d" % chosen,102,tint,Atlas.TEXT)
	_text(Vector2(185,143),"Street lobby" if chosen==1 else ("Crown gallery" if chosen==top else "Sky gallery"),31,Color.WHITE,Atlas.TEXT)
	_text(Vector2(186,175),"CURRENT    %02d     /    +%d M" % [level,Access.level_y(chosen)],14,MUTED)
	draw_line(Vector2(28,217),Vector2(462,217),Color("284052"))
	_text(Vector2(28,248),"TYPE A NUMBER    /    W  S    /    SCROLL",15,MUTED)
	_text(Vector2(28,278),"HOME   LOBBY              END   TOP FLOOR",15,MUTED)
	_text(Vector2(28,318),"[ENTER]   CONFIRM         [ESC]   CANCEL",15,tint)
