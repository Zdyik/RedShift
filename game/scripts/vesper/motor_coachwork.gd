extends "res://scripts/vesper/motor_trim.gd"
## Series two. Pressings, optics and fittings share the shell's end sweep.
## Dimensions are in metres before the sweep, including the power connector.
const ESTATE:=7
const SHUTTLE:=12
const CHILLER:=13
const SERVICE:=14
const RALLY:=15
const BRASS:=Color("bd935d")
const STEEL_BLUE:=Color("33475b")
const ENAMEL:=Color("e3e4dd")
const TUNGSTEN:=Color("ffe8c1")
const RELIEF:=22

func fit_new(frame:F,kind:int,distant:bool,length_m:float,width:float,floor_m:float,waist:float,
		roof:float,canopy:Vector4,tint:Color,socket:Vector3,nose:float,tail:float):
	f=frame
	k=kind
	low=distant
	long=length_m
	w=width
	sill=floor_m
	belt=waist
	apex=roof
	cab=canopy
	colour=tint
	work=k in [MICROVAN,CHILLER,SERVICE,SHUTTLE]
	_fascia()
	var first:=f._pos.size()
	var pane_start:=lenses._pos.size()
	for s:float in [-1.,1.]:
		_valance(s,-1.,nose)
		_valance(s,1.,tail)
		match k:
			ESTATE:_arden(s)
			MICROVAN:_nest(s)
			MUSCLE:_hatchet(s)
			HYPER:_cirrus(s)
			CROSS:_brant(s)
			SHUTTLE:_oriel(s)
			CHILLER:_rime(s)
			SERVICE:_gantry(s)
			RALLY:_fen(s)
			LWB:_regent(s)
			DUO:_pip(s)
	if not low:
		var front_y:float=[.333,.407,.37,.0,.418,.417,.549,.511,.321,.347,.283][k-ESTATE]
		if front_y>0.:_plate(front_y,-1.)
		_plate([.497,.503,.47,.439,.494,.558,.66,.639,.456,.473,.431][k-ESTATE],1.)
	_roll_returns(f,first)
	_roll_returns(lenses,pane_start)
	match k:
		ESTATE:_roof_bars()
		MUSCLE:_induction()
		HYPER:_rear_deck()
		CHILLER:_cold_chain()
		SERVICE:_line_crew()
		RALLY:_roof_foil()
		LWB:_mascot()
	if not low:_connector(socket)

# A rolled fascia with a different profile for road cars, ground effect
# cars and tall commercials. The guides are inserted into the return lip.
func _valance(s:float,d:float,top:float):
	var x:=w-(.048 if work else .069)
	var blade:=k in [HYPER,RALLY,MUSCLE]
	if low:return
	if d>0.:
		_reflector(s)
	elif blade:
		f.paint(GRAPHITE,.234,.59)
		_band(s,d,.097,[.256,sill+.019,.012,x-.11,sill+.037,.01,x,sill+.071,.015])
	else:
		f.paint(HONEY,.194,.24,1.06)
		_band(s,d,.075,[x-.071,top-.205,.016,x-.017,top-.186,.027],0.)

func _duct(s:float,keys:Array,d:=-1.):
	f.paint(RUBBER,.347,.29,.0,MESH)
	_band(s,d,.042,keys,.026)

func _guide(s:float,keys:Array,d:=-1.,strength:=2.48):
	f.paint(ICE if d<0. else STOP,.168,.248,strength)
	_band(s,d,.079,keys,0.)

# Arden. Forked daylight guide above a swept pair of projectors. The
# returning red strip bends around the end of the long loading aperture.
func _arden(s:float):
	_duct(s,[0.,.37,.205,.391,.376,.204,.513,.414,.067])
	_duct(s,[.511,.324,.034,.699,.371,.154,.83,.427,.075])
	f.paint(STEEL_BLUE,.185,.63)
	_band(s,-1.,.041,[.184,.555,.028,.413,.552,.125,.684,.562,.164,.861,.589,.058],.026)
	_guide(s,[.192,.563,.009,.411,.586,.021,.697,.621,.024,.849,.611,.01])
	_guide(s,[.408,.524,.009,.552,.538,.016,.604,.566,.01])
	f.paint(CHERRY,.171,.442)
	_band(s,1.,.049,[.223,.772,.026,.502,.773,.133,.752,.752,.171,.858,.709,.069],.034)
	_guide(s,[.242,.789,.012,.583,.814,.024,.729,.808,.029,.851,.73,.018],1.)
	_guide(s,[.539,.744,.009,.732,.752,.02,.844,.709,.011],1.)
	if low:return
	for j in 2:_projector(Vector3(s*(.622+.092*j),.564+.007*j,-long-.054),.037)
	f.paint(SILVER,.233,.761)
	_band(s,-1.,.062,[0.,.512,.016,.163,.533,.011,.4,.547,.01])
	_band(s,1.,.061,[0.,.69,.012,.493,.686,.011,.739,.661,.008])
	for i in 3:
		f.paint(GRAPHITE,.24,.68)
		_band(s,-1.,.055,[.591,.322+.039*i,.014,.749,.367+.031*i,.018],.01)
	f.paint(INK,.274,.41)
	_part(Vector3(s*.653,.36,long+.068),Vector3(.28,.065,.042),.016)
	f.paint(SILVER,.284,.68)
	f.box(Vector3(s*.653,.356,long+.09),Vector3(.204,.024,.006))

