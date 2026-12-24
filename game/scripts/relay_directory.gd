extends Control
## A station schematic. The main concourse and the central market are expanded
## for readability. Pins always use the actual deck coordinates in the world.
const L=preload("res://scripts/relay_lift.gd")
const G=preload("res://scripts/relay_garden.gd")
const T=preload("res://scripts/relay_transit.gd")
const COLOURS:=L.L.HUE
const LINE:=Color("537284")
const TRACK:=Color("ffbd6f")
const MIST:=Color("91a9bb")
var ex
var level:=0
var current:=0
var here:Vector3
var forward:Vector3
var pick:=0
var people:=false
var games:=false
var over:=-1
var hits:=[]
var bg:=Color("0b1723")
signal closed

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	here=ex.to_local(ex.shore.ch.pl.global_position)
	for place in ex.places[0]:
		if place.title=="Pipit":place.at=ex.shore.ops.PADS[ex.shore.ops.berth]
	forward=ex.global_basis.inverse()*(-ex.shore.ch.pl.cam.global_basis.z)
	current=ex.floor_id(here)
	level=current
	if not ex.target.is_empty():
		level=ex.target.deck
		games=ex.target.has("arcade") or ex.target.get("tab","")=="games"
		people=(ex.target.has("person") or ex.target.get("tab","")=="people") and not games
		pick=maxi(0,_entries().find(ex.target))
	queue_redraw()

func _entries()->Array:
	if level>=4 and (people or games):
		var district=ex.shore.cy.districts
		var name_id:String=district.NAMES[level-4]
		var title_text:String=district.GAMES[level-4]
		var dest:Vector3=district.fixtures[Vector2i(level,0)].at
		if people:dest+=Vector3(3,0,1.)
		return [{"title":name_id if people else title_text,"desc":title_text if people else name_id,"deck":level,"at":dest,"via":"district","tab":"people" if people else "games"}]
	if games:return ex.shore.residents.club.records[level]
	return ex.shore.residents.roster[level] if people else ex.places[level]

func _tab(tab:int):
	people=tab==1
	games=tab==2
	_change(level)

func _change(i:int):
	ex.shore.game.sfx.play("blip",-9.)
	level=posmod(i,L.IDS.size())
	pick=0
	over=-1
	hits.clear()
	queue_redraw()

