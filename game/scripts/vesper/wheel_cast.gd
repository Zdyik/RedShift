extends RefCounted
## Build-time only. A single watertight casting, including the hand grips,
## spoke fillets and dished centre. The signed field uses millimetres.
const F=preload("res://scripts/relay_forge.gd")
const DX:=4.
const SIDE:=129
const LAYERS:=29
const SLICE:=SIDE*SIDE
const ORIGIN:=Vector3(-256.,-256.,-54.1)
const EDGES:=[0,1,2,3,4,5,6,7,0,2,1,3,4,6,5,7,0,4,1,5,2,6,3,7]
const STEP:=[1,SIDE,SLICE]
const CORNER:=[0,1,SIDE,SIDE+1,SLICE,SLICE+1,SLICE+SIDE,SLICE+SIDE+1]
var field:=PackedFloat32Array()
var cells:=PackedInt32Array()

func _union(a:float,b:float,fillet:float)->float:
	var h:=maxf(fillet-absf(a-b),0.)/fillet
	return minf(a,b)-fillet*.25*h*h

func _cast(x:float,y:float,z:float)->float:
	var radius:=sqrt(x*x+y*y)
	var a:=atan2(y,x)
	var thumb:=cos(a*15.+.24*sin(a*3.)+.14*cos(a*8.))
	var r:=211.+thumb*4.45+1.1*sin(7.*a)
	var rim:=Vector2((radius-r)*.94,z-6.-1.2*sin(4.*a)).length()-23.6-1.72*thumb
	var hub:=Vector2(maxf(radius-65.,0.),maxf(absf(z+2.)-27.,0.)).length()-10.
	# The spoke plan curves into the hub and widens again before the rim.
	var t:=clampf((radius-65.)/144.,0.,1.)
	var offset:=absf(fposmod(a+.38+.164*t+.038*sin(PI*t)+PI/5.,TAU/5.)-PI/5.)
	var width:=20.4+9.7*pow(absf(t*2.-1.),3.)
	var spoke:=Vector3(maxf(0.,maxf(49.-radius,radius-212.)),radius*sin(offset)*20./width,
			(z-7.*t+7.*sin(PI*t))*1.17).length()-20.
	var casting:=_union(_union(rim,spoke,25.),hub,19.)
	var cup:=Vector2(maxf(radius-49.,0.),maxf(26.-z,0.)).length()-10.
	var iron:=-_union(-casting,cup,5.)
	return iron+.33*sin(.068*x+.09*z)*sin(.084*y-.063*z)+.13*cos(.116*x+.14*y+.11*z)

func _normal(p:Vector3)->Vector3:
	return Vector3(_cast(p.x+.5,p.y,p.z)-_cast(p.x-.5,p.y,p.z),
		_cast(p.x,p.y+.5,p.z)-_cast(p.x,p.y-.5,p.z),
		_cast(p.x,p.y,p.z+.5)-_cast(p.x,p.y,p.z-.5)).normalized()

# Surface nets. Each edge crossing is shared by the four adjacent cell
# vertices. Derive normals from the smooth field, not the grid triangles.
func emit(f:F,hub:Vector3):
	field.resize(SLICE*LAYERS)
	cells.resize(field.size())
	cells.fill(-1)
	for k in LAYERS:
		for j in SIDE:
			for i in SIDE:
				var p:=ORIGIN+Vector3(i,j,k)*DX
				field[k*SLICE+j*SIDE+i]=_cast(p.x,p.y,p.z) if p.x*p.x+p.y*p.y<61504. else 20.
	f.paint(Color("bc2617"),.39,.15,0.,8)
	for k in LAYERS-1:
		for j in SIDE-1:
			for i in SIDE-1:
				var id:=k*SLICE+j*SIDE+i
				var inside:=field[id]<0.
				var crossed:=false
				for n in range(1,8):
					if (field[id+CORNER[n]]<0.)!=inside:
						crossed=true
						break
				if not crossed:continue
				var sum:=Vector3.ZERO
				var count:=0
				for e in 12:
					var n:int=EDGES[e*2]
					var a:=field[id+CORNER[n]]
					var b:=field[id+CORNER[EDGES[e*2+1]]]
					if (a<0.)==(b<0.):continue
					var q:=Vector3(n&1,(n>>1)&1,n>>2)
					q[e/4]+=a/(a-b)
					sum+=q
					count+=1
				var p:=ORIGIN+(Vector3(i,j,k)+(sum/count).lerp(Vector3.ONE*.5,.09))*DX
				cells[id]=f._pos.size()
				f._v(hub+p*.001,_normal(p),Vector2(p.x,p.y)*.001,Vector2.ONE)
				for d in 3:
					if (field[id+STEP[d]]<0.)==inside:continue
					var b:int=STEP[(d+1)%3]
					var c:int=STEP[(d+2)%3]
					var v:=cells[id]
					var w:=cells[id-b]
					var q:=cells[id-b-c]
					var u:=cells[id-c]
					assert(mini(w,mini(q,u))>=0)
					f._idx.append_array(PackedInt32Array([v,q,w,v,u,q] if inside else [v,w,q,v,q,u]))
