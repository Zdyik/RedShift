extends RefCounted
## Fixed equipment on the long berth. All coordinates are local to the
## relevant fitting. Keep the moving crane lane and the ramp clear.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("14202a")
const IRON := Color("465866")
const RIM := Color("92a5ad")
const ENAMEL := Color("b9bdb7")
const SAFETY := Color("df8026")
const RUST := Color("a4371d")
const ICE := Color("b1e3ff")
const GOLD := Color("ffb34d")

static func overhead(hall: Node3D, roof: float, floor_y: float, ribs: Array) -> void:
	var lights := []
	var spines := []
	var feet := []
	for i in range(ribs.size() - 1):
		var centre: float = (ribs[i] + ribs[i+1]) * .5
		for x in [-105., -35., 35., 105.]:
			lights.append(Transform3D(Basis.IDENTITY, Vector3(x, roof, centre)))
		for x in [-70., 0., 70.]:
			spines.append(Transform3D(Basis.IDENTITY, Vector3(x, roof, centre)))
		if i == 0: continue
		for s: float in [-1., 1.]:
			feet.append(Transform3D(Basis(Y, -s * PI * .5), Vector3(s * 145., floor_y, ribs[i])))
	var light_wash := W.lit([[Vector3(0,-6,0), 39., ICE, 3.7]], {"lamp_soft":.002, "wear":.28})
	F.many(hall, "LightWells", _well(), light_wash, lights, [], 664., false, 0., 171.)
	var spine_wash := W.lit([[Vector3(3,-7,0), 28., ICE, 1.4], [Vector3(-3,-6,0), 27., GOLD, 1.2]], {"lamp_soft":.006})
	F.many(hall, "BusTrusses", _truss(), spine_wash, spines, [], 628., false, 0., 171.)
	var wash := W.lit([[Vector3(0,8,1.7), 13., ICE, 2.9], [Vector3(0,1.3,1.5), 5., GOLD, 1.7]], {"grime":.35})
	F.many(hall, "PierGuards", _pier(), wash, feet, [], 360., false, 0., 113.)

# Each run has a back box, paired cold diffusers and a lower-output
# inspection strip. The centre strip shares its axis with the deck return.
static func _well() -> Mesh:
	var f := F.new()
	f.paint(INK,.48,.49)
	f.box(Vector3(0,-1,0), Vector3(52,1.4,23))
	for s: float in [-1.,1.]:
		f.paint(IRON,.43,.52)
		f.box(Vector3(s*25,-1.4,0), Vector3(2.1,1.9,36.6))
		f.box(Vector3(0,-1.8,s*10.97), Vector3(49.,1.8,1.22))
		f.paint(RIM,.36,.64)
		f.box(Vector3(0,-2.703,s*10.98), Vector3(41.2,.17,.48))
		f.paint(INK,.4,.46)
		f.box(Vector3(s*25,-2.28,0), Vector3(1.74,.47,20.4))
		f.paint(SAFETY,.45,.23)
		for z in [-13.2,13.2]:
			f.box(Vector3(s*25,-2.17,z),Vector3(2.15,.68,3.26))
		f.paint(GOLD,.32,.1,2.36)
		for z in [-7.,0.,7.]:
			f.box(Vector3(s*25,-2.536,z), Vector3(.47,.12,3.93))
	for row in [-1,0,1]:
		var z: float = row*7.
		f.paint(IRON,.47,.57)
		f.box(Vector3(0,-1.97,z),Vector3(48.8,1.09,4.65))
		f.paint(INK,.48,.33)
		f.box(Vector3(0,-2.54,z),Vector3(47.77,.443,3.65))
		for s: float in [-1.,1.]:
			f.paint(RIM,.3,.73)
			f.box(Vector3(0,-2.64,z+s*1.71),Vector3(47.4,.68,.28))
			f.paint(Color("ffe0bb") if row == 0 else ICE,.31,.08,1.46 if row == 0 else 3.16)
			for k in 5:
				f.box(Vector3((k-2)*9.36,-2.79,z+s*.741),Vector3(8.75,.19,.922))
		f.paint(IRON,.49,.47)
		for k in 4:
			f.box(Vector3((k-1.5)*9.36,-2.79,z),Vector3(.46,.76,4.72))
	return f.mesh()

