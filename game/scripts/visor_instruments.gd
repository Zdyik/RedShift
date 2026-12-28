extends RefCounted
## Cutout animation for the visor. Simulated time owns every joint, so a hidden
## panel can reopen during a reload without restarting an animation.
const C = preload("res://scripts/cargo_list.gd")
const ATLAS = preload("res://assets/ui/visor.webp")
# Six columns of 512px artwork. The bottom right holds independent 256px inserts.
enum { HEART, PLATES, SHUTTER, AFT, EDGE, TALON,
	SHIELD, AXE, ANVIL, CRESCENT, COIL, SCOPE,
	PRISM, STORM, RAILS, GILLS, CYLINDER, ROTOR,
	MAG, DRUM, TUBE, RACK, BRASS, PLASMA, SHELL, SLUG, LINK, PHIAL }
const MED := Color("ff987e")
const ICE := Color("8ae6fa")
const GOLD := Color("ffcb86")
const WHITE := Color.WHITE
const COLD := Color("424e61")
const STEP := TAU/6.
const FACE := Rect2(-60.,-60.,120.,120.)
# Insets follow the cut facets of Iris, in the original 512px cell.
const FACETS := [
	[Vector2(256,290),Vector2(185,232),Vector2(182,206),Vector2(232,115),Vector2(254,106),Vector2(277,111),Vector2(332,206),Vector2(324,237)],
	[Vector2(261,295),Vector2(356,279),Vector2(378,287),Vector2(429,376),Vector2(416,403),Vector2(294,406),Vector2(276,394)],
	[Vector2(251,295),Vector2(231,398),Vector2(211,409),Vector2(98,405),Vector2(79,384),Vector2(84,361),Vector2(134,285),Vector2(150,279)]
]

var panel: Control
var origin := Vector2.ZERO
var k := 1.0
var frame := Transform2D.IDENTITY
var halo := GradientTexture2D.new()

static func source(tile: int) -> Rect2:
	if tile < BRASS:
		return Rect2((tile%6)*512, floori(tile/6.)*512, 512, 512)
	var i := tile-BRASS
	return Rect2(2048+(i%4)*256,1536+floori(i/4.)*256,256,256)

func _init() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.19,.48,1.])
	ramp.colors = PackedColorArray([WHITE,Color(WHITE,.69),Color(WHITE,.18),Color(WHITE,0.)])
	halo.gradient = ramp
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1.,.5)
	halo.width = 96
	halo.height = 96

func _begin(cv: Control, at: Vector2, scale: float) -> void:
	panel = cv
	origin = at
	k = scale

func _pose(turn := 0., offset := Vector2.ZERO, stretch := Vector2.ONE) -> void:
	frame = Transform2D(turn, stretch*k, 0., (origin+offset)*k)
	panel.draw_set_transform_matrix(frame)

func _end() -> void:
	panel.draw_set_transform(Vector2.ZERO, 0., Vector2.ONE*k)

func _part(tile: int, pos := Vector2.ZERO, width := 120., angle := 0., tint := WHITE) -> void:
	if tint.a <= .003 or width <= .01: return
	if angle != 0.:
		panel.draw_set_transform_matrix(frame * Transform2D(angle,pos))
		pos = Vector2.ZERO
	var size := Vector2.ONE * width
	panel.draw_texture_rect_region(ATLAS,Rect2(pos-size*.5,size),source(tile),tint)
	if angle != 0.: panel.draw_set_transform_matrix(frame)

func _glow(pos: Vector2, radius: float, col: Color, strength: float, aspect := Vector2.ONE) -> void:
	if strength <= .005: return
	var extent := aspect * radius
	panel.draw_texture_rect(halo,Rect2(pos-extent,extent*2.),false,Color(col,strength))

func _arc(radius: float, value: float, col: Color, width := 2.3, start := -PI*.5, length := TAU) -> void:
	if value > .001:
		panel.draw_arc(Vector2.ZERO,radius,start,start+length*minf(value,1.),64,col,width,true)

