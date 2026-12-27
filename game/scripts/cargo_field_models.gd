extends RefCounted
## Product tooling in millimetres. All models share the world's metric scale,
## including the loose copies on shelves and the one in the captain's hand.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const Cellar=preload("res://scripts/prop_cellar.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const D:=Color("151c25")
const B:=Color("394450")
const M:=Color("a2afba")
const W:=Color("e4dfca")
const S:=Color("c9d1d4")
const G:=Color("c39455")
const T:=Color("659fa6")
const A:=Color("b74534")
const H:=Color("704736")
const TONES:=[Color("744235"),Color("c67534"),Color("92a1ac"),Color("355e54"),Color("3d6084"),Color("9a3931")]
var f:F

# Cargo meshes use CUSTOM0.w for surface identity. Codes 0/1 remain
# reserved for the Forge defaults. See cargo_finish.gdshader.
enum { PAPER=18, CLOTH, GLAZE, TEA, RUBBER, ENAMEL, BOOK_BODY }

static func surface(mesh:F,c:Color,kind:int):
	match kind:
		PAPER:mesh.paint(c,.81,0.,0.,kind)
		CLOTH,BOOK_BODY:mesh.paint(c,.72,0.,0.,kind)
		GLAZE:mesh.paint(c,.215,0.,0.,kind)
		TEA:mesh.paint(c,.09,0.,0.,kind)
		RUBBER:mesh.paint(c,.68,0.,0.,kind)
		ENAMEL:mesh.paint(c,.455,.02,0.,kind)

func coat(c:Color):
	if c==G or c==S or c==M:f.paint(c,.255,.84)
	elif c==T:f.paint(c,.19,.38,.24)
	elif c==D:f.paint(c,.52,.23)
	elif c==B:f.paint(c,.36,.61)
	else:f.paint(c,.55,.06)

func slab(c:Color,x:float,y:float,z:float,w:float,h:float,d:float,r:=Basis.IDENTITY,kind:=0):
	if kind:surface(f,c,kind)
	else:coat(c)
	if minf(w,minf(h,d))>=12.:
		f.bevel(Vector3(x,y,z)*.001,Vector3(w,h,d)*.001,r,.0045)
	else:f.box(Vector3(x,y,z)*.001,Vector3(w,h,d)*.001,r)

func pin(c:Color,p:Vector3,v:Vector3,r:float,end:=-1.,n:=24):
	coat(c)
	f.rod(p*.001,(p+v)*.001,r*.001,end*.001 if end>=0 else -1.,n)

func band(c:Color,y:float,h:float,r:float,end:=-1.):
	pin(c,Y*y,Y*h,r,end,36)

func rim(c:Color,p:Vector3,axis:Vector3,r:float,g:=1.5):
	coat(c)
	f.ring(p*.001,axis,r*.001,g*.001,40,6)

func lathe(c:Color,points:Array,kind:=0):
	var profile:=[]
	for p in points:profile.append(Vector2(p[0],p[1])*.001)
	if kind:surface(f,c,kind)
	else:coat(c)
	f.turned(Vector3.ZERO,profile,40)

func knurl(c:Color,p:Vector3,r:float,h:float,count:=24):
	for j in count:
		var rot:=Basis(Y,j*TAU/count)
		var a:=p+rot*Z*r
		slab(c,a.x,a.y,a.z,r*2.9/count,h,1.4,rot)

func label(x:float,y:float,z:float,c:Color,w:float):
	for j in 13:slab(c,x+(j-6)*w/13.,y,z,w*(.052 if j%3 else .021),w*.21,.55)
	for j in 2:slab(c,x-j*w*.09,y-w*(.19+j*.06),z,w*(.98-.18*j),w*.022,.6)

func face(c:Color,x:float,y:float,z:float,r:float):
	var p:=Vector3(x,y,z)
	pin(B,p,Z*6,r,r*.93)
	pin(c,p+Z*6,Z*2,r*.91)
	rim(G,p+Z*8,Z,r*.935,1.8)
	for j in 24:
		var rot:=Basis(Z,j*TAU/24.)
		var b:=p+rot*Y*r*.78
		slab(D if c==W else W,b.x,b.y,z+8.4,1.25,r*(.18 if j%2==0 else .07),.8,rot)
	for j in 3:
		var rot:=Basis(Z,[1.02,-.91,-2.7][j])
		var length:float=r*[.5,.68,.82][j]
		var a:=p+rot*Y*length*.43
		slab([G,S,A][j],a.x,a.y,z+9.+j,3.-j,length,1.,rot)
	pin(G,p+Z*10,Z*3,3.7)

