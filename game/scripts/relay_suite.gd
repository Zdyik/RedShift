extends "res://scripts/relay_apartments.gd"
## The service core and the suites have separate caches. A suite is built once
## per design and palette, and repeated without stretching its furniture.
const S=preload("res://scripts/relay_block_kit.gd")
const Cabinetry=preload("res://scripts/relay_cabinetry.gd")
const Sections=preload("res://scripts/relay_sections.gd")
const Bedding=preload("res://scripts/relay_bedding.gd")
const Details=preload("res://scripts/relay_suite_details.gd")
const NAMES:=["Sleeping suite","Supper club","Reading salon","Listening room","Winter garden","Optics lab","Design studio","Tea gallery","Exchange","Sakura","Pelagic","Solstice","Polar"]
var timber:Color
var lanterns:Array[Vector4]=[]

func lantern(p:Vector3,r:float):
	lanterns.append(Vector4(p.x,p.y,p.z,r))
	# The rib profile and the paper share a latitude so there are no
	# broken lines where the frame turns away from an oblique view.
	post(p,p+Y*(3.53-p.y),.009,IRON)
	paper_lantern(p,r,true)
	f.paint(IRON,.39,.48)
	f.rod(p+Y*(3.506-p.y),p+Y*(3.55-p.y),.067,.098,14)
	f.rod(p+Y*r*1.13,p+Y*r*1.264,r*.34,r*.19,14)
	f.rod(p-Y*r*1.25,p-Y*r*1.144,r*.211,r*.34,20)
	f.paint(BRASS,.27,.72)
	for s in [-1.,1.]:
		f.ring(p+Y*r*1.159*s,Y,r*.319,.005,24,4)
	for j in range(-6,7,2):
		var angle:=j*PI/18.
		f.ring(p+Y*r*1.21*sin(angle),Y,r*cos(angle)+.0009,.0034,32,4)

func furnish(deck:int,type:int,work:=0):
	k=S.new()
	k.contact_height=.028
	f=k.f
	shell=k.shell
	region=maxi(0,deck-3)
	shade=INK[region] if deck>2 else Color("263446")
	tone=SHADE[region] if deck>2 else Color("446580")
	pale=PALE[region] if deck>2 else Color("c3c5c0")
	light=LIGHT[region] if deck>2 else Color("ffdaac")
	timber=[Color("c2976d"),Color("a98a62"),Color("ad6943"),Color("897361")][region]
	lanterns.clear()
	k.title=NAMES[type]
	rng.seed=74+type*97+deck+work*479
	# Plank insert or terrazzo island with a woven border.
	box(timber.lightened(.17) if deck>2 else pale,Y*.009,Vector3(6.76,.017,5.27),(29 if type in [0,2,3,7,9] else 22) if deck>2 else 30)
	var rug:=shade
	if type==2:rug=Color("724639").lerp(shade,.22)
	if type==5:rug=Color("24384a").lerp(shade,.21)
	shell.paint(rug,.83,(type+1)/16.,0.,24)
	shell.box(Vector3(0,.021,-.13),Vector3(5.09,.01,3.99))
	for j in [-1.,1.]:
		for x in [2.32,2.4]:box(pale,Vector3(j*x,.028,-.13),Vector3(.021,.004,3.94),24)
		for z in [1.82,1.88]:box(tone,Vector3(0,.028,j*z-.13),Vector3(4.62,.004,.025),24)
	if type==5:
		_observatory()
	elif type in [0,2,6,8,11]:
		# Coffered ceiling with deep reveals and a rebated light slot.
		for j in [-1.,1.]:
			box(shade,Vector3(j*3.08,3.47,-1.354),Vector3(.205,.169,2.25),23)
			beam(Vector3(j*2.984,3.413,-1.354),Vector3(.032,.064,2.18),.78)
		for j in 3:
			var tray:=Vector3((j-1)*1.968,3.514,-1.39)
			box(timber,tray,Vector3(1.933,.092,2.104),23)
			box(shade.lerp(timber,.19),tray-Y*.053,Vector3(1.82,.019,1.977),21)
			for s in [-1.,1.]:
				box(timber.darkened(.24),tray+Vector3(s*.915,-.069,0),Vector3(.048,.054,2.036),23)
				box(timber.darkened(.24),tray+Vector3(0,-.069,s*.994),Vector3(1.792,.054,.048),23)
		k._register(Vector3(1.95,3.448,-1.96))
	else:
		for j in 9:
			box(timber,Vector3(0,3.44,-2.33+j*.234),Vector3(6.36,.17,.079),23)
		for x in [-2.41,2.41]:
			box(IRON,Vector3(x,3.518,-1.391),Vector3(.063,.046,2.244),32)
	if type!=5:_track()
	match type:
		0:_sleep()
		1:_dining()
		2:_reading()
		3:_cinema()
		4:_winter()
		5:_lab()
		6:_office(work,deck)
		7:_tea()
		_:_collection(type-8)
	Details.new().place(k,type,deck,work)
	preload("res://scripts/relay_desk_props.gd").place(k,type,deck,work)
	k.mesh=f.mesh()
	k.finish_mesh=shell.mesh()
	var lamps:=[[Vector3(0,3.27,-.27),5.34,light,1.62]]
	for pt in lanterns:lamps.append([Vector3(pt.x,pt.y,pt.z),2.75,light,1.36])
	k.material=S.Works.lit(lamps)
	var finish=preload("res://scripts/relay_finish.gd").material("relay_clad",deck,{"suite_tint":light,"suite_type":type})
	for map in ["diff","nor_gl","rough"]:
		finish.set_shader_parameter("jacquard_"+map,load("res://assets/surfaces/floral_jacquard_"+map+"_1k.jpg"))
	var path:="res://assets/architecture/suite_light_%02d.res"%type
	if ResourceLoader.exists(path):
		var field:Texture3D=load(path)
		if field and field.get_depth()==60:
			for surface:ShaderMaterial in [finish,k.material]:
				surface.set_shader_parameter("suite_field",field)
				surface.set_shader_parameter("use_suite_field",true)
	var reflection:="res://assets/architecture/suite_view_%02d.jpg"%type
	if not "bake=1" in OS.get_cmdline_user_args() and ResourceLoader.exists(reflection):
		finish.set_shader_parameter("skyline_map",load(reflection))
		finish.set_shader_parameter("has_capture",true)
		finish.set_shader_parameter("room_capture",true)
	if not lanterns.is_empty():finish.set_shader_parameter("pendant_a",lanterns[0])
	if lanterns.size()>1:finish.set_shader_parameter("pendant_b",lanterns[1])
	k.finish_mesh.surface_set_material(0,finish)
	k.f=null
	k.shell=null
	return k

func _track():
	box(IRON,Vector3(0,3.473,-.27),Vector3(6.18,.146,.128),32)
	# Removable diffusers clip into a continuous blackened channel.
	for j in 6:
		var bar:=Vector3((j-2.5)*1.014,3.393,-.27)
		shell.paint(light.darkened(.13),.61,0.,0.,10)
		shell.box(bar,Vector3(.998,.031,.076))
		if j<5:box(BRASS,bar+X*.507,Vector3(.016,.036,.091),32)
	for s in [-1.,1.]:
		box(IRON,Vector3(0,3.391,-.27+s*.047),Vector3(6.131,.044,.014),32)

func _observatory():
	# A suspended declination dial directly over the armillary sphere.
	var p:=Vector3(0,3.141,-.26)
	var indigo:=Color("1e3041")
	shell.paint(indigo,.55,.24,0.,32)
	shell.rod(p+Y*.289,p+Y*.397,1.983,-1.,56)
	shell.turned(p,[Vector2(1.561,.199),Vector2(1.605,.077),Vector2(1.642,.0),
		Vector2(1.979,.0),Vector2(2.044,.049),Vector2(2.081,.137),Vector2(2.02,.337)],56)
	shell.paint(BRASS,.34,.77,0.,32)
	shell.ring(p+Y*.038,Y,2.039,.022,56,5)
	shell.ring(p+Y*.28,Y,1.008,.022,44,5)
	shell.paint(Color("c6e0ec"),.64,0.,0.,10)
	shell.ring(p,Y,1.666,.039,56,6)
	shell.ring(p+Y*.261,Y,.563,.033,32,5)
	for j in 72:
		var turn:=Basis(Y,TAU*j/72.)
		var length:=.185 if j%6==0 else .071
		box(BRASS,p+turn.z*(1.743+length*.5)-Y*.006,Vector3(.021,.016,length),32,turn)
		if j%6==0:
			box(IRON,p+turn.z*.974+Y*.242,Vector3(.039,.056,1.289),32,turn)
			post(p+turn.z*1.906+Y*.306,p+turn.z*1.906+Y*.39,.024,BRASS)
	shell.paint(IRON,.49,.56,0.,32)
	shell.rod(p+Y*.199,p+Y*.305,.359,.41,28)

