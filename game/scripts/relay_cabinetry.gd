extends RefCounted
## Cabinet sections, in metres. Keep the back of the board just inside
## the case and the front tangent to the foot of the existing handle.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const WOOD:=23
const BRASS:=32

static func _stock(f:F,centre:Vector3,width:float,height:float,turn:Basis,oak:Color,key:float,code:float):
	# Twelve stations along the board. Each side has its own eased arris.
	# A compressed spot interrupts just one edge rather than wavering the
	# full silhouette. The back remains square inside the rebate.
	var w:=width*.5
	var h:=height*.5
	var radius:=.0026+.0017*key
	var centre_hit:=lerpf(-.48,.39,key)*h
	var chip_side:=1. if key<.57 else -1.
	var length:=minf(.019,h*.115)
	var impact:=.0012+.0022*absf(sin(key*15.91))
	var ys:=[-h,-h+.002,-h+.005,-h*.72,centre_hit-1.31*length,centre_hit-.47*length,
		centre_hit,centre_hit+.39*length,centre_hit+length,h*.74,h-.002,h]
	const COUNT:=10
	var first:=f._pos.size()
	var ends:=[]
	f.paint(oak,key,code,0.,WOOD)
	for j in ys.size():
		var y:float=ys[j]
		var end_roll:=.0015 if j==0 or j==ys.size()-1 else 0.
		var hit:=impact*maxf(0.,1.-absf(y-centre_hit)/length)
		var crown:=.00063*(1.-y*y/(h*h))*sin(21.4*key+1.64*y)
		var right:=hit if chip_side>0. else 0.
		var left:=hit-right
		var r:=radius+right
		var l:=radius*.81+left
		var face:=crown-end_roll
		var section:=[Vector2(-w,-.033),Vector2(w,-.033),
			Vector2(w,face-r*1.31),Vector2(w-.00051-right*.6,face-r*.61),
			Vector2(w-r*.56,face-.00054-right*.56),Vector2(w-r*1.32,face),
			Vector2(-w+l*1.32,face),Vector2(-w+l*.56,face-.00043-left*.61),
			Vector2(-w+.00043+left*.6,face-l*.61),Vector2(-w,face-l*1.31)]
		if j==0 or j==ys.size()-1:ends.append(section)
		for i in COUNT:
			var pt:Vector2=section[i]
			var delta:Vector2=section[(i+1)%COUNT]-section[(i+COUNT-1)%COUNT]
			var normal:=Vector3(delta.y,0.,-delta.x).normalized()
			if i==0 or i==1:normal=Vector3(0,0,-1)
			if i==2 or i==9:normal=Vector3(signf(pt.x),0,0)
			if i==5 or i==6:normal=Z
			if end_roll>0. and i>2 and i<9:normal=(normal+Y*signf(y)*.77).normalized()
			f._v(centre+turn*Vector3(pt.x,y,pt.y),turn*normal,Vector2(pt.x,y),Vector2(w,h))
			if j>0:
				var a:=first+(j-1)*COUNT+i
				var b:=first+(j-1)*COUNT+(i+1)%COUNT
				f._idx.append_array(PackedInt32Array([a,b,a+COUNT,a+COUNT,b,b+COUNT]))
	for sign_y in [-1.,1.]:
		var hub:=f._pos.size()
		f._v(centre+turn*Vector3(0,h*sign_y,-.016),turn*Y*sign_y,Vector2.ZERO,Vector2(w,.017))
		for i in COUNT:
			var point:Vector2=ends[0 if sign_y<0. else 1][i]
			f._v(centre+turn*Vector3(point.x,h*sign_y,point.y),turn*Y*sign_y,
				Vector2(point.x,point.y+.0165),Vector2(w,.0165))
			var a:=hub+1+i
			var b:=hub+1+(i+1)%COUNT
			f._idx.append_array(PackedInt32Array([hub,a,b] if sign_y>0. else [hub,b,a]))

# A rolled bevel with four mitred corners surrounds the recessed panel.
static func _bead(f:F,p:Vector3,w:float,h:float,colour:Color):
	var profile:=[Vector2(0.,-.007),Vector2(.003,-.004),Vector2(.006,-.003),
		Vector2(.008,-.005),Vector2(.009,-.009),Vector2(.018,-.014),Vector2(.021,-.018)]
	for j in 4:
		var turn:=Basis(Z,j*PI*.5)
		var size:=Vector2(w,h)*.5 if j%2==0 else Vector2(h,w)*.5
		var start:=f._pos.size()
		for k in profile.size():
			var t:Vector2=profile[k]
			var d:Vector2=profile[mini(k+1,profile.size()-1)]-profile[maxi(k-1,0)]
			var normal:=turn*Vector3(0,d.y,d.x).normalized()
			f.paint(colour.darkened(.24 if k==0 or k==4 else .05),.46,.12,0.,WOOD)
			for s in [-1.,1.]:
				var uv:=Vector2(s*(size.x-t.x),size.y-t.x)
				f._v(p+turn*Vector3(uv.x,uv.y,t.y),normal,uv,size)
			if k:
				var a:=start+(k-1)*2
				f._idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))

