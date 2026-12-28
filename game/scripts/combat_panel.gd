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
const Visor = preload("res://scripts/visor_instruments.gd")
var instruments := Visor.new()
var brand := FontVariation.new()
var model := FontVariation.new()

func bind(system):
	c=system
	icons=D.sheet("icons")
	c.bag.game.hud.combat_panel=self
	brand.base_font=Ui.body_m
	brand.spacing_glyph=2
	model.base_font=Ui.body
	model.spacing_glyph=2
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
		if c.patrol.alarm>0. and not Input.is_key_pressed(KEY_TAB):_security()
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

func _security():
	var at:=Vector2(62.,61.)
	Ui.soft(self,Rect2(0,12,312,100),Color("080d19ad"),0,108,18,20)
	instruments.security(self,at,k,c.tick_time)
	label(at+Vector2(43,-6),"SECURITY",19,Visor.MED,Ui.head_wide)
	label(at+Vector2(43,25),"%d s"%ceili(c.patrol.alarm),25,WHITE,Ui.mono)
	Ui.hgrad(self,Rect2(at+Vector2(114,16),Vector2(81,3)),Color(WHITE,.35),Color(WHITE,.13))
	block(at.x+114.,at.y+16.,81.*clampf(c.patrol.alarm/15.,0.,1.),3.,Visor.MED)

func _vitals():
	# The unarmed display keeps the local radar to its left.
	var at:=Vector2(75. if c.weapon>=0 else 249.,dim.y-123.)
	var hp:float=clampf(c.hp*.01,0.,1.)
	var tone:=Visor.MED if hp>.28 else Color("ff6956")
	var glow:=ICE if c.shield>0. else tone
	Ui.soft(self,Rect2(at-Vector2(119,92),Vector2(544,242)),Color("030c1ab3"),110,154,84,25)
	if c.shock>0.:
		Ui.soft(self,Rect2(at-Vector2(57,45),Vector2(363,153)),Color(glow,c.shock*.24),65,73,43,40)
	instruments.vital(self,at,k,c)
	label(at+Vector2(43,21),str(ceili(c.hp)),62,WHITE if hp>.28 else tone,Ui.head)
	for j in 5:
		var a:=at+Vector2(150.+j*25.,-4.)
		for layer in [Color("41505b"),GOLD,tone]:
			var fill:=1. if layer==Color("41505b") else clampf((c.tail*.01 if layer==GOLD else hp)*5.-j,0.,1.)
			var d:=Vector2(21.*fill,0)
			var bevel:=Vector2(-2,8)
			if fill>0.:draw_colored_polygon([a,a+d,a+d+bevel,a+bevel],layer)
	label(at+Vector2(43,60),"ARMOR",17,Visor.ICE,Ui.head_wide)
	label(at+Vector2(190,62),"%d%%"%c.defense,26,WHITE,Ui.head,80,HORIZONTAL_ALIGNMENT_RIGHT)
	if c.capacity>0.:
		meter(at+Vector2(44,76),164.,4.,c.shield/c.capacity,Visor.ICE,8)
		label(at+Vector2(210,83),"%d/%d"%[ceili(c.shield),int(c.capacity)],14,Visor.ICE,Ui.mono,60,HORIZONTAL_ALIGNMENT_RIGHT)
	elif c.weapon<0:
		label(at+Vector2(43,85),"K   FIT ARMOR",14,Visor.ICE)
	if c.hp<80. and c.hp>0.:label(at+Vector2(-19,-50),"T    USE PROVISIONS",16,GOLD)

func _keys():
	var gun:bool=c.gun()
	var technique: String = "RELOAD"
	if not gun:
		technique = {C.KATANA:"SPIRIT",C.KNIFE:"DASH",C.ECLIPSE:"MORPH",C.HAMMER:"SLAM",C.GLAIVE:"THROW"}[c.weapon]
	var actions:=[["RMB", "AIM" if gun else "GUARD"],["LMB", "FIRE" if gun else "STRIKE"],["R",technique]]
	if gun and c.reserve[c.weapon]==0 and c.clip[c.weapon]<c.stats[2]:actions[2]=["B","RESUPPLY"]
	var x:=mid.x-188.
	var y:=dim.y-39.
	for item in actions:
		var lit:bool=Input.is_action_pressed("aim" if item[0]=="RMB" else "fire") if item[0].length()>1 else c.loading>0.
		var w:=43. if item[0].length()>1 else 30.
		Ui.vgrad(self,Rect2(x,y-22.,w,29.),Color("344857c5"),Color("080e16e5"))
		var color:=GOLD if lit else WHITE
		block(x,y+6.,w,1.6,color)
		label(Vector2(x,y-2),item[0],15,color,Ui.mono,w,HORIZONTAL_ALIGNMENT_CENTER)
		label(Vector2(x+w+10,y-1),item[1],17,color,Ui.head)
		x+=123.

# A slashed, oval zero distinguishes the chamber count from the smaller
# reserve digits. Build it in the same pixel grid as the bundled typeface.
func _rounds(p:Vector2, value:String, sz:int, ink:Color) -> float:
	var step:=sz*.564
	for i in value.length():
		var a:=p+Vector2(i*step,0.)
		if value[i]!="0":
			label(a,value[i],sz,ink,Ui.mono)
			continue
		var path:=PackedVector2Array()
		for j in 49:
			var t:=TAU*j/48.
			path.append(a+Vector2(.287+.208*cos(t),-.365+.326*sin(t))*sz)
		var start:=a+Vector2(.10,-.17)*sz
		var end:=a+Vector2(.475,-.56)*sz
		for offset in [Vector2(0,sz*.06),Vector2.ZERO]:
			var col:=ink if offset.y==0. else Color(0,0,0,.55)
			var shifted:=Transform2D(0.,offset)*path
			draw_polyline(shifted,col,sz*.098,true)
			draw_line(start+offset,end+offset,col,sz*.085,true)
	return value.length()*step

