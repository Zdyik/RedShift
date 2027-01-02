extends RefCounted
## Two sizes of the same lamp casting. Both sit on a dressed stone socket
## sunk through the paving. All heights are measured from the walking face.
const Batch = preload("batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const RADIUS := .38
const STATION_EXTRA := .16
# Material IDs in the second channel of the forge's CUSTOM0 payload.
const STONE := 0.
const SKIRT := .5
const HARDWARE := 1.

static func mount(b: Batch, p: Vector3, station := false) -> void:
	var extra := STATION_EXTRA if station else 0.
	var foot := "station_lamp_bed" if station else "street_lamp_bed"
	if not b.palette.has("lamp_seat"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("lamp_seat.gdshader")
		for scan in ["grit","bump","deposits","flaking","flaking_n","flaking_arm"]:
			mat.set_shader_parameter(scan,b.palette.surface.get_shader_parameter(scan))
		b.palette.lamp_seat = mat
	if not b.palette.meshes.has(foot):
		var f := F.new()
		var count := 6 if station else 4
		_socket(f,RADIUS+extra,count)
		_casting(f,extra,count)
		b.palette.meshes[foot] = f.mesh()
	# Keep each rust run under its own lug when turning the assembly.
	var axis := Basis(Y,TAU*float(hash(p)&255)/256.)
	var size := Vector3(1.,1.41 if station else 1.,1.)
	b.part(foot,p,size,Color.WHITE,"lamp_seat",axis)
	var spread := 1.89 if station else 1.54
	b.footprint(p,spread,spread,.83,1.,0.,Vector2.ONE*(2.*(RADIUS+extra)))

static func _socket(f: F, r: float, bolts: int) -> void:
	const STEPS := 96
	f.paint(Color.WHITE,.74,STONE)
	f.turned(Vector3.ZERO,[Vector2(r,-.022),Vector2(r,.004),Vector2(r-.003,.04),
		Vector2(r-.006,.047),Vector2(r-.013,.052),Vector2(r-.038,.054),
		Vector2(r-.069,.054),Vector2(r-.11,.054)],STEPS)
	# Only the exposed arris spalls. The top under the iron stays level.
	for i in f._pos.size():
		var j := i%(STEPS+1)%STEPS
		var angle := TAU*j/STEPS
		var pt := f._pos[i]
		var radial := Vector3(cos(angle),0,sin(angle))
		f._uv[i] = Vector2(float(i%(STEPS+1))*bolts/STEPS,1.8*(pt.y+r-pt.dot(radial)))
		var edge := smoothstep(r-.04,r-.016,pt.dot(radial))
		var grain := float(hash(j*127)&255)/255.
		var chip := smoothstep(.59,.97,grain)*edge
		var crown := smoothstep(.006,.039,pt.y)
		pt -= radial*edge*(.004*grain+chip*.008*crown)
		pt.y -= chip*.016*crown
		f._pos[i] = pt
		f._nor[i] = (f._nor[i]+radial.cross(Y)*edge*(.28*sin(9.3*j)-.47*chip)).normalized()
		var colour := Color.WHITE.lerp(Color(.44,.41,.32),chip)
		var run := pow(maxf(cos(angle*bolts),0.),32.)*(.59+.35*sin(angle*5.+.6))
		colour = colour.lerp(Color(.69,.23,.085),run)
		var damp := smoothstep(.001,.029,pt.y)*smoothstep(r-.09,r-.044,pt.dot(radial))
		f._col[i] = colour.lerp(Color(.14,.155,.124),1.-damp)

static func _casting(f: F, extra: float, bolts: int) -> void:
	# Black bedding compound, rolled lip, concave skirt and collar.
	f.paint(Color("252422").srgb_to_linear(),.65,HARDWARE)
	f.turned(Vector3.ZERO,[Vector2(.31+extra,.049),Vector2(.307+extra,.062)],48)
	f.paint(Color("2d3438").srgb_to_linear(),.47,SKIRT)
	var profile := [Vector2(.305,.058),Vector2(.319,.06),Vector2(.323,.064),
		Vector2(.323,.075),Vector2(.319,.079),Vector2(.295,.082),Vector2(.284,.087),
		Vector2(.279,.097),Vector2(.278,.112),Vector2(.273,.118),Vector2(.252,.128),
		Vector2(.231,.143),Vector2(.215,.161),Vector2(.211,.174),Vector2(.217,.178),
		Vector2(.217,.187),Vector2(.213,.191),Vector2(.206,.192),Vector2(.186,.207)]
	for k in profile.size(): profile[k].x += extra
	var first := f._pos.size()
	f.turned(Vector3.ZERO,profile,48)
	# Follow the curved casting in metres. An integer number of repeats
	# around the shoe keeps the grain unbroken over the seam.
	var arc := 0.
	for k in profile.size():
		if k>0: arc += profile[k].distance_to(profile[k-1])
		for j in 49:
			f._uv[first+k*49+j] = Vector2(j*bolts/48.,arc*2.43)
	for j in bolts:
		var angle := TAU*j/bolts
		var radial := Vector3(cos(angle),0,sin(angle))
		var bolt := radial*(.309+extra)
		f.paint(Color("33373a").srgb_to_linear(),.47,HARDWARE)
		f.soft_box(bolt+Y*.08,Vector3(.079,.056,.072),.008,Basis(Y,-angle))
		f.paint(Color("624331").srgb_to_linear(),.55,HARDWARE)
		f.rod(bolt+Y*.107,bolt+Y*.113,.029,-1.,12)
		f.paint(Color("694938").srgb_to_linear(),.48,HARDWARE)
		f.turned(bolt,[Vector2(.024,.112),Vector2(.024,.132),
			Vector2(.021,.135),Vector2(.009,.135)],6,Basis(Y,angle+j*.46))
		f.paint(Color("493933").srgb_to_linear(),.52,HARDWARE)
		f.rod(bolt+Y*.134,bolt+Y*.145,.012,.01,10)
		f.rod(bolt+Y*.139,bolt+Y*.141,.0126,-1.,10)