# Articulated sections stay registered with the master texture. UVs move with
# the cutout, including the highlights baked into its chamfers.
func _section(tile: int, area: Rect2, shift: Vector2, tint := WHITE) -> void:
	var region := source(tile)
	region.position += (area.position-FACE.position)*region.size/FACE.size
	region.size *= area.size/FACE.size
	panel.draw_texture_rect_region(ATLAS,Rect2(area.position+shift,area.size),region,tint)

# Deform a moving strip about its fixed joint. Adjacent edges share identical
# screen and texture coordinates, even at full rail separation or maximum heat.
func _hinge(tile:int, area:Rect2, top:Vector2, bottom:Vector2, tint:=WHITE) -> void:
	var src:=source(tile)
	var tl:=area.position
	var br:=area.end
	var points:=PackedVector2Array([tl,Vector2(br.x,tl.y),br,Vector2(tl.x,br.y)])
	var uv:=PackedVector2Array()
	for p in points:
		uv.append((src.position+(p-FACE.position)*src.size/FACE.size)/Vector2(ATLAS.get_size()))
	points[0].x+=top.x
	points[1].x+=top.y
	points[2].x+=bottom.y
	points[3].x+=bottom.x
	panel.draw_polygon(points,PackedColorArray([tint]),uv,ATLAS)

func _unlit_facet(i:int) -> void:
	var src:=source(PRISM)
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for p:Vector2 in FACETS[i]:
		points.append(FACE.position+p*FACE.size/src.size)
		uv.append((src.position+p)/Vector2(ATLAS.get_size()))
	panel.draw_polygon(points,PackedColorArray([Color("434455")]),uv,ATLAS)

func security(cv: Control, at: Vector2, scale: float, time: float) -> void:
	_begin(cv,at,scale)
	_pose()
	var shutter := sin(time*2.65)
	_glow(Vector2.ZERO,47.,MED,.24+.10*shutter)
	_part(SHUTTER,Vector2.ZERO,56.)
	# The inner aperture turns independently of the mounting screws.
	_iris(SHUTTER,Vector2.ZERO,56.,16.9,shutter*.38)
	_glow(Vector2(7.*shutter,-1.),13.,Color("ff3e26"),.49)
	_glow(Vector2(7.*shutter,-2.),4.,WHITE,.84)
	_end()

func _iris(tile:int, pivot:Vector2, width:float, radius:float, angle:float) -> void:
	var region := source(tile)
	var uv_scale := region.size/Vector2(ATLAS.get_size())
	var center := region.get_center()/Vector2(ATLAS.get_size()) + pivot/width*uv_scale
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 28:
		var d := Vector2.from_angle(i*TAU/28.)*radius
		pts.append(pivot+d)
		uv.append(center+d.rotated(-angle)/width*uv_scale)
	panel.draw_polygon(pts,PackedColorArray([WHITE]),uv,ATLAS)

func vital(cv: Control, at: Vector2, scale: float, c) -> void:
	_begin(cv,at,scale)
	var beat := fposmod(c.tick_time*(1.75 if c.hp<=28. else 1.12),1.)
	var pulse := exp(-beat*18.)+.49*exp(-absf(beat-.19)*29.) if c.hp>0. else 0.
	_pose(-.036*pulse,Vector2(0,-pulse),Vector2(1.+pulse*.064,1.+pulse*.12))
	_glow(Vector2.ZERO,44.,MED,.14+pulse*.28)
	_part(HEART,Vector2.ZERO,54.,0.,WHITE if c.hp>0. else COLD)
	_glow(Vector2(-3.,-4.),16.,Color("ff4332"),pulse*.67,Vector2(1.34,.82))
	var charge:float=c.shield/c.capacity if c.capacity>0. else 0.
	_pose(0.,Vector2(0,54.-3.*c.shock))
	_part(PLATES,Vector2.ZERO,52.,0.,WHITE if c.defense>0. or c.capacity>0. else Color("97a7bb"))
	_glow(Vector2(0,-4.),11.+10.*charge,ICE,.14+.38*charge+.32*c.shock)
	_end()

