extends RefCounted
## Rain Gardens / FLORA. The atomiser is a set of nested fluted crystal
## shells, with machined petals surrounding the dipping tube.
const F=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const GOLD:=Color("d39358")
const LIGHT:=Color("ffeab5")
const JADE:=Color("297d6b")

func build()->ArrayMesh:
	var f:=F.new()
	# Pressed base, curved shoulders and rolled lip.
	var section:=[Vector2(.003,-.453),Vector2(.182,-.453),Vector2(.239,-.447),
		Vector2(.266,-.424), Vector2(.273,-.383),Vector2(.286,-.251),
		Vector2(.295,-.113),Vector2(.291,-.036),Vector2(.279,.017),
		Vector2(.255,.071),Vector2(.219,.106),Vector2(.168,.129),Vector2(.121,.141),
		Vector2(.093,.16),Vector2(.086,.189),Vector2(.08,.214)]
	f.paint(JADE,.12,.54,0.,7)
	f.turned(Vector3.ZERO,section,64)
	for i in 36:
		var a:=TAU*i/36.
		f.paint(Color("81d3af") if i%2==0 else Color("327972"),.22,.38,0.,7)
		for j in range(3,section.size()-2):
			var v:Vector2=section[j]
			var w:Vector2=section[j+1]
			var lo:=X.rotated(Y,a+.61*v.y)*v.x+Y*v.y
			var hi:=X.rotated(Y,a+.61*w.y)*w.x+Y*w.y
			f.rod(lo,hi,.005,.004,5,false)
	for ring:Vector2 in [Vector2(-.435,.255),Vector2(-.417,.267),Vector2(.147,.111),Vector2(.175,.09)]:
		f.paint(GOLD,.22,.8)
		f.ring(Y*ring.x,Y,ring.y,.006,64,6)
	f.paint(Color("fff0c8"),.24,.72)
	f.rod(Y*.168,Y*.275,.085,.082,44)
	for i in 5:
		f.paint(GOLD,.22,.75)
		f.ring(Y*(.183+i*.019),Y,.086,.007,48,6)
	f.rod(Y*.262,Y*.349,.052,.049,32)
	f.paint(Color("ff9a89"),.13,.53)
	f.ball(Y*.36,Vector3(.074,.091,.074),24,12)
	# Two crowns of folded leaves form the cap. The outer whorl opens
	# with the broadcast cycle, while the inner whorl stays closed.
	for i in 14:
		var a:=TAU*i/14.
		var axis:=X.rotated(Y,a)
		var side:=axis.cross(Y)
		var outer:=i%2==0
		var base:=f._pos.size()
		for j in 17:
			var u:=j/16.
			var rise:=.288+u*(.147 if outer else .209)
			var radius:=.033+u*(.142 if outer else .042)+sin(PI*u)*.056
			var width:=.066*pow(sin(PI*u),.69)
			for k in 9:
				var v:=(k-4)*.25
				var crown:=Y*(rise+width*v*v*.38)+axis*(radius-.016*v*v)+side*(v*width)
				var n:=(axis*(.3+u)-Y*(.91-u)+side*v).normalized()
				var tone:=Color("cf4659").lerp(Color("ffb675"),u)
				if k in [0,4,8]:tone=LIGHT
				f.paint(tone,.21,.4,0.,8 if outer else 0)
				f._v(crown,n,Vector2(u,v),Vector2.ZERO)
				if j>0 and k>0:
					var t:=base+j*9+k
					f._idx.append_array(PackedInt32Array([t-10,t-9,t,t,t-1,t-10,t,t-9,t-10,t-10,t-1,t]))
	f.paint(GOLD,.18,.85)
	f.rod(Z*.294-Y*.154,Z*.301-Y*.154,.118,-1.,48)
	f.paint(Color("0f2e35"),.32,.53)
	f.rod(Z*.301-Y*.154,Z*.305-Y*.154,.11,-1.,48)
	for i in 7:
		var axes:=Basis(Z,TAU*i/7.)
		f.paint(LIGHT,.18,.77)
		f.ball(Z*.306-Y*.154+axes.y*.05,Vector3(.012,.045,.004),9,5,axes)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	return mesh
