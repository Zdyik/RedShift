extends SceneTree
## Bake three different sky sanctuaries in metres around their landing stones.
## Both the render mesh and the flight hull use the same karst rings.
const Rock=preload("res://worlds/jing/outcrop_mesh.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const TAU_STONE:=Color("756e63")
const MOSS:=Color("5d654e")
const BRASS:=Color("c79957")
const WATER:=Color("387a78")
var rng:=RandomNumberGenerator.new()
var noise:=FastNoiseLite.new()
var rock:Rock
var f:Forge
var pins:=PackedVector4Array()
var lamps:=PackedVector3Array()
var trees:=[]
var shrines:=[]
var contacts:=PackedVector3Array()
var mode:=0
var samples:=PackedVector3Array()
var growth:=PackedVector3Array()

func _initialize()->void:
	var failed:=false
	for i in 3:
		if not OS.get_cmdline_user_args().is_empty() and str(i) not in OS.get_cmdline_user_args():continue
		mode=i
		rock=Rock.new()
		f=Forge.new()
		pins.clear()
		trees=[]
		shrines=[]
		lamps.clear()
		samples.clear()
		growth.clear()
		contacts.clear()
		rng.seed=446032+i*193
		noise.seed=1066+228*i
		noise.frequency=.128
		noise.fractal_octaves=4
		_isle()
		match i:
			0:_orchard()
			1:_travertine()
			2:_moon_gate()
		_exposure()
		rock.break_faces()
		for j in rock.middle:contacts.append(rock.vertices[j])
		# Separate fine chiselling and little rocks from the approach hull.
		var out:=rock.mesh(null)
		var craft:=ArrayMesh.new()
		craft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},Forge.FORM)
		out.set_meta("carving",craft)
		out.set_meta("collision",contacts)
		out.set_meta("grove",trees)
		out.set_meta("shrines",shrines)
		out.set_meta("lights",lamps)
		out.set_meta("ferns",growth)
		out.set_meta("seeds",pins)
		out.set_meta("checks",samples)
		print("VALE ",i," rock ",rock.indices.size()/3," hand ",f._idx.size()/3," hull ",contacts.size()/3," trees ",trees.size())
		if ResourceSaver.save(out,"res://worlds/jing/materials/vale%d.res"%i,ResourceSaver.FLAG_COMPRESS)!=OK:failed=true
	quit(int(failed))

func _rand(a:float,b:float)->float:
	return rng.randf_range(a,b)

func _ray(a:float)->Vector3:
	return Vector3(sin(a),0,cos(a))

# An irregularly bedded rock with an embedded base and a chipped crown.
func _crag(c:Vector3,w:Vector3,count:=9,divs:=2,drift:=Vector3.ZERO)->void:
	var rows:Array[PackedVector3Array]=[]
	var phase:=_rand(0.,TAU)
	var rough:=PackedFloat32Array()
	for j in count:rough.append(_rand(.74,1.21))
	for uv:Vector2 in [Vector2(.086,-1.),Vector2(.62,-.76),Vector2(.83,-.47),Vector2(1.,.05),
			Vector2(.96,.18),Vector2(.84,.58),Vector2(.75,.84),Vector2(.41,.96),Vector2(.021,1.)]:
		var row:=PackedVector3Array()
		for j in count:
			var u:=_ray(phase+TAU*j/count)
			var y:=uv.y+.083*uv.x*sin(phase+j*1.61+uv.y*1.95)
			row.append(c+drift*y+w*(u*uv.x*rough[j]*_rand(.89,1.11)+Y*y))
		rows.append(row)
	rock.loft(rows,divs,maxf(.57,w.y*.12),true)

func _tree(p:Vector3,kind:String,s:float)->void:
	trees.append([kind,Transform3D(Basis(Y,_rand(.0,TAU)).scaled_local(Vector3.ONE*s),p-Y*.19)])

func _patch(p:Vector3,n:int,r:float)->void:
	for j in n:
		var q:=p+_ray(_rand(0,TAU))*_rand(.08,r)
		growth.append(q-Y*.05)

