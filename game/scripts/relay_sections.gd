extends RefCounted
## Formed trim for near architecture and furniture. All distances are in
## metres. The long dimension follows local X, positive Z faces the street.
const Forge=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

# Stock section in (height, projection), starting at the back of the bed.
# A raised nose, a real drip groove below it and the recessed underside
# give different silhouettes from above and below the window.
const COPING:=[Vector2(.5,-.5),Vector2(.5,.11),Vector2(.392,.409),
	Vector2(.34,.472),Vector2(.223,.5),Vector2(.063,.5),Vector2(-.027,.467),
	Vector2(-.061,.35),Vector2(.032,.322),Vector2(.032,.281),Vector2(-.097,.253),
	Vector2(-.174,.17),Vector2(-.319,.129),Vector2(-.403,.10),
	Vector2(-.5,-.006),Vector2(-.5,-.5)]
const NOSING:=[Vector2(.5,-.5),Vector2(.5,.24),Vector2(.452,.36),
	Vector2(.355,.45),Vector2(.231,.493),Vector2(.083,.5),Vector2(-.076,.468),
	Vector2(-.177,.40),Vector2(-.234,.256),Vector2(-.317,.222),
	Vector2(-.412,.222),Vector2(-.50,.147),Vector2(-.50,-.5)]
const FOLDED:=[Vector2(.5,-.5),Vector2(.5,.21),Vector2(.4,.42),
	Vector2(.306,.5),Vector2(.152,.5),Vector2(.093,.29),Vector2(-.238,.29),
	Vector2(-.288,.43),Vector2(-.407,.43),Vector2(-.5,.33),Vector2(-.5,-.5)]

static func length_of_stock(f:Forge,centre:Vector3,size:Vector3,section:Array,turn:=Basis.IDENTITY,loss:=.0) -> void:
	if f.is_cached():return
	var half:=size.x*.5
	var inset:=minf(.013,minf(size.z,size.y)*.123)
	var path:=PackedVector2Array()
	for q:Vector2 in section:path.append(q*Vector2(size.y,size.z))
	var cap:=Geometry2D.triangulate_polygon(path)
	var count:=path.size()
	var phase:=sin(centre.dot(Vector3(9.19,2.79,6.07))+size.x*13.71)
	var hit:=phase*half*.61
	var bite:=minf(.074+.018*phase,half*.131)
	var stops:=[-half,-half+inset,half-inset,half]
	if loss>0.:
		stops=[-half,-half+inset,hit-bite,hit-.23*bite,hit+.12*bite,hit+bite,half-inset,half]
	var first:=f._pos.size()
	var layers:=stops.size()
	var normals:=PackedVector2Array()
	for i in count:
		var v:=path[(i+1)%count]-path[i]
		normals.append(Vector2(v.y,-v.x).normalized())
	for j in layers:
		var end:=j==0 or j==layers-1
		var x:float=stops[j]
		var depth:=loss*(1. if j==3 else (.74 if j==4 else .0))*(.72+.25*phase)
		for i in count:
			var a:=path[i]
			var chipped:=smoothstep(.04,.42,section[i].x)*smoothstep(.21,.46,section[i].y)
			var pt:=a-Vector2(.56,1.)*chipped*depth
			if end:pt*=Vector2(1.-inset/size.y,1.-inset/size.z)
			var origin:=centre+turn*Vector3(x,pt.x,pt.y)
			var tangent:float=signf(x)*.68 if end else depth*chipped*(4. if j==3 else -7.)
			for side in 2:
				# Split at re-entrant grooves. Share normals over convex rolls.
				var n:=normals[i-1+side]
				if normals[i-1].dot(normals[i])>.64:n=(normals[i-1]+normals[i]).normalized()
				var normal:=Vector3(tangent,n.x,n.y).normalized()
				var top:=absf(normals[i-1+side].x)>absf(normals[i-1+side].y)
				f._v(origin,turn*normal,Vector2(x,a.y if top else a.x),Vector2(half,(size.z if top else size.y)*.5))
	for j in layers-1:
		for i in count:
			var a:=first+(j*count+i)*2+1
			var b:=first+(j*count+(i+1)%count)*2
			var step:=count*2
			f._idx.append_array([a,a+step,b,b,a+step,b+step])
	for side in 2:
		var anchor:=f._pos.size()
		var row:=first+side*(layers-1)*count*2
		for i in count:
			f._v(centre,turn.x*(1. if side else -1.),path[i],Vector2(size.y,size.z)*.5)
			f._pos[-1]=f._pos[row+i*2]
		for j in range(0,cap.size(),3):
			f._idx.append_array([anchor+cap[j],anchor+cap[j+1+side],anchor+cap[j+2-side]])

# A pierced pressing with rolled shoulders. Each ring specifies inset and
# height above the mounting plate. The flat centre stays completely open.
static func surround(f:Forge,centre:Vector3,width:float,height:float,corner:float,
		rings:Array,turn:=Basis.IDENTITY) -> void:
	if f.is_cached():return
	var first:=f._pos.size()
	var arc:=4
	var stride:=arc*4
	var half:=Vector2(width,height)*.5
	for j in rings.size():
		var row:Vector2=rings[j]
		var change:Vector2=rings[mini(j+1,rings.size()-1)]-rings[maxi(j-1,0)]
		for i in stride:
			var quadrant:=i>>2
			var s:=Vector2(1. if quadrant in [0,3] else -1.,1. if quadrant<2 else -1.)
			var angle:float=(quadrant+float(i%arc)/(arc-1))*PI*.5
			var radial:=Vector2.from_angle(angle)
			var xy:=s*(half-Vector2.ONE*corner)+radial*(corner-row.x)
			var n:=Vector3(radial.x*change.y,radial.y*change.y,change.x).normalized()
			f._v(centre+turn*Vector3(xy.x,xy.y,row.y),turn*n,xy,half)
			if j==0:continue
			var a:=first+(j-1)*stride+i
			var b:=first+(j-1)*stride+(i+1)%stride
			f._idx.append_array([a,a+stride,b,b,a+stride,b+stride])