func _cylinder(c, rounds:int, t:float) -> void:
	var s = c.state
	# Use the exact delay of the in-hand crane. Rotate the face and socket
	# centres as a unit, leaving reflections on the primers facing the light.
	var open := smoothstep(.09,.17,t)*(1.-smoothstep(.72,.765,t))
	var step := 6.-rounds
	if s.fired>0 and rounds<6:
		step -= 1.-smoothstep(.10,.27,s.shot)
	var angle := step*STEP+TAU*smoothstep(.215,.71,t)
	_pose(-.12*open,Vector2(-6.,-2.)*open,Vector2(1.-open*.13,1.))
	_part(CYLINDER,Vector2.ZERO,120.,angle)
	var eject := smoothstep(.15,.215,t)
	var seating := smoothstep(.56,.63,t) if t>.42 else 1.
	if c.seated or t<.215:
		for i in rounds:
			var p := Vector2.UP.rotated(angle+STEP*i)*32.4
			var lift := 1.-seating if c.seated else eject
			_part(BRASS,p+Vector2(-5.,-8.)*lift,29.8+lift*3.,0.,Color(WHITE,1.-lift))
	if c.loading>0.: _arc(58.,t,ICE)
	if s.shot<.16:
		_glow(Vector2.UP.rotated(angle+STEP*rounds)*32.4,19.,GOLD,.76*exp(-s.shot*19.))

