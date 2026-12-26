extends Control
## The pack is a modal like the station directory. Two isolated studios
## render real item meshes: a one-shot thumbnail atlas and a turntable.
const C=preload("res://scripts/cargo_list.gd")
const LINE:=Color("395471")
const PAPER:=Color("f4f7fa")
const COOL:=Color("abc0d6")
const PAGE:=12
const DESIGN:=Vector2(1600,960)
const VIEW:=Rect2(858,212,654,388)
signal closed
var bag
var selected:=0
var group:=0
var page:=0
var items:=[]
var cursor:=-1
var hover:=""
var buttons:=[]
var status:=""
var status_t:=0.
var studio:SubViewport
var atlas:SubViewport
var stage:Node3D
var spin:Node3D
var yaw:=-.53
var tilt:=.27
var zoom:=1.
var dragging:=false
var last:=-1
var reading:=false
var by_name:=false

var backdrop:ShaderMaterial
var display_mat:ShaderMaterial
var rack:Node3D
var cached:=[]
var expanded:=false
var probe:=false
var candidates:=[]
var turn_t:=0.
var lens:=1.
var rendered_pose:=Vector3.ZERO
var stripe:=Color("f33e54")
var ice:=Color("94d6fa")
const FULL:=Rect2(170,92,1260,746)
const TABS:=["Pack","Gear","Provisions","Components","Archives","Objects","Workshop","Arsenal","Market"]

func inspect_nearby():
	probe=true
	expanded=true
	items=[]
	for slot in bag.nearby:
		if slot.has("locker"):continue
		if slot.token==bag.target.token:cursor=items.size()
		candidates.append(slot)
		items.append(slot.id)
	_select(cursor)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name()!="headless":
		var back:=ColorRect.new()
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.mouse_filter=Control.MOUSE_FILTER_IGNORE
		back.show_behind_parent=true
		backdrop=Mats.sm("cargo_back")
		back.material=backdrop
		add_child(back)
		display_mat=Mats.sm("cargo_finish",{"studio":true})
		atlas=_studio(Vector2i(896,672),6.,true)
		rack=Node3D.new()
		atlas.add_child(rack)
		studio=_studio(Vector2i(1344,796),2.26,false)
		stage=Node3D.new()
		studio.add_child(stage)
		spin=Node3D.new()
		stage.add_child(spin)
	_refresh()

func _thumbnails():
	if not atlas or probe:return
	var visible_ids:=items.slice(page*PAGE,page*PAGE+PAGE)
	if cached==visible_ids:return
	cached=visible_ids
	for node in rack.get_children():
		node.hide()
		node.queue_free()
	for j in cached.size():
		var anchor:=Node3D.new()
		rack.add_child(anchor)
		anchor.position=Vector3((j%4-1.5)*2.,2.-(j/4)*2.,0.)
		anchor.rotation=Vector3(_pitch(cached[j]),-.47,0.)
		_mesh(anchor,cached[j],1.73)
	atlas.render_target_update_mode=SubViewport.UPDATE_ONCE

func _pitch(id:int)->float:
	if id in range(C.ROTOR,C.RELAY) or id in range(C.FIBRE,C.LETTER) or id in [C.PLATE,C.MEAL,C.TIN]:return .75
	if id in range(C.LETTER,C.WATCH) or id==C.WATCH:return .14
	if C.ARMS.has(id):return .16
	return .31

