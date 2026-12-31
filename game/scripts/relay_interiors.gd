class_name RelayInteriors
extends Node3D
const Cargo=preload("res://scripts/cargo_list.gd")
const Bay=preload("res://scripts/bay_dressing.gd")
## The walkable spaces of Dock 3 beyond the hangar floor, built in station-local coordinates:
##   concourse (behind the hangar's back wall): customs arches, the Last Light cantina, a market row,
##   an info terminal, the jobs board, a holo-sculpture and the lift lobby;
##   the dock control gallery behind the big window over the hangar;
##   a glass observation deck on the hangar roof, looking out at the wheel and the planet.
## Gameplay (NPCs, dialogue, jobs) lives in ShoreLeave; this script only builds and exposes anchor points.

const Optics = preload("res://scripts/relay_lighting.gd")
const Wing=preload("res://scripts/relay_wings.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Signs=preload("res://scripts/relay_signmaker.gd")
const Works=preload("res://scripts/relay_works.gd")
const Furniture=preload("res://scripts/relay_furniture.gd")
const DARK:=Color("17232f")
const STEEL:=Color("8999a8")
const AMBER:=Color("ffbc64")
const ICE:=Color("80d6e3")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var wing:Wing
var st: Station
var pt := {}                  # named anchor points (station-local) for gameplay
var doors: Array = []         # auto doors: {leaves: [[node, closed_pos, open_pos]], at: Vector3 (local), r, k}
var arches: Array = []        # customs scanner arches: {at, plane_mat, t}
var holo: Node3D              # rotating sculpture in the concourse
var glass_mat: StandardMaterial3D
var on_door: Callable          # set by ShoreLeave: sound when a door starts to open
const MASK := 0xFFFFF & ~4    # station lights never reach the ship interior (render layer 3)

# concourse box
const CX := 64.0
const CZ0 := 118.0
const CZ1 := 209.0
const CY0 := -205.0
const CY1 := -181.0
# control gallery
const GZ0 := 192.0
const GY1 := -142.0

func build(s: Station, H: Material, D: Material, LINER: Material, rng: RandomNumberGenerator, loading = null) -> void:
	st = s
	glass_mat = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.55, 0.7, 0.85, 0.12); glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.metallic = 0.6; glass_mat.roughness = 0.04; glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	# Indoors the same panels are painted, cleaned every night and set by people who cared about the joints.
	LINER = LINER.duplicate()
	var calm := {"metal": .12, "rough": .56, "grime": .14, "wear": .06, "macro_var": .03, "groove": 1.1, "lights": 0., "fittings": 0., "traffic": .35}
	for k in calm: LINER.set_shader_parameter(k, calm[k])
	_concourse(H, D, LINER, rng)
	if loading: await loading.step()
	_gallery(H, D, LINER)
	if loading: await loading.step()
	wing=Wing.new()
	add_child(wing)
	await wing.build(self, loading)
	# (the old rooftop observation deck is gone: the trade canyon floor sits there now)
	for l in find_children("*", "Light3D", true, false): (l as Light3D).light_cull_mask = MASK

# ------------------------------------------------------------------ shared helpers
func _omni(p: Vector3, col: Color, e: float, r: float, sh := false) -> OmniLight3D:
	var o := Kit.omni(self, p, col, e, r, sh)
	o.light_specular = 0.2; o.light_cull_mask = MASK
	o.omni_attenuation = .54 if r >= 20.0 else .8
	o.light_volumetric_fog_energy = .15
	return o

enum Optic { CHANNEL, CEILING, MONITOR, BACKLIGHT, PENDANT }

func _emit(col: Color, e: float, extent: Vector3, optic := Optic.CHANNEL, page := 0) -> ShaderMaterial:
	var lens := Mats.sm("relay_luminaire", {"tint":col, "power":e, "extent":extent, "optic":optic, "page":page})
	if optic == Optic.MONITOR:
		lens.set_shader_parameter("panel_faces", preload("res://assets/ui/panel_faces.png"))
	return lens

## Sliding door: two leaves that part sideways (along the x axis) inside a wall at z, opening when someone is near.
func _door(c: Vector3, half_w: float, h: float, mat: Material, light_mat: Material) -> void:
	var leaves := []
	for s in [-1.0, 1.0]:
		var body := AnimatableBody3D.new(); body.sync_to_physics = false
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(half_w, h, 0.4); cs.shape = bs; body.add_child(cs)
		Kit.box(body, Vector3(half_w, h, 0.4), mat, Vector3.ZERO, Vector3.ZERO, 0.03)
		var stripe := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(0.12, h * 0.8, 0.44); sm.material = light_mat; stripe.mesh = sm
		stripe.position = Vector3(-s * (half_w * 0.5 - 0.3), 0, 0); body.add_child(stripe)
		# Wing doors already carry their own panels in relay_wings.
		if h==Station.DOOR_H:_hangar_leaf(body,s,half_w,h)
		var closed := c + Vector3(s * half_w * 0.5, h * 0.5, 0)
		body.position = closed; add_child(body)
		leaves.append([body, closed, closed + Vector3(s * (half_w - 0.4), 0, 0)])
	doors.append({"leaves": leaves, "at": c + Vector3(0, 1.0, 0), "r": maxf(half_w * 1.6, 6.0), "k": 0.0})

func _hangar_leaf(body:Node3D,side:float,w:float,h:float):
	# Both pressure faces ride on the same sliding leaf. Keep the orange
	# edge warning and leave the central meeting plane entirely clear.
	var f:=Forge.new()
	for face in [-1.,1.]:
		f.at=Transform3D(Basis(Y,PI if face<0. else 0.),Vector3(0,-h*.5,.199*face))
		var outwards:float=side*face
		var seam:float=-outwards*w*.5
		f.paint(DARK,.42,.57)
		for dist in [.085,.507,w-.167]:
			f.bevel(Vector3(seam+dist*outwards,h*.5,.017),Vector3(.143,h-.051,.047))
		for i in 6:
			var y:=h*(i+.5)/6.
			var rail:=Vector3(.152*outwards,y,.033)
			f.paint(STEEL,.37,.69)
			f.bevel(rail,Vector3(w-.976,.133,.098))
			for s in [-1.,1.]:
				var cleat:=rail+X*(w*.5-.691)*float(s)
				f.paint(DARK,.47,.48)
				f.bevel(cleat,Vector3(.342,.493,.139))
				f.paint(STEEL,.32,.69)
				for dy in [-.143,.143]:
					var bolt:=cleat+Vector3(0,dy,.069)
					f.rod(bolt,bolt+Z*.036,.058,-1.,6)
			f.paint(AMBER,.41,.12,.71)
			for j in 3:
				f.box(rail+Vector3((j-1)*.159,0,.053),Vector3(.079,.118,.015),Basis(Z,outwards*.41))
		for s in [-1.,1.]:
			var centre:=Vector3(.158*outwards,h*.5+2.*s,.039)
			f.paint(DARK,.43,.54)
			f.ring(centre,Z,.676,.084,32,6)
			f.paint(STEEL,.36,.65)
			f.ring(centre+Z*.029,Z,.549,.029,32,5)
			for j in 8:
				var axis:=Basis(Z,TAU*j/8.)
				var pin:=centre+axis.y*.677+Z*.059
				f.rod(pin,pin+Z*.035,.046,-1.,6)
			f.paint(AMBER,.36,.19,1.2)
			for j in 2:
				f.box(centre+Vector3((.122+j*.112)*outwards,0,.02),Vector3(.052,.327,.046))
		for j in 20:
			var rib:=Vector3((j-9.5)*.361+.158*outwards,.363,.035)
			f.paint(DARK,.51,.43)
			f.bevel(rib,Vector3(.314,.397,.083),Basis.IDENTITY,.014)
			f.paint(STEEL,.4,.66)
			f.box(rib+Z*.044,Vector3(.183,.033,.011))
	f.place(body,"PressureFrame",Works.lit([]),119.,true)