func gear(i:int):
	var c:Color=[M,H,W,B,B,G][i]
	if i==5:
		slab(D,0,29,0,95,58,8)
		slab(G,0,29,4,91,55,1)
		slab(B,13,29,5,58,51,1)
		for j in 6:
			slab(S,-28+12*(j%2),21+8*(j/2),5,10,6,1)
			slab(G,3+j*5,31,6,2,20+j*2,1,Basis(Z,-.32))
		label(17,12,6,S,24)
		return
	if i==2:
		for j in 3:
			var x:float=(j-1)*39
			pin(M,X*x,Y*26,9,14)
			pin(W,X*x+Y*26,Y*103,15)
			pin(A,X*x+Y*126,Y*12,16)
			pin(D,X*x+Y*138,Y*(16+j*6),11)
			slab(T,x,82,15,6,56,2)
			for k in 7:slab(B,x-6,62+k*7,14,5,1.3,1)
		for y in [37,118]:slab(B,0,y,0,117,15,34)
		return
	slab(D,0,72,0,174,144,62)
	slab(B,0,73,28,158,115,15)
	for s in [-1.,1.]:
		slab(c,s*80,75,0,26,137,74)
		for y in [18,131]:
			slab(M,s*80,y,38,24,9,4)
			pin(D,Vector3(s*80,y,40),Z*2,3)
		for j in 6:slab(D,s*80,44+j*11,37,23,4,2)
		if i==0:
			pin(B,Vector3(73*s,142,-12),Y*(74+20*s),7,4)
			pin(A,Vector3(73*s,213+20*s,-12),Y*10,5)
		elif i==1:
			coat(H)
			f.pipe([Vector3(s*.052,.018,.038),Vector3(s*.052,.05,.082),Vector3(s*.052,.14,.082),Vector3(s*.052,.172,0),Vector3(s*.052,.11,-.032)],.012)
			slab(G,s*52,77,82,34,18,28)
	if i==0 or i==3:
		pin(M,Y*77+Z*34,Z*17,53,47)
		pin(D,Y*77+Z*51,Z*3,44)
		for j in 4:rim([M,T,B,G][j],Y*77+Z*55,Z,39-8*j,1.3)
		if i==0:slab(T,11,84,56,34,2,1,Basis(Z,.61))
		else:pin(G,Y*77+Z*55,Z*14,15,11,8)
	else:
		for j in 9:slab(M if j%3 else T,0,33+j*10,39,92,5,9)
	label(-36,12,33,S,38)

func drink(i:int):
	var h:float=[168,203,185,150,242,193][i]
	var r:float=[37,36,42,39,39,35][i]
	Cellar.bottle(f,Vector3.ZERO,i+2,r*.001,h*.001)

func tin(i:int):
	var r:float=[49,61,45,54,56,40,76][i]
	var h:float=[95,49,78,118,57,84,224][i]
	band(S,0,h,r)
	for y in [2,h-2]:
		rim(M,Y*y,Y,r,1.9)
		rim(B,Y*(y+(-3 if y>2 else 3)),Y,r,.74)
	for j in 3:rim(B,Y*h,Y,r-6-j*3,.68)
	# Recessed scored tab and a flat riveted pull.
	coat(B)
	f.ball(Vector3(0,h+.26,-r*.36)*.001,Vector3(.009,.0006,.014))
	rim(G,Y*(h+2)+Z*8,Y,9,2.2)
	slab(S,0,h+1.7,-3,10,1.6,15)
	band(M,h,4,3.3)
	surface(f,TONES[i%6],PAPER)
	f.rod(Y*.006,Y*(h-6)*.001,(r+.33)*.001,-1.,48,false)
	Print.wrap(f,8 if i==6 else 9+i,Y*.006,(r+.82)*.001,(h-12)*.001,clampf((h-12)/r*1.15,1.51,2.53))
	var old:=f.at
	f.at*=Transform3D(Basis(Y,PI),Vector3.ZERO)
	Print.wrap(f,59,Y*.007,(r+.82)*.001,(h-14)*.001,1.36)
	f.at=old