func _studio(dim:Vector2i,span:float,once:bool)->SubViewport:
	var v:=SubViewport.new()
	v.size=dim
	v.own_world_3d=true
	v.transparent_bg=true
	v.msaa_3d=Viewport.MSAA_4X
	# Only the turntable has an isolated shadow caster. A spotlight
	# captures its silhouette in one tile, independent of the main atlas.
	var cast:bool=not once and bag.game.quality>0 and not bag.game.targs.has("noshadow")
	if cast:
		v.positional_shadow_atlas_size=2048 if bag.game.quality>=2 else 1024
		v.positional_shadow_atlas_quad_0=Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=span
	camera.position.z=6.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cad9ee")
	env.ambient_light_energy=.31
	env.tonemap_exposure=.88
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	camera.environment=env
	v.add_child(camera)
	var rig:=[[Vector3(-3.,4.,3.5),Color("fff3e7"),1.62],[Vector3(3.,1.,-2.),Color("afd7ff"),1.78],[Vector3(3.,-.4,2.),Color("ccdeff"),.38]]
	for i in rig.size():
		var setup:Array=rig[i]
		var key:Light3D
		if cast and i==0:
			var softbox:=SpotLight3D.new()
			softbox.spot_range=15.
			softbox.spot_angle=23.
			softbox.spot_angle_attenuation=.37
			softbox.spot_attenuation=0.
			softbox.shadow_enabled=true
			softbox.shadow_bias=.013
			softbox.shadow_normal_bias=.52
			softbox.shadow_blur=1.34
			softbox.light_size=.13 if bag.game.quality>=2 else 0.
			softbox.light_specular=.57
			key=softbox
		else:
			key=DirectionalLight3D.new()
		v.add_child(key)
		key.position=setup[0]
		key.look_at(Vector3.ZERO)
		key.light_color=setup[1]
		key.light_energy=setup[2]
	return v

func _mesh(parent:Node3D,id:int,span:float):
	var mesh:Mesh=bag.models.get_mesh(id)
	var bounds:=mesh.get_aabb()
	var scale_factor:=span/bounds.size.length()
	var node:=Kit.mi(parent,mesh,bag.Models.finish(id,display_mat,true))
	node.scale=Vector3.ONE*scale_factor
	node.position=-bounds.get_center()*scale_factor
	if parent==spin:_decals(node,id)

# Small-print decals only resolve at inspection scale. Attach them to the
# model before it spins so they stay on the correct face during rotation.
func _mark(node:Node3D,txt:String,x:float,y:float,z:float,width:float,col:Color,side:=0.):
	var label:=Kit.label(node,txt,Vector3(x,y,z)*.001,56,col,1.,Vector3(0,side,0),Ui.head)
	label.pixel_size=width*.001/Ui.head.get_string_size(txt,0,-1,56).x

func _decals(node:Node3D,id:int):
	var bone:=Color("e4dfcc")
	var brass:=Color("d3ac75")
	var dark:=Color("111722")
	match id:
		C.SCAN:
			_mark(node,"ARC    /    01",-84,168,87,80,bone)
			_mark(node,"SURVEY   SYSTEMS",166,122,0,85,bone,90.)
			_mark(node,"RX     09",85,147,116,32,dark)
		C.WATCH:
			_mark(node,"MERIDIAN",0,108,20.5,20,brass)
			_mark(node,"12",0,114,20.6,5,bone)
			_mark(node,"24",0,75,21,4,dark)

		C.ARRAY,C.MESH,C.STABILIZER:_mark(node,C.code(id),0,136,34,38,bone)

		C.RADIO:_mark(node,"VHF   /   05",0,71,31,47,dark)
		C.BADGE:_mark(node,"S E R V I C E",0,43,8,45,bone)


func _refresh():
	var current:=selected
	items.clear()
	if group==6:items=C.FORMULAE.keys()
	elif group==7:items=range(C.PISTOL,C.BRACERS+1)+range(C.REVOLVER,C.GLAIVE+1)
	else:
		for id in C.STOCK.size():
			if group==8:
				if C.group(id) in [2,3]:items.append(id)
			elif bag.stock.has(id) and (group==0 or C.group(id)==group):items.append(id)
		items.sort_custom(func(a,b):return C.title(a)<C.title(b) if by_name else a<b)
	_select(items.find(current) if items.has(current) else clampi(cursor,0,maxi(0,items.size()-1)))

func _select(i:int):
	cursor=posmod(i,items.size()) if not items.is_empty() else -1
	selected=items[cursor] if cursor>=0 else -1
	page=maxi(cursor,0)/PAGE
	_thumbnails()
	if selected!=last:
		if last>=0:bag.game.sfx.play("blip",-10.)
		last=selected
		reading=false
		zoom=1.
		lens=1.
		turn_t=.24
		tilt=_pitch(selected)
		yaw=-.48
		if spin:
			for old in spin.get_children():
				old.hide()
				old.queue_free()
			if selected>=0:_mesh(spin,selected,2.12 if selected in [C.SCAN,C.CAMERA,C.LAMP,C.DRIVE] else 1.96)
			# Keep animated weapon finishes live. Reuse the last studio
			# frame for ordinary goods after the turntable comes to rest.
			studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS if C.ARMS.has(selected) else SubViewport.UPDATE_ONCE
	hover=""
	queue_redraw()

