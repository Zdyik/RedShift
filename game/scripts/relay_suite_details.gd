extends RefCounted
## Paused activities in the suites. These belong to each room's cached
## furnishing and contact meshes. Only loose inventory is handled by Cargo.
const SuiteKit=preload("res://scripts/relay_block_kit.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const Bedding=preload("res://scripts/relay_bedding.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK=Color("203039")
const GOLD=Color("c59a62")
const PAPER=Color("e4d3b3")
const TEAL=Color("2a5555")
const RUST=Color("a34c31")
const FLAT=Basis(X,Vector3.FORWARD,Y)
var f:Forge
var kit:SuiteKit

static func proof_station(work:int,side:float)->bool:
	return (work==1 and side>0.) or (work==2 and side<0.)

func place(k:SuiteKit,kind:int,deck:int,work:=0):
	kit=k
	f=k.shell
	var old:=f.at
	match kind:
		0:
			# Leave the centre of each nightstand for the watch and book.
			_mail(Vector3(-2.013,.9,-1.801),-.24)
			_specs(Vector3(1.481,.9,-1.752),.52)
			_watch_cradle(Vector3(-1.76,.9,-1.89))
			_weekender(Bedding.BAG,Bedding.YAW)
		1:
			for side:float in [-1.,1.]:
				for end in [-1.,1.]:
					_linen(Vector3(.82*side,.871,.48+.325*end),end,side)
		2:
			var table:=Vector3(-.51,.47,.755)
			_journal(table+Vector3(.11,0,.233),-.39,27)
			_specs(table+Vector3(-.246,0,-.202),-.76)
			_watermark(table+Vector3(.05,0,-.147))
			_throw(deck)
		3:
			_record(Vector3(.644,.9,-1.848))
		5:
			_journal(Vector3(.269,.912,.33),-.15,28)
		6:
			for side:float in [-1.,1.]:
				var desk:=Vector3(side*1.62,.9,-.32)
				if proof_station(work,side):_proofs(desk,side,deck)
				else:_keyboard(desk,side,work)
				if side<0.:_journal(desk+Vector3(-.546,0,.211),-.162+.123*work,26+work)
				if work==0 or proof_station(work,side):
					_mail(desk+Vector3(.794,0,.142),side*.19)
				else:
					_specs(desk+Vector3(.777,0,.198),.63*side)
		7:
			for side:float in [-1.,1.]:
				var tray:=Vector3(side*1.59,.763,-.39)
				_teapot(tray,side)
				for end:float in [-1.,1.]:
					_coaster(tray+Vector3(.16*end,0,.26*end))
				_watermark(tray+Vector3(.365,0,.12))
	f.at=old

# Local floor stamps are also suitable for a tabletop if the stamp and
# furniture transform match. The actual tea mug and atlas can be picked up
# and already have dynamic contacts, so neither is stamped here.
func _shade(p:Vector3,size:Vector2,feather:float,amount:float,roundness:=.34):
	var surface:=f.at*p
	kit.contact(surface,size,feather,amount,roundness,f.at.basis,surface.y+.00063)

# Keep the last interrupted trace of the unglazed foot on the polished stone.
func _watermark(at:Vector3):
	f.at=Transform3D(Basis.IDENTITY,at)
	for i in 31:
		if i in [5,6,7,23,25]:continue
		var angle:=TAU*i/31.
		var r:=.051+.00045*cos(3.*angle)
		var spread:=.0026+.0014*sin(angle*4.)
		f.paint(Color("a77f56").lerp(PAPER,.32+.22*sin(5.*angle)),.5,.02,0.,13)
		f.panel(Basis(Y,angle).z*r+Y*.00065,Vector2(.0109,spread),Basis(Y,angle)*FLAT)
	for j in 3:
		f.paint(Color("b58b62"),.29,0.,0.,17)
		f.ball(Vector3(.059+.013*j,.00032,.008+.004*cos(j*5.)),Vector3(.004-.0007*j,.00086,.0031),8,3)

func _mail(at:Vector3,yaw:float):
	f.at=Transform3D(Basis(Y,yaw),at)
	_shade(Vector3.ZERO,Vector2(.172,.21),.026,.36)
	f.paint(Color("ae906d"),.72,0.,0.,13)
	f.box(Y*.002,Vector3(.178,.004,.223))
	Print.face(f,26,Y*.0045, .166,.209,FLAT)
	# A smaller ticket sits across one corner of the stamped envelope.
	var slip:=Vector3(.069,.0057,.056)
	f.paint(PAPER,.69,0.,0.,13)
	f.box(slip,Vector3(.091,.0018,.124),Basis(Y,-.237))
	Print.face(f,27,slip+Y*.0014,.088,.119,Basis(Y,-.237)*FLAT)

# Support the existing upright watch behind its dial. The pad stays with
# the nightstand when the player picks the watch up.
func _watch_cradle(at:Vector3):
	f.at=Transform3D(Basis(Y,.13),at)
	_shade(-Z*.035,Vector2(.126,.096),.022,.53)
	f.paint(INK,.53,.34,0.,32)
	f.soft_box(Vector3(0,.006,-.065),Vector3(.147,.012,.099),.005)
	f.soft_box(Vector3(0,.053,-.047),Vector3(.065,.096,.023),.008)
	f.rod(Vector3(0,.092,-.052),Vector3(0,.092,-.011),.043,.049,20)
	f.paint(GOLD,.38,.71,0.,32)
	f.ring(Vector3(0,.092,-.012),Z,.044,.0028,22,4)
	for side:float in [-1.,1.]:
		f.soft_box(Vector3(side*.059,.006,-.003),Vector3(.028,.012,.061),.005)

# Contact shading follows the actual depression in the duvet mesh.
func _weekender(at:Vector3,yaw:float):
	f.at=Transform3D(Basis(Y,yaw),at)
	var leather:=Color("663921")
	f.paint(leather,.54,.03,0.,32)
	f.soft_box(Y*.026,Vector3(.568,.052,.279),.022)
	f.paint(Color("365056"),.81,0.,0.,24)
	f.soft_box(Y*.174,Vector3(.574,.313,.289),.065)
	# The main zip runs up the curved ends and closes off centre.
	f.paint(INK,.66,0.,0.,15)
	f.box(Y*.331,Vector3(.444,.006,.023))
	f.paint(GOLD,.38,.68,0.,32)
	f.rod(Vector3(-.223,.334,0),Vector3(.223,.334,0),.003,-1.,7)
	f.bevel(Vector3(-.172,.338,.019),Vector3(.022,.007,.052),Basis(Y,.19),.002)
	for end:float in [-1.,1.]:
		var grip:=Vector3(0,.248,end*.151)
		f.paint(leather,.47,.03,0.,32)
		f.soft_box(grip+Y*.138,Vector3(.18,.024,.028),.011)
		for side:float in [-1.,1.]:
			var strap:=grip+X*side*.143
			f.soft_box(strap-Y*.112,Vector3(.04,.235,.012),.005)
			f.rod(strap+Y*.012,grip+Vector3(.08*side,.138,0),.012,.01,8)
			f.paint(GOLD,.39,.74,0.,32)
			f.ring(strap,Z,.019,.004,12,5)
			for h in [.035,.175]:
				var stud:Vector3=strap-Y*h
				f.rod(stud,stud+Z*end*.01,.006,-1.,8)
			f.paint(leather,.47,.03,0.,32)
	# Printed baggage label secured to the front ring.
	var label:=Vector3(-.155,.177,.165)
	var axis:=Basis(Z,-.185)
	f.paint(PAPER,.79,0.,0.,13)
	f.box(label,Vector3(.081,.132,.004),axis)
	Print.face(f,27,label+Z*.0027,.076,.121,axis)

func _specs(at:Vector3,yaw:float):
	f.at=Transform3D(Basis(Y,yaw),at)
	_shade(Vector3.ZERO,Vector2(.127,.049),.035,.4,.78)
	f.paint(GOLD,.32,.81,0.,32)
	f.ring(Vector3(0,.011,-.002),Y,.012,.0019,10,5,-PI*.47,PI*.47)
	for side:float in [-1.,1.]:
		var lens:=Vector3(side*.037,.011,0)
		f.paint(Color("602d1b"),.29,.14,0.,32)
		f.ring(lens,Y,.026,.0025,26,6)
		f.paint(GOLD,.26,.81,0.,32)
		f.ring(lens,Y,.024,.0009,24,4)
		var hinge:=lens+Vector3(side*.03,.0,-.005)
		f.box(hinge,Vector3(.011,.006,.007))
		var corner:=hinge+Vector3(0,-.0075,-.013)
		f.rod(hinge,corner,.0019,-1.,6)
		var tip:=Vector3(-.033*side,.003,.016*side)
		f.rod(corner,tip,.0017,-1.,6)
		f.paint(INK,.39,.17,0.,32)
		f.rod(tip,tip+Vector3(-.025*side,0,.013),.0024,.003,7)

# A silk-backed notebook with a ticket in the other half. Reuse the same
# cross-section for the edge of each signature, the ink and the top leaf.
func _leaf(x:float,side:float,z:float)->Vector3:
	var t:=absf(x)/.129
	var thickness:=.008 if side>0. else .014
	return Vector3(x,.005+thickness+.005*sin(PI*t)-.004*exp(-17.*t),z)

func _journal(at:Vector3,yaw:float,cell:int):
	f.at=Transform3D(Basis(Y,yaw),at)
	_shade(Vector3.ZERO,Vector2(.273,.19),.037,.61,.08)
	f.paint(TEAL,.69,0.,0.,15)
	f.soft_box(Y*.0024,Vector3(.272,.0048,.191),.0013)
	for side:float in [-1.,1.]:
		var base:=f._pos.size()
		for j in 13:
			var u:=j/12.
			var x:=.129*(u if side>0. else u-1.)
			var slope:=_leaf(x+.0002,side,0)-_leaf(x-.0002,side,0)
			var normal:=Vector3(-slope.y,slope.x,0.).normalized()
			for v:float in [0.,1.]:
				var p:=_leaf(x,side,.18*(.5-v))
				if side>0.:
					f.paint(Color.WHITE,.67)
					Print._point(f,p,normal,cell,u,v)
				else:
					f.paint(PAPER.darkened(.16*pow(u,8)),.81,0.,0.,13)
					f._v(p,normal,Vector2(.129*u,.18*v),Vector2.ONE)
			if j:
				var a:=base+j*2
				f._idx.append_array(PackedInt32Array([a-2,a-1,a,a,a-1,a+1]))
		for end:float in [-1.,1.]:
			f.paint(PAPER.darkened(.12),.79,0.,0.,13)
			var start:=f._pos.size()
			for j in 13:
				var x:=.129*(j/12. if side>0. else j/12.-1.)
				var p:=_leaf(x,side,end*.09)
				f._v(Vector3(p.x,.0048,p.z),Z*end,Vector2.ZERO,Vector2.ONE)
				f._v(p,Z*end,Vector2.ZERO,Vector2.ONE)
				if j:
					var a:=start+j*2
					f._idx.append_array(PackedInt32Array([a-2,a-1,a,a,a-1,a+1] if end>0. else [a-2,a,a-1,a,a+1,a-1]))
		var height:=.008 if side>0. else .014
		f.panel(Vector3(.129*side,.005+height*.5,0),Vector2(.18,height),Basis(Y,side*PI*.5))
		for j in 3:
			f.paint(Color("bfa887"),.82,0.,0.,13)
			f.panel(Vector3(side*.1293,.005+(j+1)*height*.23,0),Vector2(.172,.00067),Basis(Y,side*PI*.5))
	f.paint(PAPER.darkened(.36),.81,0.,0.,13)
	f.panel(Y*.012,Vector2(.18,.006),Basis(Y,PI*.5))
	# A mounted print from the same panorama as the room's wall photographs.
	for j in 13:
		f.paint(Color.WHITE,.8,0.,0.,18)
		var x:=-.113+.096*j/12.
		var start:=f._pos.size()
		for v:float in [0.,1.]:
			f._v(_leaf(x,-1.,-.068+.071*v)+Y*.00057,Y,Vector2(j/12.,v),Vector2.ONE)
		if j:f._idx.append_array(PackedInt32Array([start-2,start,start-1,start,start+1,start-1]))
	# A clipped Cedar Rise dispatch under the print. Both pieces bend
	# towards the gutter without penetrating the base paper.
	f.paint(Color.WHITE,.67)
	for j in 13:
		var u:=j/12.
		var x:=-.113+.096*u
		var start:=f._pos.size()
		for v:float in [0.,1.]:
			var pos:=_leaf(x,-1.,.011+.064*v-.003*u)+Y*.00058
			Print._point(f,pos,Y,26,.061+.878*u,.79-.53*v)
		if j:f._idx.append_array(PackedInt32Array([start-2,start,start-1,start,start+1,start-1]))
	f.paint(RUST,.72,0.,0.,15)
	f.box(Vector3(-.003,.008,.098),Vector3(.009,.001,.049),Basis(X,.28))
	_pen(Vector3(.168,0,.005))

func _pen(p:Vector3):
	var origin:=p+Y*.006
	var axis:=Basis(Y,.146).z
	f.paint(Color("75302b"),.26,.15,0.,32)
	f.rod(origin-axis*.053,origin+axis*.065,.0056,.0058,11)
	f.paint(GOLD,.27,.76,0.,32)
	f.rod(origin-axis*.071,origin-axis*.053,.0009,.0056,10)
	f.rod(origin+axis*.02,origin+axis*.025,.0062,-1.,10)
	f.rod(origin+axis*.065,origin+axis*.068,.0059,.005,10)
	f.rod(origin+axis*.058+Y*.006,origin+axis*.03+Y*.007,.0016,-1.,6)
	_shade(p,Vector2(.014,.136),.022,.43,.98)

# Folded wool over the left seat. Profile is traced in metres along the
# cushion on Sofa_01 at the scale used by the reading room. Folds deepen
# where the fabric leaves the front roll. The hem hangs clear of the floor.
func _throw(deck:int):
	f.at=Transform3D(Basis.IDENTITY,-Z*.75)
	var colour:Color=[TEAL,RUST,Color("344a6b"),Color("86523d")][deck%4]
	var rows:=[Vector2(-.092,.529),Vector2(-.07,.529),Vector2(.03,.528),
		Vector2(.142,.528),Vector2(.25,.526),Vector2(.33,.525),Vector2(.4,.512),
		Vector2(.443,.49),Vector2(.471,.459),Vector2(.485,.417),Vector2(.49,.35),
		Vector2(.496,.288),Vector2(.497,.284),Vector2(.5,.253),Vector2(.501,.249),
		Vector2(.504,.206),Vector2(.505,.202),Vector2(.505,.192),Vector2(.506,.188),Vector2(.506,.17)]
	var start:=f._pos.size()
	var distance:=0.
	const COLS:=28
	for j in rows.size():
		var loc:Vector2=rows[j]
		if j:distance+=loc.distance_to(rows[j-1])
		var tangent:Vector2=(rows[mini(j+1,rows.size()-1)]-rows[maxi(j-1,0)]).normalized()
		var normal:=Vector3(0,tangent.x,-tangent.y)
		var drape:=1.-normal.y
		var hem:=1.-smoothstep(.18,.425,loc.y)
		var stripe:Color=PAPER if j in [12,13,16,17] else colour
		for i in COLS+1:
			var u:=i/float(COLS)
			var fold:=u*21.+.7*sin(distance*7.+u*2.77)+.92*distance
			var lift:=.012+.008*sin(fold)+.004*cos(fold*2.14+distance*9.)
			var x:=lerpf(-.444,-.106,u)+.017*sin(distance*4.)-.013*drape
			var pos:=Vector3(x,loc.y,loc.x)+normal*lift*(1.+drape*.58)
			pos.y+=normal.y*preload("res://scripts/relay_seat.gd").pressure(x,loc.x).x
			pos.y+=hem*(.041*(u-.5)+.009*sin(u*9.))
			var n:Vector3=(normal-X*(.48*cos(fold)-.49*sin(fold*2.14+distance*9.))).normalized()
			f.paint(stripe.darkened(.12-.072*sin(fold)),.84,.76,0.,24)
			f._v(pos,n,Vector2(u*.338-.169,distance-.462),Vector2(.169,.462))
			if i and j:
				var a:=start+j*(COLS+1)+i
				f._idx.append_array(PackedInt32Array([a-COLS-2,a-COLS-1,a-1,a-1,a-COLS-1,a]))
	# Edge roll and knotted fringe follow the geometry, including the sag.
	for side:int in [0,COLS]:
		for j in range(1,rows.size()):
			var a:=start+j*(COLS+1)+side
			f.paint(colour,.85,0.,0.,24)
			f.rod(f._pos[a-COLS-1]+Z*.75,f._pos[a]+Z*.75,.0036,-1.,5,false)
	for i in COLS+1:
		var tip:=f._pos[start+(rows.size()-1)*(COLS+1)+i]+Z*.75
		f.paint(PAPER.darkened(.14),.86,0.,0.,24)
		f.rod(tip,tip+Vector3(.006*sin(i*7.),-.044+.009*cos(i*4.),.006),.0034,.0018,5,false)

# Proofs for the district guide. Two oak feet and brass struts carry a
# sloping pin board. The table's front edge is clear for the loose tablet.
func _proofs(desk:Vector3,side:float,deck:int):
	f.at=Transform3D(Basis.IDENTITY,desk)
	var timber:=Color("815137")
	for s:float in [-1.,1.]:
		var foot:=Vector3(s*.443,0,-.102)
		_shade(foot,Vector2(.076,.373),.028,.66,.08)
		f.paint(timber,.66,0.,0.,23)
		f.bevel(foot+Y*.019,Vector3(.069,.038,.373),Basis.IDENTITY,.005)
		f.paint(GOLD,.36,.67,0.,32)
		f.rod(foot+Vector3(0,.026,-.15),foot+Vector3(0,.489,-.03),.012,-1.,10)
		f.rod(foot+Vector3(0,.026,.134),foot+Vector3(0,.237,.076),.014,-1.,10)
	var tilt:=Basis(X,-.263)
	f.at=Transform3D(tilt,desk+Vector3(0,.421,-.067))
	f.paint(timber,.63,0.,0.,23)
	f.soft_box(Vector3.ZERO,Vector3(1.382,.69,.045),.009)
	f.paint(Color("53412e") if side>0. else TEAL,.89,0.,0.,24)
	f.box(Z*.024,Vector3(1.335,.643,.006))
	var frame:=Vector3(-.199*side,.02,.029)
	f.paint(PAPER,.8,0.,0.,13)
	f.box(frame,Vector3(.786,.498,.003))
	# Use the unit chart of each portrait, not the board's metric UVs.
	# The Exchange pins three contact proofs, the terraces a larger pair.
	var count:=2 if deck>=3 else 3
	var pitch:=.751/count
	for i in count:
		var image:=frame+Vector3((i-(count-1)*.5)*pitch,0,.0022)
		f.paint(Color.WHITE,.7,0.,0.,18+posmod(deck+i+int(side),3))
		f.panel(image,Vector2(pitch-.014,.439),Basis.IDENTITY,0)
	for s:float in [-1.,1.]:
		f.paint(GOLD,.32,.56,0.,32)
		var clip:=frame+Vector3(s*.305,.245,.009)
		f.rod(clip-Z*.01,clip,.009,-1.,10)
		f.bevel(clip,Vector3(.061,.041,.006),Basis.IDENTITY,.002)
		var card:=Vector3((.41+.103*s)*side,.102-.05*s,.035+.004*s)
		var turn:=Basis(Z,.081*s)
		f.paint(PAPER,.81,0.,0.,13)
		f.box(card,Vector3(.181,.256,.002),turn)
		Print.face(f,22+int(s*side),card+Z*.0017,.169,.241,turn)
		f.paint(RUST,.43,.08,0.,32)
		var pin:=card+Y*.12
		f.rod(pin-Z*.012,pin+Z*.014,.007,-1.,9)
	for i in 5:
		var sample_pt:=Vector3((.251+.079*i)*side,-.201,.032)
		f.paint([PAPER,GOLD,RUST,TEAL,INK][i],.56,0.,0.,13)
		f.box(sample_pt,Vector3(.074,.112,.004))
		f.paint(PAPER,.78,0.,0.,13)
		f.box(sample_pt-Y*.034+Z*.0026,Vector3(.06,.014,.001))
	f.at=Transform3D(Basis(Y,.17*side),desk+Vector3(.025,0,.231))
	_shade(Vector3.ZERO,Vector2(.372,.181),.031,.65,.08)
	f.paint(PAPER,.79,0.,0.,13)
	f.soft_box(Y*.004,Vector3(.368,.008,.18),.002)
	for i in 3:Print.face(f,21+i,Vector3((i-1)*.116,.0087,0),.105,.145,FLAT)
	_pen(X*.204)

# A compact keyboard under the monitor lip. The cabinet's centre stand,
# left accessory and right-hand removable tablet all retain their footprints.
func _keyboard(at:Vector3,side:float,work:int):
	f.at=Transform3D(Basis.IDENTITY,at)
	var centre:=Vector3(-.045+.022*work,0,.244)
	var yaw:=Basis(Y,side*(.039+.034*work))
	_shade(centre,Vector2(.428,.146),.044,.58)
	f.paint(INK,.46,.42,0.,32)
	f.soft_box(centre+Y*.011,Vector3(.438,.022,.149),.005,yaw)
	f.paint(Color("11181e"),.69,0.,0.,13)
	f.box(centre+Y*.022,Vector3(.417,.004,.131),yaw)
	for j in 5:
		for i in 16:
			if j==4 and i in [5,6,7,8,9]:continue
			var space:=j==4 and i==4
			var size:=Vector3(.146 if space else .0214,.008,.02)
			var x:float=(i-7.5)*.025+.003*(j%2)
			if space:x+=.0625
			var key:=centre+yaw*Vector3(x,.028,(j-2)*.025)
			var colour:Color=Color("53626a") if i in [0,14,15] or j==0 else Color("b3aba0")
			if i==15 and j==2:colour=RUST
			f.paint(colour,.52,.04,0.,32)
			f.box(key,size,yaw)
			if not space:
				f.paint(PAPER if colour!=Color("b3aba0") else INK,.74,0.,0.,13)
				f.panel(key+yaw*Vector3(-.004,.00434,-.002),Vector2(.003+i%3*.001,.0024),yaw*FLAT)
	# Pinned finish samples and a bent tab on the lower bezel.
	var corner:=Vector3(.547 if work==0 else -.47,.143,.085)
	for i in 3-work:
		var slip:=corner+Vector3((i-1)*.102,-.013*(i%2),0)
		var turn:=Basis(Z,.09*cos(i*4.+side))*Basis(X,-.103)
		f.paint([PAPER,Color("bea47d"),Color("92a7a1")][i],.86,0.,0.,13)
		f.box(slip,Vector3(.093,.124,.002),turn)
		f.paint([TEAL,RUST,INK][(i+int(side)+1)%3],.62,0.,0.,13)
		f.panel(slip+turn*Vector3(0,.018,.00145),Vector2(.079,.067),turn)
		for j in 2:
			f.panel(slip+turn*Vector3(-.01-.007*j,-.026-.009*j,.00145),Vector2(.056-.014*j,.0036),turn)

func _coaster(at:Vector3):
	f.at=Transform3D(Basis.IDENTITY,at)
	_shade(Vector3.ZERO,Vector2(.185,.185),.051,.64,1.)
	f.paint(Color("643724"),.68,.04,0.,23)
	f.turned(Vector3.ZERO,[Vector2(.089,0),Vector2(.094,.003),
		Vector2(.091,.008),Vector2(.08,.006),Vector2(.0,.006)],30)
	f.paint(GOLD,.4,.7,0.,32)
	f.ring(Y*.008,Y,.089,.0014,30,4)

func _teapot(at:Vector3,side:float):
	f.at=Transform3D(Basis(Y,.19*side),at)
	_shade(Vector3.ZERO,Vector2(.443,.224),.059,.69,.14)
	_shade(Y*.03,Vector2(.132,.132),.051,.74,1.)
	f.paint(Color("603923"),.63,.03,0.,23)
	f.soft_box(Y*.012,Vector3(.445,.024,.223),.006)
	f.paint(INK,.55,.27,0.,32)
	f.box(Y*.025,Vector3(.412,.004,.19))
	for j in 19:
		f.paint(Color("ac794a").darkened(.097*absf(sin(j*3.71))),.53,0.,0.,23)
		f.box(Vector3((j-9)*.021,.028,0),Vector3(.018,.004,.172))
	var p:=Y*.03
	var glaze:=TEAL if side<0. else Color("a55233")
	f.paint(glaze,.4,0.,0.,17)
	f.turned(p,[Vector2(.055,0),Vector2(.055,.008),Vector2(.084,.029),
		Vector2(.091,.06),Vector2(.087,.088),Vector2(.069,.109),
		Vector2(.056,.118),Vector2(.057,.124),Vector2(.063,.127),
		Vector2(.061,.133),Vector2(.033,.144),Vector2(.008,.147)],24)
	for h in [.026,.117]:
		f.paint(GOLD,.38,.7,0.,32)
		f.ring(p+Y*h,Y,.082 if h<.1 else .058,.0018,24,4)
	f.ball(p+Y*.152,Vector3(.019,.014,.019),12,6)
	f.paint(glaze,.4,0.,0.,17)
	f.ring(p+Vector3(-.064,.065,0),Z,.047,.011,16,7,-PI*.5,PI*.5)
	var spout:=p+Vector3(.067,.053,0)
	var lip:=p+Vector3(.159,.141,0)
	var bend:=p+Vector3(.127,.077,0)
	f.rod(spout,bend,.033,.02,13)
	f.ball(bend,Vector3.ONE*.0201,12,5)
	f.rod(bend,lip,.02,.013,13)
	var axis:=(lip-bend).normalized()
	f.paint(GOLD,.39,.71,0.,32)
	f.ring(lip,axis,.013,.002,14,5)
	f.paint(INK,.74,0.,0.,13)
	f.rod(lip,lip+axis*.00054,.011,-1.,13)

# Leave the napkin and chopsticks in place after a plate is taken.
func _linen(at:Vector3,end:float,side:float):
	f.at=Transform3D(Basis(Y,0. if end>0. else PI),at)
	var napkin:=Vector3(.257,0,.004)
	var yaw:=Basis(Y,.104*side*end)
	_shade(napkin,Vector2(.127,.224),.018,.36)
	f.paint(TEAL,.83,0.,0.,24)
	f.bevel(napkin+Y*.004,Vector3(.13,.008,.235),yaw,.003)
	f.paint(PAPER,.73,0.,0.,24)
	for j in 2:
		f.box(napkin+yaw*Vector3(0,.00855,.073+j*.011),Vector3(.129,.001,.004),yaw)
	for j in 2:
		var stick:=napkin+yaw*Vector3((j-.5)*.019,.012,0)
		f.paint(Color("402919"),.51,0.,0.,23)
		f.rod(stick-yaw.z*.109,stick+yaw.z*.109,.0025,.0048,7)
		f.paint(GOLD,.38,.73,0.,32)
		f.rod(stick+yaw.z*.079,stick+yaw.z*.089,.0049,-1.,7)

func _record(at:Vector3):
	f.at=Transform3D(Basis(Y,.184),at)
	_shade(Vector3.ZERO,Vector2(.338,.328),.029,.38)
	f.paint(Color("7c553b"),.69,0.,0.,13)
	f.box(Y*.003,Vector3(.339,.006,.339))
	f.paint(PAPER,.78,0.,0.,13)
	f.panel(Y*.0064,Vector2(.332,.332),FLAT)
	f.paint(Color("c59064"),.57,0.,0.,19)
	f.panel(Y*.007,Vector2(.311,.311),FLAT,0,Vector2.ONE)
	# A second disc has been laid on top of the sleeve.
	var p:=Vector3(.112,.0076,.016)
	f.paint(Color("17181c"),.33,.27,0.,32)
	f.rod(p,p+Y*.004,.153,-1.,40)
	for j in 4:
		f.paint(Color("393535"),.41,.3,0.,32)
		f.ring(p+Y*.0041,Y,.082+.019*j,.0006,36,3)
	f.paint(RUST,.78,0.,0.,13)
	f.rod(p+Y*.004,p+Y*.005,.049,-1.,24)
	f.paint(PAPER,.64,0.,0.,13)
	f.ring(p+Y*.005,Y,.043,.0014,24,4)
	f.paint(INK,.69,0.,0.,13)
	f.rod(p+Y*.005,p+Y*.0056,.005,-1.,8)
