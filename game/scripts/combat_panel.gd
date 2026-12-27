extends Control
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const ICE:=Color("75ddf6")
const RED:=Color("ff6058")
const GOLD:=Color("ffc679")
const WHITE:=Color("eff6f6")
const DARK:=Color("06131eee")
const LINE:=Color("2a414c")
const CELL:=Vector2(384,160)
var c
var k:=1.
var dim:=Vector2.ZERO
var mid:=Vector2.ZERO
var icons:Texture2D

func bind(system):
	c=system
	icons=D.sheet("icons")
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

## The outline of a weapon, centred in a box as wide as asked.
func icon(id:int,at:Vector2,wide:float,col:Color):
	var i:=C.RACK.find(id)
	if i<0 or not icons:return
	var high:=wide*CELL.y/CELL.x
	draw_texture_rect_region(icons,Rect2(at-Vector2(wide,high)*.5,Vector2(wide,high)),Rect2(Vector2(i%3,i/3)*CELL,CELL),col)

func arc(r:float,a:float,b:float,col:Color,w:float,at:=Vector2.INF):
	if absf(b-a)<.004:return
	draw_arc(mid if at==Vector2.INF else at,r,a,b,maxi(6,int(absf(b-a)*r*.22)),col,w,true)

## Where a point in the world falls on the panel, or INF when it is behind the lens.
func spot(pos:Vector3)->Vector2:
	var cam:Camera3D=c.p.cam
	return Vector2.INF if cam.is_position_behind(pos) else cam.unproject_position(pos)/k

func hue()->Color:return D.hue(c.weapon).lerp(WHITE,.18) if c.weapon>=0 else ICE

func _draw():
	if not c or not is_instance_valid(c.p):return
	k=minf(size.x/1600.,size.y/900.)
	if k<=0.:return
	dim=size/k
	mid=dim*.5
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	var scoped:bool=c.weapon==C.MARKSMAN and c.p.optic>.88
	if scoped:_scope()
	if not c.recovery:
		_tags()
		if not c.ring.open:
			_path()
			_crosshair(scoped)
		_numbers()
		_emblem()
		_feed()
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
	if c.ring.open:_ring()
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