func _process(dt:float):
	status_t-=dt
	if spin:
		backdrop.set_shader_parameter("focus",Vector2(.5,.47) if expanded else Vector2(.745,.42))
		backdrop.set_shader_parameter("expand",float(expanded))
		turn_t=maxf(0.,turn_t-dt) if not dragging else 0.
		lens=lerpf(lens,zoom,1.-exp(-dt*21.))
		var pose:=Vector3(tilt,yaw+turn_t*turn_t*2.5,lens)
		if not rendered_pose.is_equal_approx(pose):
			rendered_pose=pose
			stage.rotation.x=pose.x
			spin.rotation.y=pose.y
			spin.scale=Vector3.ONE*pose.z
			if not C.ARMS.has(selected):studio.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _scale()->float:return minf(size.x/DESIGN.x,size.y/DESIGN.y)
func _offset()->Vector2:return (size-DESIGN*_scale())*.5

func _act(command:String):
	dragging=false
	if command=="exit":
		if reading:reading=false
		elif expanded and not probe:expanded=false
		else:closed.emit()
		return
	if reading:
		if command=="use":reading=false
		return
	if probe:
		match command:
			"next":_select(cursor+1)
			"prev":_select(cursor-1)
			"use","hold":
				bag.pickup=candidates[cursor].token
				bag.grasp=command=="hold"
				closed.emit()
		return
	if command=="inspect" and selected>=0:
		expanded=not expanded
		return
	if expanded:
		if command=="prev":_select(cursor-1)
		if command=="next":_select(cursor+1)
		return
	if command.begins_with("tab"):
		group=posmod(int(command.substr(3)),TABS.size())
		selected=-1
		cursor=0
		status_t=0.
		_refresh()
		return
	if command.begins_with("slot"):
		_select(int(command.substr(4)))
		return
	if command=="sort" and group not in [6,7]:
		by_name=not by_name
		_refresh()
		return
	if selected<0:return
	if command=="prev" or command=="next":
		var n:=posmod(page+(-1 if command=="prev" else 1),ceili(items.size()/float(PAGE)))
		_select(n*PAGE)
		return
	if group==8:
		if command!="use":return
		status=bag.purchase(selected)
	elif group==6:
		if command!="use":return
		status=bag.assemble(selected)
	elif C.is_arm(selected) and not bag.stock.has(selected):
		if command!="use":return
		status=bag.combat.replace_item(selected)
	elif C.is_arm(selected) and command in ["use","hold"]:
		status=bag.activate(selected)
	elif command=="sell" and bag.vendor:
		status=bag.sell(selected)
	elif command=="place":
		bag.pending=selected
		closed.emit()
		return
	elif command=="hold":
		bag.hold(-1 if selected==bag.hand else selected)
		closed.emit()
		return
	elif command=="use":
		if C.group(selected)==4:
			reading=true
			return
		if C.group(selected)>2:
			_act("hold")
			return
		status=bag.activate(selected)
	else:return
	status_t=2.7
	_refresh()