func pack(i:int):
	var h:float=[149,184,155,137,156,165][i]
	var c:Color=TONES[(i+2)%6]
	slab(c,0,h*.45,0,101,h*.9,38)
	for s in [-1.,1.]:
		slab(M,0,h-14,s*11,101,24,2,Basis(X,s*-.82))
		slab(S,s*50,h*.47,0,2,h*.92,39)
	slab(S,0,h-4,0,105,8,5)
	for j in 26:slab(B,j*4-50,h-4,3,1.4,7,1)
	Print.face(f,15+i,Vector3(0,h*.451,19.5)*.001,.089,h*.00072)
	Print.face(f,59,Vector3(0,h*.54,-19.5)*.001,.074,h*.00043,Basis(Y,PI))
	for j in [-1.,1.]:
		slab(G,45*j,h*.443,19.9,1.2,h*.76,.63)
	slab(G,0,5,0,102,4,39)

func wheel(i:int):
	var r:float=[70,61,56,52,43,49][i]
	var h:float=[22,39,31,27,56,24][i]
	band(B,0,h,r)
	band(D,h,2,r-4)
	rim(M,Y*h,Y,r-2,2)
	if i<2:
		for j in 9:
			var rot:=Basis(Y,j*TAU/9.)
			var p:=rot*Z*r*.54
			slab(M if i==0 else B,p.x,h+6,p.z,r*.28,5,r*.67,rot*Basis(Y,.4)*Basis(Z,.42))
		band(G,h,12,18,16)
		band(D,h+12,2,10)
	elif i==2:
		for j in 12:band(M,4+j*3,1.3,r+6)
		band(G,40,4,41)
		knurl(D,Y*21,r+5,31,6)
	else:
		rim(G,Y*(h+3),Y,r*.52,3.4)
		for j in 12:
			var a:=Basis(Y,j*TAU/12.)*Z*r*.74
			if i==3:
				coat(S)
				f.ball((a+Y*(h+4))*.001,Vector3.ONE*.007,10,6)
			else:pin(M,a+Y*h,Y*(4+i),6,-1,6)
		band(M,h,9 if i!=4 else 32,r*.36)
		band(D,h+(9 if i!=4 else 32),1,r*.29)
		if i==4:rim(A,Y*(h+29),Y,r*.49,4)
		else:knurl(M,Y*(h*.5),r,h*.74,36)

func board(i:int):
	var w:=102+i*8
	var h:=81+i%3*14
	slab([Color("24463b"),B,Color("24334a"),D,Color("335a56"),H][i],0,h*.5,0,w,h,6)
	for j in 16:
		var x:=w*(j-7.5)/18.
		slab(G,x,6,3.4,4,11,1)
		slab(M,x,16+j%4,3.2,.7,12+j%4*2,.4)
		slab(G,x,h-6,3.5,2,5,1)
	for j in 6:
		var x:=w*(j%3-1)*.29
		var y:=h*.42+(j/3)*29
		slab(D,x,y,6,21,20,6)
		slab(G if (i+j)%4==0 else M,x,y,9,14,12,.8)
		for k in 4:slab(S,x+5*k-7.5,y-11,4,2,5,2)
	if i in [0,3,4]:
		slab(M,0,h*.54,12,54,54,7)
		slab(B,0,h*.54,16,48,48,3)
		Print.face(f,53,Vector3(0,h*.00054,.0179),.043,.033)
	for s in [-1,1]:pin(G,Vector3(s*(w*.5-5),h-6,3),Z*2,4)

func plug(i:int):
	var h:=104+i*13
	var r:=20+i*3
	band(M,0,17,r,r+1)
	band(TONES[i],17,h-36,r)
	band(G,h-20,20,r+2)
	knurl(B,Y*(h-10),r+2,15,28)
	for y in [20,25,h-26]:rim(S,Y*y,Y,r,1.4)
	if i%2==0:
		band(D,h,2,r-4)
		for j in i+3:pin(G,Basis(Y,j*TAU/(i+3))*Z*r*.51+Y*h,Y*19,3.2)
	else:
		band(M,h,13,r-4,11)
		band(B,h+13,15+i*4,9)
		rim(G,Y*(h+23+i*4),Y,9)
	slab(D,0,h*.5,r,19,43,2)
	for j in 6:slab(T if j<4 else B,0,h*.5-14+j*6,r+1,14,3,1)

