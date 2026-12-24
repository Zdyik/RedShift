extends RefCounted
## One round. The host owns input, the viewport transform and the chapter record.
const PAPER:=Color("f2f4eb")
const FAINT:=Color("a0b7c6")
const INK:=Color("08121e")
const TEAL:=Color("56e7cd")
const GOLD:=Color("ffc171")
const CORAL:=Color("ff7069")
const ICE:=Color("71ccff")
const FIELD:=Rect2(180,205,1240,474)
var ui
var rng:RandomNumberGenerator
var accent:=TEAL
var time:=0.
var keys:=""
var goal:=""
var help:=[]
var callout:=""
var remaining:=0.
var status:=""
var sparks:=[]
var real_world:=false

func setup():
	pass
func cleanup():
	pass
func tick(_dt:float):
	pass
func paint():
	pass
func press(_code:int):
	pass
func hover(_p:Vector2):
	pass
func click(_p:Vector2):
	pass

func frame(dt:float):
	time+=dt
	remaining=maxf(0.,remaining-dt)
	for i in range(sparks.size()-1,-1,-1):
		var f:Dictionary=sparks[i]
		f.life-=dt
		if f.life<=0.:
			sparks.remove_at(i)
			continue
		f.p+=f.v*dt
		f.v*=exp(-dt*4.)
	tick(dt)

func burst(p:Vector2,col:Color,n:=15):
	for i in n:
		var v:=Vector2.from_angle(i*TAU/n)*(150.+55.*(i%4))
		sparks.append({"v":v,"p":p,"life":.42+.06*(i%3),"col":col})

func particles():
	for f in sparks:line(f.p,f.p-f.v*.054,Color(f.col,minf(1.,f.life*3.)),3.)

func say(words:String,duration:=1.8):
	callout=words
	remaining=duration

func down(k:int)->bool:
	return ui.held.has(k)
func axis()->Vector2:
	return Vector2(int(down(KEY_D) or down(KEY_RIGHT))-int(down(KEY_A) or down(KEY_LEFT)),int(down(KEY_S) or down(KEY_DOWN))-int(down(KEY_W) or down(KEY_UP)))
func confirm(k:int)->bool:
	return k in [KEY_F,KEY_SPACE,KEY_ENTER]
func end(win:bool,score:int,summary:String):
	ui.finish(win,maxi(0,score),summary)

func txt(x:float,y:float,s:String,sz:int,col:=PAPER,font:Font=Ui.mono):
	Ui.text(ui,Vector2(x,y),s,sz,col,font,HORIZONTAL_ALIGNMENT_LEFT,-1.,0.)
func mid(x:float,y:float,s:String,sz:int,col:=PAPER,font:Font=Ui.head):
	txt(x-Ui.tw(s,sz,font)*.5,y,s,sz,col,font)
func right(x:float,y:float,s:String,sz:int,col:=PAPER,font:Font=Ui.mono):
	txt(x-Ui.tw(s,sz,font),y,s,sz,col,font)
func line(a:Vector2,b:Vector2,col:Color,width:=2.):
	ui.draw_line(a,b,col,width,true)
func box(x:float,y:float,w:float,h:float,col:Color):
	ui.draw_rect(Rect2(x,y,w,h),col)
func dot(p:Vector2,r:float,col:Color):
	ui.draw_circle(p,r,col,true,-1.,true)
func ring(p:Vector2,r:float,col:Color,w:=2.):
	ui.draw_arc(p,r,0.,TAU,64,col,w,true)
func glow(p:Vector2,r:float,col:Color):
	for f in [1.,.7,.5,.36]:
		dot(p,r*f,Color(col,.075))
func poly(points:Array,col:Color):
	ui.draw_colored_polygon(PackedVector2Array(points),col)
func badge(p:Vector2,sz:float,c:Color):
	poly([p+Vector2.UP*sz,p+Vector2.RIGHT*sz*.76,p+Vector2.DOWN*sz,p+Vector2.LEFT*sz*.76],c)
func stars(area:Rect2,n:int):
	for i in n:
		var pos:=area.position+Vector2(fposmod(71.13*i,area.size.x),fposmod(27.37*i*i,area.size.y))
		dot(pos,.7+i%3*.32,Color(PAPER,.45+.28*sin(i+time*1.73)))
func cue(label:String):
	var w:=Ui.tw(label,21,Ui.head)+54.
	Ui.soft(ui,Rect2(800.-w*.5,598,w,49),Color("071521ed"),9,9,7,7)
	mid(800,630,label,21,accent)
