extends RefCounted
## Books, flight logs and service manuals on the furnished deck. Assemble
## one printed mesh per compartment, hidden by the same room as the shelf.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("172333")
const OXBLOOD:=Color("642d25")
const WAX:=Color("bca868")
const LINEN:=Color("97856c")
const JADE:=Color("285149")
const ALLOY:=Color("81909a")
var f:=F.new()

func place(room:Node3D):
	f.place(room,"ShipRecords",Mats.sm("relay_prop",{"wear":.075,"grime":.065}),16.).layers=4

# The supplied origin is the bottom edge on the shelf. Rotated books
# rest on the low cover corner, including the last leaning folio.
func _volume(x:float,h:float,w:float,d:float,tone:Color,page:int,tilt:=0.,y:=0.):
	var frame:=f.at
	var rot:=Basis(Z,tilt)
	var y0:=absf(cos(tilt))*h*.5+absf(sin(tilt))*w*.5
	f.at=frame*Transform3D(rot,Vector3(x,y+y0,.003*sin(17.*x)))
	var cover:=minf(.0036,w*.087)
	f.paint(Color("d3c29d"),.83)
	f.box(-Z*.003,Vector3(w-2.*cover,h-.009,d-.019))
	f.paint(tone,.64)
	for s:float in [-1.,1.]:
		f.box(X*s*(w-cover)*.5,Vector3(cover,h,d))
	f.bevel(Z*(d*.5-.006),Vector3(w,h,.015),Basis.IDENTITY,.0024)
	f.paint(WAX if tone!=LINEN else INK,.41,.28)
	for t:float in [-.414,.391]:
		f.box(Vector3(0,t*h,d*.5+.002),Vector3(w*.93,.0025,.0013))
	if page>=0:
		Print.face(f,page,Z*(d*.5+.003),minf(h*.41,w*1.68),w*.83,Basis(Z,PI*.5))
	else:
		# Ring binder with finger hole and a metal label holder.
		var hole:=Vector3(0,-h*.215,d*.5+.0025)
		f.paint(ALLOY,.34,.71)
		f.rod(hole,hole+Z*.002,w*.254,-1.,12)
		f.paint(INK,.78)
		f.rod(hole+Z*.002,hole+Z*.0026,w*.173,-1.,12)
		Print.face(f,-page,Z*(d*.5+.003)+Y*h*.161,w*1.68,w*.82,Basis(Z,PI*.5))
	f.at=frame

func _stop(x:float,h:float,side:float):
	f.paint(ALLOY,.34,.62)
	f.bevel(Vector3(x,h*.5,0),Vector3(.008,h,.112),Basis.IDENTITY,.002)
	f.box(Vector3(x+side*.023,.002,0),Vector3(.052,.004,.112))
	f.paint(INK,.65)
	f.box(Vector3(x,h-.015,.058),Vector3(.009,.028,.009))

func bedside(frame:Transform3D,private_cabin:bool):
	f.at=frame
	_volume(.118,.218,.039,.131,OXBLOOD if private_cabin else JADE,28,PI*.5)
	_volume(.101,.19,.027,.12,LINEN if private_cabin else INK,25,PI*.5,.039)
	if private_cabin:
		_volume(.264,.18,.033,.146,INK,48,.116)
		_stop(.296,.122,1.)

func mess(frame:Transform3D,pantry:bool):
	f.at=frame
	if pantry:
		for i in 4:_volume(.034+i*.066,.272,.063,.19,JADE if i<3 else INK,-[36,37,43,45][i])
		_stop(.275,.18,1.)
	else:
		# Used recipe books stay horizontal under the lip. A couple of
		# slim manuals lean into them, clear of the mug on the right.
		_volume(.117,.229,.039,.151,OXBLOOD,24,PI*.5)
		_volume(.103,.198,.033,.143,LINEN,20,PI*.5,.039)
		_volume(.256,.238,.052,.14,JADE,8,.11)
		_volume(.308,.19,.037,.127,INK,14,.14)
		_stop(.347,.124,1.)

func captain(frame:Transform3D):
	# Survey collection, route charts, private correspondence and archive.
	var shelf:=frame*Transform3D(Basis.IDENTITY,Vector3(0,.062,.148))
	f.at=shelf.translated_local(Y*.392)
	for i in 6:_volume(-.54+i*.067,.291,.063,.219,INK if i<4 else JADE,-[48,49,50,51,52,53][i])
	_stop(-.16,.195,1.)
	_volume(.197,.324,.061,.214,OXBLOOD,42,PI*.5)
	_volume(.208,.311,.039,.208,LINEN,56,PI*.5,.061)
	_volume(.443,.245,.04,.183,JADE,61,.21)
	_volume(.489,.219,.04,.16,OXBLOOD,59,.21)
	_stop(.538,.169,1.)
	f.at=shelf.translated_local(Y*.784)
	# Elastic band on a folio of folded survey plates.
	for i in 4:_volume(-.337+.013*sin(float(i)),.342-i*.012,.033,.213,[LINEN,INK,JADE,OXBLOOD][i],48+i,PI*.5,i*.033)
	f.paint(Color("423732"),.88)
	f.box(Vector3(-.427,.134,0),Vector3(.023,.005,.22))
	f.box(Vector3(-.427,.066,.111),Vector3(.023,.134,.006))
	_volume(-.076,.281,.058,.202,LINEN,-51)
	_volume(-.013,.298,.059,.202,LINEN,-56)
	_stop(.028,.185,1.)
	f.at=shelf.translated_local(Y*1.176)
	for i in 5:_volume(.077+i*.054,.23+.021*sin(i*4.13),.048,.163+.019*cos(i*3.2),[OXBLOOD,INK,OXBLOOD,OXBLOOD,JADE][i],26+i)
	_volume(.362,.25,.052,.171,LINEN,31,.119)
	_stop(.409,.16,1.)
	f.at=shelf.translated_local(Y*1.568)
	for i in 3:
		var center:=Vector3(-.468+.261*i,.105,0.)
		f.paint([JADE,INK,LINEN][i],.74)
		f.bevel(center,Vector3(.241,.21,.228),Basis.IDENTITY,.009)
		f.paint(Color("6d685c"),.58)
		f.bevel(center+Y*.091,Vector3(.245,.029,.233),Basis.IDENTITY,.005)
		Print.face(f,58+i,center+Y*.015+Z*.115,.073,.048)