func _roof_bars():
	# Crossbars sit clear of the curved roof with a clamping shoe at
	# each foot. A black rubber extrusion separates luggage from alloy.
	f.paint(INK,.32,.45)
	_part(Vector3(0,1.428,1.93),Vector3(1.24,.047,.226),.014,Basis(X,.134))
	for s:float in [-1.,1.]:
		f.paint(GRAPHITE,.262,.532)
		_part(Vector3(s*.527,1.537,.566),Vector3(.041,.054,1.995),.013)
		for z:float in [-.277,1.409]:
			f.paint(INK,.322,.46)
			_part(Vector3(s*.527,1.496,z),Vector3(.088,.181,.209),.023)
			if not low:
				f.paint(SILVER,.22,.76)
				f.rod(Vector3(s*.561,1.556,z),Vector3(s*.576,1.556,z),.016,.013,8)
	for z:float in [-.277,1.409]:
		f.paint(SILVER,.225,.711)
		_part(Vector3(0,1.614,z),Vector3(1.332,.043,.088),.015)
		if low:continue
		f.paint(INK,.291,.27)
		f.box(Vector3(0,1.638,z),Vector3(1.225,.009,.059))
		for s:float in [-1.,1.]:
			_part(Vector3(s*.628,1.614,z),Vector3(.09,.06,.097),.017)
	f.paint(STOP,.186,.247,1.85)
	f.box(Vector3(0,1.419,2.041),Vector3(.497,.014,.015))

# Nest. Clip-in ribbed bedside bumpers, replaceable round sealed beams,
# and thin dual indicators moulded into the outer face of the headlamp.
func _nest(s:float):
	f.paint(GRAPHITE,.343,.36)
	_band(s,-1.,.036,[0.,.629,.246,.436,.636,.27,.664,.625,.263,.759,.626,.163],.067)
	_round(Vector3(s*.523,.643,-long-.047),.098)
	_duct(s,[0.,.391,.102,.328,.393,.113,.532,.426,.063])
	f.paint(HONEY,.178,.263,1.75)
	_band(s,-1.,.074,[.673,.62,.123,.723,.618,.103],0.)
	var p:=Vector3(s*.664,.75,long+.047)
	f.paint(CHERRY,.241,.43)
	_part(p,Vector3(.142,.342,.071),.019)
	f.paint(STOP,.155,.254,2.36)
	for y:float in [-.104,.104]:
		_cell(p+Vector3(0,y,.039),Vector3(.108,.085,.012))
	if low:return
	f.paint(SILVER,.263,.681)
	f.box(p+Z*.042,Vector3(.103,.065,.012))
	for j in 3:_band(s,-1.,.052,[0.,.563+.064*j,.017,.316,.564+.064*j,.012])
	f.paint(INK,.35,.39)
	_part(Vector3(.0,.841,long+.037)+X*s*.116,Vector3(.226,.066,.056),.009)
	for d:float in [-1.,1.]:
		_part(Vector3(s*.732,.392,d*(long-.013)),Vector3(.127,.144,.174),.023,Basis(Y,-s*d*.319))
	f.paint(ENAMEL,.292,.35,0.,RELIEF)
	_part(Vector3(s*.792,.677,.016),Vector3(.063,.123,1.621),.016)
	f.paint(INK,.316,.41)
	f.box(Vector3(s*.824,.667,.016),Vector3(.008,.014,1.58))

# Hatchet. A recessed four-lamp mask with a floating stainless bumper.
func _hatchet(s:float):
	_duct(s,[.0,.617,.247,.441,.617,.265,.819,.624,.254,.93,.617,.179])
	_duct(s,[.0,.309,.179,.471,.31,.164,.831,.339,.064])
	_round(Vector3(s*.699,.622,-long-.049),.099)
	_round(Vector3(s*.489,.622,-long-.049),.082)
	f.paint(SILVER,.191,.81)
	_band(s,-1.,.082,[.0,.467,.057,.661,.47,.051,.918,.491,.03],.055)
	f.paint(INK,.291,.51)
	_band(s,1.,.037,[.0,.756,.212,.592,.752,.219,.875,.727,.176,.937,.701,.094],.027)
	for j in 3:
		var x:=.322+.183*j
		var y:=.752-.011*j
		f.paint(CHERRY,.207,.411)
		_part(Vector3(s*x,y,long+.058),Vector3(.146,.164,.048),.012,Basis(Z,-s*.213))
		f.paint(STOP,.21,.274,2.282)
		_cell(Vector3(s*x,y,long+.084),Vector3(.088,.115,.013),Basis(Z,-s*.213))
	if low:return
	f.paint(STEEL_BLUE,.28,.56)
	for j in 5:_band(s,-1.,.057,[0.,.531+.044*j,.015,.36,.54+.04*j,.011],.009)
	f.paint(BRASS,.226,.671)
	_band(s,1.,.055,[.0,.887,.012,.643,.874,.011,.857,.848,.008])
	for x:float in [.635,.777]:_pipe(s*x,.292,.061)
	f.paint(HONEY,.184,.31,1.66)
	_band(s,-1.,.079,[.573,.338,.017,.772,.353,.031,.849,.387,.014],0.)

