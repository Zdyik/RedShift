extends RefCounted
## +Z is always the outward normal, the origin the centre of the threshold.
const Batch:=preload("batch.gd")
const Forge:=preload("res://scripts/relay_forge.gd")
const Relief:=preload("street_elevations.gd")
const Threshold:=preload("threshold.gd")
const Gas:=preload("gas_pool.gd")
const Interiors:=preload("interiors.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const WIDTH:=8.
const DEPTH:=8.
const HEIGHT:=3.55
const GROUND:=.12
const DOOR:=2.03
const HEAD:=2.65
const REVEAL:=.22
const STONE:=Color("938573")
const OAK:=Color("453022")
const BRONZE:=Color("ae8147")

# Generate a unit envelope in the original mesh's coordinate space. The
# facade material still reads the entire lot size and height, so the upper
# floors' windows and bonds stay in register when the block changes tier.
static func _panel(g:Forge,n:Vector3,x:Vector3,y:Vector3,left:float=-.5,right:float=.5,bottom:float=-.5,top:float=.5)->void:
	var p:=n*.5
	Relief._face(g,p+x*left+y*bottom,p+x*right+y*bottom,p+x*right+y*top,p+x*left+y*top,n)

static func _shell(out:Vector3,width:float,height:float,offset:float)->ArrayMesh:
	var g:=Forge.new()
	g.pivot=Vector2.ZERO
	var x:=Y.cross(out)
	for s:float in BOTH:
		_panel(g,x*s,out,Y)
		_panel(g,Y*s,x,out)
	_panel(g,-out,x,Y)
	var left:=(offset-.5*DOOR)/width
	var right:=(offset+.5*DOOR)/width
	_panel(g,out,x,Y,-.5,left)
	_panel(g,out,x,Y,right,.5)
	_panel(g,out,x,Y,left,right,(GROUND+HEAD)/height-.5)
	return Relief._seal(g)

# The plinth, solid volume and exterior are cut from the same plan as
# the install() call. Only the back eight metres of this shop bay are
# hollow; the rest of the building retains its original solid volume.
static func carve(b:Batch,centre:Vector3,size:Vector3,out:Vector3,stone:Color)->void:
	var x:=Y.cross(out)
	var board:=Basis(x,Y,out)
	var width:=size.dot(x.abs())
	var depth:=size.dot(out.abs())
	var count:=roundi(width/3.25)
	var offset:=(floori(count*.5)+.5)*(width/count)-width*.5
	var at:=centre+out*(depth*.5)+x*offset
	b.open_facade=_shell(out,width,size.y,offset)
	b.facade_offset=b.buffers["box/facade"].size()-20
	var clear:=HEIGHT+GROUND
	b.solid_basis(centre+Y*((size.y+clear)*.5),Vector3(width,size.y-clear,depth),board)
	b.solid_basis(centre+Y*(clear*.5)-out*(DEPTH*.5),Vector3(width,clear,depth-DEPTH),board)
	b.solid_basis(at+Y*((clear+HEAD+GROUND)*.5)-out*REVEAL*.5,Vector3(DOOR,HEIGHT-HEAD,REVEAL),board)
	for s:float in BOTH:
		var span:=(width-WIDTH)*.5-s*offset
		var cheek:=at+x*s*(WIDTH+span)*.5
		b.solid_basis(cheek+Y*clear*.5-out*DEPTH*.5,Vector3(span,clear,DEPTH),board)
		var side:=(WIDTH-DOOR)*.5
		var jamb:=at+x*s*(DOOR+side)*.5
		b.solid_basis(jamb+Y*clear*.5-out*REVEAL*.5,Vector3(side,clear,REVEAL),board)
		var tint:=Color(stone,.27)
		b.part("formed",cheek+x*s*.065+Y*.27-out*depth*.5,Vector3(span+.13,.46,depth+.26),tint,"masonry",board)
		b.part("formed",jamb+Y*.27+out*.039,Vector3(side,.46,.182),tint,"masonry",board)
	b.part("formed",at+Y*.27-out*(DEPTH+depth+.13)*.5,Vector3(WIDTH,.46,depth-DEPTH+.13),Color(stone,.27),"masonry",board)
	var cover:=x.abs()*WIDTH+Y*HEIGHT+out.abs()*DEPTH
	var mid:=at+Y*(GROUND+HEIGHT*.5)-out*DEPTH*.5
	b.root.set_meta("room_cover",[AABB(mid+b.shift-cover*.5,cover)])

static func install(b:Batch,p:Vector3,frame:Basis,seed:int,shop:bool)->void:
	var at:=p+Y*GROUND
	var x:=frame.x
	var out:=frame.z
	var c:=at-out*(REVEAL*.5)
	# Recessed stops, heel stones, engaged fluted shafts and bronze
	# ferrules straddle the external brick and interior panelling.
	for s:float in BOTH:
		var jamb:=at+x*s*(DOOR*.5+.066)
		b.part("formed",jamb+Y*HEAD*.5-out*.026,Vector3(.132,HEAD,.468),OAK,"wood",frame)
		b.part("formed",jamb+x*s*.106+Y*HEAD*.5+out*.141,Vector3(.13,HEAD,.278),STONE,"stone",frame)
		b.part("formed",jamb+x*s*.031+Y*.136+out*.187,Vector3(.232,.295,.28),STONE,"stone",frame)
		var shaft:=jamb+x*s*.031+out*.24
		b.rod(shaft+Y*.291,shaft+Y*2.479,.069,OAK,"wood")
		for f:float in BOTH:
			var ridge:=shaft+out*.052+x*f*.046
			b.rod(ridge+Y*.309,ridge+Y*2.44,.016,BRONZE,"brass")
		for h:float in [.29,.335,2.39,2.453]:
			b.part("turned",shaft+Y*h,Vector3(.163,.036,.163),BRONZE,"brass")
		b.part("formed",shaft+Y*2.56,Vector3(.21,.18,.19),STONE,"stone",frame)
		b.footprint(shaft,.54,.62,.68,.13,atan2(out.x,out.z),Vector2(.22,.28))
	b.part("formed",c+Y*(HEAD+.07),Vector3(2.28,.14,.308),OAK,"wood",frame)
	b.part("formed",at+Y*(HEAD+.16)+out*.177,Vector3(2.48,.328,.194),OAK,"wood",frame)
	for h:float in [2.656,2.96]:
		b.part("formed",at+Y*h+out*.282,Vector3(2.556,.043,.071),BRONZE,"brass",frame)
	# A lit leaded transom is the common street cue for usable doors.
	var centre:=at+Y*2.811+out*.279
	b.part("formed",centre,Vector3(1.873,.218,.025),Color("b97c42"),"glow",frame)
	for i in range(-5,6):
		var node:=centre+x*i*.164+out*.023
		if i==0:
			b.rod(node-out*.021,node+out*.016,.123,BRONZE,"brass")
			b.rod(node+out*.015,node+out*.026,.103,OAK,"wood")
			for j in 8:
				var petal:=node+out*.026+(Y*cos(j*TAU/8.)+x*sin(j*TAU/8.))*.072
				b.rod(petal,node+out*.062,.013,BRONZE,"brass")
			b.part("stud",node+out*.057,Vector3.ONE*.058,BRONZE,"brass")
			continue
		for s:float in BOTH:
			var point:=node+x*.082*s
			b.rod(point,node+Y*.114,.011,BRONZE,"brass")
			b.rod(point,node-Y*.114,.011,BRONZE,"brass")
	b.part("formed",at+Y*.003,Vector3(2.08,.015,.385),BRONZE,"brass",frame)
	for i in range(-4,5):
		b.part("stud",at+x*i*.227+Y*.011+out*.156,Vector3(.019,.009,.019),BRONZE,"brass",frame)
	var leaves:Node3D=Threshold.install(b,c,out,DOOR,HEAD)
	leaves.set_meta("use","shop" if shop else "home")
	Interiors.furnish(b,at,frame,WIDTH,DEPTH,HEIGHT,seed,shop)
	leaves.bind_floor(b.root.get_node("InstrumentRoom" if shop else "DrawingRoom"))

# Twin bracket lights identify the accessible doors from across the road.
# A soft, short downlight illuminates the knocker inside the recessed stop.
static func sconce(b:Batch,p:Vector3,frame:Basis,s:float)->Vector3:
	var out:=frame.z
	var root:=p+frame.x*s*1.146+Y*2.582+out*.302
	var end:=root+out*.509
	var lamp:=end-Y*.459
	var iron:=Color("34302c")
	b.part("formed",root,Vector3(.144,.32,.053),BRONZE,"brass",frame)
	b.part("formed",root+out*.033,Vector3(.089,.274,.036),iron,"iron",frame)
	for h:float in [-.12,.12]:
		b.part("stud",root+out*.053+Y*h,Vector3.ONE*.037,BRONZE,"brass")
	b.rod(root,end,.024,iron,"iron")
	b.rod(end+Y*.042,end-Y*.047,.037,BRONZE,"brass")
	b.rod(end,lamp,.018,iron,"iron")
	var q:=root-Y*.078
	for i in range(1,10):
		var u:=float(i)/9.
		var tip:=root+out*(.067+.314*u)+Y*(.139*sin(u*PI)-.078*(1.-u))
		b.rod(q,tip,.015,BRONZE,"brass")
		q=tip
	var gas:=Gas.Burner.new()
	gas.name="DoorLamp"
	gas.position=b.shift+lamp
	gas.light_color=Color("ffc17b")
	gas.light_size=.129
	gas.light_energy=1.87
	gas.light_specular=.67
	gas.light_volumetric_fog_energy=.21
	gas.light_cull_mask=1
	gas.omni_range=4.39
	gas.omni_attenuation=1.16
	gas.distance_fade_enabled=true
	gas.distance_fade_begin=32.
	gas.distance_fade_length=22.
	var shade:=Gas.downlight(b,lamp-Y*.318,gas.light_color,2.82,true)
	if shade:
		shade.basis=Basis.looking_at(-out-frame.x*s*.99-Y*.91,Y)
		shade.light_cull_mask=1
		shade.spot_angle=58.
		shade.spot_range=3.45
	Gas.install(b,gas,b.gas_line(lamp),shade)
	return lamp