# ------------------------------------------------------------------ the weapon in hand
func _weapon():
	var x:=dim.x-375.
	var y:=dim.y-176.
	var w:=320.
	var r:=Vector2(x,y)
	var tone:=hue()
	draw_colored_polygon([r+Vector2(16,0),r+Vector2(w,0),r+Vector2(w,119),r+Vector2(0,119),r+Vector2(0,16)],DARK)
	block(x+w-3,y,3,119,tone)
	icon(c.weapon,r+Vector2(w-92,64),158.,Color(WHITE,.92))
	label(r+Vector2(18,26),C.title(c.weapon).to_upper(),20,WHITE,Ui.head)
	label(r+Vector2(w-112,25),c.stats[0],14,tone,Ui.mono,96,HORIZONTAL_ALIGNMENT_RIGHT)
	if c.gun():
		var n:int=c.clip[c.weapon]
		var most:int=c.stats[2]
		var low:=n<=most*.2
		label(r+Vector2(16,83),"%02d"%n,52,WHITE if not low else RED,Ui.head)
		label(r+Vector2(86 if n<100 else 108,81),"/ %03d"%c.reserve[c.weapon],19,ICE)
		var bar:=r+Vector2(18,96)
		if c.loading>0.:
			block(bar.x,bar.y,w-36.,6.,LINE)
			block(bar.x,bar.y,(w-36.)*clampf(c.state.reload,0.,1.),6.,GOLD)
		elif most<=40:meter(bar,w-36.,6.,n/float(most),RED if low else tone,most)
		else:
			block(bar.x,bar.y,w-36.,6.,LINE)
			block(bar.x,bar.y,(w-36.)*n/float(most),6.,RED if low else tone)
			for j in range(1,10):block(bar.x+(w-36.)*j*.1,bar.y,2.,6.,DARK)
		var text:=""
		if c.loading>0.:text="LOADING"
		elif n==0:text="R   LOAD" if c.reserve[c.weapon]>0 else "B   CELL"
		elif n<most*.34:text="R   LOAD"
		if text!="":label(r+Vector2(18,-10),text,16,GOLD)
	else:
		var b=c.blade
		var line:="READY"
		if c.guard:line="GUARD"
		elif b.level>0:line="CHARGE   %d"%b.level
		elif b.busy() or b.chain>0.:line="CHAIN   %d"%b.combo
		if c.weapon==C.ECLIPSE and b.level==0 and not c.guard:line="AXE" if b.axe else "SWORD"
		label(r+Vector2(18,62),line,24,tone,Ui.head)
		var bar:=r+Vector2(18,96)
		match c.weapon:
			C.ECLIPSE:meter(bar,150.,8.,b.phials*.2,tone,5)
			C.KATANA:meter(bar,150.,8.,b.gauge,tone if b.gauge>=.3 else ICE,10)
			C.HAMMER:meter(bar,150.,8.,b.level/3.,tone,3)
			_:meter(bar,150.,8.,1.-b.tired/1.2,tone,8)
		var what:String={C.KATANA:"R   SPIRIT",C.KNIFE:"R   DASH",C.ECLIPSE:"R   MORPH",C.HAMMER:"HOLD   CHARGE",C.GLAIVE:"R   THROW"}[c.weapon]
		label(r+Vector2(18,86),what,14,WHITE)
	# The other weapon on the same key.
	var key:int=C.slot(c.weapon)
	var list:Array=C.KEYS[key-1]
	for id in list:
		if id==c.weapon or not c.bag.stock.has(id):continue
		var at:=r+Vector2(w-152,-34)
		block(at.x,at.y,152,28,Color(DARK,.72))
		label(at+Vector2(10,20),str(key),15,GOLD)
		icon(id,at+Vector2(84,14),92.,Color(WHITE,.62))
	label(r+Vector2(0,141),"1–9  SWITCH    MMB  WHEEL    H  STOW",14,WHITE,Ui.mono,w,HORIZONTAL_ALIGNMENT_RIGHT)

func name_of(a:Actor)->String:
	var tag:=str(a.name).to_upper().replace("CH01_","")
	var people=c.bag.sh.residents
	if people and people.Story.PEOPLE.has(str(a.name)):tag=str(people.Story.PEOPLE[str(a.name)][0]).to_upper()
	elif a.guard_unit:tag="SECURITY"
	elif tag.begins_with("PILOT"):tag="PILOT"
	elif tag.begins_with("HOST"):tag="MERCHANT"
	elif tag.begins_with("TENANT") or tag.begins_with("WALKER"):tag="RESIDENT"
	return tag.left(13)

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
			block(x-5,y-29,width+10,43,DARK)
			label(Vector2(x,y-8),"RECOVERING" if a.incapacitated() else name_of(a),14,WHITE)
			label(Vector2(x+110,y-8),str(ceili(a.health)),14,tone,Ui.mono,43,HORIZONTAL_ALIGNMENT_RIGHT)
		else:block(x-3,y-3,width+6,12,DARK)
		meter(Vector2(x,y),width,6,a.health/a.max_health,tone,5,a.trailing/a.max_health)
		if a.shield_limit>0.:meter(Vector2(x,y+8),width,3,a.shield/a.shield_limit,ICE,5)

# ------------------------------------------------------------------ at the point of aim
func tick(at:Vector2,dir:Vector2,from:float,length:float,col:Color,w:=2.):
	draw_line(at+dir*(from-1.),at+dir*(from+length+1.),Color(0.,.03,.06,col.a*.75),w+2.)
	draw_line(at+dir*from,at+dir*(from+length),col,w)