## Called every frame by ShoreLeave with the player's station-local position.
func tick(delta: float, player_local: Vector3, has_player: bool) -> void:
	wing.tick(delta,player_local)
	for d in doors:
		# Hysteresis stops the leaves chattering at the threshold. The sensor
		# also covers someone jumping alongside either open edge.
		var local:Vector3=player_local-d.at
		var radius:float=d.r+(.75 if d.k>0. else 0.)
		var want:=1. if has_player and local.length_squared()<radius*radius else 0.
		var k: float = move_toward(d.k, want, delta * 1.6)
		if k != d.k:
			if want > 0.5 and d.k == 0.0 and on_door.is_valid(): on_door.call(d.at)
			d.k = k
			var e := k * k * (3.0 - 2.0 * k)
			for lf in d.leaves: (lf[0] as Node3D).position = (lf[1] as Vector3).lerp(lf[2], e)
	for a in arches:
		if a.t <= 0.: continue
		a.t = maxf(0.0, float(a.t) - delta)
		(a.plane as ShaderMaterial).set_shader_parameter("pulse", float(a.t))
	if holo:
		holo.rotate_y(delta * float(holo.get_meta("spin",.15)))

# ------------------------------------------------------------------ concourse
func _concourse(H: Material, D: Material, LINER: Material, rng: RandomNumberGenerator) -> void:
	var FLOOR := preload("res://scripts/relay_finish.gd").material("relay_concourse",0)
	var WALL := Mats.sm("relay_joinery", {"finish":2,"tint":Color(.49,.497,.506),"rough":.748})
	var PANEL := _emit(Color(0.9, 0.95, 1.0), 1.1, Vector3(14.,.4,14.), Optic.CEILING)
	var WARM := Color(1.0, 0.72, 0.42)
	var cz := (CZ0 + CZ1) * 0.5; var L := CZ1 - CZ0; var Hc := CY1 - CY0
	Kit.solid(self, Vector3(CX * 2 + 2, 2.0, L), FLOOR, Vector3(0, CY0 - 1.0, cz), Vector3.ZERO, 0.2)
	Kit.solid(self, Vector3(CX * 2 + 2, 2.0, L), D, Vector3(0, CY1 + 1.0, cz), Vector3.ZERO, 0.2)
	for s in [-1.0, 1.0]:
		for q in [Vector2(CZ0,195.),Vector2(203.,CZ1)]:
			Kit.solid(self,Vector3(2.,Hc,q.y-q.x),WALL,Vector3(s*(CX+1.),(CY0+CY1)*.5,(q.x+q.y)*.5))
	Wing.wall(self,false,WALL)
	# ceiling light grid, wall light bands, a skirting glow
	var pls := []
	for ix in 6:
		for iz in 4:
			pls.append(Transform3D(Basis().scaled(Vector3(14.0, 0.4, 14.0)), Vector3(-50.0 + ix * 20.0, CY1 - 0.3, CZ0 + 14.0 + iz * 21.0)))
	Kit.multi(self, Kit.unit_box(), PANEL, pls, false)
	for s in [-1.0, 1.0]:
		for q in [Vector2(CZ0+2.,195.),Vector2(203.,CZ1-2.)]:
			var strip := Vector3(.3,.5,q.y-q.x)
			Kit.box(self,strip,_emit(WARM,1.6,strip),Vector3(s*(CX-.2),CY0+3.2,(q.x+q.y)*.5),Vector3.ZERO,.02,false)
	# The luminaires sit below the louvres. Let the blades define the
	# pools of light, leaving the flanking shopfronts free to set their hue.
	for x: float in [-50., -10., 10., 50.]:
		_omni(Vector3(x,CY1-2.,153.),Color("cbdcec"),2.19,37.).light_specular = .045
		_omni(Vector3(x,CY1-2.,195.),Color("cbdcec"),1.89,36.).light_specular = .045
	Optics.beam(self,Vector3(-10,CY1-1.48,195),Vector3(1,CY0,195),
			Color("e1f2ff"),10.93,42.,34.,1.09,35.)
	Optics.beam(self,Vector3(10,CY1-1.48,153),Vector3(-4,CY0,162),
			Color("fff0d7"),11.36,45.,30.,1.15,34.)
	Optics.beam(self,Vector3(30,CY1-1.48,195),Vector3(23,CY0,193),
			Color("ffdfac"),8.65,36.,31.,.96,27.)
	Optics.beam(self,Vector3(30,CY1-1.48,153),Vector3(39,CY0,159),
			Color("c6dcff"),6.3,42.,42.)
	Optics.beam(self,Vector3(-30,CY1-1.48,195),Vector3(-17,CY0,186),
			Color("ffdfb3"),8.32,38.,29.,.92,28.)
	for side: float in [-1.,1.]:
		Optics.beam(self,Vector3(side*30,CY1-1.48,132),Vector3(side*31,CY0+2.,122),
				Color("d7e6fa"),6.52,36.,50.)
	# The transfer lift is visible through the scanner. Keep its sill
	# readable between the brighter pools cast by the two wings.
	Optics.strip(self,Vector3(0,CY0+5.76,119.6),Vector3(0,CY0,122.),
			Vector2(6.5,.18),Color("8ddafa"),3.37,10.)
	Optics.strip(self,Vector3(30.,CY0+6.21,119.11),Vector3(30.,CY0,118.93),
			Vector2(8.41,.15),Color("ffdda7"),1.28,7.)
	# doorway from the hangar: sliding doors in the wall at z 212
	var DOORM := Mats.sm("hull", {"base_col": Color(0.6, 0.6, 0.62), "alt_col": Color(0.5, 0.5, 0.52), "accent_col": Color(1.0, 0.55, 0.15), "accent": 0.06, "scale": 0.4, "grime": 0.3, "wear": 0.4, "metal": 0.5, "rough": 0.4, "world_space": true, "groove": 1.0})
	_door(Vector3(0, CY0, Station.HALL_Z0 - Station.WALL_T * 0.5), Station.DOOR_HW, Station.DOOR_H, DOORM, _emit(Color(1.0, 0.6, 0.2), 5.0, Vector3(.12,Station.DOOR_H*.8,.44)))
	pt["door_hall"] = Vector3(0, CY0, Station.HALL_Z0 + 8.0)
	pt["door_conc"] = Vector3(0, CY0, CZ1 - 8.0)
	# customs: three scanner arches and a booth
	for i in 3:
		var ax := -12.0 + i * 12.0; var az := 196.0
		for s in [-1.0, 1.0]:
			Kit.solid(self, Vector3(0.8, 4.2, 1.2), D, Vector3(ax + s * 2.4, CY0 + 2.1, az), Vector3.ZERO, 0.1)
		Kit.box(self, Vector3(5.6, 0.7, 1.4), D, Vector3(ax, CY0 + 4.5, az), Vector3.ZERO, 0.1)
		var bank:=Vector3(2.76,.028,.162)
		Kit.box(self,bank,_emit(Color("a1edff"),1.94,bank),Vector3(ax,CY0+4.044,az+.62),Vector3.ZERO,.0,false)
		Optics.strip(self,Vector3(ax,CY0+4.,az+.62),Vector3(ax,CY0,az+.62),
				Vector2(3.75,.17),Color("6fe4ff"),4.65,6.7)
		var pm := Mats.sm("relay_scanner")
		var qm := QuadMesh.new(); qm.size = Vector2(4.0, 4.0); qm.material = pm
		var pl := MeshInstance3D.new(); pl.mesh = qm; pl.position = Vector3(ax, CY0 + 2.0, az); add_child(pl)
		arches.append({"at": Vector3(ax, CY0, az), "plane": pm, "t": 0.0})
	Kit.solid(self, Vector3(6.0, 1.1, 2.2), WALL, Vector3(24.0, CY0 + 0.55, 196.0), Vector3.ZERO, 0.1)
	Kit.box(self, Vector3(6.2, 0.1, 2.4), D, Vector3(24.0, CY0 + 1.15, 196.0), Vector3.ZERO, 0.05)
	_customs_display(Vector3(24.0,CY0+1.6,195.2))
	Signs.customs(self,Vector3(24.,CY0+5.2,197.2))
	pt["customs"] = Vector3(24.0, CY0, 197.8)
	pt["arch_z"] = Vector3(0, CY0, 196.0)
	# centre: holo-sculpture of the High Council seal on a plinth, benches round it
	Kit.solid(self, Vector3(8.0, 1.0, 8.0), WALL, Vector3(0, CY0 + 0.5, 158.0), Vector3.ZERO, 0.3)
	holo = Node3D.new(); holo.position = Vector3(0, CY0 + 7.0, 158.0); add_child(holo)
	# A single cyan core and the two different tints of the hanging ring.
	_omni(Vector3(0,CY0+6.4,158.),Color("6bcbff"),4.27,15.).light_specular = .18
	Optics.beam(self,Vector3(-8.06,CY0+15.96,166.06),Vector3(-4,CY0,160),
			Color("ffce93"),5.37,24.,28.)
	Optics.beam(self,Vector3(8.06,CY0+15.96,149.94),Vector3(4,CY0,156),
			Color("b8dfff"),5.25,23.,32.)
	for a in 4:
		var ang := a * TAU / 4.0 + PI / 4.0
		Kit.solid(self, Vector3(4.0, 0.5, 1.0), WALL, Vector3(cos(ang) * 8.0, CY0 + 0.25, 158.0 + sin(ang) * 8.0), Vector3(0, -rad_to_deg(ang) + 90.0, 0), 0.1)
		pt["bench_%d" % a] = Vector3(cos(ang) * 8.0, CY0, 158.0 + sin(ang) * 8.0)
	_cantina(WALL, D, WARM)
	_market(WALL, D, rng)
	# One working berth flanked by the transfer directories in relay_outfit.
	pt["lift_conc"] = Vector3(0, CY0, CZ0 + 3.0)
	# The wall rib at x=30 is behind the load-bearing display frame.
	# Keep the interactive point, fascia, lettering and collider in one frame.
	var fascia:=Vector3(30.,CY0+3.6,CZ0+1.68)
	Kit.solid(self, Vector3(9.0, 5.0, 0.3), _emit(Color(0.15, 0.26, 0.37), .72, Vector3(9.,5.,.3), Optic.BACKLIGHT), fascia-Z*.15, Vector3.ZERO, 0.02)
	_notice_frame(fascia)
	Kit.label(self, "RELAY JOBS BOARD", fascia+Y*2.+Z*.05, 220, Color(1.0, 0.85, 0.5), 2.0)
	var jobs := ["MANIFEST LOST NEAR PAD 5 · ASK DOCK CHIEF", "TEA CRATE STRANDED ON PAD 1 · THE LAST LIGHT", "PILOT SEEKS A LISTENER · OBSERVATION DECK", "RELAY ARCHIVE: 6 TERMINALS · HISTORY SOCIETY"]
	for i in jobs.size():
		var line:=Kit.label(self, "◆ " + jobs[i], fascia+Y*(1.-i*.75)+Z*.05, 110, Color(0.85, 0.92, 1.0), 1.6)
		line.pixel_size=.00246
	pt["jobs"] = fascia-Y*3.6+Z*2.2
	_directory(Vector3(-16.,CY0,186.))
	pt["info"] = Vector3(-16.0, CY0, 187.6)
	pt["arch_conc"] = Vector3(-46.0, CY0, CZ0 + 2.0)       # archive terminal 2 (concourse)
	_terminal(pt["arch_conc"] + Vector3(0, 0, -1.4), 0.0)