func handle(e:InputEvent):
	if e is InputEventKey and e.pressed:
		if e.echo and not e.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:return
		if reading:
			if e.keycode in [KEY_ESCAPE,KEY_I,KEY_F,KEY_ENTER,KEY_SPACE]:_act("exit")
			return
		match e.keycode:
			KEY_ESCAPE,KEY_I,KEY_K,KEY_C:_act("exit")
			KEY_8:_act("tab7")
			KEY_9:_act("tab8")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7:_act("tab"+str(e.keycode-KEY_1))
			KEY_TAB:_act("tab"+str(group+(-1 if e.shift_pressed else 1)))
			KEY_A,KEY_LEFT:_select(cursor-1)
			KEY_D,KEY_RIGHT:_select(cursor+1)
			KEY_S,KEY_DOWN:_select(cursor+(1 if expanded else 4))
			KEY_W,KEY_UP:_select(cursor-(1 if expanded else 4))
			KEY_PAGEUP:_act("prev")
			KEY_PAGEDOWN,KEY_X:_act("next")
			KEY_R:_act("sort")
			KEY_SPACE:_act("inspect")
			KEY_F,KEY_ENTER,KEY_KP_ENTER:_act("use")
			KEY_E:
				if probe:_act("use")
			KEY_Q:_act("hold")
			KEY_G:_act("place")
			KEY_T:_act("sell")
	elif e is InputEventMouse:
		var pt:Vector2=(e.position-_offset())/_scale()
		var area:=FULL if expanded else VIEW
		hover=""
		for button in buttons:
			if button[0].has_point(pt):hover=button[1]
		if e is InputEventMouseMotion and dragging:
			yaw+=e.relative.x*.011
			tilt=clampf(tilt+e.relative.y*.009,-1.56,1.56)
		if e is InputEventMouseButton:
			if e.button_index==MOUSE_BUTTON_LEFT:
				dragging=e.pressed and area.has_point(pt) and hover==""
				if e.pressed and hover!="":_act(hover)
			if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:_act("exit")
			if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				var up:bool=e.button_index==MOUSE_BUTTON_WHEEL_UP
				if area.has_point(pt):zoom=clampf(zoom+(.1 if up else -.1),.58,1.55)
				elif items.size()>PAGE:_act("prev" if up else "next")

func _txt(x:float,y:float,text:String,pt:int,col:=PAPER,font:Font=Ui.head,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),text,align,width,pt,col)

func _rule(x:float,y:float,w:float,c:=LINE):
	draw_line(Vector2(x,y),Vector2(x+w,y),c,1.)

func _poly(r:Rect2,col:Color,cut:=10.):
	var a:=r.position
	var b:=r.end
	draw_colored_polygon([a,Vector2(b.x,a.y),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x,b.y)],col)

func _key(x:float,y:float,k:String,title:String,cmd:String,w:float,main:=false):
	var hot:=hover==cmd
	var r:=Rect2(x,y,w,46)
	buttons.append([r,cmd])
	var ink:=PAPER if main or hot else COOL
	if hot or main:_poly(r,Color("ce243e") if main and not hot else stripe,8)
	var width:=maxf(26.,Ui.mono.get_string_size(k,0,-1,14).x+12.)
	var a:=x+12
	draw_rect(Rect2(a,y+10,width,26),Color(ink,.78),false,1.)
	_txt(a,y+28,k,14,ink,Ui.mono,width,HORIZONTAL_ALIGNMENT_CENTER)
	_txt(a+width+10,y+30,title,17,ink,Ui.head)

func _logo(x:float,y:float):
	var origin:=Vector2(x,y)
	for j in 3:
		var a:=origin+Vector2(j*10,0)
		draw_colored_polygon([a,a+Vector2(7,0),a+Vector2(19,-26),a+Vector2(12,-26)],stripe)
	_txt(x+55,y-4,"REDSHIFT     /     PERSONAL SYSTEMS",15,COOL,Ui.mono)