func _induction():
	# A forward-facing shaker with two rectangular throats on the bonnet.
	f.paint(INK,.301,.392,.0,CARBON)
	var p:=Vector3(0,.925,-1.609)
	_part(p,Vector3(.701,.143,.639),.039,Basis(X,-.079))
	_part(Vector3(0,.952,long-.049),Vector3(1.615,.086,.171),.021,Basis(X,-.21))
	if low:return
	f.paint(GRAPHITE,.243,.612)
	f.bevel(p+Vector3(.0,.019,-.322),Vector3(.665,.09,.061),Basis.IDENTITY,.015)
	for s:float in [-1.,1.]:
		f.paint(RUBBER,.439,.217,.0,MESH)
		f.box(p+Vector3(s*.155,.02,-.355),Vector3(.255,.052,.01))
		f.paint(SILVER,.195,.683)
		for j in 3:f.box(p+Vector3(s*(.074+.081*j),.02,-.36),Vector3(.01,.053,.008))

# Cirrus R. Two deep inlet tunnels divided by a painted bridge.
# The optical blades climb the edge of each tunnel onto the fenders.
func _cirrus(s:float):
	_duct(s,[.105,.212,.011,.233,.229,.134,.462,.263,.194,.668,.299,.122,.908,.362,.022])
	_duct(s,[.514,.182,.012,.777,.217,.103,.904,.264,.124,.958,.298,.011])
	_paint()
	_band(s,-1.,.063,[.301,.145,.027,.479,.169,.034,.641,.222,.037,.863,.319,.017],.052)
	f.paint(INK,.207,.551)
	_band(s,-1.,.046,[.29,.373,.028,.574,.372,.087,.775,.381,.109,.901,.419,.041],.026)
	_guide(s,[.345,.381,.007,.511,.395,.011,.774,.412,.026,.897,.428,.009])
	_guide(s,[.638,.352,.009,.757,.369,.012,.869,.405,.013])
	_duct(s,[0.,.629,.224,.473,.616,.249,.767,.588,.327,.941,.635,.142],1.)
	_guide(s,[0.,.746,.009,.36,.735,.014,.747,.697,.026,.931,.712,.012],1.)
	_guide(s,[.541,.631,.009,.732,.593,.021,.895,.669,.013],1.)
	if low:return
	for j in 3:_projector(Vector3(s*(.553+.064*j),.368+.003*j,-long-.055),.018)
	f.paint(SILVER,.217,.81)
	_band(s,-1.,.074,[.615,.21,.005,.748,.262,.009,.84,.297,.008])
	f.paint(GRAPHITE,.251,.519,.0,CARBON)
	for j in 3:
		var i:=Vector3(s*(.581+.081*j),.182,long+.039)
		f.bevel(i,Vector3(.019,.156,.158),Basis(Z,-s*.239),.006)
	_pipe(s*.126,.624,.076)

# Brant. Split level lamps. A heavy lower silver skid guard is continuous
# with two air curtains that curl up into the outboard projector boxes.
func _brant(s:float):
	_duct(s,[0.,.534,.354,.33,.543,.303,.476,.598,.135,.566,.628,.029])
	f.paint(GRAPHITE,.246,.414)
	_band(s,-1.,.04,[.521,.484,.049,.62,.52,.236,.753,.539,.311,.871,.563,.157],.046)
	_band(s,-1.,.038,[0.,.71,.029,.461,.697,.086,.719,.712,.131,.907,.718,.069],.038)
	_guide(s,[.197,.725,.008,.501,.726,.017,.781,.749,.038,.883,.729,.011])
	_guide(s,[.681,.585,.026,.784,.586,.059,.827,.576,.037])
	f.paint(SILVER,.31,.631)
	_band(s,-1.,.081,[0.,.286,.082,.39,.289,.078,.545,.356,.047,.646,.488,.026],.019)
	f.paint(CHERRY,.187,.337)
	_band(s,1.,.044,[.12,.858,.048,.567,.838,.112,.826,.808,.19,.891,.821,.057],.028)
	_guide(s,[.139,.873,.014,.57,.879,.027,.784,.866,.029,.88,.82,.008],1.)
	_guide(s,[.518,.793,.011,.699,.78,.027,.831,.787,.026],1.)
	if low:return
	for j in 2:_projector(Vector3(s*(.688+.087*j),.488,-long-.055),.041)
	f.paint(GRAPHITE,.226,.67)
	for i in 5:
		var p:=Vector3(s*(.05+i*.072),.557,-long-.053)
		f.bevel(p,Vector3(.022,.231-i*.019,.022),Basis(Z,-s*.25),.006)
	f.paint(SILVER,.27,.71)
	_band(s,1.,.085,[0.,.308,.046,.517,.322,.061,.739,.387,.025],.012)
	f.paint(INK,.254,.51)
	_part(Vector3(s*.326,1.556,1.178),Vector3(.646,.045,.183),.015,Basis(X,.116))