func _panel(headwall:=false):
	box(shade,Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	k.collider(Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	if headwall:
		# Bookmatched timber over the bed. A wider centre leaf, recessed
		# acoustic strips and brass returns separate the reading-light bays.
		box(timber,Vector3(0,1.51,-2.417),Vector3(.346,2.972,.112),23,Basis.IDENTITY,.006)
		for s:float in [-1.,1.]:
			var start:=.19
			for j in 12:
				var span:float=[.185,.282,.247,.141,.272,.08,.341,.268,.08,.276,.314,.211][j]
				var x:=s*(start+span*.5)
				start+=span+.011
				var trim:=j==5 or j==8
				var width:=span-(.023 if trim else .014)
				var depth:=.084 if trim else .103+.017*cos(j*2.56)
				var wood:=timber.lerp(shade,.14+.127*sin(j*1.74))
				box(wood,Vector3(x,1.51,-2.467+depth*.5),Vector3(width,2.972,depth),23,Basis.IDENTITY,.005)
				if trim:
					box(BRASS,Vector3(x,1.51,-2.376),Vector3(.016,2.972,.023),32,Basis.IDENTITY,.003)
				if span>.24:
					box(shade,Vector3(x-s*(width*.5-.016),1.51,-2.466+depth),Vector3(.005,2.971,.003),23)
	else:
		for j in 23:
			box(timber,Vector3((j-11)*.266,1.52,-2.42),Vector3(.187,2.96,.11),23)
	beam(Vector3(0,3.02,-2.37),Vector3(6.03,.04,.053),1.12)

func _pot(p:Vector3,h:=1.87):
	preload("res://scripts/relay_houseplants.gd").pot(k,p,h,region)
	k.collider(p+Y*.38,Vector3(.63,.76,.63))

func _cabinet(p:Vector3,w:float,with_sink:=false):
	k.contact(p,Vector2(w-.17,.5),.16,.69,.04)
	k.contact(p,Vector2(w-.035,.642),.185,.24,.08)
	box(IRON,p+Y*.435,Vector3(w,.79,.64),32)
	if with_sink:_sink(p,w+.06)
	else:
		# The stone and its laminated edge meet on a rebate. Keep the
		# working surface at 900 mm and the doors clear of the undercut.
		box(pale,p+Vector3(0,.865,-.033),Vector3(w+.06,.07,.664),27,Basis.IDENTITY,.004)
		shell.paint(pale,.47,.06,0.,27)
		Sections.length_of_stock(shell,p+Vector3(0,.865,.337),Vector3(w+.06,.07,.082),Sections.NOSING,Basis.IDENTITY,.0034)
		box(BRASS,p+Vector3(0,.835,.349),Vector3(w+.037,.006,.008),32,Basis.IDENTITY,.002)
	k.collider(p+Y*.45,Vector3(w,.9,.69))
	box(IRON,p+Y*.053,Vector3(w-.17,.092,.5),32)
	var n:=ceili(w/.61)
	for j in n:
		var pt:=p+X*w*((j+.5)/n-.5)
		var size:=w/n-.005
		var door:=pt+Vector3(0,.445,.334)
		var opening:=1. if j%2==0 else -1.
		var key:=fposmod(pt.x*.724+pt.z*.277+j*.713,1.)
		Cabinetry.door(shell,door,size,opening,timber,key)
		var grip:=pt+Vector3((size*.5-.104)*opening,.633,.357)
		Furniture.pull(shell,grip,.149,BRASS,Basis(Z,PI*.5))
	beam(p+Vector3(0,.081,.317),Vector3(w-.14,.019,.042),.58)

func _sink(p:Vector3,width:float):
	# Cut the slab around the basin, preserving both the backsplash and
	# the original work surface underneath the four pantry items.
	var bowl:=p+Vector3(-.88,.9,.054)
	for s in [-1.,1.]:
		var span:float=width*.5+s*.88-.406
		box(pale,bowl+Vector3(s*(.406+span*.5),-.035,-.054),Vector3(span,.07,.73),27)
		var edge:float=.365-s*.054-.203
		box(pale,bowl+Vector3(0,-.035,s*(.203+edge*.5)),Vector3(.812,.07,edge),27)
		box(ALLOY,bowl+Vector3(s*.4,-.031,0),Vector3(.017,.079,.419),32)
		box(ALLOY,bowl+Vector3(0,-.031,s*.197),Vector3(.799,.079,.017),32)
	box(Color("495966"),bowl-Y*.061,Vector3(.803,.014,.399),32)
	var drain:=bowl+Vector3(.138,-.054,0)
	shell.paint(ALLOY,.34,.71,0.,32)
	shell.rod(drain,drain+Y*.004,.055,.051,18)
	for j in 7:
		shell.paint(IRON,.42,.19,0.,32)
		var hole:=drain+Basis(Y,TAU*j/7.).z*.032
		shell.rod(hole+Y*.003,hole+Y*.006,.006,-1.,6)
	var base:=bowl-Z*.267
	shell.paint(ALLOY,.25,.74,0.,32)
	shell.turned(base,[Vector2(.06,0),Vector2(.06,.011),Vector2(.037,.021),
		Vector2(.034,.126),Vector2(.022,.15),Vector2(.022,.314)],20)
	shell.ring(base+Y*.314+Z*.125,X,.125,.022,18,10,PI,TAU)
	var nozzle:=base+Y*.314+Z*.25
	shell.rod(nozzle,nozzle-Y*.064,.022,.027,15)
	shell.rod(base+Y*.096,base+Y*.096+X*.063,.027,-1.,13)
	shell.rod(base+Y*.096+X*.057,base+Y*.216+X*.075,.009,-1.,9)
	shell.paint(IRON,.56,.1,0.,32)
	shell.rod(nozzle-Y*.064,nozzle-Y*.07,.022,-1.,14)

func _sleep():
	_panel(true)
	for s in [-1.,1.]:
		var p:=Vector3(s*1.76,0,-1.89)
		_cabinet(p,.92)
		lantern(p+Y*1.68,.177)
		if s<0.:k.loose.append([C.WATCH,p+Y*.9,.13])
		else:k.loose.append([C.BOOK,p+Y*.9,-.26,"cover_up"])
	var bed_at:=Vector3(0,0,-.93)
	k.contact(bed_at,Vector2(2.266,2.616),.22,.48,.13)
	box(timber,bed_at+Y*.243-Z*.018,Vector3(2.29,.42,2.584),23)
	# Storage under the mattress, entirely inside the existing bed footprint.
	for side:float in [-1.,1.]:
		var drawer:=bed_at+Vector3(.555*side,.253,1.277)
		box(shade,drawer,Vector3(1.089,.298,.01),23)
		box(timber.darkened(.135),drawer+Z*.01,Vector3(1.073,.282,.017),23,Basis.IDENTITY,.006)
		var pull:=drawer+Y*.067+Z*.019
		box(IRON,pull,Vector3(.208,.047,.005),32,Basis.IDENTITY,.002)
		box(BRASS,pull+Y*.018+Z*.004,Vector3(.215,.012,.014),32,Basis.IDENTITY,.003)
	for i in 5:
		var centre:=Vector3((i-2)*.524,.87,-2.224)
		cushion(tone,centre,Vector3(.511,1.37,.21))
		Bedding.tuft(shell,centre+Vector3(0,.166,.105),tone,i*1.713)
	cushion(MILK,bed_at+Y*.491,Vector3(2.21,.229,2.56))
	Bedding.sheet(shell,MILK)
	Bedding.duvet(shell,pale,tone)
	_runner_cloth()
	for s:float in [-1.,1.]:
		var rest:=preload("res://scripts/relay_response.gd").rest(s)
		k.loose.append([C.PILLOW,rest.origin,rest.basis.get_euler().y])
	k.collider(bed_at+Y*.38,Vector3(2.3,.76,2.61))
	k.collider(Vector3(0,.784,-2.192),Vector3(2.6,1.57,.22))
	_pot(Vector3(-2.8,.02,.8))

# Unroll the runner around a rounded mattress edge. Cloth distance, not
# projected world position, controls the spacing of the two woven bands.
func _runner_point(u:float,v:float)->Vector3:
	var a:=absf(u)
	var roll:=clampf((a-Bedding.SHOULDER)/.116,0.,PI*.5)
	var drop:=maxf(0.,a-Bedding.SHOULDER-PI*.058)
	var fold:=sin(v*34.+.71*u)+.53*sin(v*59.-u*2.34)
	var tension:=.003*sin(12.2*u+v*4.2)+.002*cos(21.6*u-9.*v)+.002*fold
	var x:=minf(a,Bedding.SHOULDER)+.116*sin(roll)+drop*(.068+.041*fold)
	var y:=.646+.116*cos(roll)-drop+tension*(1.-.51*sin(roll))
	var z:=v-.014-.032*u+.009*sin(3.*u+v)
	return Vector3(signf(u)*x,y,z)

func _runner_cloth():
	const WIDTH:=54
	const DEPTH:=16
	var start:=shell._pos.size()
	shell.paint(tone,.82,.61,0.,24)
	for j in DEPTH+1:
		for i in WIDTH+1:
			var u:=2.97*i/WIDTH-1.51
			var v:=.487*j/DEPTH-.2435
			var pt:=_runner_point(u,v)
			var du:=_runner_point(u+.003,v)-_runner_point(u-.003,v)
			var dv:=_runner_point(u,v+.003)-_runner_point(u,v-.003)
			shell._v(pt,dv.cross(du).normalized(),Vector2(u,v),Vector2(1.51,.2435))
			if i and j:
				var b:=start+j*(WIDTH+1)+i
				var a:=b-WIDTH-2
				shell._idx.append_array(PackedInt32Array([a,a+1,b,b,b-1,a]))
	# A few knotted ends gather unevenly where the runner hangs freely.
	for end in [-1.51,1.46]:
		for j in 22:
			var tip:=_runner_point(end,(j-10.5)*.0216)
			shell.paint(MILK if j%3 else tone,.85,0.,0.,24)
			shell.rod(tip+Y*.008,tip+Vector3(.004*sin(j),-.034-.008*cos(j*4.),.004),.004,.002,4,false)

func _seat(at:Vector3,turn:float):
	var rot:=Basis(Y,turn)
	k.contact(at,Vector2(.44,.402),.279,.26,.67,rot)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var pad:=at+rot*Vector3((.618*.37+.027)*i,0,(.59*.388+.021)*j)
			k.contact(pad,Vector2(.036,.036),.092,.77,1.,rot,.0268,IRON)
	Furniture.chair(shell,at+Y*.026,rot,tone,shade,timber)
	k.collider(at+Y*.529,Vector3(.64,1.06,.65),rot)

func _dining():
	_panel()
	_cabinet(Vector3(0,0,-1.94),5.87,true)
	preload("res://scripts/relay_kitchen.gd").new().fit(k,timber,tone,pale,light)
	for i in 8:
		var door:=Vector3((i-3.5)*.73,2.28,-2.13)
		box(timber,door,Vector3(.717,.82,.436),23)
		Furniture.pull(shell,door+Vector3(.186 if i%2==0 else -.186,-.309,.218),.188,BRASS)
	for j in 2:
		var stove:=Vector3(1.26+j*.51,.906,-1.96)
		f.paint(IRON)
		f.rod(stove-Y*.006,stove+Y*.023,.212,-1.,32)
		f.paint(ALLOY)
		f.ring(stove+Y*.026,Y,.188,.01)
		for r in [.124,.14]:f.ring(stove+Y*.024,Y,r,.0025,32,4)
		var knob:=stove+Z*.267-Y*.006
		shell.paint(IRON,.39,.57,0.,32)
		shell.rod(knob,knob+Y*.012,.052,.044,16)
		shell.paint(ALLOY,.32,.77,0.,32)
		shell.rod(knob+Y*.012,knob+Y*.044,.033,-1.,16)
		box(IRON,knob+Vector3(0,.045,-.018),Vector3(.005,.003,.023),32)
	var c:=Z*.48
	box(timber.darkened(.28),c+Y*.751,Vector3(2.83,.036,1.036),23)
	box(BRASS,c+Y*.776,Vector3(2.944,.009,1.144),32)
	k.collider(c+Y*.435,Vector3(2.93,.87,1.13))
	for j in [-1.,1.]:
		var frame:Vector3=c+X*j*1.12
		k.contact(frame,Vector2(.124,.84),.163,.61)
		for s in [-1.,1.]:
			var foot:Vector3=frame+Z*s*.353
			box(IRON,foot+Y*.393,Vector3(.094,.718,.074),32)
			box(BRASS,foot+Y*.112,Vector3(.097,.036,.078),32)
			box(IRON,frame+Y*(.388+.341*s),Vector3(.124,.04,.84),32)
			var bolt:Vector3=foot+X*j*.041+Y*.666
			shell.paint(BRASS,.35,.67,0.,32)
			shell.rod(bolt,bolt+X*j*.014,.014,-1.,8)
		for s in [-1.,1.]:
			_seat(c+Vector3(j*.82,0,s*.976),PI if s>0. else 0.)
			k.loose.append([C.PLATE,c+Vector3(j*.82,.871,s*.325)])
		lantern(Vector3(j*.66,2.36,.47),.25)
	for j in 4:k.loose.append([[C.MISO,C.SOUP,C.TIN,C.SYRUP][j],Vector3(-2.69+j*.31,.9,-2.)])
	k.loose.append([C.FRUIT,c+Y*.871])

# Embossed rules conform to the same facets as the binding.
func _stamp(y:float,span:float,size:float,width:float,z:float,back:float):
	var start:=shell._pos.size()
	var count:=3 if span<=.5 else 5
	for i in count:
		var t:float=(i-1)*span if count==3 else clampf((i-2)*.5,-span,span)
		var inset:=maxf(0.,absf(t)-.5)
		var face:=z+.001-back*(.5*absf(t)+inset)
		for s in [-1.,1.]:
			shell._v(Vector3(t*width*.5,y+s*size*.5,face),Z,Vector2.ZERO,Vector2.ONE)
		if i>0:
			var a:=start+(i-1)*2
			shell._idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))