func _customs_display(p:Vector3):
	var tilt:=Basis(X,deg_to_rad(-15.))
	var span:=Vector3(1.2,.8,.06)
	Kit.box(self,span,_emit(Color(.4,.85,1.),2.12,span,Optic.MONITOR,10),p,Vector3(-15,0,0),.014,false)
	var f:=Forge.new()
	f.paint(DARK,.41,.38)
	f.bevel(-Z*.052,Vector3(1.303,.89,.123),Basis.IDENTITY,.029)
	for s in [-1.,1.]:
		f.paint(Color("253543"),.32,.65)
		f.bevel(X*s*.62,Vector3(.057,.861,.089),Basis.IDENTITY,.011)
		f.bevel(Y*s*.417,Vector3(1.21,.046,.088),Basis.IDENTITY,.009)
		f.paint(STEEL,.26,.61)
		f.box(X*s*.596+Z*.042,Vector3(.003,.792,.005))
		f.box(Y*s*.399+Z*.041,Vector3(1.185,.003,.004))
		for t in [-1.,1.]:
			var screw:=Vector3(s*.623,t*.403,.044)
			f.paint(DARK,.46,.25)
			f.rod(screw,screw+Z*.002,.011,.011,16)
			f.paint(STEEL,.28,.81)
			f.rod(screw+Z*.002,screw+Z*.005,.007,.006,6)
		f.paint(DARK,.34,.53)
		f.bevel(Vector3(.39*s,-.31,-.165),Vector3(.103,.335,.093),Basis(X,deg_to_rad(15.)),.014)
	f.paint(Color("bd702b"),.43,.25)
	for j in 3:
		f.box(Vector3(.509+j*.018,-.418,.045),Vector3(.009,.018,.002),Basis(Z,-.44))
	var mat:=Mats.tubes(Works.lit([]),[[Vector3(-.56,-.376,.061),Vector3(.56,-.376,.061),.017,.21,ICE,1.54]])
	f.place(self,"DeclarationConsole",mat,66.).transform=Transform3D(tilt,p)

func _notice_frame(p:Vector3):
	var f:=Forge.new()
	for side:float in [-1.,1.]:
		var base:=X*side*3.82
		f.paint(DARK,.41,.45)
		f.bevel(base-Z*.37,Vector3(.23,5.09,.19))
		for y:float in [-1.86,1.86]:
			var mount:=base+Y*y
			f.bevel(mount-Z,Vector3(.184,.22,1.29))
			f.bevel(mount-Z*1.628,Vector3(.52,.71,.095))
			f.paint(STEEL,.33,.64)
			f.rod(mount-Z*.41,mount-Z*1.61-Y*.67,.057)
			f.paint(DARK,.41,.45)
	for s in [-1.,1.]:
		f.paint(DARK,.47,.48)
		f.bevel(Vector3(s*4.52,0,-.106),Vector3(.194,5.2,.341))
		f.bevel(Vector3(0,s*2.504,-.112),Vector3(9.08,.182,.324))
		f.paint(STEEL,.35,.68)
		for j in 7:
			var stud:=Vector3(s*4.52,(j-3)*.799,.06)
			f.rod(stud,stud+Z*.019,.041,-1.,6)
		f.paint(AMBER,.35,.2,1.26)
		f.box(Vector3(s*4.379,0,.015),Vector3(.029,4.68,.033))
	for j in 4:
		var row:=Vector3(0,1.-j*.75,.006)
		f.paint(DARK,.46,.24)
		f.bevel(row,Vector3(8.276,.664,.034))
		f.paint(ICE if j%2 else AMBER,.41,.17,.93)
		f.box(row-X*4.005+Z*.019,Vector3(.052,.425,.021))
	f.paint(ICE,.37,.26,1.1)
	f.box(Y*1.469+Z*.012,Vector3(8.17,.034,.012))
	f.place(self,"NoticeFrame",Works.lit([]),119.).position=p