func reel(i:int):
	var h:=55+i*11
	var r:=48+i%3*5
	var c:Color=[T,S,D,M,G,A][i]
	band(B,0,h,r*.8)
	for y in [0,h]:
		band(M,y,5,r)
		rim(D,Y*(y+5),Y,r*.96,2)
	band(D,h+5,3,r*.32)
	rim(G,Y*(h+7),Y,r*.36)
	for j in 13:band(c,6+j*(h-7)/13.,(h-7)/13.-.63,r*.85)
	for j in 8:pin(B,Y*(h+5)+Basis(Y,TAU*j/8.)*Z*r*.69,Y,6)

## Separate cloth boards with a rounded glued spine. Normalised sizes
## also fit the three thinner shop editions.
# A cut book block curves inward opposite the spine. Irregular folded
# sections meet on shared vertices. Both ends go just inside the boards.
static func page_block(f:F,w:float,h:float,depth:float,edition:int):
	var back:=.012-w*.5
	var half:=depth*.5+.00016
	var count:=clampi(ceili(depth/.0017),14,36)
	var start:=f._pos.size()
	const N:=12
	for j in count+1:
		var phase:=j*7.461+edition*37.11
		var t:=(j+(.23*sin(phase) if j>0 and j<count else 0.))/count
		var z:=half*(t*2.-1.)
		var arc:=4.*t*(1.-t)
		var tip:=w*.5-.0039-depth*.058*arc+.00053*sin(phase*2.16)
		var low:=.0057+.00049*cos(phase*5.137)
		var high:=h-.0058+.00047*sin(phase*2.51)
		var curl:=.00069*sin(phase*.43)+.00042*sin(phase*3.41)
		var outline:=[Vector2(back,low),Vector2(tip-.016,low+.00045),
			Vector2(tip-.0023,low+.00089),Vector2(tip-.0007,low+.002),
			Vector2(tip+curl,low+.0125),Vector2(tip-.00057,h*.29),
			Vector2(tip+.00023,h*.66),Vector2(tip+curl*.7,high-.017),
			Vector2(tip-.00067,high-.002),Vector2(tip-.002,high-.00053),
			Vector2(tip-.013,high),Vector2(back,high)]
		surface(f,Color("d4c4a0").darkened(.035+.042*sin(phase*1.84)),PAPER)
		for k in N:
			var p:Vector2=outline[k]
			var tangent:Vector2=outline[(k+1)%N]-outline[(k+N-1)%N]
			var n:=Vector3(tangent.y,-tangent.x,-.232*(t-.5)*2.*tangent.y).normalized()
			if k==0 or k==N-1:n=Y*signf(p.y-h*.5)
			f._v(Vector3(p.x,p.y,z),n,Vector2(p.x+p.y,z),Vector2(984.,half))
			if j>0:
				var a:=start+(j-1)*N+k
				var b:=start+(j-1)*N+(k+1)%N
				if k!=N-1:f._idx.append_array(PackedInt32Array([a,a+N,b,b,a+N,b+N]))

# The corner closest to the reader has crushed board and a slight curl.
# A flat centre keeps the printed inset and the two foil rules registered.
static func binding_board(f:F,w:float,h:float,t:float,centre:float,edition:int):
	var start:=f._pos.size()
	var r:=minf(t*.31,.00127)
	var b:=t*.5
	var left:=.006-w*.5
	var right:=w*.5
	var cut:=[0.,r,.0036,.009,.019,h-.019,h-.009,h-.0036,h-r,h]
	const N:=10
	for j in cut.size():
		var y:float=cut[j]
		var edge:=minf(y,h-y)
		var end:=1.-smoothstep(0.,.0046,edge)
		var crease:=1.-smoothstep(.001,.017,edge)
		var dent:=crease*(.53+.38*cos(edition*2.61+y*29.3+centre*11.))
		var tip:=right-.0035*end-.00137*dent
		var lift:=minf(t*.32,.00135)*dent
		var thick:=b-.34*r*end
		var top:=thick+lift
		var bottom:=-thick+lift
		var outline:=[Vector2(left,-thick),Vector2(right-.012,-thick),
			Vector2(tip-r,bottom),Vector2(tip,bottom+r),Vector2(tip,top-r),Vector2(tip-r,top),
			Vector2(right-.012,thick),Vector2(left,thick),Vector2(left-r,thick-r),Vector2(left-r,r-thick)]
		for k in N:
			var p:Vector2=outline[k]
			var tangent:Vector2=outline[(k+1)%N]-outline[(k+N-1)%N]
			var n:=Vector3(tangent.y,0.,-tangent.x).normalized()
			if k==3 or k==4:n=Vector3(1.,0.,-.46 if k==3 else .46).normalized()
			if end>0.:n=(n+Y*signf(y-h*.5)*end*.72).normalized()
			f._v(Vector3(p.x,y,p.y+centre),n,Vector2(p.x-.003,y-h*.5),Vector2(.5*w-.003,h*.5))
			if j>0:
				var a:=start+(j-1)*N+k
				var b0:=start+(j-1)*N+(k+1)%N
				f._idx.append_array(PackedInt32Array([a,b0,a+N,a+N,b0,b0+N]))
		if j==0 or j==cut.size()-1:
			# Cap in strips so the triangles follow the curled corner.
			var mid:=start+j*N
			for tri in [[0,1,6],[0,6,7],[0,7,8],[0,8,9],[1,2,5],[1,5,6],[2,3,4],[2,4,5]]:
				f._idx.append(mid+tri[0])
				f._idx.append(mid+tri[1 if j>0 else 2])
				f._idx.append(mid+tri[2 if j>0 else 1])