func _crosshair(scoped:bool):
	if c.weapon<0:return
	var ads:float=c.p.optic
	var col:=RED if is_instance_valid(c.target) and not c.target.incapacitated() else WHITE
	var tone:=hue()
	if c.gun():
		var show_:=clampf(1.-ads*1.7,0.,1.)
		var gap:float=6.+c.spread*15.+minf(7.,c.p.velocity.length())*1.25+c.punch.length()*2.2
		var ink:=Color(col,show_)
		if show_>.02 and not scoped:
			match c.weapon:
				C.SHOTGUN:
					for j in 4:arc(24.+gap,j*PI*.5-.42+PI*.25,j*PI*.5+.42+PI*.25,ink,2.4)
				C.LAUNCHER:
					arc(17.+gap*.5,.35,PI-.35,ink,2.2)
					for j in 3:draw_line(mid+Vector2(-9.+j*2.5,30.+j*11.),mid+Vector2(9.-j*2.5,30.+j*11.),ink,2.)
				C.PISTOL,C.REVOLVER:
					for a in [0.,PI*.5,PI]:tick(mid,Vector2.from_angle(a),gap+(3. if c.weapon==C.REVOLVER else 0.),7.,ink)
				C.SMG:
					for j in 4:
						var q:=mid+Vector2.from_angle(PI*.25+j*PI*.5)*(gap+9.)
						var s:=Vector2(signf(q.x-mid.x),signf(q.y-mid.y))
						draw_line(q,q-Vector2(s.x*6.,0.),ink,2.)
						draw_line(q,q-Vector2(0.,s.y*6.),ink,2.)
				C.BURST:
					for j in 3:tick(mid,Vector2.from_angle(-PI*.5+j*TAU/3.),gap+1.,8.,ink)
				C.ARC:
					for j in 3:arc(12.+gap,c.tick_time*.9+j*TAU/3.,c.tick_time*.9+j*TAU/3.+1.15,ink,2.2)
				C.RAIL:
					for s in [-1.,1.]:
						var q:=mid+Vector2(s*(22.-13.*c.state.charge+gap*.3),0.)
						draw_line(q-Vector2(0,10),q+Vector2(0,10),ink,2.4)
				_:
					for j in 4:tick(mid,Vector2.from_angle(j*PI*.5),gap,8.,ink)
		if show_>.02 or c.weapon in [C.PISTOL,C.REVOLVER,C.SHOTGUN] and ads<.6:
			draw_circle(mid,2.6,Color(0.,.03,.06,.7*show_))
			draw_circle(mid,1.5,Color(col,show_))
		if c.weapon==C.LMG and c.state.spin>.02:
			arc(33.,PI*.5+.5,PI*.5+.5+(PI-1.)*c.state.spin,Color(tone if c.state.spin>.98 else WHITE,.85),3.)
		if c.weapon==C.RAIL and c.state.charge>0.:
			for s in [-1.,1.]:arc(33.,PI*.5,PI*.5+s*PI*c.state.charge,tone,3.4)
		if c.weapon==C.BEAM and (c.heat>.02 or c.vent>0.):
			var hot:float=clampf(c.heat,0.,1.)
			arc(33.,PI*.5+.5,TAU+PI*.5-.5,Color(LINE,.55),3.)
			arc(33.,PI*.5+.5,PI*.5+.5+(TAU-1.)*hot,RED if c.vent>0. or hot>.8 else tone.lerp(GOLD,hot),3.)
			if c.vent>0.:label(mid+Vector2(-60,58),"VENTING",15,RED,Ui.mono,120,HORIZONTAL_ALIGNMENT_CENTER)
		if c.loading>0.:
			arc(31.,-PI*.5,PI*1.5,Color(LINE,.6),2.)
			arc(31.,-PI*.5,TAU*clampf(c.state.reload,0.,1.)-PI*.5,GOLD,2.4)
	else:_melee(col,tone)
	_marker()