func _directory(p:Vector3):
	Kit.col_box(self,Vector3(1.2,2.4,1.2),p+Y*1.2)
	Kit.col_box(self,Vector3(1.,1.4,.06),p+Vector3(0,1.8,.62),Vector3(-10,0,0))
	var f:=Forge.new()
	f.paint(DARK,.4,.51)
	f.bevel(Y*.054,Vector3(1.19,.108,1.19))
	f.bevel(Vector3(0,.578,-.014),Vector3(1.12,.984,1.139))
	f.bevel(Vector3(0,1.649,-.084),Vector3(1.13,1.517,.896))
	f.paint(STEEL,.31,.71)
	f.bevel(Y*.167,Vector3(1.148,.074,1.155))
	for j in 9:
		f.box(Vector3(0,.329+j*.062,.558),Vector3(.843,.024,.027),Basis(X,-.4))
	f.paint(ICE,.37,.11,.93)
	f.box(Vector3(0,.946,.557),Vector3(.921,.016,.011))
	f.at=Transform3D(Basis(X,deg_to_rad(-10.)),Vector3(0,1.8,.62))
	f.paint(STEEL,.37,.66)
	f.bevel(-Z*.076,Vector3(1.161,1.546,.275))
	f.paint(DARK,.38,.35)
	f.bevel(Z*.047,Vector3(1.078,1.49,.054))
	preload("res://scripts/prop_print.gd").display(f,7,Vector3(0,-.383,.076),.946,.5)
	var destinations:=["D0   Arrivals","D1   Dock control","M2   Trade canyon","R3   Gardens"]
	for j in destinations.size():
		var row:=Vector3(0,.552-j*.176,.076)
		f.paint(Color("254050"),.43,.2)
		f.panel(row,Vector2(.943,.165))
		f.paint(AMBER if j==0 else ICE,.41,.18,1.09)
		f.panel(row-X*.428+Z*.001,Vector2(.019,.11))
		var label:=Kit.label(self,destinations[j],p+f.at*(row+Z*.004),56,ICE,1.36,Vector3(-10,0,0))
		label.pixel_size=.00137
		label.visibility_range_end=21.
	f.place(self,"Directory",Works.lit([]),0.,true).position=p
	Kit.label(self,"RELAY DIRECTORY",p+Vector3(0,2.71,.62),120,ICE,1.61).pixel_size=.00141

func _terminal(p: Vector3, yaw: float) -> void:
	var n := Node3D.new(); n.position = p; n.rotation_degrees.y = yaw; add_child(n)
	Kit.col_box(n,Vector3(.9,1.1,.5),Y*.55)
	Kit.col_box(n,Vector3(.8,.5,.05),Vector3(0,1.25,.12),Vector3(-25,0,0))
	var f:=Forge.new()
	f.paint(DARK,.39,.47)
	f.bevel(Y*.057,Vector3(.9,.114,.5))
	f.bevel(Vector3(0,.57,-.021),Vector3(.834,.949,.434))
	f.paint(STEEL,.42,.56)
	f.bevel(Vector3(0,.549,.193),Vector3(.708,.784,.029))
	f.paint(DARK,.48,.39)
	for j in 7:
		f.box(Vector3(0,.263+.042*j,.213),Vector3(.486,.018,.021),Basis(X,-.32))
	f.bevel(Vector3(0,.773,.219),Vector3(.463,.117,.035))
	f.paint(AMBER,.38,.23,.94)
	f.box(Vector3(0,.784,.24),Vector3(.342,.008,.01))
	for s in [-1.,1.]:
		var rail:=Vector3(.385*s,0,.208)
		f.paint(STEEL,.34,.64)
		f.rod(rail+Y*.103,rail+Y*1.058,.027,-1.,9)
		f.paint(AMBER,.39,.18,.91)
		f.rod(rail+Y*.592,rail+Y*.708,.029,-1.,10,false)
	f.at=Transform3D(Basis(X,deg_to_rad(-25.)),Vector3(0,1.25,.12))
	f.paint(STEEL,.32,.74)
	f.bevel(-Z*.014,Vector3(.871,.556,.099))
	f.paint(DARK,.4,.37)
	f.bevel(Z*.035,Vector3(.837,.526,.022))
	preload("res://scripts/prop_print.gd").display(f,8,Vector3(-.071,.016,.048),.608,.416)
	Furniture.reader(f,Vector3(.316,.024,.048),Basis.IDENTITY,AMBER)
	f.paint(ICE,.38,.1,.86)
	for j in 3:
		f.rod(Vector3(.26+j*.055,-.188,.044),Vector3(.26+j*.055,-.188,.056),.012,-1.,10)
	f.place(n,"ArchiveReader",Works.lit([]),84.,true)
	Kit.label(n,"ARCHIVE",Vector3(0,1.62,.2),60,Color(1.,.85,.55),2.).pixel_size=.0023