# The moving crane trolley reaches 121 m above the floor. Bottom of
# these chords is at 123 m, level with the existing primary beams.
static func _truss() -> Mesh:
	var f := F.new()
	for s: float in [-1.,1.]:
		f.paint(IRON,.49,.52)
		f.box(Vector3(2.4*s,-6.45,0),Vector3(1.24,1.08,40.))
		f.box(Vector3(2.4*s,-1.13,0),Vector3(1.22,1.35,40.))
		for i in 8:
			f.box(Vector3(s*2.4,-3.67,-14.+4.*i),Vector3(.61,6.76,.68),Basis(X,.7 if i%2 else -.7))
		f.paint(SAFETY if s>0. else RIM,.38,.48)
		f.rod(Vector3(s*.85,-4.25,-18.3),Vector3(s*.85,-4.25,18.3),.76,-1.,10,false)
		f.paint(INK,.42,.64)
		for z in [-12.,0.,12.]:
			f.rod(Vector3(s*.85,-4.25,z-.52),Vector3(s*.85,-4.25,z+.52),.913,-1.,10)
			if s > 0.: f.box(Vector3(0,-5.58,z),Vector3(4.9,.91,.64))
	return f.mesh()

# Stay inside the column flanges and above the floor. The ribbed guards
# enclose the conduit, with the inspection light tucked under the head.
static func _pier() -> Mesh:
	var f := F.new()
	f.paint(INK,.48,.49)
	f.bevel(Vector3(0,1.01,.239), Vector3(5.82,2.02,.76), Basis.IDENTITY,.095)
	f.bevel(Vector3(0,9.4,.333), Vector3(5.42,.96,.93), Basis.IDENTITY,.092)
	f.paint(IRON,.43,.56)
	f.box(Vector3(0,5.42,.32),Vector3(2.26,7.14,.302))
	for i in 15:
		f.box(Vector3(0,2.43+i*.426,.49), Vector3(2.21,.19,.217), Basis(X,.38))
	for s: float in [-1.,1.]:
		f.paint(IRON,.46,.58)
		f.bevel(Vector3(s*2.07,5.,.36),Vector3(.86,8.4,.64), Basis.IDENTITY,.071)
		f.paint(RUST,.53,.25)
		f.rod(Vector3(s*2.07,1.91,.658),Vector3(s*2.07,8.93,.658),.194,-1.,10,false)
		f.paint(RIM,.33,.72)
		for y in [2.4,5.8,8.43]:
			f.box(Vector3(s*2.07,y,.706),Vector3(.892,.178,.418))
		f.paint(SAFETY,.46,.26)
		f.bevel(Vector3(s*1.48,.95,.67), Vector3(2.38,1.11,.17))
		f.paint(INK,.59,.24)
		for i in 3:
			f.box(Vector3(s*(.78+i*.68),.955,.76),Vector3(.34,1.085,.048),Basis(Z,.487*s))
		f.paint(GOLD,.36,.09,3.1)
		f.box(Vector3(s*1.49,1.792,.633),Vector3(1.83,.099,.084))
	f.paint(ICE,.39,.04,3.45)
	f.box(Vector3(0,9.13,.819),Vector3(4.52,.212,.117))
	return f.mesh()

