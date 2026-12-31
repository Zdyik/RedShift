extends RefCounted
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
## Address-stable residential frontages. Trim is independent of the streamed
## room, so the silhouette survives as the real doors and windows load.
const F=preload("res://scripts/relay_forge.gd")
const S=preload("res://scripts/relay_block_kit.gd")
const Q=preload("res://scripts/relay_quarters.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CREAM:=Color("e0ddd0")
const SLATE:=Color("394a5d")
const BLUE:=Color("89abc3")
const BRASS:=Color("ae713d")
const DARK:=Color("162431")
const GLASS:=Color("26485d")
const TYPES:=["Canal loft","Foundry walk-up","Deco spire","Glass exchange","Limestone court","Cast-iron arcade"]
const STEEL:=Color("575f63")
var details:F
const ORDER:=[0,4,1,3,2,5]
var shapes:={}
var meshes:={}
var current:=[]
var f:F
var district:int
var coast:Color
var light:Color
var warm:Color

# Keep the original keys of the garden, street and roof kits. Street trim
# and walkable shapes must make the same choice when rooms stream in.
enum { GARDEN, STREET, ROOF, FLAT, PLANT, TRANSFER, CROWN }
var use:int

static func service(d:Dictionary,i:int)->bool:
	return d.n>9 and i>2 and i<d.n-1 and (i+d.id%4)%6==0

static func programme(d:Dictionary,i:int)->int:
	if i==0:return STREET
	if d.deck!=3:return GARDEN
	if i==d.n-1:return CROWN
	if service(d,i):return PLANT
	if service(d,i+1) or (i==1 and d.n>=6):return TRANSFER
	return GARDEN if (i+d.id%4)%6 in [1,4] else FLAT

static func style(id:int,k:int,deck:int,z:float)->int:
	# Change the sequence by street and facet, never by camera distance.
	var row:=floori(z/10.)
	# Two addresses per facet here, twenty-four on the intermediate streets.
	# Use a coprime stride on the big blocks so adjacent towers don't repeat.
	if z>=1200.:return ORDER[posmod(row+deck+5*k+floori(k/7.),6)]
	if z>=720.:return ORDER[posmod(id+row+deck+k*2+floori(k/5.),6)]
	return ORDER[posmod(id+row*2+deck+4*k,6)]

func build(b, loading = null):
	var stock:={}
	for d in b.plots:
		if loading and d.id % 64 == 0: await loading.step()
		if d.style<0:continue
		for i in d.n:
			var key:=Vector3i(d.deck,d.style,programme(d,i))
			if not stock.has(key):stock[key]=[]
			stock[key].append(d.frame.translated_local(Y*(i*S.H)))
		var top:=Vector3i(d.deck,d.style,2)
		if not stock.has(top):stock[top]=[]
		stock[top].append(d.frame.translated_local(Y*(S.H*d.n)))
	for key in stock:
		if loading: await loading.step()
		current=[]
		f=F.new()
		details=F.new()
		var idx:int=key.x
		district=idx
		coast=Q.TONES[idx]
		light=Q.LIGHT[idx].lerp(CREAM,.47)
		warm=Color("bea079").lerp(coast,.22)
		use=key.z
		if use==ROOF:_roof(key.y,idx)
		else:_bay(key.y,use==STREET)
		shapes[key]=current
		if not f.empty():
			var host:Node3D=b.city.districts.hosts[idx]
			var range_end:=485. if key.z==2 else (164. if key.z==1 else 239.)
			meshes[key]=f.mesh()
			DetailGrid.many(host,"House%d_%d"%[key.y,key.z],meshes[key],b.envelope[idx],stock[key],[],range_end,true,0.,93.)
			if not details.empty():DetailGrid.many(host,"Fittings",details.mesh(),b.envelope[idx],stock[key],[],74.,false,0.,45.)
	details=null
	f=null

func attach(body:StaticBody3D,d:Dictionary,i:int):
	if d.style<0:return
	for item in shapes[Vector3i(d.deck,d.style,programme(d,i))]:_mount(body,item,0.)
	if i==d.n-1:
		for item in shapes[Vector3i(d.deck,d.style,2)]:_mount(body,item,S.H)

func _mount(body:StaticBody3D,item:Array,height:float):
	var owner_id:=body.create_shape_owner(body)
	var tr:Transform3D=item[1]
	tr.origin.y+=height
	body.shape_owner_set_transform(owner_id,tr)
	body.shape_owner_add_shape(owner_id,item[0])

func collider(pt:Vector3,size:Vector3,rot:=Basis.IDENTITY):
	var block:=BoxShape3D.new()
	block.size=size
	current.append([block,Transform3D(rot,pt)])

# Individual piers, lintels and projecting sills give the glass actual
# reveals. The outer ladder, traverse rail and sliding bay remain clear.
func piece(c:Color,p:Vector3,size:Vector3,finish:=0,solid:=false,rot:=Basis.IDENTITY):
	f.paint(c,.36,.3,0.,finish)
	f.box(p,size,rot)
	if solid:collider(p,size,rot)

func band(c:Color,x:float,y:float,w:float,h:float,depth:float,finish:=0):
	piece(c,Vector3(x,y,.12+depth*.5),Vector3(w,h,depth),finish)

func led(x:float,y:float,z:float,w:float):
	f.paint(light,.28,.22,.58)
	f.box(Vector3(x,y,z),Vector3(w,.024,.032))

const Sections=preload("res://scripts/relay_sections.gd")

# Put the cast returns, expansion joints and folded caps in the same
# street-range mesh as the existing fittings. The distant fascia stays
# behind the drip throats, including at the ends of each length.
func _formed_front(kind:int,ground:bool,wall:Color,sill:Color,lip:float):
	var metal:=kind in [3,5]
	var glass:=kind==3
	var section:=Sections.FOLDED if metal else Sections.COPING
	var face:=.12+lip
	var y:=3.32 if glass else 3.677
	var z:=face+(.163 if glass else .095)
	var ends:=[-7.593,-5.93,-3.93,-2.15,.059,2.48,4.06,5.41,7.593]
	for i in ends.size()-1:
		var length:float=ends[i+1]-ends[i]
		var centre:=Vector3(ends[i]+length*.5,y,z)
		f.paint(sill.lerp(wall,.077+.065*sin(i*7.4+kind)),.39 if metal else .65,.52 if metal else .04,0.,32 if metal else 4)
		Sections.length_of_stock(f,centre,Vector3(length-.012,.116 if glass else .179,.196),section)
	# The sliding light, ladder spine and name plates must remain unobstructed.
	for x:float in [-7.25,-5.93,2.48,5.41,7.23]:
		var wide:=absf(x)>7.
		var w:=.68 if wide else (.41 if kind<2 else (.149 if glass else .304))
		var reach:=.106 if wide else .0
		var seat:=Vector3(x,.19,face+reach+.042)
		f.paint(wall.lerp(sill,.5),.53,.11,0.,32 if metal else 4)
		f.bevel(seat,Vector3(w+.039,.366,.135),Basis.IDENTITY,.019)
		Sections.length_of_stock(f,seat+Vector3(0,.197,.019),Vector3(w+.074,.116,.196),section)
		f.paint(warm if kind==2 else sill,.39,.31,0.,32)
		f.bevel(Vector3(x,3.163,face+reach+.055),Vector3(w+.064,.113,.192),Basis.IDENTITY,.02)
	if ground:return
	for bay in [[-4.04,3.8],[-1.1,2.06],[3.96,2.94]]:
		var w:float=bay[1]+.114
		var pieces:=3 if w>3.4 else 2
		var pitch:=w/pieces
		var bed:=.48 if kind<2 else (.084 if glass else .23)
		for j in pieces:
			var p:=Vector3(bay[0]+pitch*(j+.5)-w*.5,bed,face+.166)
			f.paint(sill.lerp(wall,.045+.04*cos(p.x*4.)),.41 if metal else .64,.54 if metal else .03,0.,32 if metal else 4)
			Sections.length_of_stock(f,p,Vector3(pitch-.01,.137 if glass else .159,.184),section,Basis.IDENTITY,.0 if metal else .009)

func _bay(kind:int,ground:bool):
	var brick:=kind<2
	var glass:=kind==3
	var ornate:=kind in [2,4,5]
	var cast:=kind==5
	var wall:Color=Q.SKINS[kind].lerp(coast,.19 if district>=3 else .115)
	var sill:Color=Color("867c6d") if brick else (wall.lightened(.13) if not glass else BLUE)
	var finish:=3 if brick else (6 if glass else (0 if cast else 4))
	var width:=.41 if brick else (.149 if glass else .304)
	var dark:=Color("151d24")
	var lip:=.22 if not glass else .111
	# Four fields on either side of a deep entry. The right pier has
	# a recess for the live address plate. The left hides the ladder spine.
	for x in [-7.25,-5.93,-2.15,.059,2.48,5.41,7.23]:
		var w:float=width if absf(x)<7. else .68
		var mat:=5 if kind==2 and x!=.059 else finish
		if absf(x+.99)<1.19:
			w=.158 if ground else minf(.237,w)
			mat=0 if ground else mat
		band(dark if ground and mat==0 else wall,x,1.9,w,3.8,lip+(.106 if absf(x)>7. else 0.),mat)
		if (ornate or glass) and use!=PLANT:
			band(warm if kind==2 else sill,x,1.89,.05 if glass else .067,3.78,lip+.143,32)
	# Solid piers over service spaces. Match the tower colour at every LOD.
	band(wall,-6.55,1.9,1.01,3.8,.07,finish)
	for item in [[.56,1.12],[3.26,1.09]]:
		band(wall,6.29,item[0],1.66,item[1],lip,finish)
	for x in [5.47,6.99]:band(wall,x,1.916,.165,1.603,lip,finish)
	band(dark,6.21,1.92,1.409,1.57,.122)
	if not ground:
		band(wall,6.223,1.489,1.394,.721,.223,finish)
		band(wall,6.223,2.575,1.394,.477,.223,finish)
		band(wall,5.705,2.093,.444,.55,.221,finish)
		band(wall,6.739,2.093,.444,.55,.221,finish)
		band(DARK,6.222,2.093,.581,.55,.217)
	if not glass:
		var lintel:=.68 if not ground else .567
		band(wall,0.,3.8-lintel*.5,15.19,lintel,lip-.04,finish)
		band(sill,0.,3.69,15.235,.102,lip+.05,4 if not cast else 0)
		band(dark,0.,3.781,15.28,.039,lip+.092)
	else:
		band(dark,0.,3.53,15.19,.49,.15)
		band(BLUE,0.,3.32,15.231,.059,.229,32)
		band(wall,0.,3.57,15.16,.273,.16,6)
	# Punched loft windows with a low transom. No geometry across the
	# openable panel (centre x=1.32).
	if not ground:
		if brick:
			band(wall,-4.04,1.9,.33,3.8,lip,3)
			band(wall,3.95,1.9,.31,3.8,lip,3)
		for bay in [[-4.04,3.8],[-1.1,2.06],[3.96,2.94]]:
			var x:float=bay[0]
			var w:float=bay[1]
			var y:=.48 if brick else (.23 if not glass else .084)
			band(wall,x,y*.5,w,y,lip-.052,finish)
			band(sill,x,y,w+.114,.116,lip+.129,4 if brick else 0)
			if use==GARDEN:band(dark,x,2.486,w,.086,.119)
			if not glass and use==GARDEN:
				band(dark,x,y+.878,w,.053,.105)
				band(sill,x,3.086,w+.102,.153,lip+.097,4 if brick else 0)
			if use==GARDEN:
				for k in (3 if w>2.2 else 1):
					band(dark,x+(k-1)*w*.25 if w>2.2 else x,1.61,.048,2.98,.112)
			else:_cedar_bay(kind,wall,x,w)
		if kind==1:_escape()
		elif kind==3 and use in [GARDEN,FLAT]:
			for x in [2.868,5.05]:
				piece(BLUE,Vector3(x,1.9,.505),Vector3(.084,3.8,.688),32,true,Basis(Y,.22))
			led(4.,3.314,.367,2.04)
		elif kind==5:
			for j in 6:band(wall,-5.05+j*1.846,3.39,.262,.31,.294)
		# Folded hoods protect the fixed west lights. The ladder at
		# -6.52 and the entire opening sash at +1.32 remain clear.
		var reach:float=[.39,.32,.52,.83,.684,.454][kind]
		var head:=Vector3(-4.036,3.123,.336)
		var fold:=Basis(X,.144)
		var return_edge:=head+fold.z*reach
		piece(sill,head+fold.z*(reach*.5),Vector3(3.594,.118,reach),4 if ornate else 32,false,fold)
		piece(DARK,return_edge-Y*.065,Vector3(3.621,.177,.082),32)
		piece(warm if ornate else STEEL,return_edge+Y*.047,Vector3(3.692,.052,.121),32)
	else:
		_storefront(kind,wall)
	# Finer fittings only render within one street.
	var base:=f
	f=details
	_formed_front(kind,ground,wall,sill,lip)
	if use in [STREET,GARDEN]:_features(kind,ground,wall)
	_local_bay(district,kind,ground)
	_installation(kind,ground)
	if ground:
		for j in 6:
			band(dark,3.04+j*.391,2.84,.045,.485,.115)
		for x in [-5.72,2.81,5.18]:
			for y in [.35,2.71]:
				piece(warm,Vector3(x,y,.25),Vector3(.056,.081,.142),32)
		for x in [-2.339,.257]:
			piece(dark,Vector3(x,2.28,.485),Vector3(.188,.59,.186))
			f.paint(Color("ffcf93"),.21,.12,.96)
			f.box(Vector3(x,2.28,.588),Vector3(.114,.444,.031))
			for y in [2.111,2.434]:band(dark,x,y,.202,.024,.503)
	elif brick and use==GARDEN:
		# External register under the east window with folded louvres.
		band(STEEL,4.608,.68,.83,.441,.481)
		for j in 6:band(dark,4.608,.538+.059*j,.742,.032,.491)
	elif ornate and use==GARDEN:
		for x in [-5.93,2.48,5.41]:
			for j in 3:band(sill,x,2.861+j*.097,width+.066*j,.052,lip+.114)
	f=base

# Only the three fixed panes receive equipment. The ladder (-6.52),
# opening light (+1.32) and entry always retain their original travel.
func _cedar_bay(kind:int,wall:Color,x:float,width:float):
	var w:=width-.267
	var trim:=SLATE.lerp(wall,.32)
	var edge:=BRASS if kind in [0,2,4] else Color("8a9ba0")
	var face:=.358
	if use==PLANT:
		# Two banks of weather hoods with a daylight slot for access.
		# Retain a sight line at head height instead of sealing a live room.
		for y:float in [.856,2.831]:
			var height:=1.048 if y<1. else .76
			piece(trim,Vector3(x,y,face),Vector3(w,height,.129),32)
			f.paint(STEEL,.47,.53,0.,15)
			f.panel(Vector3(x,y,face+.069),Vector2(w-.081,height-.093))
			for k in 4:
				var y0:=y+height*(k-1.5)*.211
				piece(trim,Vector3(x,y0,face+.124),Vector3(w-.048,.054,.142),32,false,Basis(X,.382))
			for s:float in [-1.,1.]:
				piece(edge,Vector3(x+s*(w*.5-.028),y,face+.084),Vector3(.047,height,.096),32)
		band(DARK,x,1.388,w,.106,.376,32)
		band(edge,x,1.441,w,.042,.392,32)
		if x< -3.:led(x,2.428,.443,w*.43)
	elif use==TRANSFER:
		# A continuous spandrel carries the two supply runs. Saddles are
		# anchored into the metal tray, separate from the glass behind.
		piece(trim,Vector3(x,.748,face),Vector3(w,1.084,.212),32)
		piece(edge,Vector3(x,1.261,face+.129),Vector3(w,.076,.145),32)
		for j in 2:
			var mid:=Vector3(x,.64+j*.269,.511)
			f.paint(edge if j else STEEL,.39,.64,0.,32)
			f.rod(mid-X*(w*.5),mid+X*(w*.5),.075,-1.,8)
			for s:float in [-1.,1.]:
				var p:=mid+X*w*s*.377
				piece(DARK,p-Z*.036,Vector3(.141,.206,.168),32)
				f.paint(edge,.32,.71,0.,32)
				f.rod(p-X*.041,p+X*.041,.094,-1.,8)
		band(edge,x,2.856,w,.052,.262,32)
	elif use==CROWN:
		piece(trim,Vector3(x,2.901,.413),Vector3(w,.419,.23),32)
		for k in 3:
			piece(edge,Vector3(x,2.759+.137*k,.568),Vector3(w,.043,.15),32)
		if width>2.2:led(x,2.675,.502,w*.61)
	else:
		# An unbroken picture window beside a half lowered exterior blind.
		# Fixed head and hem stay visible after individual slats disappear.
		if width>2.2:band(trim,x,1.612,.052,2.961,.15,32)
		if x< -3.:
			var center:=x-w*.25
			for k in 5:
				var y:=2.804-.154*k
				piece(edge,Vector3(center,y,.344),Vector3(w*.474,.048,.172),32,false,Basis(X,-.537))
			piece(trim,Vector3(center,2.119,.339),Vector3(w*.491,.071,.133),32)

func _installation(kind:int,ground:bool):
	var trim:=BRASS if kind in [0,2,4] else STEEL
	if not ground:
		# A removable filter behind the punched service opening.
		f.paint(STEEL,.41,.5,0.,15)
		f.panel(Vector3(6.222,2.093,.341),Vector2(.56,.292))
		var reach:float=[.39,.32,.52,.83,.684,.454][kind]
		for sign_x in [-1.,1.]:
			var a:=Vector3(-4.036+sign_x*1.531,2.786,.302)
			var b:=a+Vector3(0.,.253-reach*.134,reach-.067)
			piece(trim,a+Y*.084,Vector3(.108,.302,.194),32)
			f.paint(DARK,.34,.62,0.,32)
			f.rod(a,b,.035,-1.,6)
			f.paint(trim,.32,.74,0.,32)
			f.rod(b-X*.067,b+X*.067,.049,-1.,8)
		return
	# Insulated frame returns. Shoes, lock seams and the steel backstrap
	# are all on the solid pier, outside the clear sliding door width.
	for x in [-2.244,.042]:
		var to_gap:=1. if x<0. else -1.
		piece(DARK,Vector3(x+.088*to_gap,1.522,.534),Vector3(.025,2.196,.045),32)
		piece(trim,Vector3(x-.071*to_gap,1.508,.548),Vector3(.022,2.166,.051),32)
		f.paint(STEEL,.45,.69,0.,32)
		f.bevel(Vector3(x,.244,.57),Vector3(.223,.323,.042),Basis.IDENTITY,.011)
		for y in [.126,.354,.526,1.77,2.572]:
			for sign_x in [-1.,1.]:
				var at:=Vector3(x+sign_x*.049,y,.589 if y<.42 else .532)
				f.paint(trim,.33,.74,0.,32)
				f.rod(at,at+Z*.012,.011,-1.,6)
		piece(trim,Vector3(x,2.638,.554),Vector3(.192,.089,.097),32)
	for bay in [[-4.07,3.47],[3.98,2.57]]:
		var w:float=bay[1]*.32
		for i in [-1.,0.,1.]:
			var c:=Vector3(bay[0]+i*(w+.013),.197,.308)
			f.paint(DARK,.38,.48,0.,32)
			f.bevel(c,Vector3(w,.331,.055),Basis.IDENTITY,.009)
			if i==0.:
				f.paint(STEEL if kind%2 else trim,.42,.44,0.,15)
				f.panel(c+Z*.029,Vector2(w-.033,.301))
			else:
				f.paint(CREAM,.61,.04,0.,4)
				f.bevel(c+Z*.025,Vector3(w-.024,.307,.024),Basis.IDENTITY,.008)

# Segmented cast lintels follow a shallow ellipse. Restrict ornament to
# fixed lights so the retractable glazing never cuts through a mullion.
func _arch(x:float,width:float,y:float,depth:float,tone:Color,rad:float):
	var a:=Vector3(x+width*.5,y,depth)
	for j in 11:
		var angle:=PI*(j+1)/11.
		var b:=Vector3(x+cos(angle)*width*.5,y+rad*sin(angle),depth)
		var rot:=Basis(Z,atan2(b.y-a.y,b.x-a.x))
		piece(tone,(a+b)*.5,Vector3(a.distance_to(b)+.005,.137 if j!=5 else .209,.139),4,false,rot)
		a=b

func _features(kind:int,ground:bool,wall:Color):
	var steel:=Color("292e2c")
	if not ground:
		match kind:
			0:
				for x in [-5.,-3.09,3.19,4.746]:
					band(Color("693828"),x,2.924,1.441,.272,.186,3)
					band(warm,x,2.785,1.481,.07,.215,4)
			2:
				for x in [-5.828,2.736,5.293]:
					for j in 3:
						var v:float=x+(j-1)*.132
						band(warm,v,1.9,.079,3.8,.276+.052*(j%2),32)
				for x in [-4.092,3.971]:
					for j in 5:
						var h:=.23+.117*(2-absf(j-2))
						band(warm,x+(j-2)*.432,3.146+h*.5,.342,h,.217,32)
			3:
				for x in [-5.428,-4.374,-3.32,-2.266]:
					band(BLUE,x,1.9,.059,3.8,.209,32)
				for j in 3:band(STEEL,3.967,3.041-j*.142,2.71,.045,.566)
			4,5:
				var tint:=wall.lightened(.076)
				for x in [-5.01,-3.11,3.204,4.717]:
					_arch(x,1.647 if x<0 else 1.357,2.46,.319,tint,.503)
					for sign_ in [-1.,1.]:
						var pt:=Vector3(x,2.461,.226)
						f.paint(steel,.38,.33)
						f.rod(pt,pt+Vector3(sign_*.411,.399,0.),.027,-1.,5)
				for x in [-4.06,3.959]:
					band(tint,x,1.512,.159,2.323,.233,5)
					band(tint,x,2.468,.326,.139,.286,4)
	# Heavy cast columns and pressed steel capitals at sidewalk level.
	elif kind in [4,5]:
		var col:=wall if kind==4 else Color("2f4942")
		for x in [-5.908,2.71,5.405]:
			var tip:=Vector3(x,0.,.491)
			f.paint(col,.38,.44)
			f.rod(tip+Y*.21,tip+Y*2.902,.193,.159,12)
			for y in [.34,.446,2.571,2.687,2.798]:
				f.rod(tip+Y*y,tip+Y*(y+.058),.22,.214,12)
			collider(tip+Y*1.412,Vector3(.356,2.814,.374))
		for x in [-4.077,4.031]:
			_arch(x,3.17 if x<0. else 2.655,2.218,.322,col,.677)
	if ground and kind in [0,1,5]:
		# Hardware for the enamel blade. The demountable lettering lives
		# with the nearby storey so it can show the real shop name.
		piece(steel,Vector3(6.616,3.535,.962),Vector3(.081,.126,1.419))
		for z in [.871,1.461]:piece(STEEL,Vector3(6.613,3.27,z),Vector3(.041,.528,.045))
		piece(steel,Vector3(6.618,2.871,1.178),Vector3(.109,.529,1.177),0,true)
		piece(warm,Vector3(6.618,2.583,1.178),Vector3(.132,.041,1.195),32)
	if ground:
		# Recessed steel ventilation grille and drainage in the plinth.
		band(DARK,6.176,.59,1.2,.581,.253)
		for j in 7:band(STEEL,6.176,.373+j*.067,1.178,.026,.286,32)
		for x in [-5.38,4.63]:
			piece(steel,Vector3(x,.024,1.71),Vector3(1.613,.038,.422))
			for j in 12:piece(STEEL,Vector3(x-.72+.131*j,.045,1.71),Vector3(.026,.012,.39))

func _storefront(kind:int,wall:Color):
	var trim:=warm if kind in [0,2] else STEEL
	for x in [-5.91,-2.244,.042,2.571,5.471]:
		var width:=.213 if x> -3. and x<1. else .334
		piece(DARK,Vector3(x,1.478,.318),Vector3(width,2.956,.391),0,true)
		band(trim,x,1.492,width*.77,2.984,.414,32)
		band(DARK,x,.211,width+.08,.422,.436)
	for a in [[-4.07,3.47],[3.98,2.57]]:
		band(DARK,a[0],.195,a[1],.39,.166)
		band(trim,a[0],.401,a[1],.058,.218,32)
		band(DARK,a[0],2.61,a[1],.09,.19)
	var reach:=1.45 if kind in [0,1] else 1.87
	var rot:=Basis(X,.231 if kind in [0,1] else 0.)
	# Sloped fabric on the lofts, cantilevered glass with pull rods elsewhere.
	var tone:Color=[Color("324f41"),Color("793c33"),warm,GLASS,DARK,wall][kind]
	tone=tone.lerp(coast,.31)
	# Two independent canopy wings leave the whole fall corridor below
	# the sliding window empty, including supports and hanging lights.
	for wing in [[-2.782,5.688],[3.984,2.77]]:
		var cx:float=wing[0]
		var w:float=wing[1]
		var mid:=Vector3(cx,3.191,reach*.5+.34)
		piece(tone,mid,Vector3(w,.145,reach),6 if kind==3 else 0,true,rot)
		var edge:=mid+rot*Z*reach*.5
		piece(DARK,edge,Vector3(w+.071,.324,.147),0,true)
		piece(trim,edge+Y*.162,Vector3(w+.083,.043,.178),32)
		led(edge.x,edge.y-.163,edge.z,w-.169)
		# The pleats run from the wall to the valance. Glass roofs get
		# narrow mullions along the same joints; these only load up close.
		var panels:=ceili(w/(.62 if kind in [0,1] else 1.25))
		details.paint(tone.lightened(.12) if kind<2 else trim,.48,.26,0.,14 if kind<2 else 32)
		for j in panels+1:
			var joint:=mid+X*w*(float(j)/panels-.5)
			details.box(joint+rot.y*.075,Vector3(.022,.018,reach-.01),rot)
			details.box(joint-rot.y*.075,Vector3(.037,.029,reach-.01),rot)
		details.paint(STEEL,.41,.57,0.,32)
		details.rod(edge-X*w*.49-Y*.115-Z*.093,edge+X*w*.49-Y*.115-Z*.093,.026,-1.,10)
		for dx in [-.438,.438]:
			var x:float=cx+w*dx
			var anchor:=Vector3(x,3.78,.308)
			var end:Vector3=edge+X*w*dx
			f.paint(trim,.31,.52)
			f.rod(anchor,end,.023,-1.,6)
			details.paint(DARK,.38,.48,0.,32)
			details.bevel(anchor-Y*.061,Vector3(.149,.176,.197),Basis.IDENTITY,.012)
			details.paint(trim,.38,.69,0.,32)
			details.rod(anchor.lerp(end,.37),anchor.lerp(end,.56),.04,-1.,8)
			details.rod(end+Y*.051-X*.079,end+Y*.051+X*.079,.047,-1.,8)
			for s in [-1.,1.]:
				var bolt:=anchor+Vector3(s*.045,-.101,.093)
				details.rod(bolt,bolt+Z*.018,.015,-1.,6)
			piece(DARK,mid+X*w*dx-Y*.097,Vector3(.055,.097,reach),0,false,rot)

func _escape():
	# Fire escape and folding flight above the shop. Keep the central
	# operable window clear even at full extension.
	var foot:=Vector3(4.048,.145,1.123)
	piece(DARK,foot,Vector3(2.942,.133,1.79),0,true)
	for y in [.28,1.213]:piece(DARK,Vector3(4.048,y,2.01),Vector3(2.977,.059,.066))
	for j in 12:
		piece(DARK,Vector3(2.647+j*.254,.72,2.01),Vector3(.034,1.069,.042))
	for x in [2.64,5.455]:
		piece(DARK,Vector3(x,1.223,1.18),Vector3(.057,.062,1.699))
		piece(DARK,Vector3(x,.707,1.044),Vector3(.049,1.122,.061))
	for z in [.79,1.58]:
		piece(DARK,Vector3(4.08,2.02,z),Vector3(.091,4.416,.102),0,false,Basis(Z,-.528))
	for j in 14:
		var step:=Vector3(3.026+j*.159,.273+j*.271,1.182)
		piece(STEEL,step,Vector3(.217,.038,.819))
		details.paint(DARK,.56,.31,0.,32)
		for s in [-1.,1.]:
			details.box(step+Vector3(.044*s,.019,0),Vector3(.018,.007,.708))
		details.paint(warm,.38,.57,0.,32)
		for s in [-1.,1.]:
			var bolt:Vector3=step+Z*.37*s
			details.rod(bolt,bolt+Y*.026,.018,-1.,6)
	details.paint(STEEL,.39,.54,0.,32)
	for j in 12:
		details.box(foot+Vector3(0,.067,(j-5.5)*.142),Vector3(2.872,.01,.026))
	for x in [2.64,5.455]:
		details.rod(Vector3(x,1.211,.309),Vector3(x,1.211,2.014),.047,-1.,10)
		details.rod(Vector3(x,.209,1.044),Vector3(x,.278,1.044),.073,.046,10)
	collider(Vector3(4.08,2.02,1.182),Vector3(.16,4.416,.87),Basis(Z,-.528))
	collider(Vector3(4.047,.71,2.01),Vector3(2.92,1.12,.049))

# Keep the moving relief inside the door pocket. Both faces carry the
# building motif, including the doors in the lift lobby.
static func inlay(b:F,kind:int):
	var tone:Color=Q.SKINS[kind]
	for side in [-1.,1.]:
		var n:Vector3=Z*side
		b.paint(tone,.39,.14,0.,F.TIMBER if kind==0 else F.PLAIN)
		b.box(n*.052,Vector3(1.93,2.62,.019))
		b.paint(DARK,.36,.38)
		match kind:
			0:
				# Tongue and groove panels, cut from the same stock as the
				# backing board. Keep the key reader on a separate stile.
				for j in 8:
					var x:=-.85+j*.16
					b.paint(DARK,.54,.14)
					b.box(Vector3(x,0.,side*.065),Vector3(.029,2.48,.014))
					b.paint(tone.lightened(.031+.037*sin(j*1.92)),.4,.02,0.,F.TIMBER)
					b.bevel(Vector3(x+.08,0.,side*.069),Vector3(.138,2.48,.017),Basis.IDENTITY,.005)
				b.paint(BRASS,.32,.62)
				b.box(X*.432+n*.073,Vector3(.018,2.47,.013))
			1:
				for j in 3:
					b.box(Vector3(-.2,.76-j*.76,side*.067),Vector3(1.27,.54,.019))
					b.paint(CREAM,.3,.23)
					b.box(Vector3(-.2,.49-j*.76,side*.068),Vector3(1.32,.063,.021))
					b.paint(DARK)
			2:
				b.box(n*.068,Vector3(1.22,2.59,.02))
				b.paint(BRASS,.32,.56)
				for j in 5:b.box(Vector3(-.5+j*.25,0,side*.081),Vector3(.079,2.49,.014))
			3,4:
				b.box(n*.067,Vector3(1.416,2.175,.019))
				b.paint(BLUE,.31,.3,.42)
				b.box(n*.08,Vector3(.027,2.096,.014))
				b.box(Y*.749+n*.08,Vector3(1.355,.028,.014))
			5:
				b.paint(BRASS)
				for j in 10:b.box(Vector3(-.23,.90-j*.2,side*.07),Vector3(1.16,.094,.019))
		b.paint(CREAM,.29,.32,.75)
		b.box(X*.803+Y*.125+n*.08,Vector3(.073,.193,.018))
		b.box(Y*1.196+n*.084,Vector3(1.79,.038,.012))
		# Stamped wear strip and countersunk screws. The assembled leaf
		# stays inside the original 90 mm sliding pocket on both sides.
		var rail:=n*.082-Y*.972
		b.paint(STEEL,.37,.65)
		b.bevel(rail,Vector3(1.844,.197,.009),Basis.IDENTITY,.003)
		b.paint(BRASS if kind in [0,2,4] else BLUE,.29,.78)
		b.box(rail+Y*.088+n*.004,Vector3(1.818,.009,.004))
		for x in [-.873,.0,.873]:
			for y in [-.062,.062]:
				var screw:=rail+Vector3(x,y,0.)
				b.rod(screw,screw+n*.007,.012,.009,6)

func _roof(kind:int,deck:int):
	var wall:Color=Q.SKINS[kind]
	var rim:=warm if kind==2 else STEEL
	# Raised parapet, courses of coping and a split for the ladder landing.
	for item in [[.81,13.55],[-7.31,.52]]:
		var x:float=item[0]
		var w:float=item[1]
		piece(wall,Vector3(x,.327,-.184),Vector3(w,.654,.326),3 if kind<2 else 4,true)
		piece(rim,Vector3(x,.662,-.17),Vector3(w+.036,.088,.467))
	piece(DARK,Vector3(.608,.02,.343),Vector3(13.07,.281,.593))
	piece(rim,Vector3(.608,.172,.371),Vector3(13.242,.074,.717))
	if kind in [0,1]:
		# Banded rooftop cistern, steel trestle, conical zinc cap and feed.
		var axis:=Vector3(3.1 if kind==0 else -2.25,0.,-2.53)
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				piece(DARK,axis+Vector3(x*.97,1.18,z*.97),Vector3(.156,2.36,.156),0,true)
				piece(STEEL,axis+Vector3(0,1.13,z*.97),Vector3(.089,2.91,.083),0,false,Basis(Z,x*.724))
		piece(DARK,axis+Y*2.364,Vector3(3.257,.179,3.257),0,true)
		f.paint(Color("785342"),.69,.12)
		f.rod(axis+Y*2.45,axis+Y*5.76,1.471,-1.,28)
		var tank:=CylinderShape3D.new()
		tank.height=3.32
		tank.radius=1.481
		current.append([tank,Transform3D(Basis.IDENTITY,axis+Y*4.102)])
		f.paint(DARK,.38,.51)
		for j in 7:
			var foot:=axis+Y*(2.55+j*.514)
			f.rod(foot,foot+Y*.055,1.499,-1.,28,false)
		f.rod(axis+Y*5.76,axis+Y*6.66,1.666,.059,28)
		for x in [-.18,.18]:f.rod(axis+Vector3(x,.03,0),axis+Vector3(x,2.37,0),.088,-1.,8)
		for j in 19:piece(rim,Vector3(-5.36+j*.654,-.159,.381),Vector3(.21,.32,.4))
		collider(axis+Y*6.033,Vector3(2.48,.653,2.48))
	elif kind==2 or kind==4:
		var count:=4 if kind==2 and deck>=2 else 2
		for j in count:
			var w:=9.1-j*1.91
			var z:=2.859-.31*j
			var pt:=Vector3(.48,1.32+j*2.64,-2.446)
			piece(wall,pt,Vector3(w,2.64,z),4,true)
			piece(rim,pt+Y*1.226,Vector3(w+.283,.19,z+.34))
			for k in 5:
				var v:=pt+Vector3((k-2)*w*.174,0.,z*.5+.038)
				piece(DARK,v,Vector3(w*.109,2.118,.14))
				piece(rim,v,Vector3(.078,2.164,.182),32)
				led(v.x,v.y+.967,v.z+.089,w*.098)
		if kind==2 and deck>=2:
			var mast:=Vector3(.48,10.56,-2.44)
			f.paint(STEEL)
			f.rod(mast,mast+Y*5.87,.28,.068,12)
			collider(mast+Y*2.94,Vector3(.32,5.88,.32))
			f.paint(Color("ff5531"),.23,.17,2.)
			f.rod(mast+Y*5.87,mast+Y*6.14,.104,-1.,10)
	else:
		for j in 2:
			var height:=6.039-j*2.68 if kind==3 else 2.61+j*1.16
			var pt:=Vector3(-2.02+j*4.76,height*.5,-2.36)
			piece(GLASS,pt,Vector3(4.71,height,2.92),6,true)
			for k in 7:piece(rim,pt+Vector3(k*.72-2.18,0.,1.48),Vector3(.087,height,.22),32)
			piece(DARK,pt+Y*height*.5,Vector3(4.82,.233,3.04))
			led(pt.x,height-.162,pt.z+1.517,4.624)
			# Both skyline treatments rest on the existing plant rooms.
			# The low west arcade retains the original ceiling clearance.
			if deck>=2 and kind==3:
				for k in 4:
					var rise:=1.76+(3-k)*.96
					var root:=Vector3(pt.x+(k-1.5)*1.236,height,-2.36)
					piece(BLUE,root+Y*rise*.5,Vector3(.298,rise,2.77),32,true)
					piece(CREAM,root+Y*rise,Vector3(.388,.215,3.27),32)
					f.paint(light,.32,.26,.61)
					f.box(root+Vector3(0,rise*.5,1.396),Vector3(.097,rise-.31,.059))
			elif deck>=2:
				var peak:=Vector3(pt.x,height,-2.36)
				for s in [-1.,1.]:
					piece(wall,peak+Vector3(1.13*s,1.29,0),Vector3(3.44,.29,3.41),32,true,Basis(Z,-s*.801))
				piece(BRASS,peak+Y*2.46,Vector3(.273,.378,3.55),32)
				piece(STEEL,peak+Y*3.367,Vector3(.169,1.82,.169),32,true)

# Fixed eastern bay. The window, escape path, ladder, doors and vertical
# docking line are all west of this assembly. Ribs stay inside the reveals.
func _local_bay(deck:int,kind:int,ground:bool):
	if ground:
		# Articulated soffits under the two street canopies.
		var pitch:=.231 if kind in [0,1] else 0.
		var reach:=1.45 if kind in [0,1] else 1.87
		var rot:=Basis(X,pitch)
		for wing in [[-2.782,5.688],[3.984,2.77]]:
			var mid:=Vector3(wing[0],3.191,reach*.5+.34)
			for j in 6:
				var pt:=mid+rot*Vector3(0,-.082,reach*((j+.5)/6.-.5))
				piece(coast if j%2 else warm,pt,Vector3(wing[1]-.08,.023,reach*.134),23 if deck in [3,5] else 32,false,rot)
			for side in [-1.,1.]:
				var q:=mid+Vector3(wing[1]*side*.268,-.113,0)
				f.paint(DARK)
				f.rod(q,q+Y*.027,.11,-1.,12)
				f.paint(light,.32,.22,1.21)
				f.rod(q-Y*.01,q,.077,-1.,12)
		for s in [-1.,1.]:
			var a:=Vector3(6.21+s*.594,1.91,.423)
			piece(warm,a,Vector3(.038,1.34,.063),32)
			piece(coast,a+Y*.689,Vector3(.156,.049,.07),32)
		return
	if deck<3:
		# Stacked services behind a perforated facing on the work decks.
		for m in 8:
			band(STEEL,6.22,.72+.107*m,1.04,.056,.279,32)
		led(6.22,.57,.42,.96)
		return
	if deck==3:
		if use!=GARDEN:return
		# Recessed spring boxes with shoots and overhanging vines.
		var p:=Vector3(3.887,.559,.518)
		if kind==1:p=Vector3(4.05,2.718,.488)
		var extent:=1.32 if kind in [1,3] else 1.88
		piece(Color("524635"),p,Vector3(extent,.234,.32),23,true)
		for h in [-.096,.091]:
			piece(BRASS,p+Vector3(0,h,.165),Vector3(extent+.033,.031,.033),32)
		var botanical:=preload("res://scripts/relay_botany.gd")
		for i in 5:
			var a:=p+Vector3((i-2)*extent*.183,.108,0)
			botanical.tuft(f,a,.239+.146*cos(float(i+kind)),i%3,6)
			if i%2==0:
				for j in 5:
					var q:=a+Vector3(.038*sin(j*2.2),-.067*j,.191)
					botanical.blade(f,Color("48714a"),q,q+Vector3(.126*signf(cos(j*3.)), -.113,.044),Y*.052,Z*.03)
	elif deck==4:
		# Sea-green, varying-depth glazed fins below the transom.
		for j in 7:
			var p:=Vector3(3.02+j*.303,2.72,.378+.06*sin(j*.74))
			piece(Color("386869"),p,Vector3(.064,.72,.269),6,false,Basis(Y,.38))
			piece(BLUE,p+Vector3(.058,0,.138),Vector3(.022,.715,.042),32)
		for j in 3:band(coast,4.,3.19+j*.089,2.73,.043,.369,32)
	elif deck==5:
		# Terracotta breeze screen on a single fixed bay.
		for side in [-1.,1.]:band(warm,4.+side*1.074,2.518,.063,1.218,.365,4)
		for j in 6:
			var q:=Vector3(4.,2.04+j*.185,.448)
			piece(coast,q,Vector3(2.149,.062,.264),25,false,Basis(X,.51))
		for j in 5:band(DARK,3.22+j*.39,2.502,.041,1.078,.434)
	else:
		# Folded standing seams and a frost cap.
		for j in 4:
			var x:=3.034+j*.609
			for sign_ in [-1.,1.]:
				var pt:=Vector3(x+.14*sign_,2.748,.375)
				piece(BLUE,pt,Vector3(.054,.89,.142),32,false,Basis(Z,.342*sign_))
		band(Color("bac8d1"),4.,3.189,2.756,.092,.386,4)