func _cantina(WALL: Material, D: Material, WARM: Color) -> void:
	# THE LAST LIGHT: a warm, low-lit bar in the concourse's port wing
	var x0 := -CX; var x1 := -28.0; var z0 := 136.0; var z1 := 188.0
	# The bar and shelving run along Z. The low bench plinths run across X.
	var WOOD := Mats.sm("relay_joinery", {"grain_axis":3,"tint":Color(.323,.194,.111),"rough":.427})
	var plinth := Mats.sm("relay_joinery", {"grain_axis":1,"tint":Color(.278,.152,.088),"rough":.502})
	var stone := Mats.sm("relay_joinery", {"finish":3,"tint":Color(.169,.155,.147),"rough":.314})
	# walls with a wide entrance facing the promenade
	_return_wall(WALL,Vector3((x0+x1)*.5,CY0+3.5,z0),Vector3(x1-x0,7.,.6))
	Kit.solid(self, Vector3(x1 - x0, 7.0, 0.6), WALL, Vector3((x0 + x1) * 0.5, CY0 + 3.5, z1), Vector3.ZERO, 0.1)
	Kit.solid(self, Vector3(0.6, 7.0, 16.0), WALL, Vector3(x1, CY0 + 3.5, z0 + 8.0), Vector3.ZERO, 0.1)
	Kit.solid(self, Vector3(0.6, 7.0, 18.0), WALL, Vector3(x1, CY0 + 3.5, z1 - 9.0), Vector3.ZERO, 0.1)
	Kit.box(self, Vector3(x1 - x0, 0.6, z1 - z0), D, Vector3((x0 + x1) * 0.5, CY0 + 7.2, (z0 + z1) * 0.5), Vector3.ZERO, 0.05)
	var sign:=Vector3(x1+.35,CY0+8.4,(z0+z1)*.5)
	Signs.last_light(self,sign)
	for offset:float in [-3.2,3.2]:
		var spill:=_omni(sign+Vector3(.19,-.21,offset),Signs.ROSE,.88,5.9)
		spill.distance_fade_enabled=true
		spill.distance_fade_begin=32.
		spill.distance_fade_length=19.
	# bar counter along the far wall, shelves and bottles behind
	var bx := -56.0
	var face:=Mats.tubes(WOOD.duplicate() as ShaderMaterial,[[Vector3(.784,-.25,-15.),Vector3(.784,-.25,15.),.029,1.13,WARM,3.3]])
	Kit.solid(self, Vector3(1.4, 1.1, 30.0), face, Vector3(bx, CY0 + 0.55, 162.0), Vector3.ZERO, 0.05)
	Kit.solid(self, Vector3(1.7, 0.08, 30.4), stone, Vector3(bx, CY0 + 1.14, 162.0), Vector3.ZERO, 0.02)
	Kit.box(self, Vector3(0.08, 0.06, 30.0), _emit(WARM, 1.6, Vector3(.08,.06,30.)), Vector3(bx + 0.75, CY0 + 0.3, 162.0), Vector3.ZERO, 0.0, false)
	# The extrusion is inset in a black rebate, captured by brass splices.
	var trim:=Forge.new()
	trim.paint(Color("281812"),.42,.55)
	trim.box(-X*.048,Vector3(.033,.111,30.))
	for s in [-1.,1.]:
		trim.paint(Color("af7649"),.26,.76)
		trim.bevel(Y*s*.038,Vector3(.092,.018,30.),Basis.IDENTITY,.004)
		trim.paint(Color("493127"),.38,.43)
		trim.box(Y*s*.029+X*.041,Vector3(.008,.009,30.))
	for j in 31:
		var splice:=Vector3(.044,0,j-15)
		trim.paint(Color("835137"),.3,.69)
		trim.bevel(splice,Vector3(.014,.094,.037),Basis.IDENTITY,.004)
		for s in [-1.,1.]:
			var bolt:Vector3=splice+Y*s*.035
			trim.paint(Color("c7a979"),.32,.73)
			trim.rod(bolt+X*.006,bolt+X*.01,.006,.005,6)
	var rail_mat:=Mats.tubes(Works.lit([]),[[Vector3(.045,0,-15),Vector3(.045,0,15),.022,.35,WARM,1.65]])
	trim.place(self,"BrassLightRail",rail_mat,42.).position=Vector3(bx+.75,CY0+.3,162.)
	var bottles := []
	var rngb := RandomNumberGenerator.new(); rngb.seed = 77
	# the back bar: a dark wood wall close behind the bartender, lit shelves of bottles, a mirror strip
	var BACK := Mats.sm("relay_joinery", {"grain_axis":2,"tint":Color(.226,.122,.079),"rough":.533})
	var shelves:=[]
	for row in 3:
		var h:=1.39+row*.62-2.1
		shelves.append([Vector3(.558,h,-14.),Vector3(.558,h,14.),.017,.96,Color("ffbc75"),4.7])
	Mats.tubes(BACK,shelves)
	for material in [WOOD,face,plinth,BACK]:
		material.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_1.png"))
	Kit.solid(self, Vector3(0.4, 4.2, 31.0), BACK, Vector3(-59.9, CY0 + 2.1, 162.0), Vector3.ZERO, 0.03)
	Kit.box(self, Vector3(0.05, 0.9, 29.0), Mats.solid(Color(0.5, 0.45, 0.4), 0.05, 1.0), Vector3(-59.68, CY0 + 3.55, 162.0), Vector3.ZERO, 0.0)
	Kit.solid(self, Vector3(0.7, 0.95, 29.0), WOOD, Vector3(-59.35, CY0 + 0.475, 162.0), Vector3.ZERO, 0.03)
	var rail_light:=_emit(Color("ffbc75"),1.21,Vector3(.04,.03,28.))
	for row in 3:
		Kit.box(self, Vector3(0.36, 0.05, 28.0), WOOD, Vector3(-59.5, CY0 + 1.35 + row * 0.62, 162.0), Vector3.ZERO, 0.0)
		Kit.box(self, Vector3(0.04, 0.03, 28.0), rail_light, Vector3(-59.33, CY0 + 1.39 + row * 0.62, 162.0), Vector3.ZERO, 0.0, false)
		for k in 34:
			var h := rngb.randf_range(0.25, 0.42)
			bottles.append(Transform3D(Basis().scaled(Vector3(0.11, h, 0.11)), Vector3(-59.5, CY0 + 1.38 + row * 0.62 + h * 0.5, 148.6 + k * 0.8 + rngb.randf_range(-0.15, 0.15))))
	preload("res://scripts/relay_serviceware.gd").new().build(self,bottles)
	pt["bartender"] = Vector3(-57.6, CY0, 164.0)
	pt["bar_front"] = Vector3(-53.6, CY0, 164.0)
	# A soft cross-key from the brass shade, missing the back-bar mirror.
	Optics.beam(self, Vector3(-55.88,CY0+3.17,164.8),Vector3(-57.53,CY0+1.44,164.),
			Color("ffdbad"),2.73,4.25,43.,.166,8.).light_specular = .08
	for k in 7:
		var sz := 151.0 + k * 3.4
		Kit.col_cylinder(self,.32,.8,Vector3(-54.3,CY0+.4,sz))
		pt["stool_%d" % k] = Vector3(-54.3, CY0, sz)
	# tables with benches
	for k in 4:
		var tx := -46.0 + (k % 2) * 9.0; var tz := 146.0 + (k / 2) * 26.0
		pt["table_%d" % k] = Vector3(tx, CY0, tz)
		Kit.col_box(self, Vector3(2.4, 0.08, 2.4), Vector3(tx, CY0 + 0.78, tz))
		Kit.solid(self, Vector3(0.3, 0.74, 0.3), D, Vector3(tx, CY0 + 0.37, tz), Vector3.ZERO, 0.0)
		for s in [-1.0, 1.0]:
			Kit.solid(self, Vector3(2.4, 0.45, 0.6), plinth, Vector3(tx, CY0 + 0.225, tz + s * 1.7), Vector3.ZERO, 0.04)
			pt["seat_%d_%d" % [k, int(s)]] = Vector3(tx, CY0, tz + s * 1.66)
		# Tableware already has close-up task lamps. Light the seats
		# obliquely from the wider shade, below the slatted ceiling.
		Optics.beam(self,Vector3(tx,CY0+3.13,tz),Vector3(tx+.47,CY0+.42,tz-.62),
				Color("ffc592"),1.82,5.45,49.,.36,7.8).light_specular = .085
	# The chandelier over the carpet has a large opal globe and a warm rim.
	Optics.strip(self,Vector3(-45.2,CY0+3.88,162.),Vector3(-45.2,CY0,162.),
			Vector2(3.25,2.86),Color("ffce91"),4.25,9.8)
	_omni(Vector3(-45.2,CY0+4.28,162.),Color("ffbc86"),1.53,13.7).light_specular = .04
	# Uplight from the annular chandelier on the slatted timber soffit.
	Optics.strip(self,Vector3(-45.2,CY0+5.18,162.),Vector3(-45.2,CY0+6.52,162.),
			Vector2(6.82,5.27),Color("ffab66"),1.19,5.34).light_specular = .038
	Optics.strip(self,Vector3(-55.12,CY0+.31,162.),Vector3(-54.2,CY0,162.),
			Vector2(25.6,.058),Color("ffb968"),.48,2.6).light_specular = .044
	for z: float in [144.5,179.5]:
		Optics.strip(self,Vector3(-45.,CY0+5.23,z),Vector3(-45.,CY0,z),
				Vector2(22.,.38),Color("ffbf95"),4.72,11.6)
	for k in 4:
		var lamp_z := 150. + k * 8.
		Kit.cyl(self,.18,.25,_emit(WARM,1.6,Vector3(.36,.25,.36),Optic.PENDANT),Vector3(-57.2,CY0+3.1,lamp_z),Vector3.ZERO,10)
		Optics.beam(self,Vector3(-57.2,CY0+2.93,lamp_z), Vector3(-59.32,CY0+1.6,lamp_z+.4),
				Color("ffbc72"),1.81,5.7,61.).light_specular = .046
	# Keep the sign's pink spill local to the entrance.
	Optics.strip(self,Vector3(-27.51,CY0+7.32,162.),Vector3(-32.,CY0,162.),
			Vector2(12.,.29),Color("ff799e"),3.81,13.)
	pt["cantina"] = Vector3(-40.0, CY0, 162.0)
	pt["arch_bar"] = Vector3(-62.5, CY0, 140.0)
	_terminal(Vector3(-62.8, CY0, 139.0), 90.0)