func _isle()->void:
	var rows:Array[PackedVector3Array]=[]
	var n:=48
	var span:Vector3=[Vector3(48,1,34),Vector3(35,1,34),Vector3(39,1,33)][mode]
	var pattern:=PackedFloat32Array()
	for j in n:
		var a:=TAU*j/n
		pattern.append(1.+.067*sin(a*5.7)+.05*cos(a*9.)+_rand(-.057,.057))
	for uv:Vector2 in [Vector2(.02,-49),Vector2(.26,-42),Vector2(.51,-32),Vector2(.77,-24),
			Vector2(.79,-19),Vector2(.92,-12),Vector2(.89,-10),Vector2(1.,-5.),Vector2(.96,-1.87),
			Vector2(.937,-.37),Vector2(.876,0),Vector2(.734,0),Vector2(.53,0),Vector2(.235,0),Vector2(.002,0)]:
		var row:=PackedVector3Array()
		for j in n:
			var a:=TAU*j/n
			var land:=uv.y==0.
			var p:=_ray(a)*span*uv.x*pattern[j]
			var v:=noise.get_noise_3d(p.x*.46,uv.y*.66,p.z*.56)
			p*=1.+v*.184*minf(1.,absf(uv.y*.37))
			p+=Vector3(-.17,0,.088)*uv.y
			p.y=uv.y+v*minf(absf(uv.y)*.68,8.)+sin(3.*a+.5)*minf(1.7,-uv.y*.34)
			if land:p.y=0.
			row.append(p)
		rows.append(row)
	var start:=rock.vertices.size()
	rock.loft(rows,4,1.4,true)
	for j in range(start,rock.vertices.size()):
		if rock.vertices[j].y>-.71:
			rock.vertices[j].y=minf(.0,rock.vertices[j].y)
			if rock.vertices[j].y>-.31:rock.vertices[j].y=0.
			rock.mask[j].x=0.
	# Close top and keel on all levels; prevent a hairline hole at the centre.
	for ring:int in [start,rock.vertices.size()-n*4]:
		for k:int in [1,2,4]:
			var dst:PackedInt32Array=rock.indices if k==1 else (rock.middle if k==2 else rock.far)
			for j in range(k,n*4-k,k):
				if ring==start:dst.append_array(PackedInt32Array([ring,ring+j,ring+j+k]))
				else:dst.append_array(PackedInt32Array([ring,ring+j+k,ring+j]))
	for j in 43:
		var a:=TAU*j/43.
		var p:=_ray(a)*span*_rand(.78,.98)
		var w:=_rand(2.,6.8)
		var h:=_rand(6.,19.)
		var y:=_rand(-18.,-4.)
		_crag(p+Y*(y-h*.72),Vector3(w,h,w*.88),10,2,_ray(a)*_rand(1.,6.))
		if j%4==0:
			var shard:=_ray(a)*(span+Vector3(8,0,7))*_rand(1.,1.32)+Y*_rand(-28.,-4.)
			_crag(shard,Vector3(w*.67,h*.48,w*.73),8,2,Vector3(1.,0,.82))
			if j%8==0:_tree(shard+Vector3(.92,h*.455,.75),"pine",.73)
	# Groups, not a rim hedge. Open front and back as landing corridors.
	for j in 34:
		var p:=_ray(TAU*j/34.)*span*_rand(.699,.827)
		if absf(p.x)<14. or (mode==1 and absf(p.x)<20.):continue
		if mode==2 and p.x>15. and p.z<1.:continue
		var r:=_rand(1.8,5.42)
		_crag(p-Y*r*.38,Vector3(r,r*1.13,r*.84))
		if j%3!=2:_tree(p+Y*(r*.67),"pine",_rand(.61,1.38))
		_patch(p*.86,19,3.)
	for j in 84:
		var p:=_ray(_rand(0,TAU))*span*_rand(.573,.825)
		if absf(p.x)<13. or (mode==1 and absf(p.x)<19.):continue
		var r:=_rand(.21,1.52)
		_crag(p-Y*.08,Vector3(r,r*.54,r*.73),7,1)
		_patch(p,7,r*1.28)