func _melee(col:Color,tone:Color):
	var b=c.blade
	Ui.diamond(self,mid,4.,Color(0.,.03,.06,.6),true)
	Ui.diamond(self,mid,2.8,col,true)
	var a0:=PI*.5+.72
	var a1:=PI*.5-.72
	match c.weapon:
		C.KATANA:
			arc(40.,a0,a1,Color(LINE,.8),4.)
			arc(40.,a0,lerpf(a0,a1,b.gauge),tone if b.gauge>=.3 else ICE,4.)
			for t in [.3,.6]:
				var d:=Vector2.from_angle(lerpf(a0,a1,t))
				draw_line(mid+d*36.,mid+d*45.,WHITE,1.5)
			if b.parry>0.:label(mid+Vector2(-70,70),"COUNTER",17,GOLD,Ui.mono,140,HORIZONTAL_ALIGNMENT_CENTER)
		C.ECLIPSE:
			for i in 5:
				var q:=lerpf(a0,a1,(i+.12)/5.)
				var e:=lerpf(a0,a1,(i+.88)/5.)
				arc(40.,q,e,tone if i<b.phials else Color(LINE,.8),6. if i<b.phials else 4.)
			if b.charge>0.:arc(28.,-PI*.5,-PI*.5+TAU*clampf(b.charge/.42,0.,1.),WHITE if b.level<1 else tone,3.)
		C.HAMMER:
			for i in 3:
				var q:=lerpf(a0,a1,(i+.10)/3.)
				var e:=lerpf(a0,a1,(i+.90)/3.)
				arc(40.,q,e,Color(LINE,.8),5.)
				var from:float=[0.,.34,.95][i]
				var to:float=[.34,.95,1.65][i]
				var f:=clampf((b.charge-from)/(to-from),0.,1.)
				if f>0.:arc(40.,q,lerpf(q,e,f),tone if f>=1. else WHITE,5.)
		_:
			var f:=clampf(1.-b.tired/1.2,0.,1.)
			if f<1.:arc(40.,a0,a1,Color(LINE,.8),4.)
			if f<1.:arc(40.,a0,lerpf(a0,a1,f),tone,4.)

func _marker():
	if c.hit_time<=0.:return
	var u:=clampf(1.-c.hit_time/.33,0.,1.)
	var tone:=GOLD if c.critical else (RED if c.finished else WHITE)
	if c.finished:tone=RED if not c.critical else GOLD
	var alpha:=1.-smoothstep(.62,1.,u)
	# The four strokes land a little outside, snap in and hold.
	var from:=lerpf(19.,9.,1.-pow(1.-minf(1.,u*4.),3.))+(3. if c.finished else 0.)
	var length:=10. if not (c.critical or c.finished) else 15.
	for j in 4:tick(mid,Vector2.from_angle(PI*.25+j*PI*.5),from,length,Color(tone,alpha),2.6 if not c.finished else 3.4)
	if c.critical:
		for j in 4:tick(mid,Vector2.from_angle(j*PI*.5),from+9.,5.,Color(tone,alpha*.8),2.)
	if c.finished:arc(26.+20.*u,0.,TAU,Color(tone,alpha*(1.-u)),3.)
	if c.ward_t>0.:
		var w:float=c.ward_t/.45
		for j in 6:
			var a:=j*TAU/6.
			var r:=30.+26.*(1.-w)
			draw_line(mid+Vector2.from_angle(a)*r,mid+Vector2.from_angle(a+.7)*r,Color(ICE,w),2.5)

## What each hit took off, thrown up from where it landed.
func _numbers():
	for q in c.pops:
		var s:=spot(q.at)
		if s==Vector2.INF:continue
		var u:float=q.t/.95
		var rise:=46.*(1.-pow(1.-u,2.4))
		var at:=s+Vector2(q.x*26.*(.4+u),-18.-rise+u*u*22.)
		if q.id in [C.SMG,C.LMG,C.RIFLE,C.BURST]:at.x+=q.x*54.
		var tone:=GOLD if q.crit else (RED if q.down else (ICE if q.ward else WHITE))
		var size_:=roundi((21. if not q.crit else 28.)*(1.+.55*q.bump)+(4. if q.down else 0.))
		var alpha:=1.-smoothstep(.62,1.,u)
		var txt:=str(q.n)+("!" if q.crit else "")
		var w:float=Ui.head.get_string_size(txt,0,-1,size_).x
		draw_string_outline(Ui.head,at-Vector2(w*.5,0.),txt,0,-1,size_,5,Color(.01,.03,.06,alpha*.85))
		draw_string(Ui.head,at-Vector2(w*.5,0.),txt,0,-1,size_,Color(tone,alpha))