func _return_wall(wall:Material,centre:Vector3,size:Vector3):
	# The service fronts face the ceiling array. The reverse faces see
	# only its leading row, the side-wall strip and the lit concourse.
	var board:=wall.duplicate() as ShaderMaterial
	board.set_shader_parameter("concourse_panel",Vector4(centre.x,centre.y-CY0,centre.z-CZ0,size.y*.5))
	var body:=Kit.solid(self,size,board,centre,Vector3.ZERO,.1)
	body.add_to_group("concourse_returns")
	var trim:=Forge.new()
	var foot:=centre-Y*(size.y*.5)-Z*(size.z*.5)
	trim.paint(Color("304051"),.5,.26)
	trim.bevel(foot+Y*.145,Vector3(size.x-.09,.29,.071),Basis.IDENTITY,.012)
	trim.paint(Color("869199"),.4,.54)
	trim.bevel(foot+Y*.282-Z*.025,Vector3(size.x-.14,.033,.054),Basis.IDENTITY,.006)
	trim.bevel(foot+Y*(size.y-.067),Vector3(size.x-.13,.114,.089),Basis.IDENTITY,.012)
	trim.place(self,"PanelReturns",Works.lit([[centre-Z*(size.z*.5+6.)+Y*4.,16.,Color("deedff"),1.15]]),90.)

func _market(WALL: Material, D: Material, rng: RandomNumberGenerator) -> void:
	var cases:=Forge.new()
	var rails:=[]
	var stalls := [["GIDO'S CURIOS", Color(0.95, 0.55, 0.2)], ["NOODLES · 24H", Color(1.0, 0.3, 0.35)], ["PARTS & SPARES", Color(0.4, 0.85, 1.0)], ["STAR CHARTS", Color(0.6, 1.0, 0.55)]]
	var locations:=[]
	for i in stalls.size():
		var sx := 52.0; var sz := 140.0 + i * 15.0
		locations.append(Transform3D(Basis(Y,-PI*.5),Vector3(sx-6.,CY0,sz)))
		var sc: Color = stalls[i][1]
		Kit.solid(self, Vector3(4.0, 1.1, 8.0), WALL, Vector3(sx - 4.0, CY0 + 0.55, sz), Vector3.ZERO, 0.1)
		Kit.solid(self, Vector3(4.2, 0.08, 8.2), D, Vector3(sx - 4.0, CY0 + 1.14, sz), Vector3.ZERO, 0.02)
		_return_wall(WALL,Vector3(sx+3.,CY0+2.,sz),Vector3(6.,4.,9.))
		var awn := Mats.sm("relay_joinery", {"finish":1,"tint":sc*.7,"rough":.811})
		Kit.solid(self, Vector3(6.0, 0.15, 9.4), awn, Vector3(sx - 3.6, CY0 + 3.9, sz), Vector3(0, 0, -12), 0.02)
		var centre:=Vector3(sx-6.75,CY0+4.8,sz)
		Signs.stall(cases,self,centre,stalls[i][0],sc,i)
		rails.append([centre-Z*2.45-X*.087,centre+Z*2.45-X*.087,.108,.68,sc,2.13])
		Kit.box(self, Vector3(0.1, 0.12, 8.0), _emit(sc, 5.0, Vector3(.1,.12,8.)), Vector3(sx - 6.1, CY0 + 3.55, sz), Vector3.ZERO, 0.0, false)
		var goods:Array=[[Cargo.JAR,Cargo.QUARTZ,Cargo.CAMERA,Cargo.LENS],[Cargo.MEAL,Cargo.TEA,Cargo.FRUIT,Cargo.TONIC],[Cargo.CELL,Cargo.COIL,Cargo.CIRCUIT,Cargo.TOOL],[Cargo.BOOK,Cargo.MAP,Cargo.TAPE,Cargo.LOG]][i]
		var rows:=[]
		for k in 8:
			# Preserve the deterministic station stream used for the adjoining stall.
			for draw in 6:rng.randf()
			var first:int=[Cargo.WATCH,Cargo.COFFEE,Cargo.ROTOR,Cargo.LETTER][i]
			rows.append([first+k,Vector3(0,0,-2.75+k*.9),-PI*.5])
			rows.append([goods[k%4],Vector3(0,0,-3.2+k*.9),-PI*.5])
		Cargo.stand(self,Transform3D(Basis.IDENTITY,Vector3(sx-5.65,CY0+1.181,sz)),rows,Vector3(0,.32,0))
		# Bounce the fascia onto the stone and pool the recessed spots
		# over the line of goods. Keep the source clear of the metal lip.
		Optics.strip(self,Vector3(sx-6.19,CY0+3.42,sz),Vector3(sx-8.28,CY0,sz),
				Vector2(7.87,.13),sc.lerp(Color.WHITE,.12),4.12,7.9)
		Optics.beam(self,Vector3(sx-5.46,CY0+3.32,sz-1.46),Vector3(sx-5.62,CY0+1.1,sz-.49),
				Color("ffe1ba") if i<2 else Color("c7e9ff"),3.25,6.12,52.,.18,9.5)
		Optics.beam(self,Vector3(sx-5.46,CY0+3.32,sz+2.43),Vector3(sx-4.96,CY0+1.1,sz+1.66),
				sc.lerp(Color.WHITE,.72),2.63,6.14,51.)
		Optics.strip(self,Vector3(sx-2.,CY0+3.02,sz),Vector3(sx+.5,CY0+1.64,sz),
				Vector2(6.4,.18),sc.lerp(Color.WHITE,.22),1.32,4.5)
		pt["stall_%d" % i] = Vector3(sx - 1.2, CY0, sz)
		pt["stall_front_%d" % i] = Vector3(sx - 7.5, CY0, sz)
	cases.place(self,"MarketChannels",Mats.tubes(Works.lit([]),rails),118.,true)
	Forge.many(self,"MarketFittings",_stall_trim(),Works.lit([[Vector3(0,2.28,.39),5.42,Color("ffddb6"),1.32]]),locations,[],72.)