# The entry gallery is on the hall side of the portal. All eight damper
# banks clear the floor by 5 m, and the last lintel stops below the tunnel.
static func inlet(hall: Node3D, wall_z: float, floor_y: float) -> void:
	var f := F.new()
	f.paint(INK,.53,.48)
	f.box(Vector3(0,16.2,-.71), Vector3(35.9,21.9,1.53))
	f.paint(IRON,.44,.51)
	f.box(Vector3(0,26.16,-1.72), Vector3(35.9,2.11,3.6))
	f.box(Vector3(0,7.16,-1.62), Vector3(35.9,1.61,3.47))
	f.paint(RUST,.48,.33)
	f.box(Vector3(0,7.16,-3.46), Vector3(35.84,.96,.22))
	for s: float in [-1.,1.]:
		f.paint(IRON,.41,.57)
		f.bevel(Vector3(s*16.41,17.,-1.974),Vector3(3.1,24.51,3.99),Basis.IDENTITY,.38)
		f.box(Vector3(s*7.43,17.,-1.71),Vector3(14.65,14.09,.82))
		f.paint(INK,.48,.47)
		f.box(Vector3(s*7.43,18.,-2.17),Vector3(13.24,9.42,.57))
		f.paint(RIM,.42,.64)
		for j in 7:
			f.box(Vector3(s*7.43,14.1+j*1.29,-2.56), Vector3(12.93,.473,1.41), Basis(X,-.68))
		f.box(Vector3(s*11.6,11.61,-3.75),Vector3(1.06,11.88,1.28),Basis(Z,-s*.79))
		f.paint(SAFETY,.46,.25)
		f.box(Vector3(s*16.46,11.46,-4.02),Vector3(2.2,6.25,.61))
		f.paint(INK,.35,.57)
		for i in 4:
			f.box(Vector3(s*16.46,9.47+i*1.33,-4.36),Vector3(2.33,.654,.12),Basis(Z,.36*s))
		f.paint(GOLD,.31,.12,3.6)
		f.box(Vector3(s*16.46,20.055,-4.03),Vector3(.413,7.296,.273))
		f.paint(ICE,.33,.12,3.4)
		f.box(Vector3(s*7.42,25.08,-3.56),Vector3(11.536,.413,.287))
	for j in 2:
		f.paint(RIM if j == 0 else IRON,.38,.57)
		var y := 8.82+1.124*j
		f.rod(Vector3(-18.,y,-2.64),Vector3(18.,y,-2.64),.47,-1.,10,false)
	f.paint(ICE,.33,.1,2.12)
	f.box(Vector3(0,6.364,-3.32),Vector3(14.,.25,.37))
	var cells := []
	for i in 8:
		cells.append(Transform3D(Basis.IDENTITY,Vector3(-126.+36.*i, floor_y, wall_z)))
	F.many(hall,"IntakeBank",f.mesh(),W.lit([[Vector3(0,24,-6),25.,ICE,3.8],[Vector3(0,6,-8),23.,GOLD,2.8]],{"lamp_soft":.004}),cells,[],589.)
	# Buffer columns on the cheeks of the entry lock. Keep the centre
	# fully open for the widest departing hull.
	f = F.new()
	for s: float in [-1.,1.]:
		var x := s*71.1
		f.paint(INK,.48,.53)
		f.box(Vector3(x,64.,-2.),Vector3(11.93,73.,4.23))
		f.paint(IRON,.46,.57)
		for j in 8:
			f.bevel(Vector3(x,34.+9.*j,-3.65),Vector3(14.5,8.3,5.32),Basis.IDENTITY,.44)
		f.paint(RUST,.51,.32)
		f.rod(Vector3(x,29.,-6.),Vector3(x,99.,-6.),2.08,-1.,12)
		f.paint(RIM,.4,.69)
		for j in 5:
			var y := 31.+16.*j
			f.box(Vector3(x,y,-6.38),Vector3(9.86,2.1,4.284))
		f.paint(GOLD,.38,.1,3.1)
		for j in 8:
			f.box(Vector3(x-s*5.54,34.+9.*j,-6.37),Vector3(.72,5.55,.26))
	f.place(hall,"LockBuffers",W.lit([[Vector3(-61,58,-9),77.,ICE,2.],[Vector3(61,58,-9),77.,ICE,2.]],{"lamp_soft":.001}),648.).position=Vector3(0,floor_y,wall_z)