# Oriel. The outer rails cradle a bank of narrow inward-canted fins.
# A high-mounted destination lamp is tucked into the roof return.
func _oriel(s:float):
	_duct(s,[0.,.508,.391,.298,.508,.391,.467,.524,.311,.61,.612,.022])
	f.paint(SILVER,.211,.79)
	_band(s,-1.,.066,[.322,.328,.027,.434,.379,.064,.524,.509,.084,.646,.617,.019],.027)
	f.paint(STEEL_BLUE,.188,.498)
	_band(s,-1.,.044,[.151,.708,.043,.506,.694,.106,.723,.667,.189,.905,.621,.076],.032)
	_guide(s,[0.,.719,.011,.408,.718,.022,.741,.74,.033,.9,.631,.021])
	_guide(s,[.606,.637,.008,.714,.611,.015,.834,.615,.019])
	var p:=Vector3(s*.745,.827,long+.037)
	f.paint(CHERRY,.184,.414)
	_part(p,Vector3(.241,.357,.073),.023)
	_guide(s,[0.,.935,.016,.531,.94,.023,.764,.944,.029,.843,.928,.022],1.)
	f.paint(STOP,.176,.21,2.24)
	for j in (1 if low else 3):
		_cell(p+Vector3(s*(.071-.057*j),-.012+.014*j,.044),Vector3(.02,.218-.035*j,.011),Basis(Z,-s*.155))
	if low:return
	f.paint(SILVER,.202,.76)
	for j in 7:
		var tip:=Vector3(s*(.029+j*.067),.676,-long-.06)
		f.rod(tip,tip-X*s*.062-Y*(.315-.0024*j*j),.009,.005,6)
	_band(s,1.,.057,[0.,.892,.017,.498,.89,.016,.629,.84,.011])
	for j in 3:_projector(Vector3(s*(.634+.068*j),.681-.008*j,-long-.053),.026)
	f.paint(INK,.267,.49)
	_part(Vector3(s*.291,1.908,.281),Vector3(.573,.151,1.449),.029)
	f.paint(SILVER,.254,.651)
	for j in 6:
		f.box(Vector3(s*.304,1.986,.544+j*.063),Vector3(.431,.012,.03))

# Rime. The lower lamps are housed in replaceable corner cassettes.
func _rime(s:float):
	_duct(s,[0.,.74,.333,.411,.744,.34,.578,.771,.173])
	f.paint(GRAPHITE,.314,.421)
	_band(s,-1.,.047,[.489,.616,.076,.677,.632,.382,.888,.653,.364,.977,.649,.166],.07)
	_guide(s,[.619,.766,.016,.773,.783,.041,.908,.766,.018])
	_guide(s,[.684,.523,.013,.802,.538,.023,.878,.564,.019])
	var bank:=Vector3(.771*s,.722,long+.039)
	f.paint(RUBBER,.371,.227)
	_part(bank,Vector3(.339,.253,.091),.019)
	f.paint(STOP,.18,.224,2.08)
	for j in 2:
		_cell(bank+Vector3((j-.5)*.144,.038,.051),Vector3(.113,.107,.012))
	if low:return
	f.paint(SILVER,.312,.681)
	_band(s,-1.,.074,[0.,.883,.025,.374,.894,.021,.598,.856,.016])
	for j in 3:_band(s,-1.,.063,[0.,.672+.063*j,.021,.488,.702+.048*j,.029],.014)
	for x:float in [.69,.815]:_projector(Vector3(s*x,.631,-long-.061),.052)
	f.paint(HONEY,.21,.279,1.61)
	_cell(bank+Vector3(s*.077,-.072,.051),Vector3(.119,.042,.012))
	f.paint(SILVER,.233,.71)
	f.box(bank+Vector3(-s*.077,-.072,.051),Vector3(.119,.042,.012))