static func binding(f:F,i:int,colour:Color,w:float,h:float,d:float):
	var head:=h*.5
	var front:=d*.5
	var t:=minf(.005,d*.126)
	page_block(f,w,h,d-2.*t,i)
	for side in [-1.,1.]:
		surface(f,colour,BOOK_BODY)
		binding_board(f,w,h,t,side*(front-t*.5),i)
		f.paint(G,.32,.69)
		for y in [.039,.961]:
			f.box(Vector3(.005,h*y,side*front),Vector3(w*.8,.0011,.0006))
	surface(f,colour.darkened(.31),CLOTH)
	f.bevel(Vector3(.008-w*.5,head,0),Vector3(.016,h,d),Basis.IDENTITY,.0032)
	for j in 4:
		f.paint(G,.39,.69)
		f.bevel(Vector3(.003-w*.5,h*[.066,.104,.891,.931][j],0),Vector3(.008,.0017,d*.962),Basis.IDENTITY,.00045)
	Print.face(f,21+i,Vector3(.006,h*.518,front+.00042),w*.805,h*.803)
	Print.face(f,29+i,Vector3(-w*.5-.00061,head,0),h*.658,d*.84,Basis(Y,-PI*.5)*Basis(Z,PI*.5))
	Print.face(f,59,Vector3(-w*.163,h*.164,-front-.0005),w*.397,h*.148,Basis(Y,PI))
	surface(f,Color("9a4430"),CLOTH)
	f.box(Vector3(w*.285,h-.003,0),Vector3(.009,.009,.0015))
	f.box(Vector3(w*.285,h-.002,-front*.53),Vector3(.009,.001,front*1.06))

func archive(i:int):
	var c:Color=TONES[i%6]
	if i<3:
		var h:=118+i*12
		slab(W,0,h*.5,0,178,h,5,Basis.IDENTITY,PAPER)
		Print.face(f,26+i,Y*h*.0005+Z*.00274,.174,(h-4)*.001)
		for j in 3:slab(c,0,h*.19+j*3,-2.62,114-j*12,1.,.36,Basis.IDENTITY,PAPER)
	elif i<6:
		binding(f,i-1,c,.123,.18,.022+(i-3)*.01)
	elif i<9:
		slab(B,0,50,0,111,100,27)
		slab(D,0,50,12,103,93,7)
		slab(c,0,64,16,96,49,2)
		Print.face(f,44+i-6,Vector3(0,.064,.0173),.09,.046)
		for j in 9:slab(G,-36+j*9,12,16,6,19,2)
		for s in [-1.,1.]:pin(M,Vector3(s*46,28,16),Z*2,3)
	else:
		slab(G if i==11 else M,0,68,0,118,136,7)
		slab(D,0,68,4,106,125,1)
		for j in 6:
			rim(c if j%2 else S,Vector3(j*3-8,83,5),Z,13+j*5,.95)
			slab(G,-38+j*14,20,5,7,7+(i*j)%16,1)
		Print.face(f,47+i-9,Vector3(-.026,.117,.0064),.039,.025)