# A sewn volume. The paper is inset from both boards and the spine curves
# over the headband. Author in book space so horizontal folios also show
# real page edges instead of a second box hidden inside a solid cover.
func _volume(pt:Vector3,width:float,h:float,depth:float,cloth:Color,foil:Color,mark:float,pair:bool,turn:=Basis.IDENTITY,edition:=0):
	var old:=shell.at
	shell.at=old*Transform3D(turn,pt)
	var z:=depth*.5
	var board:=minf(.0055,width*.075)
	var back:=minf(.009,width*.12)
	var paper:=MILK.lerp(Color("b99564"),clampf(.16+mark*1.32,0.,.38))
	shell.paint(paper,.83,0.,0.,13)
	# Only the head, tail and fore-edge are exposed between the boards.
	var leaves:=width-2.*board
	for end in [-1.,1.]:
		shell.panel(Vector3(0,end*(h-.013)*.5,-.002),Vector2(leaves,depth-.012),Basis(X,-end*PI*.5))
	shell.panel(-Z*(z-.004),Vector2(leaves,h-.013),Basis(Y,PI))
	var age:=fposmod(h*371.28+width*42.57+mark*31.04,1.)
	shell.paint(cloth,.7,age,0.,15)
	for side in [-1.,1.]:
		shell.box(Vector3(side*(width-board)*.5,0,-back*.5),Vector3(board,h,depth-back))
	var start:=shell._pos.size()
	for i in 5:
		var t:=i*.5-1.
		var normal:=Vector3(t*back*4./width,0,1).normalized()
		for s in [-1.,1.]:
			var end_wear:=.0019*age*pow(absf(t),3.)*(.64+.35*sin(11.*age+float(s)*t))
			var v:=Vector3(t*width*.5,s*(h*.5-end_wear),z-t*t*back)
			shell._v(v,normal,Vector2(v.x,v.y),Vector2(width,h)*.5)
		if i>0:
			var a:=start+(i-1)*2
			shell._idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
	# Endpapers and the sewn headband fill the small gap at the shoulders.
	shell.box(Z*(z-back-.002),Vector3(width-board*2.,h-.002,.006))
	# Bound cloth rolls over the head and tail. Only a few editions have
	# raised cords, and each roll follows the curvature of its own spine.
	if h>.242 and age>.29:
		for side:float in [-1.,1.]:
			var y:=side*(h*.5-.0065-age*.002)
			shell.paint(cloth.lightened(.09*age),.61,age,0.,15)
			_stamp(y,.94,.0053,width,z+.00037,back)
			if age>.66:
				shell.paint(cloth.darkened(.3),.58,age,0.,15)
				_stamp(side*h*.388,.85,.0044,width,z+.00028,back)
				shell.paint(foil,.49,.46,0.,32)
				_stamp(side*h*.388,.79,.0013,width,z+.00068,back)
	# Only the reachable shelves expose the top of the book at eye level.
	# The thread is let into the gutter. Inserted slips vary independently
	# of the spine design and never exceed the shelf above.
	if turn.y.y>.94 and pt.y>.68 and pt.y<1.5:
		var head:=h*.5-.0065
		shell.paint(foil.darkened(.21),.71,0.,0.,13)
		shell.panel(Vector3(0,head+.00059,z-back-.008),Vector2(leaves,.006),Basis(X,-PI*.5))
		shell.paint(paper.darkened(.142),.81,0.,0.,13)
		for leaf in 3:
			var cut:=Vector3((leaf-.89+mark)*leaves*.269,head+.00051,-.013)
			shell.panel(cut,Vector2(.00093,depth-.036),Basis(X,-PI*.5))
		if mark>.116 and h<.356:
			var slip:=Vector3(leaves*mark,head+.014,.013-depth*.19)
			shell.paint([pale,Color("bb6142"),Color("dbab4e")][posmod(int(mark*203.),3)],.78,0.,0.,13)
			shell.box(slip,Vector3(.0016,.033,.041),Basis(X,mark*.84))
	shell.paint(foil,.42,.73 if foil==BRASS else 0.,0.,13 if foil!=BRASS else 32)
	if pair:
		for y in [-.352,-.314]:
			_stamp(h*y,.76,.004,width,z,back)
	else:
		_stamp(h*.31,.77,.008,width,z,back)
	# A few frequently handled volumes have replacement cloth at the tail.
	# Curved tape and its shelf code follow the crown of the spine.
	if mark<-.024 and turn.y.y>.94 and not pair:
		shell.paint(Color("c9b695"),.79,0.,0.,15)
		_stamp(-h*.408,.95,.034,width,z,back)
		shell.paint(IRON,.76,0.,0.,13)
		for i in 2:
			_stamp(-h*.408+(i-.5)*.008,.48-.17*i,.003,width,z+.00057,back)
	# The title follows the crown of the binding rather than a floating tag.
	# Leave the folded shoulders visible. Limit the distortion of the
	# lettering on unusually wide or slim bindings.
	var label_height:=minf(h*.55,width*3.45)
	var label_width:=minf(width*.83,label_height*.265)
	var step:=shell._pos.size()
	shell.paint(Color.WHITE,.67)
	for j in 5:
		var t:=clampf(j*.5-1.,-1.,1.)*label_width/width
		var normal:=Vector3(t*back*4./width,0,1).normalized()
		for v in [0.,1.]:
			var fall:=lerpf(back*.25,back,absf(t)*2.-1.) if absf(t)>.5 else absf(t)*back*.5
			var pos:=Vector3(width*t*.5,h*.015+label_height*(v-.5),z-fall+.00089)
			if edition<5:
				preload("res://scripts/prop_print.gd")._point(shell,pos,normal,29+edition,v,1.-j*.25)
			else:
				shell._v(pos,normal,Vector2(v,j*.25),Vector2(980.,edition-5))
		if j:
			var a:=step+j*2
			shell._idx.append_array(PackedInt32Array([a-2,a-1,a,a,a-1,a+1]))
	shell.at=old