# Gantry. Twin horizontal louvers, protected vertical headlamp stacks,
# tow eyes below the push bar and recessed rail-mounted rear clusters.
func _gantry(s:float):
	_duct(s,[0.,.744,.417,.388,.745,.429,.577,.769,.338])
	f.paint(SILVER,.277,.731)
	for j in 2:_band(s,-1.,.061,[0.,.707+.139*j,.041,.537,.733+.123*j,.077],.022)
	f.paint(INK,.283,.471)
	_band(s,-1.,.041,[.552,.714,.139,.631,.738,.394,.837,.753,.408,.956,.721,.218],.03)
	_guide(s,[.631,.897,.022,.737,.904,.045,.857,.874,.041,.913,.786,.021])
	_guide(s,[.804,.591,.014,.866,.623,.037,.912,.723,.023])
	var p:=Vector3(.811*s,.793,long+.051)
	f.paint(INK,.327,.389)
	_part(p,Vector3(.208,.423,.073),.017)
	f.paint(STOP,.169,.19,2.24)
	for j in (1 if low else 4):
		_cell(p+Vector3(.0,.136-.086*j,.04),Vector3(.146,.048,.013))
	if low:return
	for j in 2:_projector(Vector3(s*.722,.671+.119*j,-long-.061),.054)
	f.paint(GRAPHITE,.314,.628)
	f.rod(Vector3(s*.471,.474,-long-.074),Vector3(s*.534,.967,-long-.074),.028,.024,8)
	f.rod(Vector3(s*.534,.967,-long-.074),Vector3(.0,.967,-long-.074),.024,.024,8)
	f.paint(Color("f06829"),.289,.51)
	f.ring(Vector3(.348*s,.419,-long-.085),Z,.055,.012,12,5)
	f.paint(HONEY,.189,.211,1.23)
	_cell(p+Vector3(.0,-.175,.042),Vector3(.123,.023,.012))

# Fen. Small shrouded headlamps surround a deep intercooler with
# additional amber rally lamps on a detachable two-point cradle.
func _fen(s:float):
	_duct(s,[0.,.352,.279,.353,.349,.291,.486,.39,.162,.523,.45,.012])
	_duct(s,[.498,.261,.021,.635,.32,.169,.769,.341,.113])
	f.paint(INK,.245,.513)
	_band(s,-1.,.05,[.341,.538,.076,.536,.514,.149,.736,.534,.164,.834,.586,.032],.04)
	_guide(s,[.378,.561,.017,.527,.564,.022,.651,.599,.032,.796,.591,.017])
	_round(Vector3(s*.644,.509,-long-.049),.059)
	var lamp:=Vector3(.31*s,.419,-long-.067)
	f.paint(INK,.283,.442)
	f.rod(lamp+Z*.054,lamp-Z*.017,.122,.106,10 if low else 20)
	f.paint(HONEY,.199,.165,1.22)
	f.rod(lamp-Z*.018,lamp-Z*.025,.093,.086,10 if low else 20)
	f.paint(CHERRY,.221,.411)
	_band(s,1.,.049,[.401,.727,.103,.607,.71,.212,.774,.701,.221,.846,.749,.113],.026)
	_guide(s,[.419,.742,.018,.594,.767,.035,.733,.786,.038,.826,.771,.034],1.)
	_guide(s,[.56,.663,.028,.675,.673,.046,.783,.683,.036],1.)
	if low:return
	f.paint(SILVER,.231,.77)
	for j in 4:_band(s,-1.,.055,[0.,.263+.041*j,.013,.406,.279+.036*j,.019],.009)
	f.rod(lamp+Z*.014,lamp+Z*.027-Y*.194,.014,.014,7)
	_cover(lamp-Z*.026,.09,.009,20)
	f.paint(GRAPHITE,.247,.437)
	f.box(lamp-Z*.03,Vector3(.211,.019,.01))
	_pipe(s*.648,.267,.078)

# Regent. Upright bronze waterfall grille and hood ornament. The
# band of red stops at the plated rear centre panel on both sides.
func _regent(s:float):
	_duct(s,[0.,.59,.427,.307,.59,.428,.398,.594,.31])
	f.paint(BRASS,.194,.787)
	_band(s,-1.,.073,[0.,.797,.024,.328,.804,.034,.415,.749,.044],.027)
	_band(s,-1.,.073,[0.,.387,.023,.324,.396,.022,.411,.454,.029],.027)
	f.paint(INK,.161,.523)
	_band(s,-1.,.047,[.433,.687,.141,.622,.684,.189,.818,.691,.176,.93,.703,.041],.042)
	_guide(s,[.461,.748,.016,.723,.757,.023,.869,.733,.016],-1.,1.94)
	_duct(s,[.441,.351,.082,.666,.387,.147,.839,.471,.107])
	f.paint(CHERRY,.179,.429)
	_band(s,1.,.052,[.181,.794,.086,.533,.781,.159,.779,.766,.168,.908,.742,.081],.024)
	_guide(s,[.194,.806,.018,.564,.821,.026,.781,.798,.031,.901,.756,.014],1.)
	_guide(s,[.194,.761,.009,.579,.746,.017,.781,.743,.019,.891,.731,.009],1.)
	if low:return
	f.paint(SILVER,.179,.824)
	for j in 10:
		var dx:=.019+.038*j
		var dy:=.017*pow(j/9.,4.)
		f.rod(Vector3(dx*s,.402+dy,-long-.059),Vector3(dx*s,.789-dy,-long-.059),.007,.009,6)
	_band(s,1.,.072,[0.,.678,.021,.481,.678,.018,.822,.656,.008])
	_band(s,-1.,.079,[0.,.229,.018,.483,.246,.019,.743,.297,.012,.876,.431,.017])
	for j in 3:_projector(Vector3(s*(.513+.114*j),.668,-long-.062),.046-.004*j)
	f.paint(BRASS,.221,.731)
	_part(Vector3(s*.684,.367,long+.067),Vector3(.231,.059,.042),.017)