func _stall_trim()->Mesh:
	# Shared shelving and counter hardware. Sixteen loose stock positions
	# remain clear on each counter, from x=-3.20 to 3.55 in this frame.
	var f:=Forge.new()
	f.paint(DARK,.38,.42)
	f.bevel(Vector3(0,.136,.024),Vector3(7.97,.154,.099))
	f.bevel(Vector3(0,1.044,.029),Vector3(7.97,.101,.127))
	f.paint(STEEL,.38,.73)
	f.box(Vector3(0,1.144,.1),Vector3(8.122,.026,.014))
	f.rod(Vector3(-3.89,1.208,-.038),Vector3(3.89,1.208,-.038),.011,-1.,9)
	for i in 8:
		var centre:=Vector3((i-3.5)*.988,.61,.012)
		f.paint(Color("94573a").lightened(.032*(i%3)),.51,.05,0.,Forge.TIMBER)
		f.bevel(centre,Vector3(.966,.732,.051))
		f.paint(DARK,.39,.43)
		f.bevel(centre+Y*.202+Z*.027,Vector3(.419,.109,.018))
		f.paint(STEEL,.32,.69)
		f.rod(centre+Vector3(-.172,.202,.079),centre+Vector3(.172,.202,.079),.016,-1.,10)
		for s in [-1.,1.]:
			var stud:=centre+Vector3(s*.141,.202,.033)
			f.rod(stud,stud+Z*.047,.022,.013,9)
		for j in 2:
			var pos:=Vector3(-3.2+i*.9+j*.45,1.183,-.113)
			var turn:=Basis(X,-.73)
			f.paint(DARK,.51,.14)
			f.bevel(pos+Y*.031,Vector3(.212,.086,.016),turn,.003)
			f.paint(Color("e9d7b2"),.62)
			f.panel(pos+Y*.031+turn.z*.009,Vector2(.19,.067),turn)
			f.paint(DARK,.58)
			f.panel(pos+Y*.031+turn*Vector3(-.019,.011,.011),Vector2(.127,.008),turn)
			for k in 8:
				var code:=Vector3(-.08+k*.012,-.013,.011)
				f.panel(pos+Y*.031+turn*code,Vector2(.003+float((i+j+k)%3)*.002,.019),turn)
			f.paint(STEEL,.36,.61)
			f.rod(pos+Vector3(.071,.029,.036),pos+Vector3(.071,0,.036),.007,-1.,6)
	for s in [-1.,1.]:
		var post:=Vector3(3.923*s,1.18,-.658)
		f.paint(STEEL,.34,.71)
		f.rod(post,post+Y*3.134,.042,-1.,12)
		f.rod(post,post+Y*.056,.086,.061,12)
		f.paint(DARK,.41,.46)
		f.bevel(post+Y*2.327,Vector3(.142,.137,1.411))
		f.paint(AMBER,.44,.17,.91)
		f.rod(post+Y*1.759,post+Y*1.834,.05,-1.,12)
	f.paint(DARK,.42,.41)
	f.bevel(Vector3(0,3.53,-.537),Vector3(7.82,.126,.143))
	for j in 8:
		var lamp:=Vector3((j-3.5)*.971,3.477,-.537)
		f.paint(STEEL,.36,.64)
		f.rod(lamp,lamp-Y*.186,.063,.115,12)
		f.paint(Color("ffddb6"),.46,.08,1.6)
		f.rod(lamp-Y*.182,lamp-Y*.199,.097,-1.,12)
	return f.mesh()

# ------------------------------------------------------------------ control gallery (behind the window over the hangar)
func _gallery(H: Material, D: Material, LINER: Material) -> void:
	var gy := Station.GAL_Y; var gx := Station.GAL_WIN.x
	var gz1 := Station.HALL_Z0 - Station.WALL_T
	var gz := (GZ0 + gz1) * 0.5; var L := gz1 - GZ0
	var FLOOR := preload("res://scripts/relay_finish.gd").material("relay_concourse",1,{"upper":true})
	Kit.solid(self, Vector3(gx * 2 + 2, 1.0, L + Station.WALL_T), FLOOR, Vector3(0, gy - 0.5, (GZ0 + Station.HALL_Z0) * 0.5), Vector3.ZERO, 0.1)
	Kit.solid(self, Vector3(gx * 2 + 2, 1.0, L), D, Vector3(0, GY1 + 0.5, gz), Vector3.ZERO, 0.1)
	Wing.wall(self,true,LINER)
	for s in [-1.0, 1.0]:
		for q in [Vector2(GZ0,195.),Vector2(203.,gz1)]:
			Kit.solid(self,Vector3(1.,GY1-gy,q.y-q.x),LINER,Vector3(s*(gx+.5),(gy+GY1)*.5,(q.x+q.y)*.5))
	# The window is set into the wall. Protect the sill and its reveals.
	var gq := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(gx * 2, Station.GAL_WIN.y, 0.06); bm.material = glass_mat; gq.mesh = bm
	gq.position = Vector3(0, gy + Station.GAL_WIN.y * 0.5, Station.HALL_Z0 - 1.0); gq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gq)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(gx * 2, Station.GAL_WIN.y, 0.09); cs.shape = bs; sb.add_child(cs)
	sb.position = gq.position; add_child(sb)
	# the casing under the glass, ten metres at a time (art/control.py)
	Kit.col_box(self, Vector3(gx * 2, 1.1, 0.3), Vector3(0, gy + 0.55, Station.HALL_Z0 - 2.0))
	var inward := Basis(Vector3.UP, PI)
	for k in 20: Bay.stand(self, "gal_sill", Transform3D(inward, Vector3(-95. + k * 10., gy, Station.HALL_Z0 - 2.0)), {}, 90.)
	# consoles facing the window, overhead light
	var things := preload("res://scripts/crew_kit.gd").new()
	for i in 9:
		var cx := -64.0 + i * 16.0
		var desk := Transform3D(inward, Vector3(cx, gy, gz1 - 4.0))
		Kit.col_box(self, Vector3(6.0, 1.0, 1.4), desk * Vector3(0, .5, 0))
		Kit.col_box(self, Vector3(5.5, .9, .2), desk * Vector3(0, 1.45, -.5))
		Bay.stand(self, ["ops_desk_a", "ops_desk_b", "ops_desk_c"][i % 3], desk, {}, 90.)
		# A pool from the overhead rail, offset from the seat so its
		# silhouette falls towards the window. The screens light the ledge.
		Optics.beam(self,Vector3(cx-2.,GY1-.48,gz),Vector3(cx,gy+.54,gz1-4.66),
				Color("d7ebff"),6.35,19.5,24.,.79,18.).light_specular = .21
		Optics.strip(self,Vector3(cx,gy+1.53,gz1-4.92),Vector3(cx,gy+.48,gz1-5.27),
				Vector2(4.83,.42),Color("7bcaff"),.76,2.77)
		for q in [-1.78, 1.78]:
			var seat := desk * Transform3D(Basis(Vector3.UP, PI + .35 * sin(i * 2.3 + q)), Vector3(q + .1 * sin(i * 1.7), 0, .98 + .06 * sin(i * 3.1 + q)))
			Bay.stand(self, "ops_chair", seat, {}, 60.)
			Kit.col_box(self, Vector3(.5, .95, .5), seat * Vector3(0, .475, 0), Vector3(0, rad_to_deg(seat.basis.get_euler().y), 0))
		if i % 3 == 1: things.add_xf("mug", desk * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(1.22, .748, .44)))
		elif i % 3 == 2: things.add_xf("flask", desk * Transform3D(Basis(Vector3.UP, 1.), Vector3(-1.30, .748, .30)))
		else: things.add_xf("tablet", desk * Transform3D(Basis(Vector3.UP, .4), Vector3(.62, .748, .40)))
	things.place(self, "OnTheDesks", 1, 40.)
	for i in 5:
		_omni(Vector3(-80.0 + i * 40.0, GY1 - 2.0, gz), Color("b9d4ed"), 1.38, 25.).light_specular = .06
	Optics.beam(self,Vector3(-32.,gy+8.29,195.43),Vector3(-29.7,gy+.83,197.1),
			Color("ffdbab"),5.1,12.,29.,.48,14.).light_specular = .12
	Kit.box(self, Vector3(gx * 2 - 4.0, 0.2, 1.0), _emit(Color(0.85, 0.92, 1.0), 2.5, Vector3(gx*2-4.,.2,1.)), Vector3(0, GY1 - 0.1, gz), Vector3.ZERO, 0.0, false)
	Cargo.stand(self,Transform3D(Basis.IDENTITY,Vector3(-30.,gy+1.06,GZ0+5.)),[
		[Cargo.MAP,Vector3(-1.44,0,1.)],[Cargo.TABLET,Vector3(.7,0,1.2)],[Cargo.GYRO,Vector3(1.55,0,-.7)],[Cargo.TEA,Vector3(-.9,0,1.)]])
	# holo table of the hangar
	Kit.col_box(self, Vector3(4.0, 1.0, 3.0), Vector3(-30.0, gy + 0.5, GZ0 + 5.0))
	Bay.stand(self, "chart_table", Transform3D(Basis.IDENTITY, Vector3(-30.0, gy, GZ0 + 5.0)), {}, 80.)
	# lift door on the back wall
	Kit.box(self, Vector3(4.2, 5.4, 0.2), Mats.solid(Color(0.6, 0.6, 0.62), 0.3, 0.7), Vector3(0, gy + 2.7, GZ0 + 0.1), Vector3.ZERO, 0.02)
	Kit.box(self, Vector3(0.1, 5.4, 0.25), _emit(Color(0.45, 0.9, 1.0), 4.0, Vector3(.1,5.4,.25)), Vector3(0, gy + 2.7, GZ0 + 0.15), Vector3.ZERO, 0.0, false)
	Kit.label(self, "LIFT", Vector3(0, gy + 6.0, GZ0 + 0.3), 160, Color(0.9, 0.93, 1.0), 2.0)
	pt["lift_gal"] = Vector3(0, gy, GZ0 + 2.6)
	pt["controller"] = Vector3(12.0, gy, gz1 - 2.2)
	pt["gal_view"] = Vector3(20.0, gy, gz1 - 2.0)
	pt["arch_gal"] = Vector3(-60.0, gy, GZ0 + 2.0)
	_terminal(Vector3(-60.0, gy, GZ0 + 0.8), 0.0)