# A time-limited quick-slot reminder preserves the sibling silhouette.
func _switch_hint(at:Vector2):
	var slot:=C.slot(c.weapon)
	for id in C.KEYS[slot-1]:
		if id!=c.weapon and c.bag.stock.has(id):
			icon(id,at+Vector2(46,-74),86.,Color(WHITE,.76))
			label(at+Vector2(-20,-69),str(slot),15,GOLD)
	label(at+Vector2(102,-68),"MMB   WHEEL     H   STOW",14,WHITE)

func _weapon():
	var lift:float=pow(1.-clampf(c.state.drawn/.32,0.,1.),3.)
	var at:=Vector2(dim.x-318.,dim.y-102.+16.*lift)
	var tone:=hue()
	Ui.soft(self,Rect2(at-Vector2(176,128),Vector2(550,264)),Color("030a16bb"),148,57,88,30)
	instruments.weapon(self,at,k,c,tone)
	var title:=C.title(c.weapon).to_upper()
	var first:=title.get_slice(" ",0)
	var other:=title.substr(first.length())
	var sz:=19 if title.length()<18 else 17
	var p:=at+Vector2(77,-32)
	label(p,first,sz,WHITE,brand)
	label(p+Vector2(Ui.tw(first,sz,brand),0),other,sz,Color("c4cfda"),model)
	var status:=""
	if c.gun():
		var n:int=c.clip[c.weapon]
		var rounds:="%02d"%n
		var number_size:=71 if n<100 else 57
		var ammo_color:=Visor.MED if n<=maxi(1,int(c.stats[2]*.15)) and c.loading<=0. else Color.WHITE
		var gap:=_rounds(p+Vector2(-3,68),rounds,number_size,ammo_color)+5.
		label(p+Vector2(gap,65),"/",23,Visor.GOLD,Ui.mono)
		label(p+Vector2(gap+24,65),"%02d"%c.reserve[c.weapon],31,Color("d2dde7"),Ui.mono)
		if c.loading>0.:status="LOADING"
		elif c.vent>0.:status="VENTING"
		elif n==0:status="R   LOAD" if c.reserve[c.weapon]>0 else "B   RESUPPLY"
		elif c.weapon==C.RAIL and c.state.charge>0.:status="CHARGE  %d%%"%roundi(c.state.charge*100.)
		elif c.weapon==C.BEAM and c.heat>.05:status="HEAT  %d%%"%roundi(c.heat*100.)
		elif c.weapon==C.LMG and c.state.spin>.05:status="SPIN  %d%%"%roundi(c.state.spin*100.)
	else:
		var b=c.blade
		var action:="READY"
		var info:=""
		match c.weapon:
			C.KATANA:info="SPIRIT    %d%%"%roundi(b.gauge*100.)
			C.ECLIPSE:
				action="AXE" if b.axe else "SWORD"
				info="PHIALS   %d / 5"%b.phials
			C.HAMMER:
				action="CHARGE  %d"%b.level if b.charge>0. else "READY"
				info="RELEASE   SLAM" if b.charge>0. else "HOLD   CHARGE"
			C.KNIFE,C.GLAIVE:
				info="DASH" if c.weapon==C.KNIFE else "THROW"
				info+="   %.1f s"%b.tired if b.tired>0. else "   READY"
		if c.guard:action="GUARD"
		elif b.level>0:action="CHARGE  %d"%b.level
		elif b.combo>0 and (b.busy() or b.chain>0.) and c.weapon!=C.ECLIPSE:action="CHAIN  %d"%b.combo
		label(p+Vector2(0,43),action,39,WHITE,Ui.head)
		label(p+Vector2(0,71),info,19,tone,Ui.mono)
	if status!="":label(at+Vector2(77,-64),status,17,GOLD,Ui.head_wide)
	elif c.state.drawn<1.6 and not c.ring.open:_switch_hint(at)
	if not c.ring.open and c.bag.game.hud.sub_txt=="" and not Input.is_key_pressed(KEY_TAB):_keys()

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
		var tone:=Visor.MED if a.guard_unit or a.exposed>0. else ICE
		if width>100.:
			# Lift the callout clear of the head and the line of fire.
			var off:=1. if s.x+width+52.<dim.x else -1.
			x=s.x+43. if off>0. else s.x-43.-width
			y-=25.
			draw_line(s,Vector2(x if off>0 else x+width,y),Color(WHITE,.72),1.2,true)
			Ui.hgrad(self,Rect2(x-5,y-33,width+10,38),Color("07111ddd"),Color("060b16b3"))
			label(Vector2(x+4,y-10),"RECOVERING" if a.incapacitated() else name_of(a),16,WHITE,Ui.head)
			label(Vector2(x+105,y-10),str(ceili(a.health)),16,tone,Ui.mono,43,HORIZONTAL_ALIGNMENT_RIGHT)
		else:block(x-3,y-3,width+6,12,DARK)
		meter(Vector2(x,y),width,5,a.health/a.max_health,tone,1,a.trailing/a.max_health)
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