# Pip. Rounded lamp pods with a nested daytime arc and a central
# frosted projector. A pocket-size city car has no radiator opening.
func _pip(s:float):
	f.paint(INK,.259,.423)
	_band(s,-1.,.034,[.243,.381,.021,.416,.389,.212,.573,.389,.254,.726,.404,.082],.046)
	_round(Vector3(.526*s,.409,-long-.05),.094)
	f.paint(GRAPHITE,.303,.473)
	_band(s,-1.,.041,[0.,.225,.077,.302,.232,.068,.482,.258,.019],.016)
	f.paint(HONEY,.185,.34,1.46)
	_band(s,-1.,.074,[.645,.381,.023,.709,.402,.04],0.)
	var p:=Vector3(.526*s,.632,long+.042)
	f.paint(CHERRY,.184,.34)
	f.rod(p-Z*.04,p+Z*.028,.125,.114,9 if low else 22)
	f.paint(STOP,.214,.286,2.36)
	if low:
		f.rod(p+Z*.026,p+Z*.038,.09,.09,9)
		return
	f.ring(p+Z*.037,Z,.083,.013,20,6)
	f.rod(p+Z*.028,p+Z*.04,.046,.043,14)
	_cover(p+Z*.048,.111,.009,22,1.)
	f.paint(TUNGSTEN,.238,.43)
	_band(s,-1.,.052,[0.,.444,.011,.246,.45,.014,.394,.472,.026])
	_band(s,1.,.042,[0.,.652,.014,.331,.647,.014,.403,.623,.029])

func _rear_deck():
	# The buttresses terminate in two short, cantilevered aero surfaces.
	# Keep the centre open above the louvred power unit.
	for s:float in [-1.,1.]:
		f.paint(INK,.238,.513,.0,CARBON)
		_part(Vector3(s*.648,.909,long-.275),Vector3(.043,.305,.117),.012,Basis(X,.459))
		_part(Vector3(s*.623,1.043,long-.186),Vector3(.704,.032,.233),.013,Basis(Y,-s*.126)*Basis(X,-.117))
		_part(Vector3(s*.965,1.045,long-.145),Vector3(.018,.104,.24),.006,Basis(X,-.086))
		if low:continue
		f.paint(STOP,.178,.261,1.62)
		f.box(Vector3(s*.633,1.052,long-.067),Vector3(.509,.013,.011),Basis(Y,-s*.126))
	if low:return
	f.paint(RUBBER,.318,.316,.0,MESH)
	_part(Vector3(0,.885,1.776),Vector3(1.105,.067,.599),.02,Basis(X,.033))
	f.paint(GRAPHITE,.269,.561,.0,CARBON)
	for j in 7:
		var z:=1.526+.08*j
		_part(Vector3(0,.934-.004*j,z),Vector3(1.063-.008*j,.018,.079),.006,Basis(X,.256))