func _orchard()->void:
	# Sweep the rock section along a continuous arch. Each successive ring
	# is normal to the tangent; there is no wall hidden behind the aperture.
	var rows:Array[PackedVector3Array]=[]
	for j in 49:
		var t:=float(j)/48.
		var a:=-.16+t*(PI+.32)
		var c:=Vector3(33.1*cos(a)-4.*sin(a),2.+42.*sin(a),-3.1+2.3*sin(a*2.7))
		var radial:=Vector3(cos(a),sin(a),0.)
		var row:=PackedVector3Array()
		for k in 26:
			var phi:=TAU*k/26.
			var reach:=1.+.163*sin(a*5.+phi)+.082*cos(a*11.-2.*phi)+_rand(-.067,.067)
			var v:=radial*((12.2+2.65*cos(4.*a)+2.3*sin(2.*a))*sin(phi))+Z*(14.7*cos(phi))
			row.append(c+v*reach)
		rows.append(row)
	rock.loft(rows,4,.83,true)
	for j in 45:
		var a:=_rand(.035,3.1)
		var p:=Vector3(33.*cos(a)-4.*sin(a),2.+42.*sin(a),-3.+2.3*sin(a*2.7))
		p+=Z*_rand(-1.,1.)*13.
		var w:=_rand(3.5,9.1)
		_crag(p,Vector3(w,_rand(6.,13.),w*.76),10,2,Vector3(1.,0.,-.36))
	for j in 19:
		var a:=_rand(.46,2.64)
		var p:=Vector3(41.6*cos(a)-3.3*sin(a),2.+52.*sin(a),_rand(-11.,1.))
		_crag(p,Vector3(5.1,5.,4.8))
		_tree(p+Y*4.7,"pine",_rand(.71,1.34))
	for j in 93:
		var a:=_rand(.64,2.55)
		var p:=Vector3(23.*cos(a)-4.*sin(a),2.+32.*sin(a),_rand(-13.,7.))
		var h:=_rand(3.,10.)
		_crag(p,Vector3(_rand(.46,1.49),h,_rand(.49,1.7)),7,1,Vector3(.27,0,.47))
		pins.append(Vector4(p.x,p.y-h*.62,p.z,_rand(1.6,8.)))
	shrines.append(["pavilion",Vector3(1,0,-5),1.23])
	for j in 24:
		var s:float=-1. if j%2 else 1.
		var p:=Vector3(s*_rand(9.1,17.9),0.,_rand(-14.,20.1))
		_tree(p,"blossom",_rand(.86,1.92))
		_patch(p,28,3.)
		_crag(p+Z*1.9,Vector3(1.,.58,.91),8,1)
	for j in 14:
		_stone(Vector3(sin(.29*j)*2.,.038,19.-j*1.44),Vector3(_rand(2.5,3.4),.133,1.38),_rand(-.17,.17))
	for s:float in [-1.,1.]:
		for j in 4:
			var p:=Vector3(s*5.8,0,16.-j*5.5)
			_lantern(p)

func _stone(p:Vector3,d:Vector3,a:float)->void:
	f.paint(TAU_STONE,.71,0.,0.,0)
	f.bevel(p,d,Basis(Y,a),.042)

func _lantern(p:Vector3)->void:
	f.paint(TAU_STONE,.8)
	f.turned(p,[Vector2(.508,-.12),Vector2(.49,.25),Vector2(.39,.32),
		Vector2(.26,.39),Vector2(.174,1.09),Vector2(.462,1.19),Vector2(.486,1.32)],8)
	f.paint(BRASS,.4,.65,0.,1)
	f.ring(p+Y*1.34,Y,.341,.05,16,6)
	for i in 6:
		var a:=_ray(i*TAU/6.)*.33
		f.rod(p+a+Y*1.29,p+a+Y*1.87,.033,.043,6)
	f.turned(p,[Vector2(.61,1.82),Vector2(.51,1.91),Vector2(.12,2.12),Vector2(.037,2.32)],12)
	f.paint(Color("ffcc77"),.4,0.,0.,6)
	f.rod(p+Y*1.27,p+Y*1.84,.245,.226,12)
	lamps.append(p+Y*1.57)
	_box(p+Y*.97,Vector3(.67,2.,.67))

