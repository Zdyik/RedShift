extends SceneTree
## Inspect all old feeder variants and both curved double-track paths.
const R=preload("res://scripts/vesper/skyrail.gd")
const W=R.Viaduct.Wires
const Local=preload("res://scripts/vesper/transit_rail.gd")
var errors:={}
var count:=0
var low_margin:=INF
var width_margin:=INF
var pickup_margin:=INF

func expect(ok:bool,msg:String):
	count+=1
	if ok:return
	if not errors.has(msg):printerr(msg)
	errors[msg]=errors.get(msg,0)+1

func mesh_check(f:W.F):
	for i in range(0,f._idx.size(),3):
		var a:=f._idx[i]
		var normal:Vector3=(f._pos[f._idx[i+2]]-f._pos[a]).cross(f._pos[f._idx[i+1]]-f._pos[a])
		expect(normal.is_finite() and normal.dot(f._nor[a])>.0,"invalid wire surface")

func _initialize():
	var roof:=Local.new().coach(14.4).get_aabb().end.y+13.56
	for old in [true,false]:
		for j in 3:
			var f:=W.F.new()
			W._induction(f,old,j)
			mesh_check(f)
			for p in f._pos:
				if p.y>12.335 and absf(p.z)<1.881:
					low_margin=minf(low_margin,p.y-roof)
			print("Old line ", old," ",j," triangles ",f._idx.size()/3)
	expect(low_margin>.52,"old train overhead clearance")
	var collector:=W.F.new()
	W.collector(collector)
	var top:=.0
	for p in collector._pos:top=maxf(top,p.y)
	expect(absf(1.29+top*1.16+W.WIRE-W.CONTACT)<.001,"vertical contact")
	for k in 4:
		var length:=R.TURN if k>1 else R.B
		var bays:=24 if k>=2 else 8
		var boundary:=R.frame(k,length)
		for next in 4:
			var origin:=R.frame(next,.0)
			origin.origin+=Vector3.RIGHT*R.B
			if origin.origin.distance_to(boundary.origin)>.01:continue
			for s:float in W.SIDE:
				expect(W._anchor(origin,s,0).distance_to(W._anchor(boundary,s,bays))<.001,"wire seam")
		for lod in 2:
			var f:=W.F.new()
			W._overhead(f,k,lod,R.frame,length)
			mesh_check(f)
			print("Meridian ",k," level ",lod," triangles ",f._idx.size()/3)
			var surface:=INF
			for j in f._pos.size():
				if Color(f._col[j],1.).is_equal_approx(W.COPPER):surface=minf(surface,f._pos[j].y)
			expect(absf(surface-(R.HEIGHT+1.29+top*1.16))<.001,"contact surface")
			for p in f._pos:
				if p.y>R.HEIGHT+5.018:continue
				var mid:=0.
				var high:=length
				var lo:=.0
				for q in 14:
					mid=(lo+high)*.5
					var track:=R.frame(k,mid)
					if (p-track.origin).dot(track.basis.x)>.0:lo=mid
					else:high=mid
				var t:=R.frame(k,mid)
				# Account for wheel chord on the inside and body swing outside.
				var margin:=absf((p-t.origin).dot(t.basis.z))-R.GAUGE-1.83-.26
				width_margin=minf(width_margin,margin)
		for side:float in W.SIDE:
			for j in bays:
				var a:=W._anchor(R.frame(k,length*j/bays),side,j)
				var b:=W._anchor(R.frame(k,length*(j+1)/bays),side,j+1)
				for n in 11:
					var point:=a.lerp(b,n*.1)
					var s:=(j+n*.1)*length/bays
					# Find offset-chain station directly below this wire.
					for iteration in 3:
						var track:=R.frame(k,s,side*R.GAUGE)
						s+=(point-track.origin).dot(track.basis.x)
					var t:=R.frame(k,s,side*R.GAUGE)
					if s<4.9 or s>length-4.9:continue
					var rear:=R.frame(k,s-4.9,side*R.GAUGE)
					var front:=R.frame(k,s+4.9,side*R.GAUGE)
					var centre:=(rear.origin+front.origin)*.5
					pickup_margin=minf(pickup_margin,.844*1.16-absf((point-centre).dot(t.basis.z)))
	expect(pickup_margin>.23,"collector misses wire")
	expect(width_margin>.0,"contact mast inside vehicle sweep")
	print("Old headroom ",low_margin," lateral gap ",width_margin," collector reserve ",pickup_margin)
	print(count," checks ",errors)
	quit(int(not errors.is_empty()))