func _draw():
	draw_set_transform(_offset(),0.,Vector2.ONE*_scale())
	buttons.clear()
	if expanded and selected>=0:
		_inspect()
		return
	_logo(66,61)
	_txt(61,126,"BACKPACK" if group<6 else TABS[group].to_upper(),65,PAPER,Ui.head_wide)
	if group==7:_txt(407,117,bag.combat.summary(),16,ice,Ui.mono)
	var load_ratio:float=float(bag.weight())/bag.limit()
	_txt(901,60,"CARRIED MASS",15,COOL,Ui.mono)
	_txt(901,99,"%.2f"%[bag.weight()*.001],32)
	_txt(991,98," /  %d KG"%(bag.limit()/1000),20,COOL,Ui.cond)
	draw_rect(Rect2(901,114,215,4),LINE)
	draw_rect(Rect2(901,114,215*minf(load_ratio,1.),4),stripe if load_ratio>.9 else ice)
	_txt(1190,60,"CREDITS",15,COOL,Ui.mono)
	_txt(1190,99,bag.sh._fmt(bag.sh.credits),32)
	_key(1395,60,"ESC","CLOSE","exit",140.)
	_rule(65,150,1470)
	var x:=65.
	var widths:=[124,130,194,200,165,154,190,162,151]
	for j in TABS.size():
		var w:float=widths[j]
		var id:="tab"+str(j)
		var r:=Rect2(x,151,w,60)
		buttons.append([r,id])
		if group==j:
			draw_rect(r,Color("f33e541a"))
			draw_rect(Rect2(x,208,w,4),stripe)
		elif hover==id:draw_rect(r,Color("ffffff10"))
		_txt(x+14,188,"0%d"%(j+1),14,stripe if group==j else Color("7594ae"),Ui.mono)
		_txt(x+43,189,TABS[j].to_upper(),19,PAPER if group==j or hover==id else COOL)
		x+=w
	_rule(65,212,1470)
	_txt(66,256,"%02d   /   "%items.size()+("BLUEPRINTS" if group==6 else ("OFFERS" if group==8 else "ITEM TYPES")),15,COOL,Ui.mono)
	if group not in [6,7]:_key(611,225,"R","SORT   "+("A–Z" if by_name else "TYPE"),"sort",169)
	for i in PAGE:_tile(i)
	if items.is_empty():_txt(65,828,"No items in this category",22,COOL,Ui.body_m)
	elif items.size()>PAGE:
		_key(54,800,"<","PREV","prev",115)
		_txt(183,830,"%02d   /   %02d"%[page+1,ceili(items.size()/float(PAGE))],17,PAPER,Ui.mono)
		_key(298,800,">","NEXT","next",110)
	if status_t>0.:
		_poly(Rect2(419,798,355,50),Color("162c42"))
		draw_rect(Rect2(419,798,4,50),stripe)
		_txt(431,830,status,18,PAPER,Ui.body_m,335)
	elif bag.boost>0.:_txt(410,830,"SPRINT   +8%%    /   %d S"%ceili(bag.boost),16,ice,Ui.mono,366,HORIZONTAL_ALIGNMENT_RIGHT)
	if selected>=0:_detail()
	else:_txt(861,449,"EMPTY",40,COOL,Ui.title)
	_rule(65,871,1470)
	_txt(65,916,"WASD    Select       /       TAB    Filter       /       PG UP   PG DN    Page",18,COOL,Ui.body_m)
	_txt(811,916,"Drag to rotate      /      Scroll to zoom",18,COOL,Ui.body_m)
	_txt(1256,916,"COUNTER ONLINE" if bag.vendor else "FIELD MODE",16,ice if bag.vendor else COOL,Ui.mono,278,HORIZONTAL_ALIGNMENT_RIGHT)

func _tile(slot:int):
	var index:=slot+page*PAGE
	var x:=65.+179.*(slot%4)
	var y:=278.+171.*(slot/4)
	var rect:=Rect2(x,y,169,159)
	var current:=index==cursor
	if index>=items.size():
		_poly(rect,Color("7aa2cc09"))
		_rule(x+78,y+79,13,LINE)
		draw_line(Vector2(x+84,y+73),Vector2(x+84,y+85),LINE)
		return
	var id:int=items[index]
	var cmd:="slot"+str(index)
	buttons.append([rect,cmd])
	if current:
		_poly(rect,stripe,13.)
		_poly(rect.grow(-2.),Color("371d30"),12.)
		draw_rect(Rect2(x,y,5,39),stripe)
	else:
		_poly(rect,Color("93c2eb2b") if hover==cmd else Color("82aadc16"))
		_rule(x,y,169,Color("a4d3fd38"))
	if atlas:
		var src:=Rect2(slot%4*224,slot/4*224,224,224)
		draw_texture_rect_region(atlas.get_texture(),Rect2(x+16,y-4,137,137),src)
	var num:int=bag.stock.get(id,0)
	if bag.enabled.has(id) or bag.hand==id:
		_txt(x+10,y+22,"ON" if bag.enabled.has(id) else "HELD",14,ice,Ui.mono)
	elif C.is_arm(id) and num==0:_txt(x+10,y+22,"BUY",14,stripe,Ui.mono)
	elif C.ARMS.has(id):_txt(x+10,y+22,"0%d"%C.slot(id),14,COOL,Ui.mono)
	if group==8:_txt(x+87,y+22,"%d CR"%bag.cost(id),14,PAPER,Ui.mono,72,HORIZONTAL_ALIGNMENT_RIGHT)
	elif num>1 or group==6:_txt(x+87,y+22,"×%d"%num,15,PAPER,Ui.mono,72,HORIZONTAL_ALIGNMENT_RIGHT)
	if current:_poly(Rect2(x,y+124,169,35),Color("cd2841"),13.)
	_txt(x+5,y+147,C.title(id),18 if C.title(id).length()<19 else 16,PAPER,Ui.body_m,159,HORIZONTAL_ALIGNMENT_CENTER)

