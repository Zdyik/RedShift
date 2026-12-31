extends RefCounted
## Street stock for the harbour, market, tower gardens and terrace district.
## Coordinates are tree-local metres. All LODs use the same leader, points
## of insertion and bearing. The shader reads the finish and flexibility
## from UV2, with the palm and ginkgo finishes independent of the leaf atlas.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const TURN := 2.39996323
const PALM := 14
const GINKGO := 15
const SHEATH := 16
var f: F
var tier: int
var phase: float
var cache := {}

func mesh(tree: String, age: int, lod: int) -> ArrayMesh:
	var key := "%s_%d_%d" % [tree,age,lod]
	if cache.has(key): return cache[key]
	f = F.new()
	phase = age*2.7+.53
	tier = lod
	if tree=="windmill": _palm()
	else: _ginkgo()
	# Each level already has a hand-built index stream. Do not collapse
	# tips across the narrow pleats with the default simplifier.
	var result := ArrayMesh.new()
	result.resource_name = key
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	cache[key]=result
	f = null
	return result

func _connect(k: int, stride: int) -> void:
	f._idx.append_array([k,k+stride,k+1,k+1,k+stride,k+stride+1])

func _stem(a: Vector3,b: Vector3,r0: float,r1: float,mode:=0,flex:=0.) -> void:
	var k := f._pos.size()
	f.paint(Color("644e36") if mode==0 else Color("888349"))
	f.rod(a,b,r0,r1,7 if r0>.075 else (4 if tier==0 else 3),false)
	for i in range(k,f._pos.size()):
		f._uv2[i]=Vector2(mode,flex*((i-k)%2))

func _spine(t:float,h:float) -> Vector3:
	return Vector3(.28*t*t*sin(phase+t),h*t-.18,.23*t*sin(phase-t*3.))

func _trunk(h:float,palm:bool) -> void:
	var rings := 32 if tier==0 else (14 if tier==1 else 8)
	var sides := 15 if tier==0 else (10 if tier==1 else 6)
	f.paint(Color("65503c"))
	for j in rings+1:
		var t := float(j)/rings
		var p := _spine(t,h)
		var r := .14+.071*t if palm else .225-.19*t
		r += (1.-smoothstep(0.,.09,t))*.13
		for i in sides+1:
			var u := float(i)/sides
			var n := X.rotated(Y,u*TAU)
			var size := r*(1.+.043*cos(5.*u*TAU+t*3.1)+.031*sin(j*4.1+phase))
			if j<rings and i<sides: _connect(f._pos.size(),sides+1)
			f._v(p+n*size,n,Vector2(u*2.,t*h*.67),Vector2.ZERO)
	if tier!=0: return
	for i in 8:
		var outward := X.rotated(Y,i*TURN+phase)
		_stem(_spine(.068,h),outward*(.43+.052*sin(i))-.04*Y,.09,.042)
	if not palm: return
	# Frayed bases of pruned petioles cling to the upper trunk.
	for j in 74:
		var t := .39+.61*j/74.
		var p := _spine(t,h)
		var d := X.rotated(Y,j*TURN+phase)
		var hand := d.cross(Y)*.12
		var k := f._pos.size()
		f.paint(Color("845e38").lightened(.091*cos(j*1.41)))
		for i in 3:
			var at := p+d*(.136+i*.062)+Y*(i-.9)*.166
			for s: float in [-1.,1.]:
				f._v(at+hand*s*(1.-.23*i)+Y*(.032*s*cos(j)),d+hand*s*4.,
					Vector2(s*.5+.5,i*.5),Vector2(SHEATH,0.))
			if i<2:_connect(k+i*2,2)

func _palm() -> void:
	var h := 6.22+.83*cos(phase)
	_trunk(h,true)
	for j in 30:
		var t := j/29.
		var a := j*TURN+phase+.091*sin(3.1*j)
		var outward := X.rotated(Y,a)
		var angle := lerpf(-.61,1.32,t)+.136*cos(j*2.73)
		var p := _spine(.919+.081*t,h)
		var axis := outward*cos(angle)+Y*sin(angle)
		var length_m := 1.26+.31*sin(a*3.14)
		var join := p+axis*length_m
		_stem(p,join,.053,.022,SHEATH,.36)
		var sun := clampf(.49*t+.28*cos(a*2.07)+.19,.0,1.)
		var tint := Color("34643a").lerp(Color("93a94d"),sun)
		if j<3: tint=Color("85653c")
		var scale_m := (.88+.28*cos(j*2.8+phase))*(1.15-.18*t)
		var right := Y.cross(outward).rotated(axis,.41*sin(a*1.21))
		var up := axis.cross(right)
		var rays := 23 if tier==0 else (13 if tier==1 else 8)
		var rows := 4 if tier==0 else 2
		var cols := 3 if tier==0 else 2
		for k in rays:
			var x := (k+.5)*2./rays-1.
			var dir := (axis*cos(1.23*x)+right*sin(1.23*x)).normalized()
			var side := up.cross(dir)
			var span := scale_m*(1.-.29*x*x+.083*sin(k*2.52+j))
			var droop := span*(.27+.29*absf(x)+.17*sin(k*1.37+j))
			var idx := f._pos.size()
			f.paint(tint.lightened(.072*sin(k+j*2.44)))
			for m in rows+1:
				var w := float(m)/rows
				var point := join+dir*(w*span)-Y*(w*w*w*droop)
				var half_w := 1.28*span/rays*(.046+w)*(1.-.84*smoothstep(.64,1.,w))
				for edge in cols:
					var u := edge/float(cols-1)
					var s := u*2.-1.
					var v := point+side*half_w*s+up*half_w*(1.-absf(s))*.42
					var n := up+side*s*.45+axis*w*w*.61
					f._v(v,n,Vector2(u,w),Vector2(PALM,.36+.64*w*w))
					if edge>0 and m>0: _connect(idx+(m-1)*cols+edge-1,cols)

