extends "res://scripts/relay_forge.gd"
## Four-sided bellcast roofs. X and Z are fractions of the eaves span,
## Y is measured between the cast gutter and the upper coping.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const INK := Color("222c2b")
const LIP := Color("56605a")
const STONE := Color("857d6e")
const BRONZE := Color("82674c")
const TOWER := [Vector3(.533,0,.533),Vector3(.544,.017,.544),Vector3(.539,.028,.539),
	Vector3(.49,.054,.49),Vector3(.454,.103,.454),Vector3(.418,.194,.418),
	Vector3(.357,.404,.357),Vector3(.351,.435,.351),Vector3(.356,.439,.356),
	Vector3(.353,.45,.353),Vector3(.344,.454,.344),Vector3(.221,.902,.221),
	Vector3(.214,.941,.214),Vector3(.222,.964,.222),Vector3(.237,.972,.237),
	Vector3(.237,.994,.237),Vector3(.228,1.,.228)]
const HIP := [Vector3(.505,0,.522),Vector3(.511,.036,.529),Vector3(.498,.063,.507),
	Vector3(.482,.126,.465),Vector3(.414,.501,.249),Vector3(.405,.527,.243),
	Vector3(.411,.531,.251),Vector3(.402,.552,.235),Vector3(.327,.964,.024),
	Vector3(.33,.975,.029),Vector3(.331,1.,.029)]

