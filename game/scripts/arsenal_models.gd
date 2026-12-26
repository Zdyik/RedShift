extends RefCounted
## Armour worn over the pressure suit. Weapons are modelled in tools/arsenal and drawn by arsenal_rig.gd.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("111a22")
const RUBBER:=Color("222a31")
const STEEL:=Color("495865")
const TI:=Color("a4b5b9")
const RED:=Color("f3693b")
const LIT:=Color("66e6f9")
var f:F

func b(c:Color,at:Vector3,size:Vector3,turn:=0.,glow:=0.):
	f.paint(c,.32 if c!=RUBBER else .63,.52 if c!=RUBBER else .07,glow)
	if glow==0. and size[size.min_axis_index()]>.009:f.bevel(at,size,Basis(Z,turn),.004)
	else:f.box(at,size,Basis(Z,turn))

func tube(c:Color,at:Vector3,dir:Vector3,r:float,end:=-1.,glow:=0.):
	f.paint(c,.25,.56,glow)
	f.rod(at,at+dir,r,end,16)

func build(forge:F,id:int):
	f=forge
	_suit(id)

func _suit(id:int):
	if id==C.HELMET:
		f.paint(INK,.39,.47)
		f.ball(Y*.174,Vector3(.152,.155,.158),22,12)
		f.paint(STEEL,.36,.52)
		f.ball(Y*.245,Vector3(.159,.104,.164),22,10)
		b(RUBBER,Vector3(0,.173,-.122),Vector3(.264,.11,.095))
		b(Color("226984"),Vector3(0,.175,-.17),Vector3(.236,.067,.012))
		b(LIT,Vector3(0,.193,-.178),Vector3(.21,.005,.005),0.,1.04)
		for s in [-1.,1.]:
			tube(TI,Y*.165+X*s*.124,X*s*.045,.068,.053)
			tube(INK,Y*.165+X*s*.16,X*s*.016,.039)
			b(RED,Vector3(s*.096,.094,-.128),Vector3(.025,.02,.051))
	elif id==C.BRACERS:
		for s in [-1.,1.]:
			var p:Vector3=X*s*.096
			tube(RUBBER,p,Y*.221,.059,.079)
			for j in 4:tube(STEEL,p+Y*(j*.052+.012),Y*.044,.069+j*.004,.073+j*.004)
			b(INK,p+Vector3(0,.119,-.071),Vector3(.072,.147,.031))
			for j in 3:b(LIT,p+Vector3(0,.145-j*.022,-.09),Vector3(.042,.007,.006),0.,1.2)
	else:
		var heavy:=id==C.CUIRASS
		b(RUBBER,Y*.209,Vector3(.374,.413,.252))
		for s in [-1.,1.]:
			b(INK,Vector3(.131*s,.42,0),Vector3(.086,.132,.261),-.09*s)
			b(STEEL,Vector3(.154*s,.32,-.125),Vector3(.107,.167,.066),-.26*s)
			for j in 4:b(INK,Vector3(.194*s,.061+j*.058,0),Vector3(.041,.036,.214))
		for j in 5:
			b(STEEL if heavy else Color("657664"),Vector3(0,.056+j*.073,-.131),Vector3(.325-j*.013,.065,.049))
		b(TI if heavy else INK,Vector3(0,.305,-.157),Vector3(.192,.121,.028))
		b(RED,Vector3(0,.314,-.174),Vector3(.127,.017,.007))
		if heavy:
			for s in [-1.,1.]:
				b(STEEL,Vector3(s*.182,.413,0),Vector3(.114,.128,.293),s*-.37)
				b(TI,Vector3(s*.213,.412,0),Vector3(.038,.074,.301))