func dial(i:int):
	var y:=92 if i==0 else 58
	if i==0:
		slab(Color("33251f"),0,92,-4,44,184,9)
		for j in 2:
			slab(H,0,23+j*138,1,31,45,2)
			for s in [-1.,1.]:
				slab(B,s*21,23+j*138,-2,3,46,9)
				slab(M,s*25,92+(2*j-1)*39,1,9,23,18,Basis(Z,s*(2*j-1)*-.24))
		for s in [-1.,1.]:
			for j in 18:slab(G,s*18,j*10+6,1,1,6,1)
			slab(G,0,y+s*42,3,61,6,13)
		for j in 4:pin(D,Vector3(0,8+j*9,2),Z,2.5)
		slab(B,0,163,0,49,10,15)
	else:
		slab(B,0,8,0,81,16,28)
		rim(G,Y*119,Z,11,2.5)
	var r:=41+i*5
	pin(M,Y*y-Z*9,Z*18,r)
	pin(D,Y*y+Z*9,Z*3,r*.95)
	face(W if i==2 else D,0,y,12,r*.92)
	pin(G,Y*y+X*r*.97,X*7,6)
	if i==0:
		for j in [-1,1]:
			pin(S,Vector3(38,y+j*19,0),X*6,4)
			var dial_pos:=Vector3(j*17,y-3,20)
			rim(M,dial_pos,Z,7,.55)
			for k in 8:
				var rot:=Basis(Z,k*TAU/8.)
				var q:=dial_pos+rot*Y*5.5
				slab(W,q.x,q.y,q.z+.55,.5,1.4,.5,rot)
			slab(G,dial_pos.x-j,dial_pos.y+1,dial_pos.z+.8,.57,8,.45,Basis(Z,j*.56))
		rim(M,Y*y+Z*20,Z,33,.6)
		for j in 60:
			var rot:=Basis(Z,j*TAU/60.)
			var pt:=rot*Y*32
			slab(S,pt.x,y+pt.y,20.8,.38,1.3,.5,rot)
			pt=rot*Y*40.
			slab(B,pt.x,y+pt.y,3.,1.5,3.,6.,rot)
		slab(W,0,75,20.5,9,4,.4)
	elif i==1:
		for j in 8:
			var rot:=Basis(Z,j*TAU/8.)
			var q:=rot*Y*13
			slab(T,q.x,y+q.y,21,2,19,1,rot)
	else:knurl(B,Y*8,14,12,20)

func receiver(i:int):
	slab(D,0,69,0,105,138,54)
	slab([B,W,H][i],0,69,25,101,134,8)
	for j in [-1,1]:
		pin(M,Vector3(j*34,138,0),Y*12,13)
		knurl(D,Vector3(j*34,144,0),13,9,18)
		for y in [10,127]:pin(B,Vector3(j*42,y,29),Z*2,3)
	if i==0:
		pin(M,Vector3(-5,138,-18),Y*91,3,2)
		slab(D,0,99,30,84,29,3)
		for j in 18:slab(T,j*4-34,99,32,1,9+j%3*3,1)
		for j in 9:slab(D,0,22+j*6,30,77,3,2)
	elif i==1:
		face(D,0,88,29,37)
		pin(M,Vector3(0,27,30),Z*4,13)
		rim(G,Vector3(0,27,34),Z,10)
	else:
		slab(D,0,83,31,96,66,5)
		for j in [-1,1]:
			var p:=Vector3(j*22,83,34)
			pin(S,p,Z*4,20)
			pin(B,p+Z*4,Z*2,12)
			rim(G,p+Z*6,Z,6)
		for j in 5:slab(A if j==0 else M,j*15-30,26,31,11,19,6)

func glass(i:int):
	if i==0:
		slab(B,0,54,0,96,28,42)
		pin(G,Y*64-Z*17,Z*39,15)
	for j in (2 if i==0 else 1):
		var r:=39-i*6
		var p:=Vector3((j*2-1)*49 if i==0 else 0,r,-74+i*11)
		pin(B if i==0 else G,p,Z*121,r*.68,r-2)
		pin(D,p+Z*104,Z*32,r)
		pin(M,p+Z*136,Z*4,r-1,r-3)
		pin(D,p+Z*140,Z*2,r-5)
		for k in 5:rim(B,p+Z*(107+k*5),Z,r,1.4)
		if i!=2:
			f.paint(Color("1d4a65"),.12,.62)
			f.ball((p+Z*142)*.001,Vector3(r-7,r-7,4)*.001,32,8)
			pin(D,p-Z*15,Z*33,r*.69)
			rim(G,p+Z*142,Z,r-6,1)
		else:
			rim(G,p+Z*8,Z,21)
			pin(D,p-Z*4,Z*8,r)
		for k in 3:rim(M,p+Z*(18+k*5),Z,r*.8,1.7)