func _stage(r:Rect2):
	var c:=r.get_center()
	var unit:=r.size.y
	# An offset orbital scale behind the physical model.
	for j in 3:
		var radius:=unit*(.36+j*.061)
		draw_arc(c,radius,-2.85,-.36,96,Color("bce1fc2c"),1.,true)
		draw_arc(c,radius,.36,2.85,96,Color("bce1fc22"),1.,true)
	for i in 116:
		var v:=Vector2.RIGHT.rotated(i*TAU/116.)
		var q:=c+v*unit*.422
		draw_line(q,q+v*(8. if i%4==0 else 3.),Color("c7ebff50") if i%4==0 else Color("c7ebff2d"),1.,true)
	for s in [-1,1]:
		var edge:=c+Vector2(unit*.61*s,0)
		draw_line(edge,edge+Vector2(unit*.13*s,0),Color("c7ecff55"))
		draw_circle(edge,2.,ice)
	for j in 18:
		var w:=unit*(.32-j*.014)
		var pts:=PackedVector2Array()
		for k in 32:pts.append(c+Vector2(0,unit*.37)+Vector2(cos(k*TAU/32.)*w,sin(k*TAU/32.)*w*.132))
		draw_colored_polygon(pts,Color(.006,.023,.04,.038))
	if studio:draw_texture_rect(studio.get_texture(),r,false)

func _category()->String:
	var label:String=C.GROUPS[C.group(selected)].to_upper()
	if bag.enabled.has(selected):label+="   /   FITTED"
	elif bag.hand==selected:label+="   /   HELD"
	return label