func _ginkgo() -> void:
	var h := 9.43+1.02*cos(phase)
	_trunk(h,false)
	for j in 25:
		var t := .34+(j/25.)*.65
		var p := _spine(t,h)
		var d := X.rotated(Y,j*TURN+phase+.18*cos(j))
		var span := (1.-smoothstep(.49,1.,t))*1.88+.47+.43*sin(j*1.93)
		var joint := p+d*span*.64+Y*(.38+.21*cos(j))
		var end := p+d*span+Y*(1.27+.41*cos(j*2.7+phase))
		_stem(p,joint,.09-.04*t,.049)
		_stem(joint,end,.055,.014)
		var tint := Color("77964a").lerp(Color("e9b437"),clampf(.34+.34*t+.39*cos(j*1.34+phase),0.,1.))
		for k in 6:
			var frac := (k+.23)/6.
			var side := d.rotated(Y,.71+sin(k)*.38 if k%2 else -1.05)
			var fork := joint.lerp(end,frac)
			if k==0:fork=p.lerp(joint,.69+.092*sin(j*2.31))
			var tip := fork+side*(.54+.22*sin(k*4.7+j))+Y*(.56+.28*sin(j*1.93-k))
			if tier!=2: _stem(fork,tip,.022,.004)
			if tier>0:
				_cluster(fork,tip-fork,tint,k+j)
				continue
			for i in 8:
				var root := fork.lerp(tip,(i+.52+.29*sin(k*3.9+i*1.33))/8.)
				var roll := j*1.37+k*.59+i*TURN
				var ray := X.rotated(Y,roll)
				var twig := root+ray*(.19+.093*cos(i+phase))+Y*(.084+.047*cos(j*1.7+i))
				_stem(root,twig,.006,.002)
				for m in 4:
					var az := roll+m*1.63+.38*sin(k+j+i*3.51+m*.71)
					var axis := (X.rotated(Y,az)+Y*(.61*sin(m*2.+j)+.18)).normalized()
					var sun := clampf(.23+.73*frac+.12*sin(m*2.4+i),.0,1.)
					var leaf := tint.darkened(.39*(1.-sun)).lightened(.131*sin(roll*4.+m*2.4))
					_fan(twig,axis,.123+.039*sin(az*5.),leaf,az)

func _fan(p:Vector3,axis:Vector3,length_m:float,tint:Color,a:float) -> void:
	var arm := Y.cross(axis).normalized().rotated(axis,.73*sin(a))
	var up := axis.cross(arm)
	var idx := f._pos.size()
	f.paint(tint)
	f._v(p,up,Vector2(.5,0.),Vector2(GINKGO,.03))
	for j in 9:
		var u := j/8.
		var phi := (u-.5)*(1.79+.36*sin(a*3.71))
		var r := (.71+.18*sin(a*1.74)) if j==4 else .987-.21*absf(phi)+.064*sin(j*2.31+a)
		var ray := axis*cos(phi)+arm*sin(phi)
		var tip := p+length_m*(ray*r+up*(.29*cos(phi*2.+.37*sin(a))+.079*sin(j*4.+a)))
		f._v(tip,up+ray*.37+arm*.21*sin(phi*7.),Vector2(u,1.),Vector2(GINKGO,.8))
		if j: f._idx.append_array([idx,idx+j,idx+j+1])

func _cluster(p:Vector3,v:Vector3,tint:Color,k:int) -> void:
	var wing := Y.cross(v).normalized()
	var idx := f._pos.size()
	var steps := 2 if tier==1 else 1
	f.paint(tint)
	for j in steps+1:
		var t := j/float(steps)
		for s:float in [-1.,1.]:
			var q := p+v*t*1.23+wing*s*(.28+.23*t)+Y*(.127*sin(t*PI))
			f._v(q,Y+wing*s*.51,Vector2((k%4+.5+.48*s)*.25,(2.98-.96*t)*.25),Vector2(3.,t))
		if j<steps: _connect(idx+2*j,2)