func _box(p:Vector3,d:Vector3)->void:
	for face in Forge.FACES:
		var c:Vector3=p+face[0]*d*.5
		var a:Vector3=face[1]*d*.5
		var b:Vector3=face[2]*d*.5
		contacts.append_array(PackedVector3Array([c-a-b,c+a+b,c+a-b,c-a-b,c-a+b,c+a+b]))

func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3,u:float,v:float,t:float,s:float,dir:Vector3,solid:=false)->void:
	var k:=f._pos.size()
	var n:=(c-a).cross(d-b).normalized()
	if n.dot(dir)<0.:
		n=-n
		f._idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	else:f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	f._v(a,n,Vector2(u,t),Vector2.ZERO)
	f._v(b,n,Vector2(v,t),Vector2.ZERO)
	f._v(c,n,Vector2(v,s),Vector2.ZERO)
	f._v(d,n,Vector2(u,s),Vector2.ZERO)
	if solid:contacts.append_array(PackedVector3Array([a,c,b,a,d,c]))

# Rimstone basins share a warped watershed. Upstream terraces overlap the
# low lips. Moisture is concentrated on the outward-facing spill sections.
func _travertine()->void:
	for cell:Vector3 in [Vector3(-9,4.15,-12),Vector3(6,4.04,-12),
			Vector3(-14,3.13,-4),Vector3(.6,3.01,-4),Vector3(13.1,2.81,-3),
			Vector3(-9,2.11,4),Vector3(6.35,1.88,4.5),
			Vector3(-13,1.21,12),Vector3(1.94,1.05,12.2),Vector3(13.,.85,12),
			Vector3(-4.4,.41,19.35),Vector3(7.,.38,19.82)]:
		var radii:=Vector2(9.7,6.55)
		if cell.z>8.:radii=Vector2(8.77,6.01)
		if cell.z>15.:radii=Vector2(7.5,4.72)
		_basin(cell,radii)
	var ledge:=Vector3(-5,5.12,-20)
	_crag(ledge-Y*3.95,Vector3(9,3.8,6.96))
	f.paint(TAU_STONE,.75)
	f.rod(ledge-Y*2.05,ledge,6.94,6.18,16)
	_box(ledge-Y*1.04,Vector3(10.7,2.16,9.8))
	shrines.append(["pavilion",ledge,1.1])
	for j in 14:
		var pos:=Vector3(_rand(-18.,18.),-.6,_rand(-24.,-19.5))
		if absf(pos.x+5.)<6.5:continue
		var h:=_rand(5.2,10.3)
		_crag(pos,Vector3(4.52,h,4.2),12,2)
		_tree(pos+Y*h*.943,"pine",_rand(.76,1.06))
	for j in 21:
		var pos:=Vector3((-1. if j%2 else 1.)*_rand(18.,22.),0,_rand(-13.,19.))
		var h:=_rand(1.2,4.)
		_crag(pos,Vector3(2.61,h,2.9),10,2)
		if j%4==0:_tree(pos+Y*h*.94,"maple",.72)
		_patch(pos*1.071,18,1.94)