# One mesh for a ground-power unit's fittings. Reuse the cart transform,
# including its tow angle. The original reel cable ends at (.045,.034,2.535).
static func power_cart(stand: Node3D, frame: Transform3D) -> void:
	var f := F.new()
	var socket := Vector3(.045,0,2.648)
	f.paint(IRON,.36,.72)
	f.turned(socket, [Vector2(.33,-.014),Vector2(.321,.009),Vector2(.286,.019),Vector2(.226,.02),Vector2(.214,.013)],32)
	f.paint(INK,.42,.49)
	f.rod(socket,socket+Y*.012,.231,-1.,24)
	f.bevel(socket+Vector3(0,.036,.051),Vector3(.172,.068,.348))
	f.paint(SAFETY,.46,.21)
	f.box(socket+Vector3(0,.072,.086),Vector3(.115,.012,.226))
	f.paint(RIM,.33,.74)
	for i in 8:
		var p := socket + Basis(Y,i*PI*.25)*Vector3(.263,.015,0)
		f.rod(p,p+Y*.014,.022,-1.,6)
	f.paint(ICE,.29,.15,1.42)
	f.ring(socket+Y*.018,Y,.212,.011,32,6)
	for s: float in [-1.,1.]:
		# Edge protection, lifting eyes and a quiet battery condition strip.
		f.paint(IRON,.41,.67)
		f.pipe([Vector3(s*.48,1.193,-.81),Vector3(s*.48,1.33,-.81),
			Vector3(s*.48,1.345,-.77),Vector3(s*.48,1.345,-.34),
			Vector3(s*.48,1.313,-.3),Vector3(s*.48,1.224,-.3)],.019,8)
		f.bevel(Vector3(s*.588,.382,0),Vector3(.168,.119,1.982))
		f.paint(INK,.52,.14)
		f.box(Vector3(s*.624,.51,.024),Vector3(.014,.078,1.766))
		f.box(Vector3(s*.625,1.138,.523),Vector3(.02,.112,.658))
		f.paint(RIM,.29,.69)
		for z in [-.831,.871]:
			f.bevel(Vector3(s*.63,.815,z),Vector3(.031,.56,.026))
			for y in [.56,1.07]:
				var p := Vector3(s*.644,y,z)
				f.rod(p,p+X*s*.014,.021,-1.,6)
		for k in 6:
			f.paint(ICE if k<4 else IRON,.3,.27,1.41 if k<4 else 0.)
			f.box(Vector3(s*.638,1.139,.304+k*.087),Vector3(.012,.054,.064))
		f.paint(GOLD,.39,.1,.83)
		for z in [-.77,.0,.77]:
			f.box(Vector3(s*.673,.383,z),Vector3(.009,.04,.137))
	# Pivoted task lamp above the control end, its beam cast aft onto
	# the staging area. Keep the socket and beacon beneath the hull.
	f.paint(INK,.43,.47)
	f.bevel(Vector3(0,1.262,-.591),Vector3(.364,.086,.327))
	f.rod(Vector3(0,1.28,-.59),Vector3(0,1.86,-.59),.064,-1.,12)
	f.paint(RIM,.27,.78)
	f.rod(Vector3(0,1.86,-.59),Vector3(0,2.21,-.59),.041)
	var pivot := Vector3(0,2.21,-.59)
	var swivel := Basis(Y,.49)
	f.rod(pivot-swivel.x*.38,pivot+swivel.x*.38,.061)
	f.paint(SAFETY,.42,.28)
	for y in [1.391,1.769]:
		f.rod(Vector3(0,y,-.59),Vector3(0,y+.064,-.59),.076)
	var aim := swivel * Basis(X,-.275)
	for s: float in [-1.,1.]:
		var lamp := pivot + swivel*Vector3(s*.199,.02,-.089)
		f.paint(INK,.42,.59)
		f.bevel(lamp, Vector3(.367,.197,.165), aim)
		f.paint(IRON,.43,.62)
		for j in 6:
			f.box(lamp+aim*Vector3(-.138+j*.056,0,.094),Vector3(.019,.15,.047),aim)
		f.paint(ICE,.31,.17,3.6)
		for y in [-.039,.039]:
			f.box(lamp+aim*Vector3(0,y,-.083),Vector3(.289,.051,.016),aim)
	# Two thin load spreaders span the two lower cases, clear of their
	# raised webbing buckles and the handles at either end.
	f.at = frame.affine_inverse() * Transform3D(Basis(Y,deg_to_rad(1.5)),Vector3(11.94,1.23,43.5))
	f.paint(IRON,.58,.37)
	for offset in [-.48,.48]:
		f.bevel(Vector3(0,0,offset), Vector3(1.69,.06,.183), Basis.IDENTITY,.012)
		f.paint(SAFETY,.47,.21)
		for s: float in [-1.,1.]:
			f.box(Vector3(s*.818,0,offset),Vector3(.063,.061,.184))
		f.paint(IRON,.58,.37)
	f.at = Transform3D.IDENTITY
	var unit := f.place(stand,"ReelOutlet",W.lit([[Vector3(0,1.96,-.82),2.45,ICE,1.47]],{"wear":.31,"grime":.26}),65.)
	unit.transform = frame
	var lamp := AreaLight3D.new()
	lamp.name = "CargoLight"
	lamp.area_size = Vector2(.682,.141)
	lamp.area_range = 13.6
	lamp.area_attenuation = .83
	lamp.area_normalize_energy = true
	lamp.light_energy = 9.2
	lamp.light_color = Color("afdbff")
	lamp.light_specular = .057
	lamp.transform = Transform3D(aim, pivot + aim*Vector3(0,0,-.236))
	_work_light(unit, lamp)