func _sheet(a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
	var first := _pos.size()
	var n := (b-a).cross(d-a).normalized()
	_v(a,n,Vector2(0.,a.y),Vector2.ONE)
	_v(b,n,Vector2(1.,b.y),Vector2.ONE)
	_v(c,n,Vector2(1.,c.y),Vector2.ONE)
	_v(d,n,Vector2(0.,d.y),Vector2.ONE)
	_idx.append_array(PackedInt32Array([first,first+2,first+1,first,first+3,first+2]))

func skin(profile:Array) -> ArrayMesh:
	for i in profile.size()-1:
		var a:Vector3 = profile[i]
		var b:Vector3 = profile[i+1]
		for s:float in BOTH:
			_sheet(Vector3(-a.x*s,a.y,s*a.z),Vector3(a.x*s,a.y,s*a.z),
				Vector3(b.x*s,b.y,s*b.z),Vector3(-b.x*s,b.y,s*b.z))
			_sheet(Vector3(s*a.x,a.y,s*a.z),Vector3(s*a.x,a.y,-s*a.z),
				Vector3(s*b.x,b.y,-s*b.z),Vector3(s*b.x,b.y,s*b.z))
	var end:Vector3 = profile[-1]
	_sheet(Vector3(-end.x,1.,end.z),end,Vector3(end.x,1.,-end.z),Vector3(-end.x,1.,-end.z))
	return mesh()

# The taller diagonal standing seams are part of the silhouette. The
# finer intermediate folded edges share the exact same section and UVs.
func folds(size:Vector3,profile:Array,intermediate:bool) -> ArrayMesh:
	for i in 4:
		var face := Basis(Y,i*PI*.5)
		var count := maxi(4,roundi((size.x if i%2==0 else size.z)/.825))
		for j in (count if intermediate else 1):
			if intermediate and j==0: continue
			var t := j*2./count-1.
			var radius := .021 if intermediate else .065
			var prev := Vector3.ZERO
			for k in profile.size():
				var side:Vector3=profile[k]*size
				var p := Vector3(t*side.x,side.y,side.z) if i%2==0 else Vector3(t*side.z,side.y,side.x)
				if k>0: rod(face*prev,face*p,radius,radius,4,false)
				prev=p
	return mesh()

# The pointed hood and drip project ahead of the oxeye. The side
# returns go back inside the roof instead of ending in open air.
func dormer(extension:=0.) -> ArrayMesh:
	paint(INK.srgb_to_linear())
	box(-Z*(.664+extension*.5),Vector3(2.264,2.297,1.42+extension))
	box(-Y*1.041-Z*.433,Vector3(2.716,.171,1.319))
	for s:float in BOTH:
		paint(LIP.srgb_to_linear())
		bevel(X*1.142*s-Z*.19,Vector3(.206,2.217,.539))
		rod(Vector3(1.124*s,-1.,.14),Vector3(1.124*s,.74,.14),.073,.073,8)
		box(Vector3(1.161*s,.795,.074),Vector3(.434,.143,.392))
		var peak := Vector3(0,2.124,.109)
		var eave := Vector3(1.357*s,.721,.109)
		var tilt := Basis(Z,-s*.802)
		paint(INK.srgb_to_linear())
		box((peak+eave)*.5-Z*(.811+extension*.5),Vector3(1.972,.198,1.758+extension),tilt)
		paint(LIP.srgb_to_linear())
		rod(peak+Z*.076,eave+Z*.076,.089,.123,7)
		rod(peak-Y*.253,eave-Y*.181,.052,.066,6)
		for t:float in [.33,.603,.867]:
			var leaf := eave.lerp(peak,t)+Z*.056
			rod(leaf,leaf+Y*.291+X*s*.127,.106,.017,6)
	paint(BRONZE.srgb_to_linear())
	rod(Y*1.804,Y*2.622,.092,.014,9)
	ring(Y*1.467+Z*.042,Z,.218,.061,13,5)
	# Close the triangular tympanum behind the quatrefoil.
	paint(INK.srgb_to_linear())
	box(Y*1.128-Z*.227,Vector3(1.311,1.311,.445),Basis(Z,PI*.25))
	return mesh()

func lancet() -> ArrayMesh:
	paint(INK.srgb_to_linear())
	box(Z*.055,Vector3(1.855,1.772,.044))
	paint(LIP.srgb_to_linear())
	for s:float in BOTH:
		var off := X*.412*s+Z*.106
		ring(off+Y*.375,Z,.358,.047,10,4,PI,TAU)
		for edge:float in BOTH:
			box(off+X*.358*edge-Y*.195,Vector3(.076,1.183,.091))
		for j in range(-2,3):
			box(off+Y*j*.181-Z*.019,Vector3(.643,.064,.151),Basis(X,.613))
	return mesh()

func cresting() -> ArrayMesh:
	# One pierced panel. Keep actual holes when projected against fog.
	paint(INK.srgb_to_linear())
	box(Y*.069,Vector3(1.026,.119,.143))
	box(Y*.913,Vector3(1.024,.078,.097))
	rod(-X*.5,X*-.5+Y*1.175,.062,.045,6)
	ring(Y*.495,Z,.361,.055,14,5)
	for s:float in BOTH:
		var root := X*.442*s+Y*.444
		rod(root,Y*.87,.037,.023,5)
		rod(root,Y*.098,.037,.026,5)
	paint(LIP.srgb_to_linear())
	rod(Y*1.034-X*.5,Y*1.361-X*.5,.071,.006,6)
	return mesh()

func spindle() -> ArrayMesh:
	paint(INK.srgb_to_linear())
	turned(Vector3.ZERO,[Vector2(.145,0),Vector2(.139,.079),Vector2(.106,.094),
		Vector2(.097,.192),Vector2(.056,.253),Vector2(.045,.527),Vector2(.079,.546),
		Vector2(.078,.577),Vector2(.034,.598),Vector2(.031,.831),Vector2(.062,.856),
		Vector2(.029,.873),Vector2(.001,1.)],9)
	paint(LIP.srgb_to_linear())
	ring(Y*.651,Z,.121,.027,11,5)
	ring(Y*.651,X,.121,.027,11,5)
	rod(-Z*.154+Y*.518,Z*.154+Y*.518,.027,.027,6)
	rod(-X*.154+Y*.518,X*.154+Y*.518,.027,.027,6)
	return mesh()

func pinnacle() -> ArrayMesh:
	paint(STONE.srgb_to_linear())
	turned(Vector3.ZERO,[Vector2(.556,0),Vector2(.547,.046),Vector2(.414,.063),
		Vector2(.408,.246),Vector2(.492,.251),Vector2(.469,.276),Vector2(.334,.309)],8)
	paint(INK.srgb_to_linear())
	turned(Vector3.ZERO,[Vector2(.451,.269),Vector2(.457,.297),Vector2(.353,.324),
		Vector2(.227,.484),Vector2(.116,.754),Vector2(.042,.954),Vector2(.001,1.)],8)
	for i in 4:
		var d := X.rotated(Y,TAU*i/4.)
		paint(STONE.srgb_to_linear())
		rod(d*.431+Y*.043,d*.431+Y*.239,.081,.062,6)
		paint(LIP.srgb_to_linear())
		for j in 3:
			var p := d*(.354-.087*j)+Y*(.336+.142*j)
			rod(p-d*.061,p+d*.085+Y*.062,.052,.009,6)
	return mesh()