# Companion charts for the loose reading-room atlas. Their boards use
# the same 128 x 287 x 69 mm binding as CargoModels._atlas. The middle
# volume is on the coffee table, so the next one tips into its place.
func _chart_collection(slot:Vector3):
	var old:=shell.at
	var gold:=Color("c6965a")
	var linen:=Color("18242c")
	var height:=.287
	var thickness:=.069
	var depth:=.128
	# Face out the first volume. Retain the cloth board and the gilt rules.
	var display:=slot+Vector3(-.038-depth*.5,height*.5,.105)
	_volume(display,thickness,height,depth,Color("a56239"),BRASS,.093,true,Basis(Y,-PI*.5),8)
	shell.at=old*Transform3D(Basis.IDENTITY,display+Z*(thickness*.5))
	shell.paint(linen,.66,0.,0.,15)
	shell.box(Vector3(.005,.025,.001),Vector3(.101,.175,.002))
	var prev:=shell.pivot
	shell.pivot=Vector2(980.,5.)
	shell.paint(Color.WHITE,.63)
	shell.panel(Vector3(.005,.025,.0025),Vector2(.098,.155),Basis.IDENTITY,0)
	shell.pivot=prev
	shell.paint(gold,.32,.8,0.,32)
	for y in [-.058,.108]:
		shell.box(Vector3(.005,y,.003),Vector3(.083,.0017,.001))
	shell.at=old
	# Pivot about the bottom left corner until the top touches its neighbour.
	var lean:=Basis(Z,asin(.076/height))
	var centre:=slot+Vector3(.038,0,.075)+lean*Vector3(thickness*.5,height*.5,0)
	_volume(centre,thickness,height,depth,Color("395779"),BRASS,-.065,true,lean,6)
	shell.at=old*Transform3D(lean,centre+Vector3(0,0,depth*.5))
	shell.paint(gold,.32,.8,0.,32)
	for i in 3:_stamp(.096+i*.007,.58,.0025,thickness,0.,.00828)
	shell.at=old
	# The protected wood is darker. A brass II tab sits on the shelf lip.
	box(timber.darkened(.34),slot+Vector3(0,.0003,.075),Vector3(thickness,.001,depth),23)
	box(Color("463629"),slot+Vector3(0,-.038,.252),Vector3(.083,.032,.005),13)
	shell.paint(gold,.32,.8,0.,32)
	for s in [-1.,1.]:
		shell.box(slot+Vector3(s*.006,-.038,.256),Vector3(.004,.022,.003))

# Curved jamb, spandrel and soffit, drawn in the same batch as the shelves.
# The trim follows the inner edge of the arch instead of a row of boxes.
func _arch(at:Vector3,half:float,rise:float,depth:float,wood:Color):
	var old:=shell.at
	shell.at=old*Transform3D(Basis.IDENTITY,at)
	shell.paint(wood,.57,0.,0.,23)
	var start:=shell._pos.size()
	for i in 25:
		var angle:=i*PI/24.
		var p:=Vector3(-half*cos(angle),rise*sin(angle),0)
		var n:=Vector3(rise*cos(angle),-half*sin(angle),0).normalized()
		var top:=Vector3(p.x,rise+.094,0)
		shell._v(p,Z,Vector2(p.x,p.y),Vector2.ONE*1e3)
		shell._v(top,Z,Vector2(top.x,top.y),Vector2.ONE*1e3)
		shell._v(p-Z*depth,n,Vector2(angle*half,-depth),Vector2.ONE*1e3)
		shell._v(p,n,Vector2(angle*half,0),Vector2.ONE*1e3)
		if i:
			var a:=start+i*4
			shell._idx.append_array(PackedInt32Array([a-4,a-3,a,a,a-3,a+1,a-2,a-1,a+2,a+2,a-1,a+3]))
	shell.at=old*Transform3D(Basis.from_scale(Vector3(1.,rise/half,1.)),at)
	shell.paint(BRASS,.39,.71,0.,32)
	shell.ring(Z*.008,Z,half+.029,.014,24,5,PI,TAU)
	shell.paint(light,.61,0.,0.,10)
	shell.ring(-Z*(depth*.7),Z,half-.006,.012,24,4,PI,TAU)
	shell.at=old