func _basin(center:Vector3,radii:Vector2)->void:
	var n:=232
	var seed:=_rand(0.,6.)
	var prev:=[]
	var prev_stream:=[]
	var steps:=[Vector2(.035,-.009),Vector2(.39,-.009),Vector2(.77,-.009),Vector2(.935,-.009),
		Vector2(.956,.061),Vector2(.977,.09),Vector2(.995,.058),Vector2(1.,-.07),
		Vector2(.996,-.27),Vector2(1.024,-.63),Vector2(1.067,-1.075),Vector2(1.112,-center.y-.2)]
	# Keep the outside skirts monotone on the lowest shelves.
	for j in range(8,11):steps[j].y=maxf(steps[j].y,-center.y*(j-7)*.325)
	for i in n+1:
		var a:=float(i%n)*TAU/n
		var u:=_ray(a)
		var d:=u*Vector3(radii.x,0.,radii.y)
		var offset:=.141*sin(3.*a+seed)+.072*cos(6.*a-seed)+.071*noise.get_noise_2d(d.x*2.,d.z*3.)+.046*sin(11.*a+.8*seed)+.017*cos(27.*a+seed)+.012*sin(51.*a+seed)+.005*cos(78.*a-seed)
		var row:=[]
		var spill:=smoothstep(.04,.72,u.z)*smoothstep(-.2,.19,sin(a*5.+seed)+.27*sin(a*16.)+.49)
		for j in steps.size():
			var xy:Vector2=steps[j]
			var p:Vector3=center+d*(xy.x*(1.+offset))
			p.y+=xy.y
			if j>3:
				p.y+=.024*sin(21.*a+seed)+.036*noise.get_noise_2d(7.*p.x,7.*p.z)-.116*spill
				p+=u*(.078*cos(54.*a+seed)+.197*noise.get_noise_3d(p.x*4.,p.y*3.,p.z*4.))
			row.append(p)
		# A thin skin rolls over the lip then falls free. Adjacent spans
		# share every sample, including the frayed sheets of white water.
		var stream:=[]
		var start:Vector3=row[4]+Y*.023
		var height:=minf(center.y+.02,1.17)
		for j in 10:
			var t:=float(j)/9.
			var distance:=.084+t*(.663+.177*cos(a*12.+seed)+.24*spill)
			stream.append(start+u*distance+Y*(.084*sin(t*PI)-height*t*t))
		if i:
			var k:=f._pos.size()
			f.paint(WATER,.21,.15,0.,3)
			for v:Vector3 in [center-Y*.009,prev[0],row[0]]:f._v(v,Y,Vector2.ZERO,Vector2.ZERO)
			f._idx.append_array(PackedInt32Array([k,k+2,k+1]))
			for j in steps.size()-1:
				if j==3:f.paint(Color("d5bc93"),.59,0.,0.,2)
				var normal:=Y if j<6 else u
				_strip(prev[j],row[j],row[j+1],prev[j+1],(i-1.)/n,float(i)/n,steps[j].x,steps[j+1].x,normal)
			# Shallow water over a continuous walkable calcite bed.
			var bed:=center-Y*.183
			var left:Vector3=prev[5]-Y*.273
			var right:Vector3=row[5]-Y*.273
			contacts.append_array(PackedVector3Array([bed,right,left,left,right,right.slide(Y),left,right.slide(Y),left.slide(Y)]))
			if u.z>-.34 and center.y>.55:
				f.paint(Color(.11+.89*spill,.53,.71),.17,0.,0.,4)
				for j in 9:
					_strip(prev_stream[j],stream[j],stream[j+1],prev_stream[j+1],(i-1.)/n,float(i)/n,j/9.,(j+1.)/9.,u)
		prev=row
		prev_stream=stream
	pins.append(Vector4(center.x,center.y,center.z,seed))
	samples.append(center)

