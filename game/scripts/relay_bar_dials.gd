extends RefCounted
## The coffee boiler and casks share a single batch of enamel instrument faces.
const F = preload("res://scripts/relay_forge.gd")
const SHEET = preload("res://assets/ui/prints/orbit_gauges.png")
const Z := Vector3.BACK
# Pinhole positions in the 1254 px scan. Stop inside each patinated rim.
const HUBS := [Vector2(313,314),Vector2(941,314),Vector2(315,946),Vector2(941,946)]
const SEGMENTS := 48
var _faces := F.new()

func add(f:F,centre:Vector3,turn:Basis,r:float,style:int,reading:float):
	var saved:=f.at
	f.at=saved*Transform3D(turn,centre)
	_faces.at=f.at
	var start:=_faces._pos.size()
	var hub:Vector2=HUBS[style]/1254.
	_faces._v(Vector3.ZERO,Z,hub,Vector2.ZERO)
	for i in SEGMENTS:
		var d:=Vector2.from_angle(TAU*i/SEGMENTS)
		_faces._v(Vector3(d.x,d.y,0.)*r,Z,hub+Vector2(d.x,-d.y)*(294./1254.),Vector2.ZERO)
		_faces._idx.append_array(PackedInt32Array([start,start+1+(i+1)%SEGMENTS,start+1+i]))
	# Keep the rolled lip, spindle and hand above the enamel.
	f.paint(Color("d29a5b"),.275,.69)
	f.rod(-Z*.56*r,-Z*.045*r,1.17*r,1.145*r,SEGMENTS)
	f.ring(Vector3.ZERO,Z,1.043*r,.049*r,SEGMENTS,6)
	f.paint(Color("35302c") if style==3 else Color("d9c29b"),.55)
	f.rod(-Z*.054*r,-Z*.017*r,r,-1.,SEGMENTS)
	var hand:=Basis(Z,reading)
	f.paint(Color("f1b668") if style==3 else Color("94291c"),.421,.14)
	var tail:=(Z*.063-hand.y*.138)*r
	f.rod(tail,(Z*.063+hand.y*.809)*r,.046*r,.012*r,8)
	f.ball(tail,Vector3.ONE*.047*r,8,4)
	f.paint(Color("45332a"),.343,.61)
	f.rod(-Z*.012*r,Z*.115*r,.104*r,.088*r,16)
	f.paint(Color("dcab67"),.253,.72)
	f.ball(Z*.117*r,Vector3(.062,.062,.023)*r,12,5)
	f.paint(Color("402820"),.445,.24)
	f.box(Z*.139*r,Vector3(.074,.012,.007)*r,Basis(Z,.69))
	f.at=saved

func place(room:Node3D):
	var enamel:=StandardMaterial3D.new()
	enamel.albedo_texture=SHEET
	enamel.roughness=.49
	enamel.metallic_specular=.29
	enamel.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	enamel.emission_enabled=true
	enamel.emission_texture=SHEET
	enamel.emission=Color.WHITE
	enamel.emission_energy_multiplier=.085
	_faces.place(room,"EnamelManometers",enamel,30.)