func _planter(p:Vector3,size:float,kind:int):
	shell.paint([Color("b77a51"),Color("41817c"),MILK][kind%3],.34,0.,0.,17)
	shell.turned(p,[Vector2(.18,.0)*size,Vector2(.225,.073)*size,
		Vector2(.26,.344)*size,Vector2(.282,.377)*size,Vector2(.252,.405)*size],14)
	shell.paint(Color("35281c"),.8,0.,0.,13)
	shell.rod(p+Y*size*.368,p+Y*size*.394,size*.254,-1.,14)
	Plants.tuft(f,p+Y*size*.393,size*.71,kind,14,true)

func _library_crown(p:Vector3,w:float):
	var oak:=timber.lerp(Color("67311e"),.51)
	var step:=w/3.
	box(shade,p+Vector3(0,3.052,.095),Vector3(w,.62,.163),23)
	box(oak,p+Vector3(0,3.375,.176),Vector3(w+.227,.176,.593),23)
	box(BRASS,p+Vector3(0,3.317,.483),Vector3(w+.237,.016,.023),32)
	for i in 4:
		var col:=p+X*(i-1.5)*step
		box(oak,col+Vector3(0,1.7,.408),Vector3(.132,3.28,.103),23)
		for s in [-1.,1.]:
			box(timber,col+Vector3(s*.046,1.317,.467),Vector3(.015,2.146,.017),23)
		for h in [.149,2.472]:
			box(oak,col+Vector3(0,h,.392),Vector3(.207,.168,.196),23)
			box(BRASS,col+Vector3(0,h+.048,.493),Vector3(.209,.017,.013),32)
	for i in 3:
		var bay:=p+X*(i-1)*step
		_arch(bay+Vector3(0,2.53,.451),step*.5-.055,.69,.275,oak)
		if i==1:
			# A brass reading-room clock over the centre bay.
			var dial:=bay+Vector3(0,2.888,.253)
			shell.paint(IRON,.52,.39,0.,32)
			shell.rod(dial-Z*.083,dial,.285,-1.,40)
			shell.paint(MILK,.8,0.,0.,13)
			shell.rod(dial,dial+Z*.013,.242,-1.,40)
			shell.paint(BRASS,.38,.76,0.,32)
			shell.ring(dial+Z*.013,Z,.255,.019,36,5)
			for t in 12:
				var axis:=Basis(Z,t*PI/6.)
				box(IRON,dial+axis.y*.202+Z*.017,Vector3(.014,.04,.004),13,axis)
			for a in [.82,-1.1]:
				var axis:=Basis(Z,a)
				var hand_length:=.171 if a<0. else .108
				box(IRON,dial+axis.y*hand_length*.5+Z*(.027 if a<0. else .022),Vector3(.015,hand_length,.005),13,axis)
		else:
			# Files in linen slipcases sit clear of the curved reveals.
			for j in 7:
				var folder:=bay+Vector3((j-3)*.146,2.596,.261)
				var h:=.315+.042*cos(j*1.63+i)
				box([shade,Color("875139"),Color("ab875a")][(j/3+i)%3],folder+Y*h*.5,Vector3(.14,h,.152),15)
				box(pale,folder+Vector3(0,.104,.077),Vector3(.086,.047,.005),13)
				box(IRON,folder+Vector3(0,.104,.081),Vector3(.051,.008,.004),13)

func _shelf(p:Vector3,w:float,charts:=false):
	k.contact(p+Z*.139,Vector2(w,.406),.147,.71,.036)
	k.contact(p+Z*.139,Vector2(w,.468),.249,.23,.044)
	# Recessed toe moulding follows the actual shelf, including end posts.
	var rail:=p+Vector3(0,.038,.343)
	box(timber.darkened(.58),rail,Vector3(w,.039,.016),23,Basis.IDENTITY,.003)
	box(BRASS,rail+Vector3(0,.016,.008),Vector3(w,.0035,.002),32)
	k.contact(rail,Vector2(w,.018),.052,.54,.16)
	box(shade,p+Y*1.38,Vector3(w,2.76,.16),23)
	for side in [-1.,1.]:
		var stile:=p+Vector3(side*(w*.5+.024),1.392,.148)
		box(timber,stile,Vector3(.048,2.784,.492),23)
		k.contact(stile,Vector2(.052,.501),.071,.67,.13)
		box(BRASS,stile+Z*.249,Vector3(.019,2.76,.009),32)
	if charts:_library_crown(p,w)
	else:box(timber,p+Vector3(0,2.755,.139),Vector3(w+.136,.08,.537),23)
	box(IRON,p+Vector3(0,.103,.139),Vector3(w,.206,.406),23)
	k.collider(p+Vector3(0,1.38,.152),Vector3(w,2.76,.51))
	for j in 6:
		var line:=p+Vector3(0,.24+j*.465,.141)
		box(timber,line,Vector3(w,.061,.47),23)
		shell.paint(timber.darkened(.21),.48,.04,0.,23)
		Sections.length_of_stock(shell,line+Vector3(0,-.004,.25),Vector3(w,.065,.048),Sections.NOSING,Basis.IDENTITY,.0037)
		box(Color("946337"),line+Vector3(0,-.022,.264),Vector3(w-.039,.005,.006),32)
		beam(line+Vector3(0,-.038,.206),Vector3(w-.15,.012,.025),.81)
		# Vary the groups, depths and foil marks across each shelf.
		var cursor:=-w*.5+.06
		# A full cycle of ten titles before repeating, without advancing
		# the furniture RNG and changing the positions of the other props.
		var title:=posmod(roundi(p.x*43.)+j*3,10)
		var stride:=7 if j%2==0 else 3
		var lean:=0.
		var reserve:=charts and j==2
		var fern:=charts and j in [2,3]
		while cursor<w*.5-.12 and j<5:
			if fern and cursor>=(-2.7 if j==3 else 1.33):
				_planter(line+Vector3(cursor+.222,.031,.115),.335,j)
				cursor+=.451
				fern=false
				lean=0.
				continue
			if reserve and cursor>=-1.41:
				_chart_collection(line+Vector3(cursor+.173,.031,0))
				cursor+=.29
				reserve=false
				lean=0.
				continue
			if cursor<w*.5-.55 and rng.randf()<.035:
				for b in rng.randi_range(2,5):
					var stack:=line+Vector3(cursor+.21,.059+.057*b,.068)
					var turn:=Basis(Y,rng.randf_range(-.114,.114))*Basis(Z,PI*.5)
					k.contact(stack,Vector2(.349,.227),.021,.54,.04,Basis(Y,atan2(turn.z.x,turn.z.z)),stack.y-.0279,timber)
					_volume(stack,.057,.353,.235,[tone,timber,IRON][b%3],MILK,.096,b%2==0,turn,title)
					title=(title+stride)%10
				cursor+=.421
				lean=0.
				continue
			if rng.randf()<.063:
				cursor+=rng.randf_range(.135,.49)
				lean=.191
				continue
			var width:=rng.randf_range(.044,.114)
			var h:=rng.randf_range(.208,.394)
			var spine:Color=[tone,pale,IRON,MILK,timber,Color("803e2c"),Color("32455c")][rng.randi()%7]
			var pt:=line+Vector3(cursor+width*.5,h*.5+.031,rng.randf_range(.021,.079))
			cursor+=width+.006
			var cloth:=spine.darkened(rng.randf_range(.0,.18))
			var foil:=BRASS if rng.randf()<.42 else (shade if spine==MILK or spine==pale else pale.darkened(.29))
			var pair:=rng.randf()<.61
			var mark:=rng.randf_range(-.08,.17)
			pt.x-=sin(lean)*h*.5
			pt.y+=(h*(cos(lean)-1.)+width*sin(lean))*.5
			# Shorten the strip to the low corner on a leaning volume.
			var contact_at:=Vector3(pt.x+sin(lean)*h*.5,line.y+.0312,pt.z)
			var contact_w:=width
			if lean>0.:
				contact_at.x-=width*.33
				contact_w=width*.34
			k.contact(contact_at,Vector2(contact_w,.156+h*.16),.013,.53,.12,Basis.IDENTITY,contact_at.y,cloth)
			_volume(pt,width,h,.158+h*.16,cloth,foil,mark,pair,Basis(Z,lean),title)
			title=(title+stride)%10
			lean=0.