# Build the fractured bi in two tiers. Each slab has a back, a lip on
# each face, a weathered edge and a fracture at either end.
func _arc(lo:float,hi:float,inner:float,outer:float,thick:float,shift:Vector3,kind:int)->void:
	var count:=ceili((hi-lo)*32.)
	var bevel:=minf(.263,.17*(outer-inner))
	var prof:=[Vector2(inner,-thick+bevel),Vector2(inner+bevel,-thick),
		Vector2(outer-bevel,-thick),Vector2(outer,-thick+bevel),Vector2(outer,thick-bevel),
		Vector2(outer-bevel,thick),Vector2(inner+bevel,thick),Vector2(inner,thick-bevel)]
	var prev:=[]
	var turn:=Basis(X,-.184)*Basis(Y,-.132)
	var center:=Vector3(0,22.6,-8.5)+shift
	for j in count+1:
		var a:=lerpf(lo,hi,float(j)/count)
		var crack:=sin(11.*a)*.116+.061*sin(37.*a)+.14*sin(3.*a)
		var u:=turn*Vector3(cos(a),sin(a),0)
		var row:=[]
		var axis:=turn.z
		for q:Vector2 in prof:
			var v:=center+u*(q.x+crack)+axis*q.y
			var fracture:=(q.x-15.4)*(.14*cos(5.*a)+.067*sin(11.*a))+.124*sin(4.*q.x+a)+.08*q.y
			v+=turn*Vector3(-sin(a),cos(a),0.)*fracture
			row.append(v)
		if j>0:
			for h in prof.size():
				var t:=(h+1)%8
				var dir:=axis if h==5 else (-axis if h==1 else (u if h in [2,3,4] else -u))
				f.paint(Color("635f58") if kind==7 else Color("514e4c"),.67,.19,0.,kind)
				var scale:=1./(outer-inner)
				_strip(prev[h],row[h],row[t],prev[t],(a-1./32.)*1.44,a*1.44,(prof[h].x-inner)*scale,(prof[t].x-inner)*scale,dir,true)
			if kind==7:
				for r:float in [inner+.52,inner+2.4,inner+2.66,outer-.62]:
					for s:float in [-1.,1.]:
						f.paint(BRASS,.35,.76,0.,1)
						var from:Vector3=prev[6 if s>0 else 1]
						var to:Vector3=row[6 if s>0 else 1]
						var along:Vector3=prev[5 if s>0 else 2]-from
						var across:Vector3=row[5 if s>0 else 2]-to
						var w:=.14 if r==inner+2.4 else .063
						_strip(from+along.normalized()*(r-inner-bevel)+axis*s*.042,to+across.normalized()*(r-inner-bevel)+axis*s*.042,
							to+across.normalized()*(r-inner-bevel+w)+axis*s*.042,from+along.normalized()*(r-inner-bevel+w)+axis*s*.042,0,1,0,1,axis*s)
		if j==0 or j==count:
			f.paint(TAU_STONE,.78)
			var tangent:=turn*Vector3(-sin(a),cos(a),0.)*(-1. if j==0 else 1.)
			for n in 3:_strip(row[n],row[n+1],row[6-n],row[7-n],0,1,0,1,tangent,true)
		prev=row
	if kind==7:
		var mid:=.5*(lo+hi)
		var p:=center+turn*Vector3(cos(mid),sin(mid),0.)*(inner+2.48)+turn.z*(thick+.08)
		f.paint(BRASS,.27,.83,0.,1)
		f.ring(p,turn.z,.814,.084,30,6)
		f.ring(p,turn.z,.514,.057,24,6)
		f.paint(Color("a6e5df"),.1,0.,0.,6)
		f.rod(p,p+turn.z*.216,.31,.167,12)

func _moon_gate()->void:
	for q:Vector2 in [Vector2(.845,1.17),Vector2(1.201,1.79),Vector2(1.808,2.55),Vector2(2.565,3.44),
			Vector2(3.46,4.05),Vector2(4.063,4.81),Vector2(4.828,5.463),Vector2(5.488,6.43)]:
		_arc(q.x,q.y,10.4,21.4,1.52,Vector3(_rand(-.19,.19),_rand(-.17,.17),_rand(-.57,.57)),7)
	for i in 22:
		var a:=i*TAU/22.
		if i in [1,2,3,7,17]:continue
		var r:=_rand(22.63,25.)
		_arc(a,a+_rand(.084,.253),r,r+_rand(.76,1.86),.696,Vector3(0.,.5,_rand(-1.4,1.4)),8)
	# A circular observing floor with a clear entry, brass tracks and stars.
	var c:=Z*7.
	f.paint(TAU_STONE,.61)
	f.rod(c-Y*.3,c+Y*.196,12.57,12.42,72)
	f.rod(c+Y*.19,c+Y*.359,11.49,11.39,72)
	for j in 80:
		var a:=TAU*j/80.
		var u:=_ray(a)
		var v:=_ray(a+TAU/80.)
		contacts.append_array(PackedVector3Array([c+Y*.35,c+v*12.41+Y*.35,c+u*12.41+Y*.35]))
		f.paint(BRASS,.31,.68,0.,1)
		f.bevel(c+Y*.368+u*7.8,Vector3(.066,.073,.721 if j%5==0 else .317),Basis(Y,a),.014)
		if j%4==0 and j>1 and j<79:
			var q:=c+u*11.9
			_stone(q+Y*.56,Vector3(.58,1.61,.58),a)
			_stone(q+Y*1.42,Vector3(.705,.225,.712),a)
			_box(q+Y*.71,Vector3(.6,1.52,.6))
	for r:float in [2.9,3.12,7.31,8.3,10.92]:f.ring(c+Y*.38,Y,r,.062,156,6)
	for j in 8:
		var p:=c+_ray((j+.5)*TAU/8.)*9.32
		f.paint(BRASS,.34,.68,0.,1)
		f.rod(p,p+Y*.89,.68,.43,14)
		f.ring(p+Y*.89,Y,.44,.068,20,6)
		f.paint(Color("ffdb8e"),.2,0.,0.,6)
		f.ball(p+Y*1.14,Vector3.ONE*.358,16,9)
		lamps.append(p+Y*1.34)
		_box(p+Y*.68,Vector3(.85,1.39,.85))
	var ledge:=Vector3(29,4,-12)
	_crag(ledge-Y*9.,Vector3(12.5,9.24,13.),16,4)
	_stone(ledge,Vector3(12,.45,12),0.)
	_box(ledge-Y*1.7,Vector3(12,3.85,12))
	shrines.append(["pagoda",ledge+Y*.212,.76])
	for j in 4:_tree(Vector3(21+j*2.,0.,5.+1.75*j),"pine",.81+j*.15)

