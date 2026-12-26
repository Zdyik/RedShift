extends RefCounted
## Local coordinates on the existing annex meshes. +Z points out of a
## machine. None of the controls add nodes or change an interaction target.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SEAL:=Color("101a23")
const STEEL:=Color("91a0a5")
const BRASS:=Color("ca884a")
const GRIP:=Color("34424a")
const PAPER:=Color("d3cfb9")

static func bolt(f:F,p:Vector3,r:=.014):
	f.paint(SEAL,.52,.21)
	f.rod(p,p+Z*r*.26,r*1.32,-1.,8)
	f.paint(STEEL,.335,.71)
	f.rod(p+Z*r*.24,p+Z*r*.58,r,-1.,6)
	f.paint(SEAL,.53)
	f.box(p+Z*r*.59,Vector3(r*1.45,r*.24,.0013),Basis(Z,.77+p.x*48.))

static func access(f:F,p:Vector3,w:float,h:float,finish:Color,turn:=Basis.IDENTITY,tag:=-1):
	var old:=f.at
	f.at=old*Transform3D(turn,p)
	f.paint(SEAL,.58,.26)
	f.bevel(Z*.002,Vector3(w,h,.017),Basis.IDENTITY,.004)
	f.paint(finish,.43,.33)
	f.bevel(Z*.012,Vector3(w-.026,h-.026,.024),Basis.IDENTITY,.006)
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			bolt(f,Vector3(a*(w*.5-.048),b*(h*.5-.051),.024))
		f.paint(STEEL,.29,.68)
		f.bevel(Vector3(-w*.5+.016,h*.257*a,.026),Vector3(.049,h*.132,.023),Basis.IDENTITY,.005)
	f.paint(SEAL,.51)
	f.bevel(Vector3(0,h*.232,.024),Vector3(w*.46,.078,.012),Basis.IDENTITY,.003)
	f.paint(STEEL,.35,.76)
	f.rod(Vector3(-w*.202,h*.241,.054),Vector3(w*.202,h*.241,.054),.014,-1.,8)
	for a in [-1.,1.]:
		var pt:=Vector3(w*.192*a,h*.241,.027)
		f.rod(pt,pt+Z*.027,.016,-1.,8)
	f.paint(SEAL,.47,.13)
	for k in 5:
		var lug:=Vector3(-w*.126,-h*(.08+k*.054),.0246)
		f.box(lug,Vector3(w*.436,h*.024,.003))
		f.paint(finish.lightened(.11),.38,.53)
		f.box(lug+Y*h*.013+Z*.008,Vector3(w*.445,h*.012,.022),Basis(X,.38))
		f.paint(SEAL,.47,.13)
	if tag>=0:Print.face(f,tag,Vector3(w*.263,-h*.14,.025),w*.225,h*.27)
	f.at=old

static func station(f:F,c:Color):
	access(f,Vector3(0,.648,.177),.669,.798,GRIP,Basis.IDENTITY,58)
	f.paint(SEAL,.65,.05)
	f.bevel(Y*.049,Vector3(1.365,.092,.969),Basis.IDENTITY,.018)
	f.bevel(Vector3(0,1.129,.354),Vector3(1.608,.031,.264),Basis.IDENTITY,.006)
	for side in [-1.,1.]:
		f.paint(STEEL,.31,.67)
		var post:=Vector3(side*.603,1.135,.359)
		f.rod(post,post+Y*.053,.085,.081,18)
		f.paint(GRIP,.48,.15)
		f.rod(post+Y*.053,post+Y*.065,.071,.066,18)
		for j in 12:
			var b:=Basis(Y,TAU*j/12.)
			f.box(post+b.z*.081+Y*.036,Vector3(.012,.036,.006),b)
		f.paint(c,.27,.05,.81)
		f.box(post+Y*.066+Z*.039,Vector3(.007,.002,.041))
		for row in 2:
			for i in 5:
				var key:=Vector3(side*(.062+.092*i),1.144,.306+row*.107)
				f.paint(GRIP,.53)
				f.bevel(key+Y*.014,Vector3(.079,.029,.078),Basis.IDENTITY,.005)
				f.paint(c if i!=4 else BRASS,.31,.1,.42)
				f.box(key+Y*.029,Vector3(.029+.006*i,.002,.005))
		var pivot:=Vector3(side*.887,1.466,0)
		f.paint(STEEL,.36,.68)
		f.rod(pivot,pivot+X*side*.063,.104,-1.,16)
		f.paint(SEAL,.38,.39)
		f.rod(pivot+X*side*.063,pivot+X*side*.07,.073,-1.,12)
	var screen:=Basis(X,-.18)
	for side in [-1.,1.]:
		f.paint(GRIP,.4,.51)
		f.bevel(Vector3(0,1.478,.11)+screen.y*(side*.374),Vector3(1.72,.047,.046),screen,.009)
		for end in [-1.,1.]:
			bolt(f,Vector3(end*.8,1.478,.135)+screen.y*(side*.374),.012)
	f.paint(SEAL,.32,.48)
	f.rod(Vector3(0,1.849,.067),Vector3(0,1.849,.081),.023,-1.,12)
	f.paint(c,.19,.19,.72)
	f.rod(Vector3(0,1.849,.08),Vector3(0,1.849,.085),.009,-1.,12)

static func pipe_joint(f:F,p:Vector3,r:float,axis:Vector3):
	f.paint(SEAL,.52,.16)
	f.rod(p-axis*r*.38,p+axis*r*.38,r*1.15,-1.,16)
	f.paint(STEEL,.37,.64)
	for side in [-1.,1.]:
		f.rod(p+axis*side*r*.122,p+axis*side*r*.278,r*1.29,-1.,16)
	var t:=X if absf(axis.x)<.9 else Z
	for j in 8:
		var a:=p+Basis(axis,TAU*j/8.)*t*r*1.114
		f.rod(a-axis*r*.35,a+axis*r*.35,r*.091,-1.,6)

static func tank(f:F,p:Vector3,side:float):
	var prev:=f.at
	f.at=prev*Transform3D(Basis(Y,-side*PI*.5),p)
	for h in [.156,.98,1.35,4.98,5.316]:
		f.paint(GRIP,.38,.57)
		var r:float=1.24-.11*h if h<1. else (1.178 if h>5. else 1.038)
		f.rod(Y*(h-.044),Y*(h+.044),r+.022,-1.,28,false)
	for s in [-1.,1.]:
		var b:=Basis(Y,s*.719)
		f.paint(STEEL,.31,.66)
		f.rod(b.z*1.024+Y*1.07,b.z*1.024+Y*5.22,.054,-1.,10)
		for y in [1.42,3.128,4.915]:
			f.paint(BRASS,.27,.74)
			f.rod(b.z*1.024+Y*y,b.z*1.024+Y*(y+.083),.087,-1.,10)
	access(f,Vector3(0,.568,1.218),.847,.712,STEEL,Basis(X,-.1),55)
	f.at=prev

static func projector(f:F,o:Vector3):
	for j in 24:
		var b:=Basis(Y,TAU*j/24.)
		var p:=o+b.z*3.464
		f.paint(GRIP,.37,.52)
		f.bevel(p+Y*.62,Vector3(.64,.026,.29),b,.005)
		f.paint(BRASS,.3,.82)
		for k in 5:
			f.box(p+b.x*(k-2)*.11+Y*.637+b.z*.043,Vector3(.017,.009,.172 if k==2 else .086),b)
		f.paint(Color("7bd9df"),.31,.05,1.31)
		f.rod(p+Y*.635-b.z*.064,p+Y*.66-b.z*.064,.039,.024,8)