# Two sewn faces share their boundary. Gather the corners and let the
# bottom panel spread against the loaded seat instead of clipping it off.
func _throw_pillow(pt:Vector3,turn:Basis,half:Vector3,cloth:Color,accent:bool):
	const NX:=32
	const NY:=24
	for side:float in [1.,-1.]:
		var points:=PackedVector3Array()
		var tones:=PackedColorArray()
		for j in NY+1:
			var y:=2.*j/NY-1.
			for i in NX+1:
				var x:=2.*i/NX-1.
				var edge:=maxf(absf(x),absf(y))
				var fill:=sqrt(maxf(0.,(1.-x*x)*(1.-y*y)))
				var crease:=sin(19.*x+4.*y+.8*sin(7.*y))+.63*cos(15.*y-4.*x)
				var tuck:=smoothstep(.46,.97,edge)
				var corner:=x*x*y*y
				var pos:=Vector3(x*(1.-.087*y*y+.024*corner),y*(1.-.095*x*x+.028*corner),0.)
				pos.z=.083*sin(4.*x+2.*y)+.051*tuck*crease
				pos.z+=side*fill*(1.-.147*y-.105*cos(x*7.+y)+.16*crease*tuck)
				# Draw the face back towards the filling at the two pleats.
				var pleat:=exp(-pow((absf(x+.074*y)-.675)*14.,2.))*smoothstep(.21,.94,absf(y))
				pos.z-=side*fill*pleat*.28
				var v:=pt+turn*(pos*half)
				var seat:=.520+preload("res://scripts/relay_seat.gd").pressure(v.x,v.z+.75).x
				var push:=maxf(0.,seat-v.y)
				v.z+=push*(.41+side*.39)
				v.x+=push*x*.32
				v.y=maxf(v.y,seat-.003)
				points.append(v)
				tones.append(cloth.darkened(.12*pleat+.052*tuck+.16*(1.-smoothstep(.0,.046,v.y-seat))))
		Bedding._grid(shell,points,tones,NX,NY,Vector2(half.x,half.y),24,side>0.,.92 if accent else .76)
		# Short lengths of contrasting cord lie on the actual cut, so the
		# silhouette and the seam keep the same irregular shape in close-up.
		if side>0.:
			shell.paint(cloth.lerp(Color("e3c89a"),.35 if accent else .19),.85,.32,0.,24)
			for j in [0,NY]:
				for i in range(1,NX+1):
					var k0:int=j*(NX+1)+i
					shell.rod(points[k0-1],points[k0],.0024,-1.,5,false)
			for i in [0,NX]:
				for j in range(1,NY+1):
					var k0:int=j*(NX+1)+i
					shell.rod(points[k0-NX-1],points[k0],.0024,-1.,5,false)

func _sofa(at:Vector3):
	k.seating(1,at+Y*.027,Vector3(2.448,1.032,.98),Basis.IDENTITY,true)
	_throw_pillow(at+Vector3(-.759,.676,-.018),Basis(Y,.22)*Basis(X,-.48)*Basis(Z,-.10),
		Vector3(.239,.231,.116),tone.lerp(Color("2a5254"),.59),false)
	_throw_pillow(at+Vector3(.697,.614,.039),Basis(Y,-.13)*Basis(X,-.38)*Basis(Z,.13),
		Vector3(.28,.166,.108),Color("b8643d"),true)
	var sideboard:=at+X*1.715
	_round(sideboard,.324,.561)
	k.loose.append([C.BOOK,sideboard+Vector3(.037,.561,-.016),.52,"cover_up"])

func _round(at:Vector3,r:float,h:float):
	# A cast pedestal sits on a recessed rubber shoe. The wide bell and
	# its underside are dark, with exposed copper only at the machined lips.
	var rim:=Color("8b5936")
	var dark:=Color("352a24")
	var foot:=r*.72
	k.contact(at,Vector2.ONE*(foot*1.946),.134,.72,1.)
	k.contact(at,Vector2.ONE*(r*1.46),.438,.22,1.)
	var stem:=clampf(r*.165,.071,.153)
	var sides:=48 if r<.5 else 64
	shell.paint(Color("1e2020"),.91,0.,0.,13)
	shell.rod(at+Y*.017,at+Y*.046,foot*.963,foot*.987,sides)
	shell.ring(at+Y*.031,Y,foot*.971,.004,sides,4)
	shell.paint(dark,.48,.74,0.,32)
	shell.turned(at,[
		Vector2(foot*.978,.041),Vector2(foot,.045),Vector2(foot,.056),
		Vector2(foot-.008,.065),Vector2(foot-.025,.072),
		Vector2(foot*.78,.079),Vector2(stem*1.67,.103),
		Vector2(stem*1.41,.122),Vector2(stem*1.22,.158)],sides)
	shell.paint(rim,.37,.66,0.,32)
	shell.ring(at+Y*.056,Y,foot-.001,.0036,sides,5)
	shell.rod(at+Y*.145,at+Y*.172,stem*1.32,stem*1.26,36)
	# The shaft is turned walnut between ferrules rather than a polished cone.
	shell.paint(Color("75472d"),.51,.03,0.,23)
	shell.turned(at,[Vector2(stem*1.15,.171),Vector2(stem,.207),
		Vector2(stem*.91,h-.201),Vector2(stem*1.06,h-.159)],36)
	shell.paint(rim,.37,.66,0.,32)
	shell.rod(at+Y*(h-.166),at+Y*(h-.138),stem*1.089,stem*1.24,36)
	shell.paint(dark,.48,.74,0.,32)
	shell.turned(at,[Vector2(stem*1.19,h-.144),Vector2(stem*1.58,h-.115),
		Vector2(r*.692,h-.099),Vector2(r*.87,h-.094),Vector2(r*.886,h-.069)],sides)
	shell.rod(at+Y*(h-.079),at+Y*(h-.053),r-.032,r-.017,sides)
	shell.paint(rim,.37,.66,0.,32)
	shell.ring(at+Y*(h-.072),Y,r-.025,.006,sides,6)
	# The bevel terminates at the same height as the flat top and the
	# loose objects already resting on it. The dark reveal sits below.
	shell.paint(pale.darkened(.096),.55,.02,0.,27)
	var edge_steps:=sides*2
	shell.rod(at+Y*(h-.057),at+Y*h,r-.017,-1.,edge_steps)
	Cabinetry.stone_lip(shell,at,r,h,edge_steps)
	shell.paint(rim,.38,.62,0.,32)
	shell.ring(at+Y*(h-.049),Y,r-.003,.0035,sides,5)
	k.collider(at+Y*h*.5,Vector3(r*1.75,h,r*1.75))

func _reading():
	_shelf(Vector3(0,0,-2.35),5.83,true)
	_sofa(-Z*.75)
	_round(Vector3(-.51,0,.755),.6,.47)
	k.loose.append([C.BOOK,Vector3(-.631,.47,.826),-.38,"cover_up"])
	k.loose.append([C.TEA,Vector3(-.27,.47,.67),-.46])
	k.seating(0,Vector3(1.91,.027,.67),Vector3(.898,1.08,.81),Basis(Y,-1.86))
	_pot(Vector3(-2.61,0,-.63))
	lantern(Vector3(1.92,2.39,.72),.33)

func _cinema():
	_panel()
	_cabinet(Vector3(0,0,-1.91),4.06)
	box(IRON,Vector3(0,1.93,-2.24),Vector3(3.21,1.84,.11),32)
	box(shade,Vector3(0,1.93,-2.17),Vector3(3.13,1.76,.04),6)
	for j in 41:
		var h:=.072+.817*absf(sin(.316*j)*cos(.514*j))
		beam(Vector3((j-20)*.064,1.928,-2.137),Vector3(.033,h,.015),.62)
	for s in [-1.,1.]:
		var v:=Vector3(s*2.47,.81,-1.8)
		box(IRON,v,Vector3(.56,1.62,.63),32)
		k.collider(v,Vector3(.56,1.62,.63))
		for y in [-.33,.218,.561]:
			var centre:Vector3=v+Y*y+Z*.315
			var r:=.098 if y>.5 else .188
			shell.paint(ALLOY,.34,.75,0.,32)
			shell.rod(centre,centre+Z*.008,r+.027,-1.,28)
			shell.paint(Color("202127"),.77,.05,0.,13)
			shell.ring(centre+Z*.021,Z,r,.017,28,6)
			shell.paint(Color("45474d"),.65,.09,0.,24)
			shell.turned(centre,[Vector2(.27*r,.009),Vector2(.65*r,.016),
				Vector2(.94*r,.029)],28,Basis(X,PI*.5),true)
			shell.paint(IRON,.42,.23,0.,32)
			shell.ball(centre+Z*.01,Vector3(.31*r,.31*r,.19*r),16,8)
			for j in 6:
				var pin:=centre+Basis(Z,TAU*j/6.).x*(r+.019)
				shell.rod(pin+Z*.007,pin+Z*.011,.005,-1.,6)
		k.seating(0,Vector3(.995*s,.027,.25),Vector3(.92,1.144,.866),Basis(Y,PI))
	k.loose.append([C.RADIO,Vector3(-1.45,.9,-1.93)])