func _exposure()->void:
	# Low talus and small grouplets bind the shelf to the stones. Clear
	# the walk to each pavilion and the open centre of the moon platform.
	for j in 169:
		var a:=_rand(0.,TAU)
		var p:=_ray(a)*_rand(16.,25.)
		if mode==0:
			p=Vector3(_rand(4.3,16.)*(-1. if j%2 else 1.),0.,_rand(-13.,23.))
			if p.z< -10.:p.z-=5.
		if mode==1:
			if absf(p.x)<17.5:p.z=clampf(p.z+signf(p.z)*4.,-25.,26.)
			if p.z>-19. and p.z<23. and absf(p.x)<18.:continue
		if mode==2 and (p-Z*7.).length()<13.2:continue
		if absf(p.x)<4. and p.z>0.:continue
		var w:=_rand(.18,.93)
		_crag(p-Y*w*.14,Vector3(w,w*_rand(.38,1.24),w*.91),7,1)
		_patch(p,6,w+.57)
	if mode==0:
		# A weathered sunward buttress and ledges break the arch's outline.
		for j in 23:
			var p:=Vector3(_rand(-41.,-24.),_rand(28.,41.),_rand(-12.,11.))
			var h:=_rand(8.,17.)
			_crag(p,Vector3(_rand(4.9,7.),h,6.),11,2,Vector3(1.7,0,-.76))
			if j%3==1:_tree(p+Vector3(1.4,h*.935,-.56),"pine",_rand(.62,1.09))
		for j in 95:
			var p:=Vector3(_rand(-13.,13.),_rand(33.,42.),_rand(3.,9.))
			pins.append(Vector4(p.x,p.y,p.z,_rand(6.,13.)))
	if mode==1:
		for j in 44:
			var p:=Vector3(_rand(-21.,21.),0.,_rand(20.,25.))
			if absf(p.x)<7.4:continue
			var w:=_rand(.51,2.36)
			_crag(p-Y*.32,Vector3(w,w*.91,w*.91),8,2)
			_patch(p,18,w+.46)
	if mode==1:
		for c:Vector3 in [Vector3(-15,1.64,5),Vector3(13,3,-11),Vector3(15,.24,18),Vector3(-11,.45,19),Vector3(18,2,-7)]:
			for j in 11:
				var pos:=c+_ray(_rand(0.,TAU))*_rand(0.,2.8)
				var w:=_rand(.63,1.62)
				_crag(pos-Y*.54,Vector3(w,w*1.14,w*.81))
	if mode==2:
		for j in 52:
			var a:=_rand(-.45,4.1)
			var p:=Vector3(cos(a),sin(a),0.)*_rand(24.,29.)+Vector3(0,22.,-8.)
			var v:=_rand(.114,.81)
			_crag(p,Vector3(v,v*1.41,v*.79),8,1)