func personal(i:int):
	if i==0:
		slab(M,0,64,0,94,128,39)
		for s in [-1,1]:pin(M,X*s*47,Y*128,19.5)
		slab(H,0,64,0,97,98,41)
		pin(G,Y*128,Y*17,18)
		knurl(B,Y*137,18,12)
		label(0,67,21,G,47)
	elif i==1:
		slab(D,0,46,0,138,92,19)
		slab(H,0,46,11,139,91,6)
		for j in 21:
			for y in [5,87]:slab(G,j*6-60,y,14,4,1,1)
		slab(B,49,46,15,44,26,4)
		pin(G,Vector3(39,46,17),Z*3,8)
	elif i==2:
		slab(B,0,57,0,73,114,7)
		slab(M,0,55,4,68,97,2)
		slab(D,0,53,6,62,90,2)
		label(0,24,8,W,46)
		for j in 3:slab(G,j*10-10,66,8,7,24+j*9,2,Basis(Z,-.35))
		rim(S,Y*114,Z,9)
	else:
		var r:=32+(i-3)*8
		pin(G,Y*r-Z*4,Z*8,r)
		pin(B,Y*r+Z*4,Z*2,r-4)
		if i==3:rim(G,Y*70,Z,7,1.7)
		for j in 16:
			var rot:=Basis(Z,j*TAU/16.)
			var p:=rot*Y*r*.63
			slab(G,p.x,p.y+r,7,2,r*.38,1,rot)
		rim(S,Y*r+Z*7,Z,r*.4)
		pin(G,Y*r+Z*6,Z*2,7,-1,8)

func curio(i:int):
	if i==0:
		band(B,0,13,61,54)
		band(G,13,20,34,8)
		for j in 3:rim([G,M,G][j],Y*102,Vector3(j*.6,1.-j,.5).normalized(),68-j*12,3.)
		pin(G,Y*29,Y*146,3)
		coat(T)
		f.ball(Y*.102,Vector3.ONE*.016)
	elif i==1:
		band(D,0,5,46)
		lathe(W,[[45,4],[46,9],[44,19],[33,29],[27,57],[24,102],[36,111],[36,132],[0,132]])
		for y in [20,108]:rim(G,Y*y,Y,39 if y==20 else 34,2.)
		for j in 6:
			var rot:=Basis(Y,j*TAU/6.)
			var p:=rot*Z*28
			slab(W,p.x,139,p.z,18,15,16,rot)
	elif i==2:
		lathe(Color("43726e"),[[0,0],[39,0],[51,9],[69,71],[68,93],[51,125],[26,146],[21,174],[23,206],[31,213]],GLAZE)
		band(D,202,4,21)
		for j in 4:rim(G,Y*(60+j*6),Y,67+j*.87,1.7)
		rim(G,Y*213,Y,31,2)
	else:
		band(B,0,36,51,48)
		band(G,36,7,49)
		band(T,43,102,33)
		band(B,145,29,55,29)
		for j in 8:pin(M,Basis(Y,TAU*j/8.)*Z*44+Y*43,Y*103,3)
		rim(G,Y*177,Z,33,3)

func build(forge:F,id:int):
	f=forge
	if id<C.COFFEE:gear(id-C.ARRAY)
	elif id<C.SOUP:drink(id-C.COFFEE)
	elif id<C.COCOA:tin(id-C.SOUP)
	elif id<C.ROTOR:pack(id-C.COCOA)
	elif id<C.RELAY:wheel(id-C.ROTOR)
	elif id<C.FUSE:board(id-C.RELAY)
	elif id<C.FIBRE:plug(id-C.FUSE)
	elif id<C.LETTER:reel(id-C.FIBRE)
	elif id<C.WATCH:archive(id-C.LETTER)
	elif id<C.RADIO:dial(id-C.WATCH)
	elif id<C.BINOCULARS:receiver(id-C.RADIO)
	elif id<C.FLASK:glass(id-C.BINOCULARS)
	elif id<C.SEXTANT:personal(id-C.FLASK)
	else:curio(id-C.SEXTANT)