# Clamp the lamp to the outboard handrail above the top step. Use the
# same local axis for the reflector, the two diffusers and the beam.
static func inspection_light(stand: Node3D, steps: Transform3D):
	var rail := steps * Vector3(.5,2.5,-.65)
	var arm := Vector3(-.285,.047,.083)
	var aim := Basis.looking_at(Vector3(10.23,.53,19.38) - (rail+arm))
	var f := F.new()
	f.paint(INK,.43,.25)
	f.rod(-.059*Y,.059*Y,.038,-1.,12)
	f.paint(SAFETY,.37,.49)
	f.rod(-.038*Y,.038*Y,.046,-1.,12)
	f.rod(Vector3.ZERO,arm,.024,-1.,10)
	f.paint(RIM,.29,.72)
	f.rod(arm-.05*Y,arm+.05*Y,.041,-1.,12)
	# Extruded fins and a recessed bezel share one small mesh.
	f.at = Transform3D(aim,arm)
	f.paint(IRON,.39,.69)
	f.bevel(-.076*Z,Vector3(.51,.162,.096),Basis.IDENTITY,.015)
	f.paint(INK,.48,.38)
	for i in 13:
		f.box(Vector3((i-6)*.036,0.,-.023), Vector3(.011,.136,.038))
	f.bevel(-.13*Z,Vector3(.483,.14,.026),Basis.IDENTITY,.008)
	for side: float in [-1.,1.]:
		f.paint(SAFETY,.34,.46)
		f.bevel(Vector3(.251*side,0.,-.084),Vector3(.036,.17,.126),Basis.IDENTITY,.009)
		f.paint(ICE,.29,.08,4.1)
		f.box(Vector3(0.,.031*side,-.144),Vector3(.446,.043,.009))
	var bracket := f.place(stand,"InspectionBracket",W.lit([],{"wear":.31}),53.)
	bracket.position = rail
	var lamp := SpotLight3D.new()
	lamp.name = "BenchLight"
	lamp.transform = Transform3D(aim,arm-aim.z*.17)
	lamp.spot_range = 8.7
	lamp.spot_angle = 52.
	lamp.spot_attenuation = .84
	lamp.spot_angle_attenuation = .69
	lamp.light_color = Color("b3ddff")
	lamp.light_energy = 4.35
	lamp.light_size = .205
	lamp.light_specular = .18
	_work_light(bracket, lamp)

static func _work_light(parent: Node3D, lamp: Light3D):
	lamp.add_to_group(&"berth_task_light")
	lamp.shadow_caster_mask = Vessel.OUTSIDE_MASK
	lamp.shadow_bias = .014
	lamp.shadow_normal_bias = .34
	lamp.shadow_blur = 1.17
	lamp.distance_fade_shadow = 23.
	lamp.light_volumetric_fog_energy = 0.
	lamp.light_indirect_energy = 0.
	lamp.light_cull_mask = Vessel.OUTSIDE_MASK
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 37.
	lamp.distance_fade_length = 14.
	parent.add_child(lamp)

# The four ventral jets on the docked Kestrel sit at (+/-3, -9) and
# (+/-3, 3) on the plate. The forward shields clear the inner guide ring.
static func arrestors(pad: Node3D) -> void:
	var f := F.new()
	f.paint(IRON,.47,.76)
	f.turned(Vector3.ZERO,[Vector2(1.369,-.016),Vector2(1.342,.014),Vector2(1.297,.022),Vector2(1.096,.022),Vector2(1.056,.009)],16)
	f.paint(Color("0d131c"),.84,.16)
	f.rod(Y*-.006,Y*.008,1.078,-1.,24)
	f.paint(Color("635148"),.38,.76)
	f.ring(Y*.019,Y,1.213,.014,32,5)
	for s: float in [-1.,1.]:
		f.paint(IRON,.4,.65)
		for j in 7:
			var x := .081+j*.144
			var half_z := sqrt(1.062-x*x)
			f.box(Vector3(s*x,.017,0),Vector3(.072,.018,half_z*2.),Basis(Z,s*.106))
		f.paint(RIM,.39,.74)
		f.box(Vector3(0,.027,s*.478),Vector3(1.884,.014,.056))
		f.paint(INK,.44,.61)
		for j in 8:
			var b := Basis(Y,PI*(j+.5)/8.)
			var p := b*Vector3(s*1.255,.022,0)
			f.rod(p,p+Y*.006,.052,-1.,8)
			f.paint(RIM,.31,.81)
			f.rod(p,p+Y*.011,.032,-1.,6)
			f.paint(INK,.44,.61)
		f.paint(ENAMEL,.49,.29)
		for i in 3:
			var turn := Basis(Y,(i-1)*.094)
			f.box(turn*Vector3(0,.024,s*1.141), Vector3(.059,.006,.093),turn)
	var poses := []
	for x in [-3.,3.]:
		for z in [-9.,3.]:
			poses.append(Transform3D(Basis.IDENTITY,Vector3(x,0,z)))
	F.many(pad,"BlastScreens",f.mesh(),W.lit([],{"grime":.42,"wear":.58}),poses,[],154.)