func _winter():
	for s in [-1.,1.]:
		var c:=Vector3(2.13*s,0,0)
		k.contact(c,Vector2(1.285,4.358),.184,.56,.12)
		box(pale,c+Y*.328,Vector3(1.29,.656,4.4),27)
		box(shade,c+Y*.66,Vector3(1.21,.051,4.3),23)
		k.collider(c+Y*.626,Vector3(1.29,1.25,4.4))
		for j in 6:Plants.pot(f,c+Vector3(sin(j*7.)*.178,.698,-1.73+j*.681),.79+.454*(j%3),region)
		for z in [-1.66,1.66]:post(c+Z*z+Y*2.53,c+Z*z+Y*3.54,.018,IRON)
		beam(c+Y*2.52,Vector3(.32,.063,3.77))
	_round(-Z*1.32,.711,.83)
	for i in 3:k.loose.append([[C.SEED,C.REEF,C.POT][i],Vector3((i-1)*.36,.83,-1.3)])

func _lab():
	# A recessed instrument wall. The open end bays carry reference
	# material without obscuring the five collectible instruments.
	box(Color("243544"),Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15),23)
	k.collider(Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	for x in [-2.83,-.925,.925,2.83]:
		box(IRON,Vector3(x,1.94,-2.275),Vector3(.085,2.08,.413),32)
		box(BRASS,Vector3(x,1.94,-2.063),Vector3(.025,2.07,.021),32)
	for y in [2.633,3.038]:
		box(IRON,Vector3(0,y,-2.217),Vector3(5.88,.092,.574),32)
		beam(Vector3(0,y-.049,-1.966),Vector3(5.76,.021,.039),.81)
	for j in 3:
		var recess:=Vector3((j-1)*1.85,2.687,-2.191)
		for i in 4:
			var drawer:=recess+Vector3((i-1.5)*.411,.133,0)
			box(timber.darkened(.15),drawer,Vector3(.399,.262,.361),23)
			box(IRON,drawer+Z*.191,Vector3(.184,.089,.021),32)
			box(pale,drawer+Z*.203,Vector3(.135,.037,.005),13)
	_cabinet(Vector3(0,0,-1.88),5.78)
	for s in [-1.,1.]:
		var end:=Vector3(s*2.397,.9,-1.83)
		_planter(end+X*s*.219,.48,1)
		for i in 3:
			_volume(end-X*s*.186+Y*(.032+i*.064),.064,.341,.222,[shade,timber,IRON][i],BRASS,.076,false,
				Basis(Y,.086*cos(i*3.1))*Basis(Z,PI*.5),i+(5 if s>0 else 0))
	# Three observing charts. Join the stars on the plate in short
	# asterisms, leaving the lower margin for the brass index ribbon.
	for j in 3:
		var panel:=Vector3((j-1)*1.85,1.915,-2.23)
		box(IRON,panel,Vector3(1.756,1.27,.22),32)
		var print_at:=panel+Z*.114
		shell.paint(Color("233543"),.76,j*.28,0.,11)
		shell.box(print_at,Vector3(1.7,1.218,.01))
		var last:=Vector3.ZERO
		for i in 57:
			# Independent angles avoid collapsing a chart onto the equator.
			var phase:=i*2.39996+j*2.48
			var pos:=Vector2(.746*sin(phase),.046+.448*sin(i*1.713+j*1.97))
			var major:=i<16
			if major:
				# Short local groups read as constellations from the doorway.
				var group:=floori(i*.25)
				pos=Vector2((group-1.5)*.367+.101*cos(phase),.05+.21*sin(j+group*4.)+(i%4-1.5)*.113)
			var star:=print_at+Vector3(pos.x,pos.y,.009)
			if major and i%4!=0:
				var line:=star-last
				f.paint(Color("82a9b4"),.64,.07,.064)
				f.panel((star+last)*.5,Vector2(line.length(),.0034),Basis(Z,atan2(line.y,line.x)))
			f.paint(light if major else pale,.51,.07,.61 if major else .16)
			f.panel(star+Z*.001,Vector2.ONE*(.019 if major else .009),Basis(Z,PI*.25))
			last=star
		box(BRASS,print_at+Vector3(0,-.487,.008),Vector3(1.52,.009,.004),32)
		for i in (j+1):
			box(BRASS,print_at+Vector3(-.737+i*.026,-.541,.008),Vector3(.012,.041,.004),32)
	_round(-Z*.26,1.04,.912)
	var p:=Vector3(0,1.67,-.26)
	# The lamp and orbit carriers share a spindle with a stepped plinth.
	shell.paint(IRON,.49,.61,0.,32)
	shell.rod(p-Y*.758,p-Y*.716,.22,.204,32)
	shell.rod(p-Y*.716,p-Y*.667,.165,.093,24)
	shell.paint(BRASS,.38,.76,0.,32)
	shell.rod(p-Y*.667,p-Y*.211,.04,.024,16)
	shell.rod(p-Y*.272,p-Y*.203,.063,.126,24)
	f.paint(ALLOY,.26,.59)
	for j in 4:
		var axis:=Vector3(.52*j,1.,sin(j*1.73)).normalized()
		var direction:=axis.cross(Z).normalized()
		var reach:=.52+j*.084
		f.ring(p,axis,reach,.014,40,5)
		f.rod(p+direction*.229,p+direction*reach,.009,-1.,6,false)
	f.paint(light,.23,.47,.94)
	f.ball(p,Vector3.ONE*.251,32,16)
	for i in 5:k.loose.append([[C.GYRO,C.LENS,C.SCAN,C.SCOPE,C.ROTOR][i],Vector3(-1.53+i*.73,.9,-1.81)])
	_seat(Vector3(1.97,0,.026),-1.44)

func _office(work:int,deck:int):
	_shelf(Vector3(-1.62,0,-2.36),2.87)
	_cabinet(Vector3(1.48,0,-2.02),2.75)
	box(shade,Vector3(1.498,1.841,-2.375),Vector3(2.731,1.782,.072),23)
	for y in [1.011,1.724,2.529]:
		box(timber,Vector3(1.497,y,-2.176),Vector3(2.786,.054,.392),23)
		beam(Vector3(1.497,y-.037,-2.013),Vector3(2.68,.016,.022),.64)
	for i in 2:
		_planter(Vector3(.481+((i+work)%2)*1.941,1.038+i*.713,-2.144),.511,i+work)
		for j in 8:
			if work>0 and j/2==(work+i)%4:continue
			var h:=.317+.076*cos(j*.703+i+work*1.78)
			var sample_pt:=Vector3(1.47+(j-3.5)*.158,1.039+i*.713+h*.5,-2.149)
			box([timber,shade,MILK,IRON][(j+i+work)%4],sample_pt,Vector3(.143,h,.223),23)
			box(pale,sample_pt+Vector3(0,-.061,.114),Vector3(.092,.036,.005),13)
	for s:float in [-1.,1.]:
		var v:=Vector3(1.62*s,0,-.32)
		_cabinet(v,2.12)
		# Keep the tablets in their inventory slots. The imported chair,
		# contact patches and collision shape share one transform.
		var proofs:=Details.proof_station(work,s)
		var yaw:=.55*s if proofs else -.086*s*(work+1)
		var offset:=Vector3(.24*s,0,.179) if proofs else Vector3(-.096*s,0,-.113)
		k.seating(0,v+Z*1.114+Y*.027+offset,Vector3(.732,.942,.747),Basis(Y,PI+yaw))
		k.loose.append([C.TABLET,v+Vector3(.41,.9,.211)])
		lantern(v+Y*2.626,.21)
		if proofs:continue # Replaced by a sloped proof stand in SuiteDetails.
		box(IRON,v+Y*.919,Vector3(.54,.038,.267),32)
		box(BRASS,v+Y*.99,Vector3(.129,.137,.068),32)
		box(IRON,v+Y*1.38,Vector3(1.48,.82,.123),32,Basis.IDENTITY,.018)
		var lcd:=v+Y*1.38+Z*.067
		shell.paint(Color("0c1418"),.29,.29,0.,32)
		shell.soft_box(lcd,Vector3(1.446,.785,.018),.007)
		# Preserve the monitor face in the suite batch. The dedicated UV2
		# tag excludes paper notes and other type-13 labels in this room.
		var prior:=shell.pivot
		var swap:=work!=0 and deck<3
		shell.pivot=Vector2(981.,1. if (s>0.)!=swap else 0.)
		shell.paint(Color.WHITE,.22,0.,0.,13)
		shell.panel(lcd+Z*.0097,Vector2(1.43,.77),Basis.IDENTITY,0)
		shell.pivot=prior
		# Die-cast power switch, light pipe and a row of inlet slots.
		shell.paint(BRASS,.36,.7,0.,32)
		shell.rod(lcd+Vector3(-.668,-.399,-.005),lcd+Vector3(-.668,-.399,.002),.006,.005,14)
		f.paint(Color("78dac5"),.3,0.,.74)
		f.panel(lcd+Vector3(-.641,-.399,.0004),Vector2(.015,.0029))
		shell.paint(Color("10171a"),.57,.2,0.,32)
		for j in 18:
			shell.panel(lcd+Vector3(-.101+j*.012,-.4,-.004),Vector2(.006,.007))

func _tea():
	_panel()
	for j in [-1.,1.]:
		var c:=Vector3(j*1.59,0,-.39)
		_round(c,.714,.763)
		_seat(c-Z*1.132,0.)
		_seat(c+Z*1.132,PI)
		lantern(c+Y*2.36,.32)
		# The remaining coaster supports the base 6 mm above the table.
		for s in [-1.,1.]:k.loose.append([C.TEA,c+Vector3(.16*s,.769,s*.26),j*s*.31])
	_pot(Vector3(2.81,0,-1.79))

func _moon_screen():
	# Backlit silk framed in stained chestnut. The lattice ends are
	# clipped to the circular opening behind the flowering cherry.
	var ink:=Color("45312a")
	box(ink,Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15),23)
	k.collider(Vector3(0,1.54,-2.54),Vector3(6.16,3.08,.15))
	var centre:=Vector3(0,1.701,-2.391)
	shell.paint(Color("f6dfb8"),.78,.0,.54,1)
	shell.rod(centre-Z*.061,centre,1.332,-1.,56)
	for s in [-1.,1.]:
		for j in 9:
			var pt:=Vector3(s*(1.596+j*.169),1.541,-2.391)
			box(timber.darkened(.19),pt,Vector3(.117,3.072,.133),23)
		_planter(Vector3(s*2.694,.9,-1.89),.68,2)
	for i in range(-5,6):
		var p:=i*.242
		var span:=2.*sqrt(1.334*1.334-p*p)
		box(ink,centre+Z*.016+X*p,Vector3(.016,span,.03),23)
		if i%2==0:
			box(ink,centre+Z*.023+Y*p,Vector3(span,.022,.03),23)
	shell.paint(ink,.46,0.,0.,23)
	shell.ring(centre+Z*.051,Z,1.343,.062,56,7)
	shell.paint(BRASS,.37,.61,0.,32)
	shell.ring(centre+Z*.084,Z,1.401,.011,56,4)
	box(ink,Vector3(0,3.152,-2.386),Vector3(6.259,.144,.344),23)

