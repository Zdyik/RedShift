extends RefCounted
## Most plots are freestanding. Keep cross-cutting alleys open even when
## a rare coach house is built over one entrance outside the old square.
const Arch:=preload("coach_arch.gd")
const Batch:=preload("batch.gd")
const Gas:=preload("gas_pool.gd")
const Tall:=preload("tall_roofs.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const LEAD:=Color("464747")
const STONE:=Color("756a5a")

class Plot:
	var at:Vector3
	var w:float
	var d:float
	var h:float
	var east:float
	var south:float
	var seed:int
	var accent:int
	var wide:bool
	var rank:int
	var address:=-1.
	var tint:Color
	var pitch:int
	var recess:=Vector3.ZERO
	# Covered inner wall (unsigned), and the street sides sharing trim.
	var party:=Vector3.ZERO
	var mask:=0
	var linked:=Vector3.ZERO
	var roof_centre:Vector3
	var roof_span:Vector3
	var form:int
	var rise:float
	var top:float

	func half(axis:Vector3)->float:
		return .5*(absf(axis.x)*w+absf(axis.z)*d)

	func set_span(axis:Vector3,lo:float,hi:float)->void:
		at+=axis*((lo+hi)*.5-at.dot(axis))
		if axis.x:w=hi-lo
		else:d=hi-lo

var plots:Array[Plot]=[null,null,null,null]
var lamps:=Vector4.ZERO

# Locate street lamps just past the returns. Even on an uncovered lane the
# central line has to remain clear of posts from the kerb into the court.
func build(street,b:Batch,city:int,cell:Vector2i,key:int,style:int,lod:int)->void:
	var dye:Color=street.FACADES[style][(key>>10)%4]
	var address:=float((key>>14)%939+30)/1000.
	var coach:=(key>>16)%64
	var entrance:=(key>>9)%4 if cell.length()>2.5 and coach<7 else -1
	for plot in plots:
		if not plot or plot.wide:continue
		# Local brick and limewash, independent window stock and roof plans.
		plot.tint=plot.tint.lerp(dye,.29)
		var kind:=(plot.seed>>10)%10
		var front:=X*plot.east if kind%2 else Z*plot.south
		if abs(cell.x)==1 and cell.y in [1,2] and cell.x*plot.east<0.:
			front=X*plot.east if plot.south<0. else Z*plot.south
			kind=1 if plot.south<0. else 4
		if kind<6 and entrance<0:
			plot.recess=front*(1.48+.216*((plot.seed>>16)%4))
	for i in 4:
		var row:=i<2
		var a:=plots[i*2 if row else i-2]
		var c:=plots[i*2+1 if row else i]
		if not a or not c or a.wide or c.wide: continue
		var seed:=hash(Vector2i(key,i+374))
		var f:=(Z if row else X)*(-1. if i%2==0 else 1.)
		var axis:=X if row else Z
		var full:=coach==0 and a.accent!=6 and c.accent!=6
		# Paired lots have one eave-to-eave roof. Retain the larger
		# setback, so a change of roof cannot encroach on the pavement.
		var line:=minf(a.at.dot(f)+a.half(f),c.at.dot(f)+c.half(f))
		var start:=maxf(a.at.dot(f)-a.half(f),c.at.dot(f)-c.half(f))
		var left:=a.at.dot(axis)+a.half(axis)
		var right:=c.at.dot(axis)-c.half(axis)
		var width:=right-left
		# Move posts to the jambs, avoiding the fence along the negative
		# Z return, the delivery dray on +X and the opening itself.
		lamps[i]=minf(left-.94,-2.1) if row else right+1.16
		if i!=entrance or width>7. or width<3.48 or minf(a.h,c.h)<12.:continue
		if full:
			a.mask=2 if row else 1
			c.mask=8 if row else 4
			var h:=a.h if a.rank>=c.rank else c.h
			if a.rank==c.rank and seed&1:h=c.h
			for plot:Plot in [a,c]:
				plot.set_span(f,start,line)
				plot.h=h
				plot.party=axis
		for plot:Plot in [a,c]:
			plot.linked+=f.abs()
			if plot.address>=0.:continue
			plot.tint=plot.tint.lerp(dye,.53)
			plot.address=address
			if full: plot.pitch=a.pitch
		var centreline:=axis*((left+right)*.5)
		var depth:=line-start if full else 5.74+(seed>>6)%6*.512
		var entry:=centreline+f*(line-(0. if full else .27))
		var h:=minf(a.h,c.h)
		if not full and h>=20.: h-=4.*((seed>>11)%2)
		_passage(street,b,entry,f,width,depth,h,a,c,style,seed,lod,full)
		if not full:continue
		var low:=a.at.dot(axis)-a.half(axis)
		var high:=c.at.dot(axis)+c.half(axis)
		var p:=axis*((low+high)*.5)+f*((start+line)*.5)+Y*h
		var size:=axis*(high-low)+f.abs()*depth
		var form:=8 if (seed>>7)%3 else 9
		var rank:=maxi(a.rank,c.rank)
		var rise:=Tall.pitch(size.x,size.z,form,style,seed,rank,5.8)
		# The original high street was extended over the carriageway.
		# Only the upper saddle steps down. Keep the lower slope unbroken.
		var cut:=axis.dot(centreline-p)
		var drop:=.807+.257*((seed>>15)%4)
		var top:float=street._roof(b,p,size.x,size.z,a.south,rise,form,street.ROOF[city],seed,lod,rank,Vector2(cut,drop))
		for plot:Plot in [a,c]:
			plot.roof_centre=p
			plot.roof_span=size
			plot.form=form
			plot.rise=rise
			plot.top=top-drop if plot==c else top

# The arch and first blind floor meet at 5.8 m. Put the next window
# sill on the existing 8 m datum on both sides of the opening.
func _passage(street,b:Batch,p:Vector3,f:Vector3,w:float,d:float,h:float,
		a:Plot,c:Plot,style:int,seed:int,lod:int,full:bool)->void:
	var frame:=Basis(Y.cross(f),Y,f)
	var span:=frame.x.abs()*w+f.abs()*d
	var core:=p-f*d*.5
	var tint:=a.tint.lerp(c.tint,.5)
	var cap:=core+Y*h
	Arch.build(b,p,frame,w,d,lod)
	var tag:=(style*16+a.pitch)/256.
	b.elevation(core+Y*(h+4.)*.5,span+Y*(h-4.),Color(tint,tag),a.address,Batch.VAULT|(5 if f.x else 10))
	b.solid(core+Y*(h+5.2)*.5,span+Y*(h-5.2))
	if not full:
		var high:=minf(6.45,w*.74)
		b.part("box",cap+Y*(high*.5),Vector3(w+.12,high,d+.28),Color(street.ROOF[style],11./16.),"facade",frame)
		b.part("box",cap+Y*high,Vector3(.24,.166,d+.43),LEAD,"iron",frame)
		Tall.gable_end(b,p+Y*h+f*.166,f,w+.12,high,seed%3==0,lod)
		if lod<2:Tall.pinnacle(b,p+Y*(h+high)+f*.16,.86,lod)
	for s:float in [-1.,1.]:
		var outward:=f*s
		var face:=core+outward*d*.5
		var lip:=face+Y*h
		# Stepped drip edge, continuous bed and a separate rolled gutter.
		b.part("box",lip+outward*.167,Vector3(w+.084,.385,.34),street.STONE,"stone",frame)
		b.part("box",lip+Y*.18+outward*.197,Vector3(w+.17,.11,.41),LEAD,"iron",frame)
		b.part("box",face+Y*6.9,Vector3(w+.028,2.204,.197),STONE,"stone",frame)
		b.part("box",face+Y*8.127+outward*.14,Vector3(w+.12,.182,.438),STONE,"stone",frame)
		if full:
			var count:=2 if w>5.89 else 1
			for j in count:
				var seat:=lip+frame.x*((j-(count-1)*.5)*3.14)
				Tall.lucarne(b,seat,Basis(Y.cross(outward),Y,outward),seed,lod,.93,8 if (seed>>7)%3 else 9)
		if lod>=2:continue
		b.part("box",lip-Y*.32+outward*.296,Vector3(w+.038,.182,.433),STONE,"stone",frame)
		for y in range(16,int(h),8):
			b.part("box",face+Y*(y+.133)+outward*.128,Vector3(w+.117,.131,.41),STONE,"stone",frame)
		b.part("box",face+Y*5.9+outward*.149,Vector3(w+.099,.18,.413),street.STONE,"stone",frame)
		if lod>0: continue
		var gutter:=lip+Y*.063+outward*.41
		b.rod(gutter-frame.x*w*.5,gutter+frame.x*w*.5,.106,LEAD,"iron")
		b.part("box",face+Y*8.227+outward*.137,Vector3(w+.11,.07,.493),LEAD,"iron",frame)
		Arch.frieze(b,face+Y*6.956+outward*.104,outward,w,seed,s<0.)
	if lod>0:return
	var lights:=3 if d>18. else 1
	for j in lights:
		var hook:=p-f*d*((j+.5)/lights)+Y*5.22
		var lamp:=hook-Y*.89
		b.rod(hook,lamp,.027,LEAD,"iron")
		street._lantern(b,lamp,.74)
		Gas.sconce(b,lamp,seed+j*971)