func weapon(cv: Control, at: Vector2, scale: float, c, tone: Color) -> void:
	_begin(cv,at,scale)
	var s = c.state
	var n: int = c.clip[c.weapon]
	var frac: float = n/float(s.most)
	var kick := exp(-s.shot*13.)
	var t := clampf(s.reload,0.,1.)
	var change := smoothstep(.08,.29,t)*(1.-smoothstep(.48,.64,t))
	var time: float = c.tick_time
	_pose()
	_glow(Vector2.ZERO,80.,tone,.09+.14*kick)
	match c.weapon:
		C.REVOLVER:
			_cylinder(c,n,t)
		C.PISTOL:
			_pose(.21+.16*change-.09*kick, Vector2(-5.*change,7.*change+3.*kick))
			_part(MAG)
			# The follower lifts the staggered stack against the feed lips.
			for i in n:
				var pos := Vector2(-8.3+(i%2)*16.6,-32.+i*5.1)
				_part(SLUG,pos+Vector2(0,4.*kick),19.4)
			if n>0: _glow(Vector2(-8.,-32.),11.,GOLD,.25+.32*kick)
		C.SMG:
			_pose(.04*kick)
			_part(DRUM)
			# Thirty-eight small pale links around the feed drum.
			for i in n:
				var a := i*TAU/38.
				_part(LINK,Vector2.UP.rotated(a)*30.,11.3,a)
			_iris(DRUM,Vector2.ZERO,120.,19.,(38-n)*TAU/38.+TAU*t)
			_glow(Vector2.UP.rotated(n*TAU/38.)*30.,10.,tone,kick*.81)
		C.SHOTGUN:
			_pose(.095+.07*kick,Vector2(-2.*change,3.*kick))
			_part(TUBE)
			for i in n:
				_part(SHELL,Vector2(0.,37.5-i*12.5),46.7)
			if c.loading>0. and n<s.most:
				_glow(Vector2(0,37.5-n*12.5),16.,GOLD,.55+.24*sin(time*18.),Vector2(1.6,.56))
		C.LAUNCHER:
			_pose(-.19*change+.08*kick)
			_part(RACK)
			for i in n:
				var p := Vector2(16.-(i%2)*32.,30.-floori(i/2.)*30.)
				_part(PLASMA,p,25.7)
				if i==n-1: _glow(p,16.,GOLD,.23+.22*sin(time*4.))
		C.LMG:
			_part(ROTOR,Vector2.ZERO,120.,s.angle)
			for i in 3:
				var p := Vector2.UP.rotated(s.angle+i*TAU/3.)*28.7
				_glow(p,18.,tone,.21*s.spin+.69*kick)
			_arc(57.,frac,tone)
			_glow(Vector2.ZERO,12.,GOLD,s.spin*.38)
		C.RIFLE:
			_pose(.31+.13*change-.08*kick,Vector2(-6.*change,7.*change))
			_part(COIL)
			var unpowered := 50.*(1.-frac)
			if unpowered>.15:
				_section(COIL,Rect2(-17,-25,34,unpowered),Vector2.ZERO,Color("4a5d70"))
			_glow(Vector2(0,unpowered-25.),15.,ICE,.38*frac+.32*kick,Vector2(1.3,.5))
			_glow(Vector2(0,cos(time*3.3)*17.),13.,WHITE,frac*.3)
		C.MARKSMAN:
			var optic: float = c.p.optic
			_pose(.025*kick,Vector2(0,-2.*optic))
			_part(SCOPE)
			_iris(SCOPE,Vector2(0,3.4),120.,32.,.052*kick)
			_glow(Vector2(-15.+8.*optic,-17.),12.,WHITE,.21+.38*optic,Vector2(.78,1.12))
			_glow(Vector2(0,3.4),15.,tone,optic*.4+kick*.48)
			for i in 5:
				_arc(58.,1.,tone if i<n else COLD,3.6,PI*.26+i*.31,.24)
		C.BURST:
			_pose(.07*kick)
			_part(PRISM)
			var glass := [Vector2(0,-22),Vector2(24,23),Vector2(-24,23)]
			for i in 3:
				var p: Vector2 = glass[i]
				if n>0 and (n%3==0 or i>=3-n%3):
					_glow(p,20.,WHITE,.17+kick*.36)
				else:
					_unlit_facet(i)
			_glow(Vector2(0,7.),32.,tone,kick*.77)
			for i in 8:
				_part(LINK,Vector2(-31.5+i*9.,54.),8.9,PI/2.,WHITE if i*3<n else COLD)
		C.ARC:
			_part(STORM,Vector2.ZERO,116.,s.angle)
			_iris(STORM,Vector2.ZERO,116.,18.7,s.angle*2.3)
			_glow(Vector2.ZERO,28.,tone,(.33+.18*sin(time*6.))*frac)
			_glow(Vector2.ZERO,20.,WHITE,kick*.82)
			for i in 12: _arc(58.,1.,tone if i<n else COLD,2.5,i*TAU/12.,.42)
		C.RAIL:
			_pose(.27-.14*s.charge,Vector2(-2.*kick,4.*kick))
			var power: float = s.charge
			var gap := power*3.3+kick*4.
			# Two sliding shoes, a live emitter and a fixed bridge.
			_section(RAILS,Rect2(-60,15,120,45),Vector2.ZERO)
			_hinge(RAILS,Rect2(-60,-60,51,75),Vector2.ONE*-gap,Vector2.ZERO)
			_hinge(RAILS,Rect2(9,-60,51,75),Vector2.ONE*gap,Vector2.ZERO)
			_section(RAILS,Rect2(-9,-60,18,75),Vector2.ZERO,Color(WHITE,.45+.55*power))
			_glow(Vector2(0,-15),13.,ICE,power*.76,Vector2(1.,3.))
			_glow(Vector2(0,15.-65.*power),12.,WHITE,power)
			for i in 4: _part(LINK,Vector2(-12.+8.*i,37.),11.,0.,WHITE if i<n else COLD)
		C.BEAM:
			_pose(.04*change)
			var heat: float=clampf(c.heat,0.,1.)
			var opening: float=s.open*10.
			var hot:=maxf(heat,float(c.vent>0.))
			_section(GILLS,Rect2(-16,-60,32,120),Vector2.ZERO,WHITE.lerp(Color("ff663c"),hot))
			# Rooted leaves of the radiator move away from the hot reservoir.
			for side in [-1.,1.]:
				var x:=16. if side>0 else -60.
				var flare:=Vector2(0.,opening) if side>0 else Vector2(-opening,0.)
				var metal:=WHITE.lerp(Color("ffac79"),hot)
				_hinge(GILLS,Rect2(x,-60,44,37),Vector2.ZERO,flare,metal)
				_hinge(GILLS,Rect2(x,-23,44,45),flare,flare,metal)
				_hinge(GILLS,Rect2(x,22,44,38),flare,Vector2.ZERO,metal)
			var temp := tone.lerp(Color("ff7828"),hot)
			_glow(Vector2.ZERO,15.,temp,.12+.62*hot,Vector2(1.36,3.24))
			_glow(Vector2(0,18.*sin(time*6.)),12.,WHITE,.5*c.ramp)
		_:
			_melee(c,tone)
	_pose()
	if c.loading>0. and c.weapon!=C.REVOLVER:
		_arc(59.,t,ICE,2.)
	_end()