func _cold_chain():
	# Insulated walk-in box. The evaporator sits forward of the load
	# space, over the cab. Running markers line up with the seam rails.
	var start:=cab.w+.086
	var span:=long-start-.028
	var centre:=start+span*.5
	var shell:=Vector3(0,1.92,centre)
	f.paint(ENAMEL,.361,.337,.0,RELIEF)
	_part(shell,Vector3(2.017,1.669,span),.048)
	f.paint(GRAPHITE,.353,.486)
	_part(Vector3(.0,1.139,centre),Vector3(2.09,.144,span+.016),.026)
	var face:=Vector3(0,1.924,long-.008)
	f.paint(INK,.341,.368)
	_part(face,Vector3(1.926,1.537,.052),.019)
	var compressor:=Vector3(0,2.425,start-.236)
	f.paint(ENAMEL,.283,.308,.0,RELIEF)
	_part(compressor,Vector3(1.48,.468,.553),.061)
	f.paint(RUBBER,.479,.167,.0,MESH)
	_part(compressor-Z*.267,Vector3(1.158,.302,.064),.025)
	for s:float in [-1.,1.]:
		var door:=face+Vector3(.462*s,0,.031)
		_paint()
		_part(door,Vector3(.891,1.473,.039),.014)
		f.paint(SILVER,.297,.69)
		_part(Vector3(s*.994,2.72,centre),Vector3(.065,.087,span+.023),.016)
		_part(Vector3(s*.972,1.917,long-.043),Vector3(.092,1.589,.114),.018)
		if low:continue
		var side:=shell+s*X*1.013
		_part(side-Z*(span*.5-.04),Vector3(.044,1.567,.079),.015)
		# Recessed insulated panels with standing seams framing a fleet placard.
		f.paint(GRAPHITE,.318,.48)
		for dz:float in [-1.357,1.357]:
			f.box(side+Z*dz,Vector3(.017,1.497,.026))
		f.paint(INK,.291,.449,.0,CARGO)
		f.box(side+Y*.172,Vector3(.015,.592,2.38))
		f.paint(SILVER,.263,.602)
		for j in 3:f.box(side-Y*(.304+j*.127),Vector3(.018,.031,span-.107))
		for j in 3:
			var hinge:=face+Vector3(s*.879,.533*(j-1),.071)
			f.paint(GRAPHITE,.32,.54)
			f.bevel(hinge,Vector3(.197,.085,.039),Basis.IDENTITY,.009)
			f.paint(SILVER,.242,.738)
			f.rod(hinge-Y*.063+X*s*.048,hinge+Y*.063+X*s*.048,.027,.027,8)
			f.box(face+Vector3(s*.164,.589*(j-1),.065),Vector3(.089,.064,.057))
		var lock:=face+Vector3(s*.164,0,.081)
		f.rod(lock-Y*.736,lock+Y*.736,.015,.015,8)
		f.bevel(lock+Vector3(s*.16,-.373,.011),Vector3(.342,.04,.031),Basis(Z,s*.137),.008)
		f.paint(INK,.337,.38)
		f.box(lock+Vector3(s*.26,-.425,-.01),Vector3(.087,.098,.046))
		f.paint(HONEY,.202,.277,1.631)
		for j in 5:
			f.box(side+Vector3(s*.031,-.771,(j-2)*.617),Vector3(.016,.034,.205))
		f.box(face+Vector3(.773*s,.79,.047),Vector3(.239,.023,.038))
		f.box(Vector3(s*.887,2.703,start-.016),Vector3(.161,.04,.041))
	if low:return
	f.paint(GRAPHITE,.314,.642)
	for j in 5:
		f.box(compressor+Vector3(0,.051*(j-2),-.305),Vector3(1.086,.018,.022),Basis(X,.204))
	f.paint(SILVER,.319,.61)
	for j in 3:
		f.box(compressor+Vector3((j-1)*.341,0,-.317),Vector3(.016,.309,.021))
	f.paint(INK,.318,.356,.0,CARGO)
	f.box(face+Vector3(-.535,.291,.055),Vector3(.489,.158,.012))