static func door(f:F,p:Vector3,span:float,side:float,oak:Color,key:float):
	# +X and -X designate the meeting stile in a pair. Preserve the 104 mm
	# handle offset. The two wide stiles give the screws solid stock to bite.
	var front:=p+Z*.023
	var height:=.728
	var wide:=.139
	var narrow:=.063
	var inner:=span-wide-narrow
	var at:=front-X*(wide-narrow)*.5*side
	var rail:=.076
	var field:=height-rail*2.
	_stock(f,front+X*(span-wide)*.5*side,wide,height,Basis.IDENTITY,oak,key,.82 if side>0. else .94)
	_stock(f,front-X*(span-narrow)*.5*side,narrow,height,Basis.IDENTITY,oak,fposmod(key+.53,1.),.69)
	for s in [-1.,1.]:
		_stock(f,at+Y*s*(height-rail)*.5,rail,inner-.0017,Basis(Z,PI*.5),oak,
			fposmod(key+s*.326,1.),.69)
	f.paint(oak.darkened(.11),fposmod(key+.17,1.),.55,0.,WOOD)
	f.soft_box(at-Z*.028,Vector3(inner+.012,field+.012,.024),.003)
	_bead(f,at,inner,field,oak)
	# Exposed hinge barrels. Alternate knuckles and keep the pin at each
	# end clear of the casing seam rather than copying painted rectangles.
	for s in [-1.,1.]:
		var pin:Vector3=front-X*side*(span*.5-.0036)+Y*(s*.239)-Z*.0015
		f.paint(Color("473325"),.49,.74,0.,BRASS)
		f.rod(pin-Y*.037,pin+Y*.037,.0039,-1.,8)
		for j in 3:
			var q:Vector3=pin+Y*(j-1)*.022
			f.paint(Color("a57b46") if j!=1 else Color("826041"),.43,.78,0.,BRASS)
			f.rod(q-Y*.0106,q+Y*.0106,.0052,-1.,10,false)

# Honed stone chipped on the exposed shoulder. Both contact circles stay
# exactly concentric with the cylinder. The payload carries the same damage
# to the fragment shader, so an exposed aggregate follows the actual cut.
static func stone_lip(f:F,p:Vector3,r:float,h:float,count:int):
	var profile:=[Vector2(-.017,-.057),Vector2(-.006,-.053),Vector2(0.,-.044),
		Vector2(0.,-.014),Vector2(-.004,-.006),Vector2(-.011,-.001),Vector2(-.017,0.)]
	var weights:=[0.,.07,.15,.86,1.,.22,0.]
	var start:=f._pos.size()
	var stride:=count+1
	var shift:=fposmod(p.x*1.87+p.z*.63,TAU)
	var hit:=PackedFloat32Array()
	for i in count:
		var a:=TAU*i/count
		var nick:=0.
		for k in 8:
			var b:=k*2.39996+shift
			var delta:=absf(wrapf(a-b,-PI,PI))
			nick=maxf(nick,(1.-smoothstep(.006,.045+.011*cos(k*11.),delta))*(.68+.3*sin(k*13.17+shift)))
		hit.append(nick)
	var old:=f._p.duplicate()
	for j in profile.size():
		var pair:Vector2=profile[j]
		for i in stride:
			var a:=TAU*i/count
			var wear:float=weights[j]*hit[i%count]
			var radial:=Vector3(cos(a),0,sin(a))
			var machine:float=weights[j]*(.00032*sin(a*24.+shift)+.00017*cos(a*17.))
			var pos:=radial*(r+pair.x+machine-.0048*wear)+Y*(h+pair.y-.0028*wear)
			f._p[1]=roundi(255.*wear)
			f._v(p+pos,radial,Vector2(a*r,pair.y),Vector2(1000.,1000.))
			if j>0 and i>0:
				var k:=start+(j-1)*stride+i-1
				f._idx.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))
	f._p=old
	for j in profile.size():
		for i in stride:
			var q:=start+j*stride
			var along:=f._pos[q+(i+1)%count]-f._pos[q+posmod(i-1,count)]
			var across:=f._pos[start+mini(j+1,profile.size()-1)*stride+i]-f._pos[start+maxi(j-1,0)*stride+i]
			f._nor[q+i]=across.cross(along).normalized()