func _collection(id:int):
	# Ground-floor exhibits opposite the arch from the lift lobby.
	if id==1:_moon_screen()
	else:_panel()
	for s in [-1.,1.]:
		_cabinet(Vector3(2.31*s,0,-1.94),1.2)
		lantern(Vector3(2.31*s,2.46,-1.92),.219)
		k.loose.append([[C.GAUGE,C.SEED,C.REEF,C.QUARTZ,C.SCOPE][id],Vector3(2.31*s,.9,-1.94)])
	var at:=Vector3(0,0,-.54)
	_round(at,1.37,.569)
	at+=Y*.57
	match id:
		0:
			# A small physical maquette of the exchange district.
			for x in range(-3,4):
				for z in range(-3,4):
					var v:=at+Vector3(x,0,z)*.26
					if v.distance_to(at)>1.136:continue
					var h:=.14+rng.randf_range(.39,1.65)*(1.1-v.distance_to(at)*.67)
					box(BRASS if z%3 else ALLOY,v+Y*h*.5,Vector3(.197,h,.197),32)
					for j in int(h*9.):
						beam(v+Y*(j*.11+.064),Vector3(.213,.012,.213),.48)
			for j in 5:
				f.paint(light,.24,.46,.6)
				f.ring(at+Y*.009,Y,1.14+j*.043,.008,56,4)
		1:
			shell.paint(timber,.7,.04,0.,23)
			shell.rod(at,at+Y*.18,.91,1.,32)
			f.paint(Color("4d6638"))
			f.ball(at+Y*.188,Vector3(.99,.142,.99))
			f.paint(Color("5e3826"))
			f.rod(at+Y*.21,at+Vector3(.16,1.16,0),.171,.096,10)
			for j in 12:
				var v:=Vector3(cos(j*2.4),0,sin(j*2.4))
				var tip:=at+v*(1.11-j*.069)+Y*(1.11+j*.11)
				var base:=at+Vector3(.12,.85,0)
				var elbow:=base.lerp(tip,.54)-Y*.171
				f.paint(Color("563225"))
				f.rod(base,elbow,.075,.047,9)
				f.rod(elbow,tip,.051,.012,8)
				Plants.tuft(f,at+v*.79+Y*.239,.29,0,9)
				for n in 18:
					var q:=tip+Vector3(rng.randf_range(-.326,.326),rng.randf_range(-.13,.126),rng.randf_range(-.33,.33))
					f.paint(Color("694937"))
					f.rod(tip,q,.009,.004,4,false)
					var axis:=Basis(Y,rng.randf()*TAU)*Basis(X,rng.randf_range(-.6,1.32))
					for i in 5:
						var rot:=axis*Basis(Y,i*TAU/5.)
						var end:=q+rot.x*.063+rot.y*.031
						f.paint(Color("bd6472").lerp(Color("ffe5cd"),rng.randf_range(.29,.97)),.73)
						var k0:=f._pos.size()
						for pt in [q,q+rot.x*.036+rot.z*.027,end,q+rot.x*.036-rot.z*.027]:
							f._v(pt,rot.y,Vector2.ZERO,Vector2.ONE)
						f._idx.append_array(PackedInt32Array([k0,k0+2,k0+1,k0,k0+3,k0+2,k0,k0+1,k0+2,k0,k0+2,k0+3]))
					f.paint(Color("465828"),.67)
					f.ball(q-axis.y*.046,Vector3(.089,.013,.029),5,3,axis)
		2:
			preload("res://scripts/relay_pelagic.gd").exhibit(f,at)
		3:
			f.paint(BRASS,.36,.63)
			f.turned(at,[Vector2(.48,0),Vector2(.27,.38),Vector2(.59,.74),Vector2(.612,.857)],32)
			var center:=at+Y*1.294
			f.paint(light,.44,.22,.73)
			f.ball(center,Vector3.ONE*.491,32,16)
			for i in 32:
				var radial:=Vector3(cos(i*TAU/32.),sin(i*TAU/32.),0.)
				f.paint(BRASS,.22,.64)
				f.rod(center+radial*.742,center+radial*(1.01 if i%2 else 1.28),.07,.023,9)
			f.ring(center,Z,.672,.087,48)
		4:
			var centre:=at+Y*1.245
			post(at,centre,.081,BRASS)
			f.paint(light,.4,.24,.69)
			f.ball(centre,Vector3.ONE*.426,32,16)
			for j in 6:
				var axis:=Vector3(.21*j,1.,sin(j*1.3)).normalized()
				f.paint(BRASS,.41,.69)
				f.ring(centre,axis,.566+j*.16,.021,48,7)
				f.paint([tone,ALLOY,timber][j%3],.26,.4)
				f.ball(centre+axis.cross(X).normalized().rotated(axis,2.4*j)*(.566+j*.16),Vector3.ONE*(.11+.041*(j%3)))
	k.collider(at+Y*1.25,Vector3(2.29,2.5,2.25))
