extends Control
const C=preload("res://scripts/cargo_list.gd")
const ICE:=Color("75ddf6")
const RED:=Color("ff6058")
const GOLD:=Color("ffc679")
const WHITE:=Color("eff6f6")
const DARK:=Color("06131eee")
const LINE:=Color("2a414c")
var c
var k:=1.
var dim:=Vector2.ZERO
var mid:=Vector2.ZERO

func bind(system):
	c=system
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func label(pt:Vector2,txt:String,sz:int,col:=WHITE,font:Font=Ui.mono,wide:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	Ui.text(self,pt,txt,sz,col,font,align,wide,.74)

func block(x:float,y:float,w:float,h:float,colour:Color):
	draw_rect(Rect2(x,y,w,h),colour)

func meter(pt:Vector2,width:float,h:float,amount:float,col:Color,n:int,trail:=0.):
	var step:=width/n
	for j in n:
		var x:=pt.x+step*j
		block(x,pt.y,step-2.,h,LINE)
		if trail*n>j:block(x,pt.y,(step-2.)*clampf(trail*n-j,0.,1.),h,GOLD)
		if amount*n>j:block(x,pt.y,(step-2.)*clampf(amount*n-j,0.,1.),h,col)

func _draw():
	if not c or not is_instance_valid(c.p):return
	k=minf(size.x/1600.,size.y/900.)
	if k<=0.:return
	dim=size/k
	mid=dim*.5
	var v=c.visuals.viewport
	if v and v.render_target_update_mode==SubViewport.UPDATE_ALWAYS:
		draw_texture_rect(v.get_texture(),Rect2(Vector2.ZERO,size),false)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	var scoped:bool=c.weapon==C.MARKSMAN and c.p.optic>.88
	if scoped:_scope()
	if not c.recovery:
		_tags()
		_crosshair(scoped)
		if c.patrol.alarm>0.:
			var at:=Vector2(mid.x-123.,98.)
			draw_rect(Rect2(at,Vector2(246,34)),Color("391c20ec"))
			label(at+Vector2(0,23),"SECURITY   /   %02d s"%ceili(c.patrol.alarm),17,RED,Ui.mono,246,HORIZONTAL_ALIGNMENT_CENTER)
			block(at.x,at.y+34,246.*c.patrol.alarm/15.,2,RED)
	_vitals()
	if c.weapon>=0:_weapon()
	if c.shock>0.:
		var unit:Vector3=(-c.p.cam.global_basis.z).slide(c.p.up_direction).normalized()
		var angle:float=unit.signed_angle_to((c.source-c.p.global_position).slide(c.p.up_direction).normalized(),c.p.up_direction)
		draw_arc(mid,147.,-PI*.5-angle-.37,-PI*.5-angle+.37,32,Color(RED,c.shock),6.,true)
		draw_arc(mid,155.,-PI*.5-angle-.24,-PI*.5-angle+.24,24,Color(GOLD,c.shock*.83),2.,true)
		draw_rect(Rect2(Vector2.ZERO,dim),Color(RED,c.shock*.13))
	if c.hp<32.:
		for i in 15:draw_rect(Rect2(Vector2.ZERO,dim).grow(-i*6.),Color(RED,(15-i)*.013*(.79+.21*sin(c.tick_time*7.))),false,6.)
	if c.recovery>0.:
		draw_rect(Rect2(Vector2.ZERO,dim),Color("110d18a0"))
		label(mid-Vector2(350,12),"EMERGENCY RECOVERY",36,WHITE,Ui.head_wide,700,HORIZONTAL_ALIGNMENT_CENTER)
		meter(mid+Vector2(-183,18),366,6,1.-c.recovery/2.8,RED,25)

func _vitals():
	var x:=200.
	var y:=dim.y-146.
	var tone:=RED if c.hp>28. or sin(c.tick_time*8.)<0. else GOLD
	draw_colored_polygon([Vector2(x,y),Vector2(x+292,y),Vector2(x+313,y+21),Vector2(x+313,y+87),Vector2(x,y+87)],DARK)
	block(x,y,3,87,tone)
	block(x+14,y+21,17,5,tone)
	block(x+20,y+15,5,17,tone)
	label(Vector2(x+43,y+34),"%03d"%ceili(c.hp),31,WHITE,Ui.head)
	label(Vector2(x+108,y+32),"/ 100",15,WHITE)
	label(Vector2(x+192,y+31),"DEF  %02d%%"%c.defense,17,ICE)
	meter(Vector2(x+15,y+44),282.,11.,c.hp*.01,tone,10,c.tail*.01)
	if c.capacity>0.:
		meter(Vector2(x+15,y+67),189.,5.,c.shield/c.capacity,ICE,8)
		label(Vector2(x+212,y+75),"%02d / %02d"%[ceili(c.shield),int(c.capacity)],14,ICE)
	else:label(Vector2(x+15,y+76),"K    /    FIT ARMOR",14,ICE)
	if c.hp<80.:label(Vector2(x+1,y-12),"T    USE PROVISIONS",16,GOLD)

func _weapon():
	var x:=dim.x-365.
	var y:=dim.y-160.
	var r:=Vector2(x,y)
	draw_rect(Rect2(r,Vector2(310,101)),DARK)
	block(x+307,y,3,101,GOLD)
	label(r+Vector2(15,27),C.title(c.weapon).to_upper(),21,WHITE,Ui.head)
	label(r+Vector2(211,26),c.stats[0],15,GOLD,Ui.mono,81,HORIZONTAL_ALIGNMENT_RIGHT)
	if c.gun():
		var n:int=c.clip[c.weapon]
		label(r+Vector2(13,80),"%02d"%n,49,WHITE if n>3 else RED,Ui.head)
		label(r+Vector2(91,77),"/ %03d"%c.reserve[c.weapon],22,ICE)
		var text:="V   VIEW"
		if c.loading>0.:text="RELOAD"
		elif n==0:text="R   LOAD" if c.reserve[c.weapon]>0 else "B   CELL"
		elif n<c.stats[2]*.36:text="R   LOAD"
		label(r+Vector2(167,75),text,16,GOLD if text!="V   VIEW" else WHITE,Ui.mono,125,HORIZONTAL_ALIGNMENT_RIGHT)
		meter(r+Vector2(16,88),280,4,1.-c.loading/c.stats[4] if c.loading>0. else n/float(c.stats[2]),GOLD if c.loading>0. else ICE,c.stats[2])
	else:
		label(r+Vector2(15,67),"GUARD" if c.guard else ("CHAIN  %d / 3"%c.combo if c.chain>0. else "READY"),24,ICE,Ui.head)
		label(r+Vector2(158,67),"RMB   BLOCK",15,WHITE,Ui.mono,134,HORIZONTAL_ALIGNMENT_RIGHT)
		meter(r+Vector2(16,86),280.,5.,1.-c.cooldown/c.stats[3],GOLD,3)
	label(r+Vector2(0,126),"1–8   SWITCH    H   STOW    K   KIT",14,WHITE,Ui.mono,310,HORIZONTAL_ALIGNMENT_RIGHT)

func _tags():
	for a in c.tags:
		if not is_instance_valid(a) or not a.is_visible_in_tree():continue
		if c.weapon<0 and a!=c.target and a.exposed<=0. and not a.guard_unit and c.p.global_position.distance_squared_to(a.global_position)>3.8*3.8:continue
		var pos:Vector3=a.J.head.global_position+a.global_basis.y*.36
		if not c.p.cam.is_position_in_frustum(pos):continue
		var s:Vector2=c.p.cam.unproject_position(pos)/k
		var width:=153. if a==c.target or a.guard_unit or a.exposed>0. else 84.
		if s.y<90. or s.x<width*.5 or s.x>dim.x-width*.5:continue
		var x:=s.x-width*.5
		var y:=s.y-6.
		var tone:=RED if a.guard_unit or a.exposed>0. else ICE
		if width>100.:
			var tag:=str(a.name).to_upper().replace("CH01_","")
			var people=c.bag.sh.residents
			if people and people.Story.PEOPLE.has(str(a.name)):tag=str(people.Story.PEOPLE[str(a.name)][0]).to_upper()
			elif a.guard_unit:tag="SECURITY"
			elif tag.begins_with("PILOT"):tag="PILOT"
			elif tag.begins_with("HOST"):tag="MERCHANT"
			elif tag.begins_with("TENANT") or tag.begins_with("WALKER"):tag="RESIDENT"
			if a.incapacitated():tag="RECOVERING"
			block(x-5,y-29,width+10,43,DARK)
			label(Vector2(x,y-8),tag.left(13),14,WHITE)
			label(Vector2(x+110,y-8),str(ceili(a.health)),14,tone,Ui.mono,43,HORIZONTAL_ALIGNMENT_RIGHT)
		else:block(x-3,y-3,width+6,12,DARK)
		meter(Vector2(x,y),width,6,a.health/a.max_health,tone,5,a.trailing/a.max_health)
		if a.shield_limit>0.:meter(Vector2(x,y+8),width,3,a.shield/a.shield_limit,ICE,5)

func _crosshair(scoped:bool):
	if c.weapon<0:return
	var col:=RED if is_instance_valid(c.target) else WHITE
	if not scoped:
		var gap:float=7.+c.spread*17.+minf(7.,c.p.velocity.length())*1.43
		if c.weapon==C.SHOTGUN:gap+=24.
		else:gap*=1.-c.p.optic*.85
		if c.p.optic<.87:
			for j in 4:
				var d:=Vector2.RIGHT.rotated(j*PI*.5)
				if c.weapon==C.SHOTGUN:
					draw_arc(mid,gap,j*PI*.5-.39,j*PI*.5+.39,15,col,2.,true)
				else:
					draw_line(mid+d*gap,mid+d*(gap+9.),Color("08111c"),4.)
					draw_line(mid+d*gap,mid+d*(gap+9.),col,2.)
		draw_circle(mid,3.,DARK)
		if c.p.optic>.9:
			draw_circle(mid,6.,Color(1.,.16,.03,.18))
			draw_circle(mid,2.7,RED)
			draw_circle(mid,1.2,WHITE)
		else:draw_circle(mid,2.,col)
	if c.loading>0.:draw_arc(mid,31.,-PI*.5,TAU*(1.-c.loading/c.stats[4])-PI*.5,55,GOLD,2.,true)
	if c.hit_time>0.:
		var tone:=GOLD if c.critical else (RED if c.finished else WHITE)
		var alpha:=minf(c.hit_time*6.,1.)
		for j in 4:
			var d:=Vector2.RIGHT.rotated(PI*.25+j*PI*.5)
			draw_line(mid+d*10.,mid+d*22.,Color(tone,alpha),3.,true)
		label(mid+Vector2(32.,-26.+c.hit_time*51.),("CRIT  " if c.critical else "")+str(c.hit_points),23,Color(tone,alpha),Ui.head)

func _scope():
	var r:=dim.y*.424
	for j in 4:
		var d:=Vector2.RIGHT.rotated(PI*.5*j)
		var perp:=d.rotated(PI*.5)
		draw_line(mid+d*9.,mid+d*r,DARK,1.5)
		for i in range(1,13):
			var t:=mid+d*i*24.
			var h:=perp*(9. if i%4==0 else 4.)
			draw_line(t-h,t+h,DARK,1.5)
	for i in 140:
		var a:=Vector2.RIGHT.rotated(TAU*i/140.)
		var b:=Vector2.RIGHT.rotated(TAU*(i+1)/140.)
		draw_colored_polygon([mid+a*r,mid+b*r,mid+b*dim.length(),mid+a*dim.length()],Color("040910ed"))
	draw_circle(mid,r,ICE,false,2.,true)
	draw_circle(mid,2.5,RED)