## A crest that opens for a moment when somebody goes down, with one notch for each in a row.
func _emblem():
	if c.kill_age>1.35 or c.kills<=0 or c.feed.is_empty():return
	var source:int=c.feed.back()[1]
	if source<0:return
	var u:float=c.kill_age/1.35
	var at:=Vector2(mid.x,dim.y-150.)
	var tone:=D.hue(source).lerp(WHITE,.18)
	var alpha:=1.-smoothstep(.70,1.,u)
	var pop:=1.-pow(1.-minf(1.,u*5.),3.)
	var r:=52.*pop
	draw_circle(at,r*.86,Color(DARK,.74*alpha))
	for j in 2:
		var a:=PI*j+u*1.2
		arc(r,a+.35,a+PI-.35,Color(tone,alpha),3.5,at)
	arc(r+7.+34.*u,0.,TAU,Color(tone,alpha*(1.-minf(1.,u*2.2))),2.,at)
	icon(source,at,96.*pop,Color(WHITE,alpha))
	var n:=mini(5,c.kills)
	for i in 5:
		var q:=at+Vector2((i-2)*17.,r+19.)
		Ui.diamond(self,q,6.5 if i<n else 5.,Color(tone if i<n else LINE,alpha),i<n)
	for s in [-1.,1.]:
		var x0:float=r+12.+20.*(1.-pop)
		draw_line(at+Vector2(s*x0,0),at+Vector2(s*(x0+90.*pop),0),Color(tone,alpha*.8),2.)

func _feed():
	for i in c.feed.size():
		var q:Array=c.feed[c.feed.size()-1-i]
		var t:float=q[3]
		var slide:=pow(1.-minf(1.,t*6.),3.)
		var alpha:=1.-smoothstep(3.7,4.5,t)
		var w:float=Ui.mono.get_string_size(q[0],0,-1,15).x
		var at:=Vector2(dim.x-55.-w-128.+slide*90.,118.+i*36.)
		draw_rect(Rect2(at,Vector2(w+128.,30.)),Color(DARK,.80*alpha))
		block(at.x+w+125.,at.y,3.,30.,Color(GOLD if q[2] else RED,alpha))
		if q[1]>=0:icon(q[1],at+Vector2(54.,15.),84.,Color(D.hue(q[1]).lerp(WHITE,.55),alpha))
		label(at+Vector2(112.,20.),q[0],15,Color(WHITE,alpha))

## The curve of a lobbed charge, and the ground it will reach.
func _path():
	var n:int=c.arc_path.size()
	if n<2:return
	var tone:=hue()
	for i in range(1,n):
		var s:=spot(c.arc_path[i])
		if s==Vector2.INF:continue
		var near:=1.-float(i)/n
		draw_circle(s,1.6+2.6*near,Color(tone,.30+.5*near))
	var end:Vector3=c.arc_path[n-1]
	var pts:=PackedVector2Array()
	var up:Vector3=c.p.up_direction
	var x:=up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.BACK).normalized()
	for i in 37:
		var s:=spot(end+(x.rotated(up,i*TAU/36.))*3.4)
		if s!=Vector2.INF:pts.append(s)
	if pts.size()>30:draw_polyline(pts,Color(tone,.65),2.,true)