# ------------------------------------------------------------------ observation deck on the hangar roof
func _observation(H: Material, D: Material, rng: RandomNumberGenerator) -> void:
	var c := Station.OBS_C; var hx := Station.OBS_HALF.x; var hz := Station.OBS_HALF.z
	var hgt := 9.0
	var FLOOR := Mats.solid(Color(0.14, 0.12, 0.11), 0.5, 0.1)
	Kit.solid(self, Vector3(hx * 2, 1.0, hz * 2), FLOOR, Vector3(c.x, c.y + 0.5, c.z), Vector3.ZERO, 0.1)
	var top := c.y + 1.0
	# glass walls and roof on a frame
	var FR := Mats.solid(Color(0.08, 0.085, 0.09), 0.35, 0.7)
	for e in [[Vector3(hx * 2, hgt, 0.08), Vector3(c.x, top + hgt * 0.5, c.z - hz)], [Vector3(hx * 2, hgt, 0.08), Vector3(c.x, top + hgt * 0.5, c.z + hz)],
			[Vector3(0.08, hgt, hz * 2), Vector3(c.x - hx, top + hgt * 0.5, c.z)], [Vector3(0.08, hgt, hz * 2), Vector3(c.x + hx, top + hgt * 0.5, c.z)],
			[Vector3(hx * 2, 0.08, hz * 2), Vector3(c.x, top + hgt, c.z)]]:
		var g := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = e[0]; bm.material = glass_mat; g.mesh = bm; g.position = e[1]
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = (e[0] as Vector3) + Vector3(0.4, 0, 0.4) * Vector3(1 if (e[0] as Vector3).x < 1 else 0, 0, 1 if (e[0] as Vector3).z < 1 else 0)
		cs.shape = bs; sb.add_child(cs); sb.position = e[1]; add_child(sb)
	for k in 9:
		for s in [-1.0, 1.0]:
			Kit.box(self, Vector3(0.3, hgt, 0.3), FR, Vector3(c.x - hx + k * hx / 4.0, top + hgt * 0.5, c.z + s * hz), Vector3.ZERO, 0.0)
			Kit.box(self, Vector3(0.3, 0.3, hz * 2), FR, Vector3(c.x - hx + k * hx / 4.0, top + hgt, c.z), Vector3.ZERO, 0.0)
	for k in 7:
		for s in [-1.0, 1.0]:
			Kit.box(self, Vector3(0.3, hgt, 0.3), FR, Vector3(c.x + s * hx, top + hgt * 0.5, c.z - hz + k * hz / 3.0), Vector3.ZERO, 0.0)
	Kit.box(self, Vector3(hx * 2, 0.15, 0.3), _emit(Color(1.0, 0.7, 0.4), 2.5, Vector3(hx*2,.15,.3)), Vector3(c.x, top + 0.08, c.z - hz + 0.2), Vector3.ZERO, 0.0, false)
	Kit.box(self, Vector3(hx * 2, 0.15, 0.3), _emit(Color(1.0, 0.7, 0.4), 2.5, Vector3(hx*2,.15,.3)), Vector3(c.x, top + 0.08, c.z + hz - 0.2), Vector3.ZERO, 0.0, false)
	# lift head, benches facing the wheel (-z), a telescope, a couple of planters
	Kit.solid(self, Vector3(5.0, 4.0, 4.0), D, Vector3(c.x, top + 2.0, c.z + hz - 3.0), Vector3.ZERO, 0.2)
	Kit.box(self, Vector3(3.6, 3.4, 0.1), Mats.solid(Color(0.6, 0.6, 0.62), 0.3, 0.7), Vector3(c.x, top + 1.7, c.z + hz - 5.05), Vector3.ZERO, 0.0)
	Kit.box(self, Vector3(0.1, 3.4, 0.15), _emit(Color(0.45, 0.9, 1.0), 4.0, Vector3(.1,3.4,.15)), Vector3(c.x, top + 1.7, c.z + hz - 5.1), Vector3.ZERO, 0.0, false)
	pt["lift_obs"] = Vector3(c.x, top, c.z + hz - 7.0)
	var WOOD := Mats.solid(Color(0.3, 0.2, 0.12), 0.5, 0.1)
	for k in 4:
		var bx := c.x - 15.0 + k * 10.0
		Kit.solid(self, Vector3(6.0, 0.5, 1.2), WOOD, Vector3(bx, top + 0.25, c.z - 8.0), Vector3.ZERO, 0.05)
		pt["obs_bench_%d" % k] = Vector3(bx, top, c.z - 8.0)
	# telescope on a pedestal, pointed at the wheel
	Kit.solid(self, Vector3(1.0, 1.1, 1.0), D, Vector3(c.x - 18.0, top + 0.55, c.z - 16.0), Vector3.ZERO, 0.05)
	var tube := Kit.cyl(self, 0.28, 2.6, Mats.solid(Color(0.7, 0.62, 0.4), 0.35, 0.8), Vector3(c.x - 18.0, top + 1.8, c.z - 16.5), Vector3(-65, 0, 0), 16)
	pt["telescope"] = Vector3(c.x - 18.0, top, c.z - 14.6)
	for k in 2:
		var pp := Vector3(c.x + (-1.0 if k == 0 else 1.0) * 20.0, top, c.z + 10.0)
		Kit.cyl(self, 1.3, 0.9, Mats.solid(Color(0.2, 0.2, 0.2), 0.6), pp + Vector3(0, 0.45, 0), Vector3.ZERO, 16)
		for j in 6:
			Kit.box(self, Vector3(0.15, rng.randf_range(0.8, 1.6), 0.15), Mats.solid(Color(0.15, 0.4, 0.15), 0.7), pp + Vector3(rng.randf_range(-0.8, 0.8), 1.3, rng.randf_range(-0.8, 0.8)), Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)), 0.0)
	_omni(Vector3(c.x, top + 7.0, c.z + 6.0), Color(1.0, 0.8, 0.6), 1.0, 26.0)
	_omni(Vector3(c.x - 18.0, top + 2.5, c.z - 15.0), Color(1.0, 0.75, 0.5), 0.5, 6.0)
	pt["arch_obs"] = Vector3(c.x + 18.0, top, c.z - 14.0)
	_terminal(Vector3(c.x + 18.0, top, c.z - 15.2), 0.0)
	pt["obs_look"] = Vector3(c.x, top + 2.0, c.z - 600.0)