func _line_crew():
	# The gantry is attached to the bed rather than the cab. A long,
	# two-stage extension ladder overhangs the cab, strapped at both bars.
	var from:=cab.w+.074
	var to:=long-.048
	var span:=to-from
	var zc:=(to+from)*.5
	f.paint(GRAPHITE,.378,.357)
	_part(Vector3(0,1.152,zc),Vector3(1.879,.098,span))
	_paint()
	_part(Vector3(0,1.247,to-.022),Vector3(1.586,.326,.089),.025)
	for s:float in [-1.,1.]:
		var chest:=Vector3(s*.82,1.32,zc)
		_paint()
		_part(chest,Vector3(.395,.58,span),.034)
		f.paint(GRAPHITE,.327,.531)
		_part(chest+Y*.296,Vector3(.415,.059,span+.026),.015)
		for z:float in [from+.152,to-.157]:
			var post:=Vector3(.708*s,1.926,z)
			f.box(post,Vector3(.074,.639,.087),Basis(Z,.082*s))
			if not low:
				f.bevel(post-Y*.252+X*s*.021,Vector3(.138,.106,.176),Basis.IDENTITY,.018)
				f.rod(post-Y*.297+X*s*.02+Z*(.313 if z<zc else -.313),post,.03,.026,7)
		if low:continue
		var panel:=chest+X*s*.201
		for j in 3:
			var lid:=panel+Z*(j-1)*span*.327
			f.paint(RUBBER,.476,.093)
			f.box(lid,Vector3(.013,.467,span*.31))
			_paint()
			f.bevel(lid+X*s*.011,Vector3(.022,.441,span*.299),Basis.IDENTITY,.008)
			f.paint(INK,.348,.443)
			f.bevel(lid+Vector3(.027*s,.118,0),Vector3(.028,.131,.174),Basis.IDENTITY,.011)
			f.paint(SILVER,.22,.672)
			f.box(lid+Vector3(.04*s,.137,0),Vector3(.014,.052,.144))
			f.box(lid+Vector3(.027*s,-.209,0),Vector3(.02,.032,.288))
		# Rear chevrons are individual strips of reflective tape.
		f.paint(ENAMEL,.229,.349)
		for j in 3:
			f.box(Vector3(s*(.152+j*.192),1.274,to+.028),Vector3(.076,.236,.009),Basis(Z,s*.679))
	for z:float in [from+.152,to-.157]:
		f.paint(GRAPHITE,.293,.624)
		f.box(Vector3(0,2.223,z),Vector3(1.792,.079,.093))
		if not low:
			f.paint(Color("db5b24"),.438,.162)
			f.bevel(Vector3(-.31,2.371,z),Vector3(.629,.236,.047),Basis.IDENTITY,.011)
	for s:float in [-1.,1.]:
		f.paint(SILVER,.332,.673)
		_part(Vector3(-.31+s*.256,2.309,.206),Vector3(.062,.093,4.478),.01)
		if low:continue
		_part(Vector3(-.31+s*.211,2.408,.156),Vector3(.051,.104,4.236),.012)
		f.paint(GRAPHITE,.289,.577)
		f.box(Vector3(-.31+s*.286,2.309,.206),Vector3(.007,.041,4.182))
		f.box(Vector3(-.31+s*.236,2.408,.156),Vector3(.006,.043,4.046))
		for j in 14:
			var peg:=Vector3(-.31+s*.287,2.309,-1.866+j*.321)
			f.rod(peg,peg+X*s*.01,.011,.012,6)
		f.paint(INK,.371,.281)
		for d:float in [-1.,1.]:
			f.box(Vector3(-.31+s*.256,2.311,.206+d*2.212),Vector3(.079,.119,.081))
	f.paint(SILVER,.301,.666)
	for j in (7 if low else 14):
		var z:=-1.866+j*(.642 if low else .321)
		f.box(Vector3(-.31,2.315,z),Vector3(.481,.033,.047))
		if not low:f.box(Vector3(-.31,2.408,z+.018),Vector3(.412,.031,.043))
	# Roof strobe is mounted on the unobstructed side of the rack.
	f.paint(INK,.261,.491)
	_part(Vector3(.421,2.282,from+.15),Vector3(.511,.08,.206),.014)
	f.paint(HONEY,.177,.263,1.24)
	_part(Vector3(.421,2.37,from+.15),Vector3(.476,.124,.176),.034)
	if low:return
	var reel:=Vector3(.0,1.56,zc)
	f.paint(RUBBER,.483,.138)
	f.rod(reel-X*.397,reel+X*.397,.347,.347,16)
	for s:float in [-1.,1.]:
		f.paint(BRASS,.319,.51)
		f.rod(reel+X*s*.39,reel+X*s*.435,.402,.406,18)
		var hub:=reel+X*s*.437
		f.paint(GRAPHITE,.329,.548)
		f.rod(hub-X*s*.008,hub+X*s*.022,.342,.335,18)
		f.paint(SILVER,.284,.653)
		for j in 7:
			var axis:=Basis(X,TAU*j/7.)
			f.box(hub+axis*Y*.207+X*s*.021,Vector3(.029,.322,.054),axis)
		f.rod(hub+X*s*.018,hub+X*s*.09,.116,.092,12)
		f.paint(INK,.419,.342)
		f.rod(hub+X*s*.078,hub+X*s*.112,.062,.066,8)
	f.paint(INK,.31,.368)
	f.box(Vector3(0,1.344,to+.029),Vector3(.181,.059,.019))

func _roof_foil():
	# Broad blade on upright side plates. Vertical tips leave the centre
	# of the rear window unobstructed.
	f.paint(INK,.234,.546,.0,CARBON)
	_part(Vector3(0,1.454,1.182),Vector3(1.314,.047,.261),.016,Basis(X,-.133))
	for s:float in [-1.,1.]:
		_part(Vector3(.533*s,1.385,1.111),Vector3(.054,.238,.193),.013,Basis(X,.485))
		_part(Vector3(.647*s,1.467,1.204),Vector3(.024,.174,.287),.009,Basis(X,-.166))
	f.paint(STOP,.186,.258,1.96)
	f.box(Vector3(0,1.468,1.313),Vector3(.469,.019,.013))
	if low:return
	_paint()
	f.soft_box(Vector3(0,1.445,-.11),Vector3(.446,.093,.319),.034)
	f.paint(RUBBER,.356,.327,.0,MESH)
	f.bevel(Vector3(0,1.459,-.265),Vector3(.324,.043,.038),Basis.IDENTITY,.01)

func _mascot():
	if low:return
	f.paint(BRASS,.171,.814)
	var hub:=Vector3(0,.907,-long+.124)
	f.rod(hub-Y*.069,hub,.039,.03,12)
	f.rod(hub,hub+Y*.081,.012,.007,8)
	for s:float in [-1.,1.]:
		var blade:=hub+Vector3(.048*s,.113,.036)
		f.rod(hub+Y*.044,blade,.014,.002,7)
		f.rod(hub+Y*.078,blade,.009,.002,7)
	f.paint(SILVER,.191,.72)
	for j in 3:
		f.box(Vector3(0,.805-.024*j,long+.052),Vector3(.121-.032*j,.013,.018))