func _scope():
	var r:=dim.y*.424
	var tone:=hue()
	for j in 4:
		var d:=Vector2.RIGHT.rotated(PI*.5*j)
		var perp:=d.rotated(PI*.5)
		draw_line(mid+d*14.,mid+d*r,DARK,1.5)
		draw_line(mid+d*r*.62,mid+d*r,DARK,5.)
		for i in range(1,11):
			var t:=mid+d*(14.+i*22.)
			var h:=perp*(8. if i%5==0 else 4.)
			draw_line(t-h,t+h,DARK,1.5)
	for i in 140:
		var a:=Vector2.RIGHT.rotated(TAU*i/140.)
		var b:=Vector2.RIGHT.rotated(TAU*(i+1)/140.)
		draw_colored_polygon([mid+a*r,mid+b*r,mid+b*dim.length(),mid+a*dim.length()],Color("03060bf6"))
	for j in 10:arc(r-j*3.5,0.,TAU,Color(.01,.02,.04,.34*(1.-j*.1)),4.)
	arc(r,0.,TAU,Color(tone,.75),2.)
	arc(r+9.,.32,PI-.32,Color(tone,.35),1.5)
	arc(r+9.,PI+.32,TAU-.32,Color(tone,.35),1.5)
	arc(17.,0.,TAU,Color(tone,.55),1.2)
	draw_circle(mid,2.6,Color(0.,0.,0.,.7))
	draw_circle(mid,1.7,Color("ff5a48"))
	var far:float=c.focus.from.distance_to(c.focus.at) if c.focus else 0.
	var h:Dictionary=c.ray(c.focus.from,c.focus.at,[c.p.get_rid()]) if c.focus else {}
	if h:far=c.focus.from.distance_to(h.position)
	label(mid+Vector2(r*.36,r*.30),"%05.1f M"%far if h else "- - -",15,tone)
	var ready:float=clampf(c.cooldown/maxf(.01,c.stats[3]),0.,1.)
	if ready>0.:arc(24.,-PI*.5,-PI*.5+TAU*(1.-ready),Color(WHITE,.8),2.)

# ------------------------------------------------------------------ choosing
func _ring():
	var t:float=c.ring.t
	var ease_:=1.-pow(1.-t,3.)
	draw_rect(Rect2(Vector2.ZERO,dim),Color(.01,.02,.04,.46*ease_))
	var n:=C.RACK.size()
	var pick:int=c.ring.pick
	var R:=286.*(.86+.14*ease_)
	for i in n:
		var id:int=C.RACK[i]
		var a:=-PI*.5+TAU*i/n
		var have:bool=c.bag.stock.has(id)
		var on:=id==pick
		var tone:=D.hue(id)
		var half:=PI/n-.018
		arc(R,a-half,a+half,Color(Color("0c1b28") if not on else tone.darkened(.55),.86*ease_),104.)
		arc(R+54.,a-half,a+half,Color(tone,(1. if on else .34)*ease_*(1. if have else .3)),4. if on else 2.)
		var at:=mid+Vector2.from_angle(a)*R
		icon(id,at,100. if not on else 118.,Color(WHITE if have else LINE,(1. if on or id==c.weapon else .66)*ease_))
		if id==c.weapon:Ui.diamond(self,mid+Vector2.from_angle(a)*(R+68.),5.,Color(tone,ease_),true)
	draw_circle(mid,188.,Color("07121ed8"))
	arc(188.,0.,TAU,Color(LINE,ease_),1.5)
	var id:int=pick if pick>=0 else c.weapon
	if id<0:
		label(mid+Vector2(-150,6),"ARSENAL",30,WHITE,Ui.head_wide,300,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var tone:=D.hue(id).lerp(WHITE,.15)
	icon(id,mid+Vector2(0,-46),262.,Color(WHITE,ease_))
	label(mid+Vector2(-170,44),C.title(id).to_upper(),25,WHITE,Ui.head,340,HORIZONTAL_ALIGNMENT_CENTER)
	var s:Array=C.ARMS[id]
	label(mid+Vector2(-170,70),"%s     /     KEY  %d"%[s[0],C.slot(id)],15,tone,Ui.mono,340,HORIZONTAL_ALIGNMENT_CENTER)
	var line:="%d  +  %d"%[c.clip[id],c.reserve[id]] if s[2]>0 else "%d DMG     /     %.1f M"%[s[1],s[7]]
	label(mid+Vector2(-170,102),line if c.bag.stock.has(id) else "NOT CARRIED",19,WHITE if c.bag.stock.has(id) else RED,Ui.mono,340,HORIZONTAL_ALIGNMENT_CENTER)
