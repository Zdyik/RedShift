extends "res://scripts/relay_forge.gd"
## Offline dressing patterns. Coordinates remain in the same unit spindle
## as the belfry, while the exposure, slate laps and leadwork use metres.
const Y:=Vector3.UP
const EXPOSURE:=.236
const SIZES:=[Vector2(5.6,6.),Vector2(5.6,9.),Vector2(5.6,16.),
	Vector2(15.,11.),Vector2(10.4,14.7),Vector2(8.9,20.)]
const SHAPE:=[
	Vector2(.516,0),Vector2(.528,.008),Vector2(.527,.019),
	Vector2(.49,.036),Vector2(.453,.064),Vector2(.419,.1),Vector2(.372,.18),
	Vector2(.277,.371),Vector2(.271,.385),Vector2(.284,.387),Vector2(.283,.403),
	Vector2(.265,.411),Vector2(.239,.442),Vector2(.186,.52),Vector2(.134,.62),
	Vector2(.076,.774),Vector2(.046,.88),Vector2(.041,.892)]
var dia:float
var height:float
var tiles:=0

func radius(y:float)->float:
	for i in range(1,SHAPE.size()):
		var b:Vector2=SHAPE[i]
		if y<=b.y:
			var a:Vector2=SHAPE[i-1]
			return lerpf(a.x,b.x,(y-a.y)/(b.y-a.y))
	return SHAPE[-1].x

func _facet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,outward:Vector3,shade:float)->void:
	var n:=(c-a).cross(d-b).normalized()
	if n.dot(outward)<0.:n=-n
	var k:=_pos.size()
	paint(Color(shade,shade,shade))
	_v(a,n,Vector2.ZERO,Vector2.ONE)
	_v(b,n,Vector2.RIGHT,Vector2.ONE)
	_v(c,n,Vector2.ONE,Vector2.ONE)
	_v(d,n,Vector2.DOWN,Vector2.ONE)
	if (c-a).cross(b-a).dot(n)>0.:
		_idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	else:
		_idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

func _radial(a:float)->Vector3:
	return Vector3(sin(a),0,cos(a))

func _tile(row:int,index:int,count:int,start:float,end:float)->void:
	# Lapped and offset courses match tower_slate.gdshader. Jitter affects
	# individual sawn feet and gaps, never the continuous support beneath.
	var seed_value:=row*127+index*41
	var wiggle:=sin(seed_value*2.311)
	var split:=sin(seed_value*4.647)
	var dressed:=row%7>=4
	var rise:=clampf((.019+.004*wiggle)*maxf(1.,dia/height),.014,.036)
	var shade:=.92+.072*split
	var span:=TAU/count
	var at:=(index-.5*(row%2))*span-PI
	var subdivisions:=4 if dressed else 2
	if count<=16:subdivisions+=2
	var previous:PackedVector3Array
	for j in subdivisions+1:
		var t:=j/float(subdivisions)
		var x:=lerpf(.011+.004*split,.989-.004*wiggle,t)
		var a:=at+span*x
		var n:=_radial(a)
		var bevel:=.003 if j in [0,subdivisions] else 0.
		var lap:=.046+(.87*(x-.5)*(x-.5) if dressed else .0)
		var foot:=(row+lap)*EXPOSURE+.004*wiggle+.003*split*(2.*x-1.)
		var y0:=clampf(foot/height,start,end-.010/height)
		var y1:=minf((row+1.35)*EXPOSURE/height,end)
		if y1-y0<.008/height:return
		var ym:=lerpf(y0,y1,.425)
		var r:=radius(y0)
		var p:=PackedVector3Array([
			n*(r-.008/dia)+Y*y0,
			n*(r+(rise-.003)/dia)+Y*y0,
			n*(radius(y0+.003/height)+(rise-bevel)/dia)+Y*(y0+.003/height),
			n*(radius(ym)+(rise*.59-bevel)/dia)+Y*ym,
			n*(radius(y1)+.001/dia)+Y*y1])
		if j>0:
			var normal:=_radial(a-span*.49/subdivisions)
			_facet(previous[0],p[0],p[1],previous[1],-Y,shade*.46)
			_facet(previous[1],p[1],p[2],previous[2],normal-Y*.35,shade)
			_facet(previous[2],p[2],p[3],previous[3],normal,shade)
			_facet(previous[3],p[3],p[4],previous[4],normal,shade)
		if j==0 or j==subdivisions:
			var tangent:=Y.cross(n)*(1. if j!=0 else -1.)
			var inner:=n*(radius(ym)-.008/dia)+Y*ym
			_facet(p[0],p[1],p[3],inner,tangent,.54)
			_facet(inner,p[3],p[4],n*(radius(y1)-.008/dia)+Y*y1,tangent,.54)
		previous=p
	tiles+=1

func _seam(angle:float,start:float,end:float)->void:
	var n:=_radial(angle)
	var t:=Y.cross(n)
	var steps:=ceili(height*(end-start)/.115)
	var previous:PackedVector3Array
	for i in steps+1:
		var y:=lerpf(start,end,i/float(steps))
		var p:=Y*y+n*(radius(y)+.016/dia)
		var path:=PackedVector3Array()
		for j in 7:
			var a:=lerpf(-2.05,2.05,j/6.)
			path.append(p+(t*sin(a)*.031+n*cos(a)*.046)/dia)
			if i>0 and j>0:
				_facet(previous[j-1],previous[j],path[j],path[j-1],n*cos(a-.34)+t*sin(a-.34),.93)
		previous=path

func pattern(size:Vector2)->ArrayMesh:
	dia=size.x
	height=size.y
	var rows:=height/EXPOSURE
	for band:Vector2 in [Vector2(.023,.384),Vector2(.412,.886)]:
		for row in range(floori(band.x*rows),ceili(band.y*rows)):
			if (row+1.35)/rows<band.x+.035/height or (row+.22)/rows>band.y:continue
			var count:=8*maxi(1,floori((1.-row/rows)*dia*1.035))
			for i in count:
				_tile(row,i,count,band.x,band.y)
		for i in 8:
			_seam((i+.5)*TAU/8.,band.x,band.y)
	var result:=mesh()
	result.set_meta("slates",tiles)
	return result