func handle(e:InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT,KEY_A:_change(level-1)
			KEY_RIGHT,KEY_D:_change(level+1)
			KEY_TAB:_tab(2 if people else (0 if games else 1))
			KEY_G:_tab(2)
			KEY_UP,KEY_W:pick=posmod(pick-1,_entries().size());ex.shore.game.sfx.play("blip",-11.)
			KEY_DOWN,KEY_S:pick=posmod(pick+1,_entries().size());ex.shore.game.sfx.play("blip",-11.)
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7:_change(e.keycode-KEY_1)
			KEY_ENTER,KEY_KP_ENTER,KEY_F:_track_pick()
			KEY_BACKSPACE,KEY_DELETE:_clear()
			KEY_ESCAPE,KEY_N:closed.emit()
		queue_redraw()
	elif e is InputEventMouse:
		var point:Vector2=(e.position-_offset())/_scale()
		var hit:=-1
		for entry in hits:
			if entry[0].has_point(point):hit=entry[1]
		if hit!=over:
			over=hit
			queue_redraw()
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT:closed.emit()
			if e.button_index==MOUSE_BUTTON_LEFT:
				if hit>=32:_tab(hit-32)
				elif hit==30:_clear()
				elif hit==31:closed.emit()
				elif hit>=20:_change(hit-20)
				elif hit>=0:
					pick=hit
					_track_pick()

func _track_pick():
	ex.track(_entries()[pick])
	closed.emit()

func _clear():
	ex.clear_pin()
	closed.emit()

func _scale()->float:return minf(size.x/1600.,size.y/900.)
func _offset()->Vector2:return (size-Vector2(1600,900)*_scale())*.5
func _txt(x:float,y:float,t:String,sz:int,c:Color,font:Font=Ui.mono):
	Ui.text(self,Vector2(x,y),t,sz,c,font,HORIZONTAL_ALIGNMENT_LEFT,-1.,0.)

func _p(x:float,z:float)->Vector2:
	if x< -100. and level<2 and z<=212.:
		var end:=241. if level==0 else 280.
		var start:=320. if level==0 else 414.
		return Vector2(84.+clampf((x+506.)/406.,0.,1.)*(end-84.),start+(z-102.)*1.02)
	match level:
		0:return Vector2(592+3.51*x,254.+(minf(216,z)-90.)*2.1+maxf(0.,z-216.)*.476)
		1:return Vector2(592+3.12*x,260.+(z-175.)*11.85)
		2:return Vector2(592+_arc(x,3810.,2644.),246.+(minf(z,500.)-330.)*1.14+maxf(0.,z-500.)*.303)
	return Vector2(592+_arc(x,3570.,2196.),248.+(minf(z,500.)-300.)*1.064+maxf(0.,z-500.)*.293)

# Keep the central junction legible while fitting both outer arcs.
func _arc(x:float,r:float,span:float) -> float:
	var a:=r*asin(clampf(absf(x)/r,0.,1.))
	var margin:=minf(a,480.)*.735+maxf(0.,a-480.)*143./(span-480.)
	return signf(x)*margin

func _blocks(home:bool) -> void:
	for d in ex.shore.cy.blocks.plots:
		if d.deck!=level or d.home!=home or d.n<2:continue
		var x:float=d.frame.origin.x
		var z:float=d.z-d.frame.basis.z.z*d.size.y*.5
		var mid:=_p(x,z)
		var tall:bool=d.n>9
		var size:=Vector2(maxf(1.2,d.size.x*(.08 if absf(x)>480. else .69)),_p(x,z+d.size.y*.5).y-_p(x,z-d.size.y*.5).y)
		draw_rect(Rect2(mid-size*.5,size),Color(TRACK if tall else LINE,.64))

func _rect(x:float,z:float,w:float,d:float,c:Color):
	var rect:=Rect2(_p(x,z),_p(x+w,z+d)-_p(x,z))
	draw_rect(rect,Color(c,.19))
	draw_rect(rect,Color(c,.8),false,1.4,true)

func _path(points:Array,c:Color,w:=3.):
	var pts:=PackedVector2Array()
	for pt in points:pts.append(_p(pt[0],pt[1]))
	draw_polyline(pts,c,w,true)

func _circle(at:Vector2,r:float,c:Color):
	draw_arc(at,r,0,TAU,54,c,1.64,true)

func _plan():
	var accent:Color=COLOURS[level]
	var district=ex.shore.cy.blocks.neighbourhoods
	if level<2:
		var h:=320. if level==0 else 414.
		var w:=148. if level==0 else 194.
		var box:=Rect2(84,h,w,111.)
		draw_rect(box,Color(accent,.14))
		draw_rect(box,accent,false,1.6)
		for n in 3:
			for j in 16:
				draw_rect(Rect2(89+j*(w-8.)/16.,h+10.+n*30.,(w-8.)/16.-2.,15.),Color(accent,.46))
		draw_line(Vector2(box.end.x,h+99.),_p(-63. if level==0 else -99.,199.),accent,3.)
		_txt(84,h-17.,district.NAMES[level].to_upper(),16,accent)
	match level:
		0:
			_rect(-64,118,128,91,LINE)
			_rect(-64,136,36,52,accent)
			_rect(31,130,33,61,accent)
			for x in [-32.5,46.5]:_rect(x-10.5,102,21,16,LINE)
			_rect(-132,215,264,440,LINE)
			for x in [-88.,88.]:
				for z in [278.,410.,547.]:
					var p:=_p(x,z)
					draw_rect(Rect2(p-Vector2(73,23),Vector2(146,46)),Color(LINE,.32))
					_circle(p,18.,LINE)
			_path([[0,121],[0,410],[88,410]],accent)
			_txt(543,718,"DOCK   03",17,MIST)
		1:
			_rect(-100,192,200,22,LINE)
			for x in [-48.,-17.,17.,48.]:
				_rect(x-10.5,176.,21.,16.,LINE)
				_path([[x,191],[x,196]],LINE,5.)
			_path([[-98,201.5],[98,201.5]],accent,6.)
			for s in [-1.,1.]:
				_rect(79.*s if s>0 else -99.,193.5,20,15,accent)
				for x in [34,68.5]:
					var z:=197.7 if x<40 else 206.
					_path([[s*x,z],[(x+11.)*s,z],[(x+11.)*s,201.5]],TRACK)
					for j in 6:_path([[(x+j*1.92)*s,z-.52],[(x+j*1.92)*s,z+.52]],TRACK,1.6)
			_txt(120,293,"D1   /   LABS",17,MIST)
			_txt(468,672,"HANGAR  VIEWING  GLASS",17,MIST)
			_txt(520,606,"SKY  WALK",17,accent)
		2:
			_rect(-2437.,330.,4874.,RingCity.TZ1-330.,LINE)
			_blocks(false)
			for kind in ex.D.PLAN:
				var dims:Vector2=ex.D.SIZE[kind]
				for p in ex.D.PLAN[kind]:_rect(p[0]-dims.x*.5,p[1],dims.x,dims.y,LINE)
			for x in [-398.,404.]:_rect(x-12.,389.,24.,19.,accent)
			_rect(19,358,22,22,accent)
			_rect(-25.,367.,12.,10.,accent)
			_path([[0,337],[0,382],[-16,382],[-16,422]],LINE,2.)
			for s in [-1.,1.]:
				_path([[-496.,430.+s*4.],[496.,430.+s*4.]],TRACK,2.)
				for x in T.STOPS:
					_rect(x-38.,430.+s*8.-1.8,76.,3.6,TRACK)
					_path([[x+s*38.,430.+s*8.],[x+s*60.,430.+s*8.]],TRACK,4.)
					draw_rect(Rect2(_p(x-s*39.6,430.+s*7.32)-Vector2.ONE*4.,Vector2.ONE*8.),Ui.DATA)
			for tr in ex.shore.cy.transit.trains:
				var x:float=ex.shore.cy.transit._place(tr[2],fposmod(ex.shore.cy.t+tr[3],ex.shore.cy.transit.round_time)).x
				if absf(x)<496.:draw_circle(_p(x,430.-tr[2]*4.),4.5,Ui.TXT)
			_txt(129,485,"TRANSIT    /    LINE  3",16,TRACK)
			_txt(129,509,"01   GARDEN GATE",15,MIST)
			_txt(550,509,"02   KESSARI CROSS",15,MIST)
			_txt(895,509,"03   FOUNDRY",15,MIST)
			_txt(129,746,"Upper platforms    /    Gold stairs    ·    Blue lifts    ·    White trains",16,TRACK,Ui.body)
		3:
			_rect(-2062.,300.,4124.,RingCity.LZ1-300.,LINE)
			_blocks(true)
			var pts:=[]
			for j in range(-715,716,4):pts.append([j,G.stream_z(j)])
			_path(pts,Color("3174aa"),11.)
			for x in G.BRIDGES:
				var z:=G.stream_z(x)
				_path([[x,z-4.],[x,z+4.]],Ui.TXT2,3.)
			_path([[-2062.,430.],[2062.,430.]],accent,3.)
			for x in [-203.,203.]:
				_circle(_p(x,404.),29.,accent)
				_path([[x,414.],[x,430.]],LINE,2.)
			_rect(-24,401,48,13,accent)
			for x in [-24.,24.]:_path([[x,388.],[x,426.]],TRACK,3.)
			_txt(137,387,"WEST GROVE",16,MIST)
			_txt(903,387,"EAST GROVE",16,MIST)
			_txt(150,454,"CHERRY WALK",16,accent)

		4,5,6:
			_rect(-2062.,300.,4124.,RingCity.LZ1-300.,LINE)
			_blocks(true)
			_path([[-2062.,430.],[2062.,430.]],accent,5.)
			for z in [399.,461.]:
				_path([[-2062.,z],[2062.,z]],Color(accent,.36),13.)
				for x in range(-7,8):
					var mid:=x*93.46
					for dx in [-29.,0.,29.]:_path([[mid+dx,z-6.],[mid+dx,z+6.]],LINE,2.)
			for x in [-93.46,0.,93.46]:_circle(_p(x,409.),18.,accent)
			_txt(135,460,L.TITLES[level],18,accent)
			_txt(784,566,"SKYWALKS    /    10",16,MIST)

	if level>=2:
		var extent:=2437. if level==2 else 2062.
		_path([[-extent,640.],[extent,640.]],accent,6.)
		for z in district.AVENUES:_path([[-extent,z],[extent,z]],Color(accent,.66),2.)
		_path([[9.4,483.],[9.4,1206.]],TRACK,2.)
		_txt(147,_p(0.,640.).y-12.,district.NAMES[level].to_upper(),17,accent)

# Keep the click targets distinct even when a patrol passes another person
# or two staff share a counter. Only the label moves. The anchor stays put.
func _markers(data:Array,player:Vector2,field:Rect2)->Array[Vector2]:
	var marks:Array[Vector2]=[]
	for d in data:
		var origin:=_p(d.at.x,d.at.z)
		var at:=origin
		if people or games or level>=2 or d.via=="quarter":
			for j in 49:
				var radius:=0. if j==0 else 48.+floori((j-1)/12.)*25.
				at=origin+Vector2.DOWN.rotated(((j-1)%12)*TAU/12.)*radius
				if not field.grow(-19.).has_point(at):continue
				if level==current and at.distance_to(player)<45.:continue
				var clear:=true
				for other in marks:
					if absf(other.x-at.x)<39. and absf(other.y-at.y)<39.:
						clear=false
						break
				if clear:break
		marks.append(at)
	return marks

func _draw():
	hits.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("030912f5"))
	draw_set_transform(_offset(),0.,Vector2.ONE*_scale())
	var c:Color=COLOURS[level]
	_txt(65,63,"REDSHIFT    /    HIGH COUNCIL RELAY",16,c)
	_txt(64,119,"Station directory",49,Ui.TXT,Ui.head)
	var tab:=2 if games else (1 if people else 0)
	for i in 3:
		var rect:=Rect2(423+100*i,64,100,60)
		hits.append([rect,i+32])
		draw_rect(rect,Color(c,.21 if over==i+32 else .105))
		_txt(441+100*i,101,["PLACES","PEOPLE","GAMES"][i],19,c if tab==i else MIST,Ui.head)
		if tab==i:draw_rect(Rect2(438+100*i,113,70,3),c)
	_txt(731,100,"[TAB]",15,Ui.TXT)
	for i in L.IDS.size():
		var x:=64.+i*210.
		var r:=Rect2(x,152,204,54)
		hits.append([r,20+i])
		draw_rect(r,Color(COLOURS[i],.18 if i==level or over==20+i else .055))
		if i==level:draw_rect(Rect2(x,203,204,3),c)
		_txt(x+10,186,L.DECK[i],17,COLOURS[i])
		_txt(x+43,186,L.TITLES[i],16,Ui.TXT if i==level else MIST,Ui.head)
		if i==current:draw_circle(Vector2(x+192.,179.),5.,Ui.TXT)
	var field:=Rect2(64,225,1056,536)
	draw_rect(field,bg)
	for i in 33:
		for j in 17:draw_circle(Vector2(80+i*32,238+j*32),1.08,Color(LINE,.58))
	_plan()
	var index:=over if over>=0 and over<20 else pick
	var data:=_entries()
	var chosen:Dictionary=data[index]
	var q:=_p(here.x,here.z).clamp(field.position+Vector2.ONE*18,field.end-Vector2.ONE*18)
	var marks:=_markers(data,q,field)
	if people or games or level>=2:
		for i in data.size():
			var anchor:=_p(data[i].at.x,data[i].at.z)
			if anchor.distance_to(marks[i])>1.:
				draw_line(anchor,marks[i],Color(c,.74),1.6,true)
				draw_circle(anchor,3.,c)
	for i in data.size():
		var d:Dictionary=data[i]
		var p:=marks[i]
		var spacing:=minf(63.,516./data.size())
		var y:=240.+i*spacing
		var sel:=i==index
		var row:=Rect2(1145,y-10,361,spacing-2.)
		hits.append([row,i])
		hits.append([Rect2(p-Vector2.ONE*18,Vector2.ONE*36),i])
		if sel:draw_rect(row,Color(c,.115))
		var colour:Color=Ui.ACC if is_same(d,ex.target) else c
		if people and level<4 and d.person in ex.shore.residents.Story.DUTIES:colour=TRACK
		draw_circle(p,16.,colour if sel else bg,true,-1.,true)
		_circle(p,16.,colour)
		_txt(p.x-9.,p.y+5.,"%02d"%(i+1),15,bg if sel else colour)
		_txt(1162,y+18,"%02d"%(i+1),17,colour)
		_txt(1203,y+16,d.title,23,Ui.TXT,Ui.head)
		_txt(1203,y+33,d.desc,14,MIST,Ui.body)
	if level==current:
		var aim:=Vector2(forward.x,forward.z).normalized()
		var wing:=aim.orthogonal()
		_circle(q,22.,Ui.TXT)
		var arrow:=PackedVector2Array([q+aim*17.,q+wing*9.-aim*10.,q-aim*5.,q-wing*9.-aim*10.])
		draw_colored_polygon(arrow,Ui.TXT)
	if games and level<4:
		var club=ex.shore.residents.club
		var record:Dictionary=club.stats[chosen.person]
		_txt(1161,441,"SIX LIGHTS    %d / 6"%club.medals.size(),20,TRACK)
		for i in 6:
			var col:Color=club.TINT[i] if club.medals.has(i) else LINE
			draw_circle(Vector2(1173+47*i,478),11.,col,true,-1.,true)
			if i==club.BOOK[chosen.person][0]:_circle(Vector2(1173+47*i,478),16.,TRACK)
		var complete:bool=club.medals.size()==club.TITLES.size()
		_txt(1161,540,"Six Lights earned" if complete else "Win all six games to earn",21,TRACK if complete else Ui.TXT,Ui.body_m)
		_txt(1161,569,"Pin fitted to your backpack." if complete else "a pin for your backpack.",21,Ui.TXT,Ui.body_m)
		_txt(1161,640,"RECORD    %d W   /   %d L"%[record.wins,record.losses],18,c)
		_txt(1161,684,"FISH      %d / 6"%club.fish.size(),18,MIST)
	draw_rect(Rect2(64,783,1445,1),Color(LINE,.58))
	_txt(65,827,"TRACK   /   "+chosen.title.to_upper(),22,c,Ui.head)
	_txt(65,858,"Tab  Switch list    ·    G  Games    ·    A / D  Deck    ·    W / S  Select    ·    Enter  Track    ·    Click a name to pin",18,MIST,Ui.body)
	if not ex.target.is_empty():
		_txt(794,98,"PIN    /    "+ex.target.title,19,Ui.ACC)
		hits.append([Rect2(1118,64,205,53),30])
		_txt(1130,98,"CLEAR  [DEL]",18,Ui.TXT if over==30 else MIST)
	_txt(1372,98,"CLOSE  [N]",18,c if over==31 else Ui.TXT)
	hits.append([Rect2(1336,63,178,54),31])
	_txt(1150,837,"OFF DUTY   /   "+L.DECK[level] if games else ("GOLD   /   CREW ACTIVITIES" if people else "SCHEMATIC    /    "+L.DECK[level]),17,TRACK if people or games else MIST)