func _detail():
	var kind:=C.group(selected)
	_stage(VIEW)
	_txt(836,256,C.code(selected)+"    /    "+_category(),16,ice,Ui.mono)
	_key(1360,225,"SPACE","INSPECT","inspect",176)
	_txt(835,617,C.title(selected).to_upper(),47)
	_txt(1322,583,"%.2f KG"%[C.weight(selected)*.001],16,COOL,Ui.mono,211,HORIZONTAL_ALIGNMENT_RIGHT)
	var price:int=bag.cost(selected) if group==8 else bag.offer(selected)
	_txt(1322,613,"%d CR"%price,22,PAPER,Ui.mono,211,HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(836,636,699,Color("769aba7b"))
	if reading:
		var pair:=C.archive(selected)
		_txt(836,667,pair[0],21,ice,Ui.body_m)
		draw_multiline_string(Ui.body,Vector2(836,701),pair[1],HORIZONTAL_ALIGNMENT_LEFT,699,21,4,PAPER)
		_key(836,801,"F","RETURN","use",166,true)
		return
	var description:String=C.STOCK[selected][4]
	if selected==C.SCAN and bag.enabled.has(C.ARRAY):description=description.replace("9 m","14 m")
	draw_multiline_string(Ui.body,Vector2(836,671),description,HORIZONTAL_ALIGNMENT_LEFT,698,22,3,Color("d0dfec"))
	if group==6:
		var plan:Dictionary=C.FORMULAE[selected]
		var x:=836.
		for id in plan:
			var n:int=bag.stock.get(id,0)
			var line:="%s   %d/%d"%[C.title(id),n,plan[id]]
			_txt(x,766,line,18,ice if n>=plan[id] else Color("ff8c91"),Ui.body_m)
			x+=Ui.body_m.get_string_size(line,0,-1,18).x+30
		_key(836,801,"F","ASSEMBLE","use",193,true)
		return
	var primary:="STOW" if bag.hand==selected else "HOLD"
	var secondary:=primary
	var extra:=""
	if kind==6:
		primary=("REMOVE" if bag.enabled.has(selected) else "EQUIP") if bag.stock.has(selected) else "BUY"
		extra=bag.combat.details(selected)
	elif kind==1:
		primary="DISABLE" if bag.enabled.has(selected) else "ENABLE"
		if selected==C.SCAN or selected==C.ARRAY:
			extra="SCAN   %02d M     /     PICKUP   2.75 M"%[14 if bag.enabled.has(C.ARRAY) else 9]
		elif selected==C.HARNESS:extra="CARRY LIMIT    %d KG"%(bag.limit()/1000)
		else:extra="MODULE    /    "+("ONLINE" if bag.enabled.has(selected) else "STANDBY")
	elif kind==2:
		primary="CONSUME"
		extra="HP   +%s     /     SPRINT   +8%%     /     %d SEC"%[String.num(bag.healing(selected),1),C.duration(selected)]
	elif kind==4:primary="READ"
	elif kind==3:
		var uses:=[]
		for id in C.FORMULAE:
			if C.FORMULAE[id].has(selected):uses.append(C.title(id))
		if uses:extra="BUILD   /   "+"   +   ".join(uses)
	if group==8:
		primary="BUY ONE"
		if not bag.vendor:extra="Visit a shop counter to purchase supplies."
		else:extra="IN PACK   %02d     /     RESALE   %d CR"%[bag.stock.get(selected,0),bag.offer(selected)]
	if extra!="":_txt(836,766,extra,16,ice,Ui.mono,699)
	_key(836,801,"F",primary,"use",171,true)
	if group==8 or not bag.stock.has(selected):return
	if kind in [1,2,4]:_key(1036,801,"Q",secondary,"hold",141)
	_key(1195,801,"G","PLACE","place",140)
	if bag.vendor:_key(1350,801,"T","SELL ONE","sell",178)

func _inspect():
	_stage(FULL)
	_logo(66,61)
	_key(1395,35,"ESC","BACK","exit",140.)
	_txt(65,158,C.code(selected),17,ice,Ui.mono)
	_txt(65,198,_category(),21,PAPER,Ui.head)
	_rule(65,218,216)
	var bounds:Vector3=bag.models.get_mesh(selected).get_aabb().size*1000.
	for j in 3:
		_txt(65,265+j*35,["WIDTH","HEIGHT","DEPTH"][j],15,COOL,Ui.mono)
		_txt(163,265+j*35,"%03d MM"%roundi(bounds[j]),16,PAPER,Ui.mono,116,HORIZONTAL_ALIGNMENT_RIGHT)
	_txt(65,395,"%d G    /    %d CR"%[C.weight(selected),bag.offer(selected)],16,ice,Ui.mono)
	_txt(1285,159,"%02d    /    %02d"%[cursor+1,items.size()],18,COOL,Ui.mono,246,HORIZONTAL_ALIGNMENT_RIGHT)
	_key(1301,188,"A","PREV","prev",112)
	_key(1420,188,"D","NEXT","next",115)
	_txt(65,757,"NEARBY" if probe else "INSPECTION",16,ice,Ui.mono)
	_txt(62,815,C.title(selected).to_upper(),47)
	_rule(65,845,1470)
	_txt(65,902,"Drag to rotate      /      Scroll to zoom",20,COOL,Ui.body_m)
	if probe:
		_txt(1264,373,"FIELD NOTES",17,ice,Ui.mono)
		_rule(1264,394,270)
		draw_multiline_string(Ui.body,Vector2(1264,431),C.STOCK[selected][4],HORIZONTAL_ALIGNMENT_LEFT,270,20,7,PAPER)
		if C.group(selected)==2:
			_txt(1264,656,"+%s HP    /    %d S"%[String.num(bag.healing(selected),1),C.duration(selected)],16,ice,Ui.mono)
		_txt(1264,705,"IN PACK    %02d"%bag.stock.get(selected,0),16,COOL,Ui.mono)
		if not bag.can_fit(selected):_txt(1264,748,"LOAD LIMIT REACHED",17,stripe,Ui.mono)
		_key(972,871,"E","TAKE","use",161,true)
		_key(1163,871,"Q","HOLD","hold",160)
		_key(1354,871,"X","NEXT","next",169)
	else:_key(1354,871,"SPACE","BACK","inspect",177)