func _melee(c,tone:Color) -> void:
	var b = c.blade
	var swing := 0.
	if b.busy() and b.move.has("t"):
		var unit := clampf(b.t/float(b.move.t),0.,1.)
		swing=sin(PI*unit)*sin(TAU*unit)
	var guard := 1.-smoothstep(0.,.34,b.guard_t) if c.guard else 0.
	_pose(.16*swing-.13*guard,Vector2(4.*swing,-3.*guard))
	match c.weapon:
		C.KATANA:
			_part(EDGE,Vector2.ZERO,112.)
			# The edge brightens from the guard to the tip as spirit accumulates.
			var power:float=b.gauge
			var p:=Vector2(-29.,31.).bezier_interpolate(Vector2(-3.,20.),Vector2(31.,1.),Vector2(49.,-51.),power)
			_glow(p,17.,tone,power*.72)
			_arc(56.,1.,COLD,2.4,-.71,3.14)
			_arc(56.,power,tone,2.8,-.71,3.14)
			for level in [.3,.6]:
				var a:float=-.71+level*3.14
				_part(LINK,Vector2.from_angle(a)*56.,11.,a+PI/2.,WHITE if power>=level else COLD)
		C.KNIFE:
			var ready := clampf(1.-b.tired/1.1,0.,1.)
			var speed := 1.-ready
			var dash := Vector2(13,-10)*speed
			if speed>0.:
				_part(TALON,-dash,105.,-.08*speed,Color(ICE,.38*speed))
				_arc(57.,ready,tone)
			_part(TALON,dash*.6,108.,.04*speed)
			_glow(Vector2(-3.,5.)+dash*.6,14.,ICE,.18+.4*speed)
			for i in 4:
				var active:bool=i<b.combo and (b.busy() or b.chain>0.)
				_part(LINK,Vector2(1.+i*10.,45.-i*6.),15.,.48,WHITE if active else COLD)
		C.ECLIPSE:
			# Flip the face about the shield grip while the axe wings deploy.
			var m:float=clampf(b.morph,0.,1.)
			var flip:=sin(m*PI)
			_pose(.12*swing+.32*flip,Vector2(0,-8.),Vector2(1.-.63*flip,1.+.08*flip))
			var reveal:=smoothstep(.31,.72,m)
			_part(SHIELD,Vector2.ZERO,100.,-.3*flip,Color(WHITE,1.-reveal))
			_part(AXE,Vector2.ZERO,105.,.5*flip,Color(WHITE,reveal))
			_glow(Vector2(0,-8.),19.,GOLD,.16+flip*.69)
			_pose()
			for i in 5:
				var p:=Vector2(-31.+i*15.5,48.)
				_part(PHIAL,p,18.,0.,WHITE if i<b.phials else COLD)
				if i<b.phials: _glow(p,13.,GOLD,.41)
		C.HAMMER:
			_part(ANVIL,Vector2.ZERO,100.)
			var hub:=Vector2(3.,-16.)
			_iris(ANVIL,hub,100.,13.,b.charge*3.2)
			for i in 3:
				var active:bool=i<b.level
				_arc(48.+5.*i,1.,ICE if active else Color(COLD,.70),2.15)
				if active:
					_glow(Vector2.from_angle(c.tick_time*2.+i*2.09)*(48.+5.*i),9.,WHITE,.62)
			_glow(hub,24.,ICE,b.level/3.)
		C.GLAIVE:
			var ready := clampf(1.-b.tired/1.25,0.,1.)
			var turn:float=-(1.-ready)*.71
			_part(CRESCENT,Vector2.ZERO,107.,turn,COLD.lerp(WHITE,.48+.52*ready))
			_arc(57.,ready,tone,2.3,2.8,3.75)
			_glow(Vector2.from_angle(2.8+3.75*ready)*57.,12.,tone,.76)
	if c.guard or b.parry>0.:
		_pose()
		_arc(60.,1.,GOLD if b.parry>0. else ICE,2.5)
