extends Node3D
## Every weapon effect in the world. Each family is one MultiMesh whose instances animate in the shader,
## so a full magazine costs a handful of draws and nothing is created or freed during a fight.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const IGNITION:=Color("fff0bc")
const AFTERGLOW:=Color("fb4815")
enum {STAR,RING,BLOOM,SHARDS,SQUARES,SUN,JETS,ARCS,VOID,FLAME,CUT,CROSS,PRISM,WIND,SURGE,PLUME,FOCUS,FIREBALL,WELL,INDUCTION,DEFLECT,FAULT,COIL,EXHAUST}
enum {SLUG,LINE,DASH,VEIL,RAILRAY,BOLT,HELIX,RAY,PELLET,FORK}
enum {SPARK,PIXEL,SPLINTER,EMBER,GLINT,ASH,SKIP}
enum {HOLE,SCORCH,SCORE,CRATER,MOLTEN,GLITCHED,SPALL,BUCKLE,PRESS,BEAM_PIT}

class Pool:
	var mm:=MultiMesh.new()
	var node:=MultiMeshInstance3D.new()
	var at:=0
	var capacity:int
	var held:=0
	var mat:ShaderMaterial
	func _init(mesh:Mesh,shader:String,count:int,reserved:=0):
		capacity=count
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=count+reserved
		for i in mm.instance_count:
			mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3.ZERO))
			mm.set_instance_custom_data(i,Color(-99.,1.,0.,0.))
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/%s.gdshader"%shader)
		node.multimesh=mm
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb=AABB(Vector3.ONE*-2e5,Vector3.ONE*4e5)
	# Continuous effects own the final slots for one frame. Combat refreshes
	# them after the weapon pose, so a release or weapon swap leaves no ghost.
	func begin_frame(now:float):
		mat.set_shader_parameter("now",now)
		for i in held:mm.set_instance_custom_data(capacity+i,Color(-99.,1.,0.,0.))
		held=0
	func put(xf:Transform3D,col:Color,custom:Color,slot:=-1)->int:
		var i:=at
		if slot>=0:
			i=capacity+slot
			held=maxi(held,slot+1)
		else:at=(at+1)%capacity
		mm.set_instance_transform(i,xf)
		mm.set_instance_color(i,col)
		mm.set_instance_custom_data(i,custom)
		return i

var c
var clock:=0.
var rng:=RandomNumberGenerator.new()
var sprites:Pool
var near:Pool                # muzzle light on the first-person weapon, in its own space
var beam_line:=-1
var streaks:Pool
var sparks:Pool
var smoke:Pool
var near_smoke:Pool
var decals:Pool
var chips:Pool
var hot_air:Pool
var hot_air_until:=0.
var lamps:Array[OmniLight3D]=[]
var lamp_life:=[]
var lamp_at:=0
var contact_light:=SpotLight3D.new()
var contact_time:=0.
var shocks:=[]
var cases:=[]
var charges:=[]
var moon:MeshInstance3D
var moon_t:=0.
var moon_step:=-1
var struck:={}
var smoke_t:=0.

static func quad(n:=1)->ArrayMesh:
	var m:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var pos:=PackedVector3Array();var uv:=PackedVector2Array();var idx:=PackedInt32Array()
	for i in n+1:
		for j in [-1.,1.]:
			pos.append(Vector3(-1.+2.*i/n if n==1 else float(i)/n,j,0.))
			uv.append(Vector2(float(i)/n,.5-j*.5))
	for i in n:idx.append_array(PackedInt32Array([i*2,i*2+2,i*2+1,i*2+1,i*2+2,i*2+3]))
	a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=idx
	var nor:=PackedVector3Array();nor.resize(pos.size());nor.fill(Z)
	a[Mesh.ARRAY_NORMAL]=nor
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

func setup(system):
	c=system
	name="Effects"
	top_level=true
	rng.seed=90210
	var flat:=quad()
	sprites=Pool.new(flat,"arsenal_sprite",96,4)
	near=Pool.new(flat,"arsenal_sprite",16,1)
	streaks=Pool.new(quad(88),"arsenal_streak",72,2)
	sparks=Pool.new(flat,"arsenal_spark",420)
	smoke=Pool.new(flat,"arsenal_smoke",72)
	near_smoke=Pool.new(flat,"arsenal_smoke",18)
	decals=Pool.new(flat,"arsenal_decal",96)
	# The pressure shell lasts a fraction of a second. Buoyant exhaust
	# outlives it and must never evict a shock, projectile or light.
	hot_air=Pool.new(flat,"arsenal_hot_air",6)
	hot_air.mat.render_priority=-4
	hot_air.node.hide()
	add_child(hot_air.node)
	for pool in [sprites,near]:
		pool.mat.set_shader_parameter("jet",preload("res://assets/arsenal/particles/muzzle_03.png"))
		pool.mat.set_shader_parameter("branches",preload("res://assets/arsenal/particles/spark_04.png"))
	for pool in [smoke,near_smoke]:
		pool.mat.set_shader_parameter("plume",preload("res://assets/arsenal/particles/smoke_05.png"))
	decals.mat.set_shader_parameter("scorch",preload("res://assets/arsenal/particles/scorch_02.png"))
	var block:=BoxMesh.new()
	block.size=Vector3.ONE
	chips=Pool.new(block,"arsenal_chip",120)
	decals.node.sorting_offset=-4.
	for p in [decals,chips,smoke,streaks,sparks,sprites]:add_child(p.node)
	# Single short throw onto the surface selected by combat's actual ray.
	# Keep it separate from the FIFO of explosions and muzzle flashes.
	contact_light.name="BeamContact"
	contact_light.spot_range=.83
	contact_light.spot_angle=68.
	contact_light.spot_angle_attenuation=1.74
	contact_light.light_color=D.hue(C.BEAM).lerp(Color.WHITE,.16)
	contact_light.light_specular=.38
	contact_light.light_volumetric_fog_energy=.08
	contact_light.shadow_enabled=true
	contact_light.shadow_bias=.025
	contact_light.visible=false
	add_child(contact_light)
	for i in 5:
		var l:=OmniLight3D.new()
		l.light_energy=0.
		l.visible=false
		l.shadow_enabled=false
		l.light_volumetric_fog_energy=.35
		add_child(l)
		lamps.append(l)
		lamp_life.append([0.,1.,0.,Color.WHITE,false])
	for i in 5:
		var s:=MeshInstance3D.new()
		var ball:=SphereMesh.new()
		ball.radius=1.
		ball.height=2.
		ball.radial_segments=40
		ball.rings=20
		s.mesh=ball
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/arsenal_shock.gdshader")
		s.material_override=m
		s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible=false
		add_child(s)
		shocks.append([s,m,9.,1.,1.,false])

## A colour with its darker companion folded into alpha: tenths of strength, then hue.
func ink(id:int,gain:=2.6,key:="energy",under:="deep")->Color:
	var a:=D.hue(id,key)
	var d:=D.hue(id,under)
	var g:=a.srgb_to_linear()
	return Color(g.r*gain,g.g*gain,g.b*gain,minf(12.,roundf(gain*3.6*d.v))+minf(d.h,.98))

func tone(a:Color,d:Color,gain:=2.6)->Color:
	var g:=a.srgb_to_linear()
	return Color(g.r*gain,g.g*gain,g.b*gain,minf(12.,roundf(gain*3.6*d.v))+minf(d.h,.98))

func _process(dt:float):
	if get_tree().paused:return
	clock+=dt
	if clock>900.:
		clock-=900.
		hot_air_until=0.
		for p in [sprites,near,streaks,sparks,smoke,near_smoke,decals,chips,hot_air]:
			for i in p.mm.instance_count:p.mm.set_instance_custom_data(i,Color(-99.,1.,0.,0.))
	if hot_air.node.visible:
		if clock>=hot_air_until:hot_air.node.hide()
		else:hot_air.begin_frame(clock)
	for p in [sprites,near,streaks,sparks,smoke,near_smoke,decals,chips]:p.begin_frame(clock)
	var optic:float=c.p.optic if is_instance_valid(c.p) else 0.
	for pool in [near,streaks,sprites]:pool.mat.set_shader_parameter("optic",optic)
	if contact_time>0.:
		contact_time=maxf(0.,contact_time-dt)
		contact_light.light_energy=contact_energy*smoothstep(0.,.095,contact_time)
		contact_light.visible=contact_time>0.
	for i in lamps.size():
		var s:Array=lamp_life[i]
		if s[0]<=0.:continue
		s[0]-=dt
		var k:=maxf(0.,s[0]/s[1])
		if s[4]:
			# Match the brief white ignition, amber combustion and dim red tail.
			# Re-use the same lamp for all three, including under time dilation.
			var fuel:Color=s[3]
			var colour:=AFTERGLOW.lerp(fuel,smoothstep(.12,.81,k))
			lamps[i].light_color=colour.lerp(IGNITION,smoothstep(.77,1.,k)*.79)
			var pulse:=1.+.065*sin(k*32.)+.035*sin(k*53.)
			lamps[i].light_energy=s[2]*k*(.36+.64*k)*pulse
		else:lamps[i].light_energy=s[2]*k*k
		lamps[i].visible=s[0]>0.
	for s in shocks:
		if s[2]>=1.:continue
		s[2]+=dt/s[3]
		s[0].visible=s[2]<1.
		var r:float=s[4]*(1.-pow(1.-clampf(s[2],0.,1.),3.))
		s[0].scale=Vector3(r,r*(.10 if s[5] else 1.),r)
		s[1].set_shader_parameter("t",clampf(s[2],0.,1.))
	_cases(dt)
	_charges(dt)
	if moon_t>0.:
		moon_t-=dt
		if moon_t<=0. and is_instance_valid(moon):
			moon.hide()
			moon_step=-1
	for a in struck.keys():
		var h:Dictionary=struck[a]
		h.flash=maxf(0.,h.flash-dt*6.5)
		h.shield=maxf(0.,h.shield-dt*4.2)
		h.fall=maxf(0.,h.fall-dt*.85)
		if not is_instance_valid(a):
			struck.erase(a)
			continue
		var m:ShaderMaterial=h.mat
		if is_instance_valid(h.bone):
			m.set_shader_parameter("point",h.bone.to_global(h.offset))
		m.set_shader_parameter("flash",h.flash)
		m.set_shader_parameter("shield",h.shield)
		m.set_shader_parameter("fall",h.fall)
		if h.flash<=0. and h.shield<=0. and h.fall<=0.:
			for g in h.list:
				if is_instance_valid(g) and g.material_overlay==m:g.material_overlay=null
			struck.erase(a)

# ------------------------------------------------------------------ primitives
func sprite(kind:int,at:Vector3,size:float,life:float,col:Color,turn:=-1.,stretch:=1.):
	sprites.put(Transform3D(Basis.from_scale(Vector3(size,size*stretch,1.)),at),col,Color(clock,life,kind,turn if turn>=0. else rng.randf()))

## A flash lying in a plane, such as a ring spreading over a floor.
func sheet(kind:int,at:Vector3,n:Vector3,size:float,life:float,col:Color,turn:=0.):
	sprites.put(Transform3D(_plane(n,turn).scaled_local(Vector3(size,size,1.)),at+n*.02),col,Color(clock,-life,kind,rng.randf()))

static func _plane(n:Vector3,turn:=0.)->Basis:
	var x:=n.cross(Y if absf(n.y)<.95 else X).normalized()
	return Basis(x,n.cross(x),n)*Basis(Z,turn)

func streak(kind:int,a:Vector3,b:Vector3,width:float,life:float,col:Color,travel:=.05,sway:=0.,seed_:=-1.,slot:=-1)->int:
	var d:=b-a
	if d.length()<.05:return -1
	var s:=d.cross(Y).normalized() if absf(d.normalized().y)<.98 else X
	var xf:=Transform3D(Basis(d,Vector3(width,sway,travel),s),a)
	var params:=Color(clock,life,kind,seed_ if seed_>=0. else rng.randf())
	var index:=streaks.put(xf,col,params,slot)
	if kind==RAY:beam_line=index
	return index

func spray(kind:int,at:Vector3,n:Vector3,count:int,speed:float,spread:float,size:float,life:float,col:Color,gravity:=9.,drag:=1.6):
	var up:Vector3=c.p.up_direction if is_instance_valid(c.p) else Y
	for i in count:
		var d:=(n+_ball()*spread).normalized()
		if d.dot(n)<.03:d=(d-n*(d.dot(n)-.05)).normalized()
		sparks.put(Transform3D(Basis(d*speed*rng.randf_range(.35,1.),Vector3(size*rng.randf_range(.6,1.2),gravity,drag),up),at+n*.012),col,Color(clock-rng.randf()*.012,life*rng.randf_range(.55,1.),kind,rng.randf()))

func _ball()->Vector3:
	return Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))

func puff(at:Vector3,drift:Vector3,s0:float,s1:float,dense:float,life:float,col:Color,view:=false):
	(near_smoke if view else smoke).put(Transform3D(Basis(drift,Vector3(s0,s1,dense),Z),at),col,Color(clock,life,0.,rng.randf()))

func decal(kind:int,at:Vector3,n:Vector3,size:float,life:float,col:Color,turn:=-1.):
	decals.put(Transform3D(_plane(n,turn if turn>-1. else rng.randf()*TAU).scaled_local(Vector3(size,size,1.)),at+n*(.006+rng.randf()*.003)),col,Color(clock,life,kind,rng.randf()))

func chip(at:Vector3,n:Vector3,count:int,speed:float,size:float,col:Color,ground:=false):
	var up:Vector3=c.p.up_direction if is_instance_valid(c.p) else Y
	for i in count:
		var d:=(n+_ball()*.75).normalized()
		chips.put(Transform3D(Basis(d*speed*rng.randf_range(.4,1.),Vector3(size*rng.randf_range(.5,1.3),13.,.5),up),at+n*.02),col*rng.randf_range(.7,1.2),Color(clock,rng.randf_range(.5,.95),float(ground),rng.randf()))

func lamp(at:Vector3,col:Color,energy:float,reach:float,life:float,thermal:=false):
	var l:=lamps[lamp_at]
	l.global_position=at
	l.light_color=col.lerp(IGNITION,.79) if thermal else col
	l.omni_range=reach
	energy*=.6
	l.light_energy=energy
	l.visible=true
	lamp_life[lamp_at]=[life,life,energy,col,thermal]
	lamp_at=(lamp_at+1)%lamps.size()

func shock(at:Vector3,radius:float,life:float,col:Color,up:=Y,flat:=false,heated:=false):
	var s:Array=shocks.pop_front()
	shocks.append(s)
	s[0].global_transform=Transform3D(Basis(Quaternion(Y,up)),at)
	s[1].set_shader_parameter("tint",col)
	s[1].set_shader_parameter("flat_",float(flat))
	# Refract the opaque scene before transparent embers, dust and blast lobes.
	s[1].render_priority=-3 if heated else 0
	s[1].set_shader_parameter("heated",heated)
	s[2]=0.
	s[3]=life
	s[4]=radius
	s[5]=flat

func _exhaust(at:Vector3,up:Vector3,width:float,height:float,life:float,seed_:float,blast:bool):
	var xf:=Basis(Quaternion(Y,up)).scaled_local(Vector3(width,height,1.))
	hot_air.put(Transform3D(xf,at),Color.WHITE,Color(clock,life,float(blast),seed_))
	hot_air_until=maxf(hot_air_until,clock+life)
	hot_air.begin_frame(clock)
	hot_air.node.show()

# ------------------------------------------------------------------ at the muzzle
## xf: the muzzle with +X along the bore. In first person 'pool' is the view's own set and sizes are weapon metres.
func muzzle(id:int,xf:Transform3D,view:=false,shot:=0,shrink:=1.):
	var col:=ink(id,3.4)
	var kind:int=D.SPEC[id].fx
	var at:=xf.origin
	var fwd:=xf.basis.x.normalized()
	var put:=func(k:int,ahead:float,size:float,life:float,ch:Color,turn:=-1.,st:=1.):
		# Confine the near flash to the weapon, especially when sighted.
		if view:
			size*=.61 if k==BLOOM else .73
			if k==BLOOM:ch=Color(ch.r*.38,ch.g*.38,ch.b*.38,ch.a)
		(near if view else sprites).put(Transform3D(Basis.from_scale(Vector3(size,size*st,1.)*shrink),at+fwd*ahead),ch,Color(clock,life,k,turn if turn>=0. else rng.randf()))
	var jet:=func(length_:float,radius:float,life:float,ch:Color):
		var shape:=xf.basis.orthonormalized().scaled_local(Vector3(length_,radius,radius)*shrink)
		(near if view else sprites).put(Transform3D(shape,at),ch,Color(clock,life,PLUME,rng.randf()))
	var smoke_col:=Color(.42,.44,.47,.0)
	match kind:
		D.EMBER:
			jet.call(.36,.078,.06,col)
			put.call(STAR,.018,.086,.045,col)
			put.call(BLOOM,.03,.20,.07,ink(id,1.6))
		D.SOLAR:
			jet.call(.69,.133,.087,col)
			put.call(SUN,.03,.108,.049,col)
			put.call(JETS,.0,.17,.050,ink(id,2.6),0.,.47)
			put.call(BLOOM,.04,.22,.081,ink(id,1.2))
		D.ION:
			jet.call(.48,.087,.064,col)
			put.call(STAR,.028,.10,.041,col)
			put.call(JETS,-.030,.17,.045,ink(id,2.6),0.,.34)
			put.call(BLOOM,.03,.26,.065,ink(id,1.3))
		D.GLITCH:
			put.call(SQUARES,.04,.115,.055,col)
			put.call(STAR,.03,.085,.040,tone(D.hue(id,"deep"),D.hue(id),2.8))
		D.IRIS:
			var h:Color=[Color("39d8ff"),Color("a56bff"),Color("ff5fa2")][shot%3]
			jet.call(.37,.072,.058,tone(h,h.darkened(.4),2.8))
			put.call(PRISM if shot%3==2 else STAR,.05,.17 if shot%3==2 else .13,.075,tone(h,h.darkened(.4),3.2))
			put.call(BLOOM,.03,.24,.07,tone(h,h,1.3))
		D.GALE:
			jet.call(.45,.105,.060,col)
			put.call(WIND,.05,.14,.057,col)
			put.call(STAR,.04,.13,.040,tone(Color("fff2c2"),Color("ff9a3c"),3.))
		D.MAGMA:
			jet.call(.82,.22,.118,col)
			put.call(SUN,.03,.157,.063,col)
			put.call(BLOOM,.05,.32,.097,ink(id,1.5))
			smoke_col=Color(.40,.36,.33,.05)
		D.METEOR:
			jet.call(.59,.19,.14,col)
			put.call(RING,.06,.13,.115,ink(id,1.9))
			put.call(STAR,.05,.18,.08,col)
			put.call(BLOOM,.04,.34,.12,ink(id,1.3))
		D.VOID:
			put.call(VOID,.05,.172,.16,ink(id,1.8))
			put.call(STAR,.04,.20,.06,ink(id,3.6))
			put.call(BLOOM,.03,.38,.10,ink(id,1.4))
			smoke_col=Color(.20,.15,.30,.12)
		D.RAIL:
			put.call(CROSS,.04,.28,.074,ink(id,3.1),0.)
			jet.call(.64,.10,.089,ink(id,2.6))
			put.call(ARCS,.0,.15,.13,ink(id,2.4))
			put.call(BLOOM,.04,.28,.105,ink(id,1.2))
		D.ARC:
			put.call(ARCS,.015,.175,.10,ink(id,2.45))
			put.call(BLOOM,.02,.22,.094,ink(id,1.1))
		D.BEAM:
			put.call(BLOOM,.02,.13,.06,ink(id,1.2))
			put.call(STAR,.02,.075,.05,ink(id,2.2))
		_:
			put.call(STAR,.04,.20,.06,tone(Color("ff6a52"),Color("b01010"),3.))
	if kind!=D.BEAM:
		# After ejection the sparks move independently of the recoiling view model.
		var muzzle_world:Transform3D=near.node.global_transform*xf if view else xf
		_vent(id,kind,muzzle_world,view,shot,shrink)
		var heavy:float=D.SPEC[id].weight
		for i in (3 if heavy>=1.3 else (1 if shot%2==0 else 0)):
			puff(at+fwd*(.03+.05*i),fwd*(.8+.5*i)+xf.basis.y.normalized()*.18+_ball()*.12,.035*(1. if view else 1.4),.15*heavy*(1. if view else 1.6),.20 if view else .26,.55+.35*heavy,smoke_col,view)

func _vent(id:int,fx:int,xf:Transform3D,view:bool,shot:int,shrink:float):
	var big:=fx in [D.SOLAR,D.MAGMA,D.METEOR,D.RAIL]
	var rapid:=fx in [D.ION,D.GLITCH,D.GALE,D.IRIS]
	if rapid and shot%2==0:return
	var count:=17 if big else (4 if rapid else 8)
	var scale_:=.29 if view else 1.
	var axis:=xf.basis.orthonormalized()
	var up:Vector3=c.p.up_direction
	var hot:=fx in [D.SOLAR,D.EMBER,D.MAGMA,D.METEOR,D.GALE]
	var glow:=tone(Color("ffbd63"),Color("ff4416"),3.1) if hot else ink(id,2.9)
	for i in count:
		var angle:=rng.randf()*TAU
		var side:=axis.z*cos(angle)+axis.y*sin(angle)
		var drift:=side*rng.randf_range(.8,3.4)*shrink+axis.x*rng.randf_range(2.3,7.6)
		var pos:=xf.origin+(axis.x*.036+side*.023)*scale_
		var chip_kind:=SPARK if i%3!=1 else (EMBER if hot else SPLINTER)
		var data:=Vector3(rng.randf_range(.0018,.0056)*scale_*shrink,4.*scale_,5.8)
		sparks.put(Transform3D(Basis(drift*scale_,data,up),pos),glow,
			Color(clock,rng.randf_range(.08,.24),chip_kind,rng.randf()))
	if big:
		puff(xf.origin+axis.x*.08*scale_,(axis.x*1.4+up*.49)*scale_,
			.054*scale_,.34*scale_,.36,.48,Color(.33,.31,.28,.16))

func flare(id:int,at:Vector3,scale_:=1.):
	var s:Dictionary=D.SPEC[id]
	var w:float=clampf(s.kick[3],.15,1.4)
	lamp(at,D.hue(id),(.76+2.65*w)*scale_,2.7+2.65*w,.05+.05*w)

## A single ring drawn in muzzle space. The sights stay clear as the coils close.
func induction(xf:Transform3D,view:bool,ads:float,amount:float):
	var size:=lerpf(.205,.115,amount)*lerpf(1.,.42,ads) if view else .34
	var at:=xf.origin+xf.basis.x.normalized()*.04
	var pool:=near if view else sprites
	pool.put(Transform3D(Basis.from_scale(Vector3(size,size,1.)),at),ink(C.RAIL,2.4),Color(clock,1.,INDUCTION,amount),0)

# ------------------------------------------------------------------ along the path
func trace(id:int,a:Vector3,b:Vector3,shot:=0):
	var L:=a.distance_to(b)
	if L<.12:return
	var travel:=clampf(L/420.,.018,.16)
	match int(D.SPEC[id].fx):
		D.EMBER:streak(SLUG,a,b,.020,travel*1.5+.03,ink(id,3.2),travel)
		D.SOLAR:
			streak(SLUG,a,b,.052,travel*1.5+.06,ink(id,3.6),travel)
			streak(LINE,a,b,.012,.092,ink(id,1.6),travel*.6)
			var d:=(b-a)/L
			var count:=mini(12,int(L*1.3))
			for i in count:
				var u:=(i+rng.randf())/count
				sparks.put(Transform3D(Basis(_ball()*.35+d*.6,Vector3(.010,1.1,1.6),c.p.up_direction),a+d*(L*u)),ink(id,2.8),Color(clock+travel*u,.55,EMBER,rng.randf()))
		D.ION:
			streak(LINE,a,b,.017,.15,ink(id,2.6),travel*.5)
			streak(HELIX,a,b,.0060,.24,ink(id,1.8),travel*.5,.022,0.)
			streak(HELIX,a,b,.0060,.24,tone(D.hue(id,"deep"),D.hue(id),2.4),travel*.5,.022,.5)
		D.GLITCH:streak(DASH,a,b,.020,.13,ink(id,2.7) if shot%2==0 else tone(D.hue(id,"deep"),D.hue(id),2.7),travel*.5)
		D.IRIS:
			var h:Color=[Color("39d8ff"),Color("a56bff"),Color("ff5fa2")][shot%3]
			streak(LINE,a,b,.020,.17,tone(h,h.darkened(.45),2.8),travel*.5)
			streak(SLUG,a,b,.026,travel*1.4+.04,tone(h.lightened(.2),h,3.2),travel)
		D.GALE:
			var hot_:=shot%4==0
			streak(SLUG,a,b,.030 if hot_ else .016,travel*1.4+.03,tone(Color("ffd27a"),Color("ff8a2c"),3.6) if hot_ else ink(id,2.6),travel)
		D.MAGMA:streak(PELLET,a,b,.007,travel*2.2+.05,ink(id,2.2),travel*1.8)
		D.VOID:
			streak(VEIL,a,b,.055,1.05,ink(id,2.4),travel*.4,.16)
			streak(LINE,a,b,.024,.16,ink(id,3.8),travel*.3)
		D.RAIL:
			streak(RAILRAY,a,b,.080,.48,ink(id,3.2),.001)
			streak(HELIX,a,b,.013,.95,ink(id,2.6),.001,.13,0.)
			streak(HELIX,a,b,.013,.95,tone(D.hue(id,"deep"),D.hue(id),2.6),.001,.13,.5)
			var d:=(b-a)/L
			# Pressure ripples follow the slug. Keep the first metre clear of the lens.
			for i in 8:
				var along:=1.64+2.2*i
				if along>=L:break
				var r:=minf(.33,along*.076)
				var frame:=_plane(d).scaled_local(Vector3(r,r,1.))
				sprites.put(Transform3D(frame,a+d*along),ink(id,1.9),Color(clock+.007*i,-.23,RING,rng.randf()))
		D.HOSTILE,_:streak(SLUG,a,b,.030,travel*1.5+.05,tone(Color("ff5a44"),Color("c01010"),3.4),travel)

func hostile(a:Vector3,b:Vector3):
	var L:=a.distance_to(b)
	if L<.12:return
	var t:=clampf(L/210.,.03,.2)
	streak(SLUG,a,b,.034,t*1.5+.06,tone(Color("ff5a44"),Color("c01010"),3.6),t)
	var d:=(b-a)/L
	sprite(STAR,a+d*.05,.24,.07,tone(Color("ff7a5a"),Color("c01010"),3.2))
	lamp(a,Color("ff6a4a"),3.,5.,.09)

## Lightning along a list of points, forked a little at every stop.
func bolt(id:int,pts:Array):
	for i in pts.size()-1:
		var a:Vector3=pts[i]
		var b:Vector3=pts[i+1]
		var w:=.029 if i==0 else .021
		var seed_:=rng.randf()*.99
		var life:=.196+.026*i
		# Integer part chooses a fork. Fractional part reproduces the parent path.
		streak(BOLT,a,b,w,life,ink(id,2.85),.001,.27,seed_)
		for k in 3:
			streak(FORK,a,b,w*.43,life,tone(D.hue(id,"deep"),D.hue(id),2.7),.001,.27,seed_+k+1.)
		sprite(ARCS,b,maxf(.18,.32-.04*i),.15,ink(id,2.65))
		lamp(b,D.hue(id),2.1,3.7,.12)

## One core and one winding filament, irrespective of the rendering rate.
func ray(id:int,a:Vector3,b:Vector3,strength:float):
	streak(RAY,a,b,.016+.019*strength,1.,ink(id,2.1+1.2*strength),.001,0.,strength,0)
	streak(HELIX,a,b,.004+.003*strength,1.,ink(id,1.4+strength),.001,.017+.012*strength,fposmod(-clock*.87,1.),1)

# ------------------------------------------------------------------ where it lands
var contact_energy:=0.

func _beam_spill(at:Vector3,n:Vector3,power:float):
	contact_light.global_position=at+n*.178
	contact_light.look_at(at,X if absf(n.y)>.96 else Y)
	contact_energy=.31+.42*power
	contact_light.light_energy=contact_energy
	contact_light.visible=true
	contact_time=.16

const DUST:={"metal":Color(.34,.36,.39),"stone":Color(.50,.48,.45),"green":Color(.30,.38,.20),"sand":Color(.58,.46,.32),"snow":Color(.82,.88,.94),"body":Color(.40,.42,.45),"shield":Color(.4,.7,.9),"glass":Color(.6,.7,.75)}

# A clustered fan tangent to the struck surface stays readable from head on.
# Small particles leave later than the first incandescent fragments.
func _impact_fan(at:Vector3,n:Vector3,count:int,speed:float,col:Color,cold:=false):
	var plane:=_plane(n)
	var up:Vector3=c.p.up_direction
	var start:=rng.randf()*TAU
	var lobes:=rng.randi_range(3,6)
	for i in count:
		var a:=start+TAU*(i%lobes)/lobes+rng.randfn(0.,.22)
		var side:=plane.x*cos(a)+plane.y*sin(a)
		var slow:=i%3==1
		var d:=side+n*rng.randf_range(.15,1.05)+up*.17
		var v:=d*speed*rng.randf_range(.43,1.17)*(.53 if slow else 1.)
		var kind:=SPARK if not slow else (SPLINTER if cold else EMBER)
		var data:=Vector3(rng.randf_range(.012,.029),3.1 if cold else 9.8,3.3)
		var delay:=rng.randf_range(.012,.055) if slow else -.009
		var life:=rng.randf_range(.17,.38)+(.14 if slow else 0.)
		sparks.put(Transform3D(Basis(v,data,up),at+n*.022),col,Color(clock+delay,life,kind,rng.randf()))

func strike(id:int,at:Vector3,n:Vector3,what:String,shot:=0,power:=1.):
	if n.length_squared()<.5:n=Y
	var body:=what in ["body","shield"]
	var fx:int=D.SPEC[id].fx
	var col:=ink(id,3.2)
	var p:=at+n*.03
	var soft:=what in ["sand","snow","green"]
	var mark:=not (body or soft)
	match fx:
		D.EMBER:
			sprite(STAR,p,.20*power,.085,col)
			spray(SPARK,at,n,7,6.5,.75,.009,.32,col)
			if mark:decal(HOLE,at,n,.060,9.,ink(id,1.))
		D.SOLAR:
			sprite(SUN,p,.27*power,.086,col)
			# Retain the Vesper flash on all hits. Only a hard, conductive
			# surface sustains the long incandescent spray and hot crater.
			if soft:
				spray(EMBER,at,n,3,2.1,.82,.011,.17,col,6.,3.)
			elif what=="stone":
				spray(EMBER,at,n,5,2.8,.9,.013,.24,col,6.,3.)
				decal(HOLE,at,n,.084,9.,ink(id,.45))
			else:
				sheet(SURGE,at,n,.45*power,.185,ink(id,1.8))
				spray(EMBER,at,n,16,3.4,.9,.017,.85,col,1.4,2.2)
				spray(SPARK,at,n,10,9.,.8,.012,.42,col)
				if mark:decal(MOLTEN,at,n,.13,10.,ink(id,1.))
			lamp(p,D.hue(id),2.3,3.6,.12)
		D.ION:
			sprite(SHARDS,p,.30*power,.17,col)
			if shot%2==0:sheet(RING,at,n,.30*power,.20,ink(id,2.2))
			spray(SPLINTER,at,n,6,4.2,.8,.016,.30,col,2.,2.6)
			if mark:decal(HOLE,at,n,.068,9.,ink(id,1.))
		D.GLITCH:
			var alt:=tone(D.hue(id,"deep"),D.hue(id),3.)
			sprite(SQUARES,p,.24*power,.17,col if shot%2==0 else alt)
			spray(PIXEL,at,n,7,2.8,.9,.014,.42,col if shot%2 else alt,0.,3.2)
			if mark:decal(GLITCHED,at,n,.13,2.6,ink(id,1.))
		D.IRIS:
			var h:Color=[Color("39d8ff"),Color("a56bff"),Color("ff5fa2")][shot%3]
			var hc:=tone(h,h.darkened(.45),3.2)
			if shot%3==2:
				sprite(PRISM,p,.50*power,.24,hc)
				sheet(RING,at,n,.46*power,.26,hc)
				for q in [Color("39d8ff"),Color("a56bff"),Color("ff5fa2")]:spray(SPLINTER,at,n,4,5.,.9,.018,.36,tone(q,q.darkened(.4),3.),1.5,2.4)
			else:
				sprite(SHARDS,p,.27*power,.15,hc)
				spray(SPLINTER,at,n,5,4.6,.8,.014,.28,hc,2.,2.6)
			if mark:decal(HOLE,at,n,.066,9.,tone(h,h,1.))
		D.GALE:
			sprite(WIND if shot%3==0 else STAR,p,.25*power,.12,col)
			spray(SPARK,at,n,5,8.,.7,.009,.28,tone(Color("ffe0a0"),Color("ff8a2c"),3.2))
			if mark:decal(HOLE,at,n,.058,8.,ink(id,1.))
		D.MAGMA:
			# Root at the hit. Follow local gravity even on a rotating deck,
			# redirecting into open air where the shot hit an overhang.
			var up:Vector3=c.p.up_direction
			var rise:=(up+n*(.12+maxf(0.,-up.dot(n)))).normalized()
			var size:=(.22 if shot==0 else .14)*power
			var flame:=Basis(Quaternion(Y,rise)).scaled_local(Vector3(.84*size,1.17*size,1.))
			var life:=.20 if body or soft else (.48 if shot==0 else .34)
			var seed_:=rng.randf()
			sprites.put(Transform3D(flame,at+n*.016),col,Color(clock,life,FLAME,seed_))
			if mark and shot==0:
				lamp(p+n*.116,D.hue(id),.71*power,1.26,.46,true)
				_exhaust(at+n*.035,rise,size*1.15,size*3.16,.89,seed_,false)
			spray(EMBER,at,n,5,3.,.9,.016,.75,col,7.,1.2)
			spray(SPARK,at,n,4,6.,.9,.011,.36,col)
			if mark:decal(MOLTEN,at,n,.105,10.,ink(id,1.1))
		D.VOID:
			sprite(VOID,p,.62*power,.46,ink(id,3.))
			spray(SPLINTER,at,n,12,5.,.9,.022,.62,ink(id,3.),-1.4,3.)
			puff(p,n*.5,.10,.62,.55,1.1,Color(.10,.06,.18,.05))
			lamp(p,D.hue(id),4.2,5.,.22)
			if mark:decal(HOLE,at,n,.11,12.,ink(id,1.3))
		D.RAIL:
			sprite(CROSS,p,.72*power,.14,ink(id,3.))
			sprite(ARCS,p,.62*power,.26,col)
			sheet(SURGE,at,n,.83*power,.29,ink(id,2.2))
			spray(SPARK,at,n,30,14.,.85,.016,.62,col,7.,1.1)
			lamp(p,D.hue(id),4.2,6.,.20)
			if mark:decal(MOLTEN,at,n,.17,14.,ink(id,1.5))
		D.ARC:
			spray(SPARK,at,n,8,5.5,.95,.010,.32,col,3.,2.)
			if mark:decal(SCORCH,at,n,.22,8.,ink(id,.9))
		D.BEAM:
			# The glare follows the surface, with a tight hot centre and
			# a separate, cooling heat mark only on solid scenery.
			sprite(STAR,at+n*.008,.048+.043*power,.068,ink(id,2.9+power))
			_beam_spill(at,n.normalized(),power)
			if what=="metal":
				spray(SPARK,at,n,3,3.9,1.48,.0045,.22,tone(Color("ffda90"),Color("eb621e"),3.35),8.,2.2)
			elif shot%2==0:
				spray(SPARK,at,n,3,5.5,.75,.006,.25,col)
			if mark and shot%2==1:
				decal(BEAM_PIT,at,n,.067+.024*power,3.2,ink(id,1.55))
			if shot%5==0:sprite(BLOOM,at+n*.009,.18,.10,ink(id,1.2))
		_:
			sprite(STAR,p,.20,.09,tone(Color("ff6a52"),Color("b01010"),3.))
			spray(SPARK,at,n,6,6.,.8,.009,.3,tone(Color("ff8a5a"),Color("b01010"),3.))
			if mark:decal(HOLE,at,n,.060,8.,Color(1.,.3,.15,1.))
	if not soft:
		var heavy:=fx in [D.SOLAR,D.RAIL,D.VOID]
		var cold:=fx in [D.RAIL,D.ARC,D.BEAM,D.ION,D.VOID,D.GLITCH,D.IRIS]
		var fan:=tone(Color("ffbe62"),Color("ec3a0d"),3.3) if not cold else col
		var count:=29 if heavy else (12 if fx in [D.EMBER,D.ARC] else 6)
		if fx==D.MAGMA:count=3
		if what=="stone":
			_impact_fan(at,n,ceili(count*.25),5.2 if heavy else 3.65,fan,cold)
		else:
			_impact_fan(at,n,count,9.4 if heavy else 6.7,fan,cold)
		if heavy:puff(p,n*.8+c.p.up_direction*.38,.09,.64,.39,.54,Color(.3,.28,.29,.14))
	if body:return
	# The surface answers in its own colour whatever hit it.
	var dust:Color=DUST.get(what,DUST.stone)
	if fx in [D.BEAM]:
		if shot%6==0:puff(p,n*.5,.03,.20,.25,.5,Color(dust,0.))
		return
	if soft:
		puff(p,n*.78,.068,.41*power,.55,.56,Color(dust,0.))
		chip(at,n,8,2.7,.028*sqrt(power),dust*.66,n.dot(c.p.up_direction)>.88)
		return
	puff(p,n*1.1,.04,(.28 if what=="stone" else .17)*power,.28,.6,Color(dust,0.))
	if what=="metal":
		if fx!=D.MAGMA or shot==0:spray(SPARK,at,n,4,8.5,.8,.007,.32,tone(Color("ffe2a8"),Color("ff8a2c"),3.))
	else:chip(at,n,2 if fx in [D.GALE,D.GLITCH,D.MAGMA] else 8,3.6,.029*sqrt(power),dust*.8)

## Extra emphasis for a precision hit.
func crit(id:int,at:Vector3):
	sprite(CROSS,at,.46,.16,tone(Color("fff0b8"),Color("ffb020"),4.),0.)
	spray(SPARK,at,Y,8,6.,1.,.012,.34,tone(Color("fff0b8"),Color("ffa020"),3.6),2.,2.4)

func shield_hit(at:Vector3,broken:bool):
	var col:=tone(Color("7fe4ff"),Color("2a6cff"),3.2)
	sprite(SHARDS,at,.55 if broken else .21,.24 if broken else .10,col)
	if broken:
		sprite(RING,at,.83,.27,col)
		spray(SPLINTER,at,c.p.up_direction,20,5.5,1.2,.022,.7,col,5.,1.4)
		lamp(at,Color("7fe4ff"),2.4,4.,.16)

# ------------------------------------------------------------------ bodies
func touch(a:Actor,id:int,at:Vector3,shielded:bool,down:bool,hurt:bool):
	if not struck.has(a):
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/arsenal_struck.gdshader")
		var list:=[]
		for g in a.find_children("*","MeshInstance3D",true,false):
			if g.material_overlay==null:
				g.material_overlay=m
				list.append(g)
		struck[a]={"mat":m,"list":list,"flash":0.,"shield":0.,"fall":0.}
	var h:Dictionary=struck[a]
	# Keep the pulse on the moving suit. Ejected sparks retain their world velocity.
	h.bone=a.J.chest
	for bone in [a.J.head,a.J.hips,a.J.kn_l,a.J.kn_r]:
		if bone.global_position.distance_squared_to(at)<h.bone.global_position.distance_squared_to(at):h.bone=bone
	h.offset=h.bone.to_local(at)
	h.mat.set_shader_parameter("tint",D.hue(id))
	h.mat.set_shader_parameter("point",at)
	if shielded:
		h.shield=1.
		h.mat.set_shader_parameter("shield",1.)
	if hurt:
		h.flash=.53 if id==C.BEAM else 1.
		h.mat.set_shader_parameter("flash",h.flash)
	if down:
		h.fall=1.
		h.mat.set_shader_parameter("fall",1.)

## A last flourish in the weapon's own style when a target goes down.
func finish(id:int,at:Vector3,feet:Vector3,up:Vector3):
	var col:=ink(id,3.)
	sheet(RING,feet+up*.02,up,1.5,.55,col)
	sheet(SHARDS,feet+up*.03,up,1.1,.42,col)
	sprite(BLOOM,at,.8,.30,ink(id,.6))
	var kind:int={D.GLITCH:PIXEL,D.ION:SPLINTER,D.IRIS:SPLINTER,D.VOID:SPLINTER,D.FROST:SPLINTER,D.DUSK:SPLINTER}.get(int(D.SPEC[id].fx),EMBER)
	for i in 26:
		var a:=rng.randf()*TAU
		var side:=_plane(up)*Vector3(cos(a),sin(a),0.)
		sparks.put(Transform3D(Basis(up*rng.randf_range(1.1,3.2)+side*.35,Vector3(rng.randf_range(.012,.026),-.4,1.1),up),feet+side*rng.randf_range(.15,.55)+up*rng.randf()*.9),col,Color(clock+rng.randf()*.22,rng.randf_range(.7,1.3),kind,rng.randf()))
	lamp(at,D.hue(id),2.2,4.,.35)

# ------------------------------------------------------------------ explosions
func boom(id:int,at:Vector3,n:Vector3,radius:float,what:="stone",power:=1.):
	var col:=ink(id,3.6)
	var surface:=what not in ["body","shield"]
	var up:Vector3=c.p.up_direction
	var size:=radius*sqrt(power)
	shock(at,size*.93,.33,D.hue(id).srgb_to_linear(),up,false,true)
	if surface:
		shock(at+n*.05,size*1.16,.42,D.hue(id).srgb_to_linear(),n,true,true)
		sheet(SURGE,at,n,size*1.08,.37,ink(id,.51))
		decal(SCORCH,at,n,size*.42,18.,ink(id,1.5))
	var center:=at+n*.11
	var ignition:=rng.randf()
	_exhaust(center,up,size*.57,size*1.05,1.38,ignition,true)
	sprite(BLOOM,center,size*.37,.092,col,ignition)
	var rise:=Basis(Quaternion(Y,up))
	sprites.put(Transform3D(rise.scaled_local(Vector3(.49*size,.54*size,1.)),center+up*size*.085),
		ink(id,2.05),Color(clock,.52,FIREBALL,ignition))
	# Offset lobes rise with gravity as the flash breaks into smoke.
	for i in 5:
		var side:=_plane(up)*Vector3(cos(i*2.4),sin(i*2.4),0.)
		var drift:=side*size*rng.randf_range(.12,.26)+up*size*rng.randf_range(.07,.31)
		var r:=size*rng.randf_range(.17,.31)
		sprites.put(Transform3D(rise.scaled_local(Vector3(r,r*1.25,1.)),center+drift),
			ink(id,1.7),Color(clock+.017*i,.41+.039*i,FIREBALL,rng.randf()))
	sprite(BLOOM,center,size*.47,.145,ink(id,.6))
	spray(EMBER,at+n*.1,n,int(46*power),8.9,1.1,.027,1.17,col,6.,1.1)
	_impact_fan(center,n,int(47*power),15.4,tone(Color("ff9135"),Color("e82a08"),3.7))
	spray(SPARK,at+n*.1,n,int(26*power),13.,1.1,.020,.70,col,9.,.9)
	var dust:Color=DUST.get(what,DUST.stone)
	if surface:chip(at,n,int(16*power),8.,.042,dust*.8)
	for i in 7:
		var d:=(n*.7+_ball()).normalized()
		puff(at+d*.25,d*rng.randf_range(1.4,3.4)+n*.6,.22,radius*rng.randf_range(.38,.62),.62,rng.randf_range(1.,1.8),Color(dust*.42,.10))
	lamp(center+up*.39,D.hue(id),5.8*power,radius*2.5,.59,true)

## Hard impacts leave a compact impression. The damage radius only controls
## how far the loose material travels, never the size of the hammer face.
func _hammer_floor(at:Vector3,n:Vector3,radius:float,level:int,what:String):
	var power:=clampf(float(level-1)*.5,0.,1.)
	var plate:=what=="metal"
	var soft:=what in ["sand","snow","green"]
	var dust:Color=DUST.get(what,DUST.stone)
	if what=="stone":dust=Color(.32,.30,.28)
	var forward:Vector3=(-c.p.actor.global_basis.z).slide(n).normalized()
	if forward.length_squared()<.01:forward=_plane(n).x
	var across:=forward.cross(n)
	var plane:=Basis(across,forward,n)*Basis(Z,rng.randf_range(-.27,.27))
	var kind:=BUCKLE if plate else (PRESS if soft else SPALL)
	var life:=13. if soft else 19.
	var reach:=(.48 if plate or soft else .71)+power*(.10 if plate or soft else .22)
	decals.put(Transform3D(plane.scaled_local(Vector3(reach,reach,1.)),at),
		Color(dust.r,dust.g,dust.b,power),Color(clock,life,kind,rng.randf()))
	# The capacitor flashes once at contact. No persistent energy or expanding disc.
	var pulse:=tone(Color("effffd"),Color("65b8ce"),2.3)
	sprite(CROSS,at+n*.11,.44+power*.18,.079,pulse)
	lamp(at+n*.27,Color("c4eeff"),1.72+power,1.55+power*.42,.097)
	var glints:=tone(Color("fff1c6"),Color("ec863c"),2.9)
	var up:Vector3=c.p.up_direction
	var flat:=n.dot(up)>.88
	var scatter:=minf(radius,3.8)
	var jets:=5+level
	# Unequal radial clusters break up the dust front. Metal sheds shallow
	# hot flecks, earth folds into dust and paving throws chips and grit.
	for i in jets:
		var theta:=TAU*(i+rng.randf_range(-.39,.39))/jets
		var side:Vector3=plane.x*cos(theta)+plane.y*sin(theta)
		var start:=at+n*.041+side*rng.randf_range(.07,.215)
		var speed:=rng.randf_range(.58,1.16)
		var dir:=(side+n*rng.randf_range(.17,.64)).normalized()
		if not soft:
			spray(SKIP if flat else SPARK,start,dir,(6 if plate else 2)+level,
				speed*(7.+scatter),.24,.014,.39,glints if plate or i%3==0 else pulse,14.,2.25)
		if plate:continue
		var fine:=rng.randf_range(.135,.256)
		puff(start,dir*speed*scatter*1.88,.12,fine*scatter,.68,.43+.18*speed,Color(dust*.79,.0))
		if i%2==0:
			puff(start,(side*1.75+n*1.38)*speed,.13,.34+.17*speed,.49,.68,Color(dust*.65,.0))
		if not soft:
			chip(start,dir,2+level,speed*scatter*1.9,.037,dust*.38,flat)
			# Short-range chips leave a few lit edges around the crushed core.
			for j in rng.randi_range(2,5):
				var d:=(side+_ball()*.44).slide(n).normalized()
				var v:=d*rng.randf_range(.15,1.51)+n*rng.randf_range(.42,1.31)
				var size:=(.012+.050*pow(rng.randf(),2.2))*(1.+power*.24)
				var launch:=at+n*.012+d*rng.randf_range(.046,.15)
				chips.put(Transform3D(Basis(v,Vector3(size,12.,2.7),n),launch),
					dust*rng.randf_range(.105,.44),Color(clock,life,2.,rng.randf()))

func slam(id:int,at:Vector3,n:Vector3,radius:float,level:int,what:="stone"):
	var col:=ink(id,3.2)
	var dust:Color=DUST.get(what,DUST.stone)
	var ground:=what not in ["body","shield"]
	if ground and id==C.HAMMER:
		_hammer_floor(at,n,radius,level,what)
		return
	if ground:
		shock(at+n*.05,radius*1.13,.40+.06*level,D.hue(id).srgb_to_linear(),n,true)
		sheet(SURGE,at,n,radius*1.13,.35+.05*level,ink(id,1.45))
	else:
		shock(at,radius*.70,.29,D.hue(id).srgb_to_linear(),n)
	sprite(CROSS,at+n*.15,.44+.20*level,.105,ink(id,2.8))
	sprite(BLOOM,at+n*.2,radius*.27,.14,ink(id,.54))
	spray(SPARK,at+n*.05,n,10+8*level,8.+2.*level,1.2,.016,.55,col,9.,1.2)
	lamp(at+n*.5,D.hue(id),1.35+.85*level,radius*1.75,.19)
	if not ground:return
	var floor_hit:=n.dot(c.p.up_direction)>.88
	var haze:=dust.lerp(Color(.19,.24,.31),.77) if what in ["stone","metal"] else dust
	chip(at,n,10+6*level,4.+1.3*level,.063,dust*.71,floor_hit)
	var plane:=_plane(n)
	var vents:=8+3*level
	var cold:=ink(id,2.6)
	var warm:=tone(Color("ffb96c"),Color("e6420b"),3.)
	for i in vents:
		var a:=TAU*i/vents+rng.randf()*.4
		var side:=plane*Vector3(cos(a),sin(a),0.)
		var vent:=at+side*radius*rng.randf_range(.07,.33)+n*.034
		var rise:=rng.randf_range(.18,.82)
		var outward:=(n*rise+side).normalized()
		chip(vent,outward,3,rng.randf_range(3.2,6.4),.072,dust*.75,floor_hit)
		# Low, skipping sparks outrun the dust. Only the floor offers a second contact.
		spray(SKIP if floor_hit else SPARK,vent,outward,5,10.,.24,.022,.64,
			warm if i%3==0 and what=="metal" else cold,13.,1.8)
		puff(vent,side*radius*rng.randf_range(1.4,2.2)+n*rise,.11,radius*rng.randf_range(.16,.32),
			.64,.94,Color(haze*.76,.09))
		if i%2==0:
			puff(vent,outward*3.2+n*1.65,.08,.63,.49,.76,Color(haze*.65,.1))
	decal(CRATER,at,n,radius*.55,22.,ink(id,1.4))

# ------------------------------------------------------------------ blades
# A pin of light peels off tangentially. Leave just a few shorter glints
# along the inner bevel to give the two paths different apparent speeds.
func wisp_trace(root:Vector3,tip:Vector3,velocity:Vector3,normal:Vector3,power:float):
	var pace:=clampf(velocity.length()*.28,0.,1.)
	if pace<.35:return
	var up:Vector3=c.p.up_direction
	var at:=root.lerp(tip,rng.randf_range(.92,1.03))
	var v:=velocity*rng.randf_range(1.32,2.5)+normal*rng.randf_range(-.92,.92)
	var data:=Vector3(.012*minf(power,1.23),0.,4.8)
	var life:=rng.randf_range(.105,.197)
	sparks.put(Transform3D(Basis(v,data,up),at),ink(C.GLAIVE,1.95*pace),Color(clock,life,GLINT,rng.randf()))
	if rng.randf()<.57*pace:
		var inner:=root.lerp(tip,rng.randf_range(.49,.84))
		var slow:=velocity*.32+normal*rng.randf_range(-1.2,1.2)
		sparks.put(Transform3D(Basis(slow,data,up),inner),ink(C.GLAIVE,1.7,"core"),Color(clock,.21,GLINT,rng.randf()))

# Release a little of the tip's velocity into the wake. Calls are spaced by
# distance rather than frames. Reuse the existing ballistic instance pool.
func edge_spray(id:int,root:Vector3,tip:Vector3,tangent:Vector3,normal:Vector3,power:float):
	var hot:=id==C.KATANA
	var short:=id==C.KNIFE
	var up:Vector3=c.p.up_direction
	var blade:=(tip-root).normalized()
	var col:=ink(id,3.35)
	var alt:=tone(Color("ff8325"),Color("cf1a0a"),2.85) if hot else ink(id,2.75,"core")
	var count:=5 if hot else 3
	# A few fast flecks escape over the edge. Slower ones detach at different
	# depths along the blade and hang behind the arc after it has collapsed.
	for i in count:
		var fast:=i==0 or (i==1 and power>1.22 and rng.randf()<.42)
		var offset:=rng.randf_range(.88,1.06) if fast else rng.randf_range(.32,.96)
		var at:=root.lerp(tip,offset)+_ball()*.026
		var v:=tangent*rng.randf_range(.42,2.8)+normal*rng.randf_range(-2.45,2.45)
		v+=blade*rng.randf_range(.25,2.6)+_ball()*.61
		if fast:v+=tangent*rng.randf_range(1.2,3.9)+normal*rng.randf_range(-1.6,1.6)
		var kind:=SPARK if fast else SPLINTER
		var life:=rng.randf_range(.21,.52)
		var gravity:=5.
		if hot:
			if not fast:kind=EMBER if i%3!=0 else ASH
			gravity=3.6 if fast else -.65
			if not fast:life*=1.2
		elif short:
			life*=.69
			v*=.78
		var width:=rng.randf_range(.007,.022)*minf(power,1.14)
		if not fast and i%2==0:width*=.58
		var data:=Vector3(width,gravity,2.65 if fast else 3.5)
		sparks.put(Transform3D(Basis(v,data,up),at),alt if i%3==0 else col,
			Color(clock-rng.randf()*.008,life,kind,rng.randf()))


func slice(id:int,at:Vector3,n:Vector3,along:Vector3,what:String,heavy:=1.):
	var cam:Camera3D=c.p.cam
	var flat:=cam.global_basis.inverse()*along
	var turn:=atan2(flat.y,flat.x)
	if turn<0.:turn+=TAU
	var col:=ink(id,2.7)
	var fx:int=D.SPEC[id].fx
	var direction:=(n+along*.9).normalized()
	var span:=.91*heavy
	sprites.put(Transform3D(Basis.from_scale(Vector3(span,span,1.)),at),col,Color(clock,.18,CUT,turn))
	match fx:
		D.FROST:
			sprites.put(Transform3D(Basis.from_scale(Vector3.ONE*.66),at),col,Color(clock,.235,FOCUS,turn/TAU))
			spray(SPLINTER,at,direction,11,6.,.45,.014,.33,col,3.,2.)
		D.CRIMSON:
			spray(SPARK,at,direction,13,9.,.42,.013,.32,col,5.,1.8)
			spray(EMBER,at,along,8,3.2,.8,.018,.8,col,.6,2.4)
		D.WISP:
			# A single slicing flash, followed by a few lines along the cut.
			var grazing:=along.slide(n).normalized()
			var axis:=(grazing+n*.16).normalized()
			spray(GLINT,at,axis,11,11.*heavy,.28,.015,.24,col,0.,3.7)
		D.DUSK:
			var echo:=ink(id,2.4,"deep","energy")
			sprites.put(Transform3D(Basis.from_scale(Vector3.ONE*span*.82),at),echo,Color(clock+.026,.18,CUT,turn+.24))
			spray(SPLINTER,at,direction,14,7.,.55,.016,.42,col,4.,1.8)
	_impact_fan(at,n,int(14*heavy),6.7,col,fx!=D.CRIMSON)
	lamp(at,D.hue(id),1.4*heavy,3.2,.095)
	if what in ["body","shield"]:return
	# Orient the cut along the swing projected onto the surface, even on a tilted deck.
	var local:=_plane(n).transposed()*along
	var angle:=atan2(local.y,local.x) if Vector2(local.x,local.y).length_squared()>.001 else 0.
	decal(SCORE,at,n,.34*heavy,9.,ink(id,1.2),fposmod(angle,TAU))
	spray(SPARK,at,n,8,7.5,.9,.009,.36,tone(Color("ffe2a8"),Color("ff8a2c"),3.2))

## Each charge band encircles a different section of the head. The exhaust
## follows the four physical ports during the acceleration phase of the blow.
func maul(rig,level:int,drive:float):
	var xf:Transform3D=rig.global_transform
	var nozzle:Vector3=xf*rig.mark("jets")
	var face:Vector3=xf*rig.mark("tip")
	var axis:=face.direction_to(nozzle)
	for i in level:
		var center:=face.lerp(nozzle,.27+.22*i)
		var size:=.24+.035*i
		var phase:=clock*(2.4+i*.8)*(-1. if i==1 else 1.)
		var plane:=_plane(axis,phase).scaled_local(Vector3(size,size,1.))
		sprites.put(Transform3D(plane,center),ink(C.HAMMER,2.6),Color(clock,-1.,COIL,float(i)),i)
	if drive<=0.:return
	var side:Vector3=axis.cross(c.p.cam.global_basis.z)
	if side.length_squared()<.001:return
	side=side.normalized()
	var length:=.12+.39*drive
	var frame:=Basis(side*.13,axis*length,side.cross(axis))
	sprites.put(Transform3D(frame,nozzle+axis*length*.67),ink(C.HAMMER,2.7),Color(clock,-1.,EXHAUST,drive),3)

## A charge gathering at a point: motes fall inwards, faster as it fills.
func gather(id:int,at:Vector3,dt:float,amount:float):
	smoke_t+=dt*(30.+50.*amount)
	while smoke_t>1.:
		smoke_t-=1.
		var from:=_ball().normalized()*rng.randf_range(.30,.62)*(.7+.5*amount)
		var life:=rng.randf_range(.16,.30)
		sparks.put(Transform3D(Basis(-from/life,Vector3(.014+.010*amount,0.,.0),Y),at+from),ink(id,3.),Color(clock,life,EMBER,rng.randf()))
	if rng.randf()<dt*22.:sprite(ARCS if amount>.8 else BLOOM,at,.14+.10*amount,.09,ink(id,1.8+amount*.8))

func flourish(id:int,at:Vector3,scale_:=1.):
	var col:=ink(id,3.4)
	sprite(RING,at,.30*scale_,.24,ink(id,2.6))
	sprite(CROSS,at,.42*scale_,.16,ink(id,3.6),0.)
	spray(EMBER,at,Y,int(12*scale_),2.6,1.4,.016,.55,col,-.4,2.4)
	lamp(at,D.hue(id),3.*scale_,4.,.18)

func parry(id:int,at:Vector3):
	var gold:=tone(Color("ffdb79"),Color("ff790c"),3.4)
	sprite(DEFLECT,at,.91,.36,gold,.105)
	sprite(CROSS,at,.62,.115,tone(Color("fff6e0"),D.hue(id),3.2),.105)
	for side in [-1.,1.]:
		var away:Vector3=c.p.cam.global_basis*Vector3(.84*side,.48*side,.18)
		spray(SPARK,at,away,12,8.5,.43,.013,.51,gold,8.,1.4)
	lamp(at,Color("ffe9c4"),4.2,4.,.15)

## A phial going off inside the wound.
func phial(id:int,at:Vector3,radius:float):
	var col:=ink(id,3.8)
	sprite(SUN,at,radius*.52,.18,col)
	sprite(RING,at,radius*.72,.30,tone(D.hue(id,"deep"),D.hue(id),3.4))
	sprite(ARCS,at,radius*.50,.24,tone(D.hue(id,"deep"),D.hue(id),3.6))
	sprite(BLOOM,at,radius*.9,.26,ink(id,1.6))
	shock(at,radius*.9,.34,D.hue(id).srgb_to_linear())
	spray(SPLINTER,at,Y,18,7.,1.5,.024,.60,col,3.,1.8)
	spray(EMBER,at,Y,10,4.,1.4,.020,.80,tone(D.hue(id,"deep"),D.hue(id),3.2),1.,1.8)
	lamp(at,D.hue(id),6.5,5.5,.24)

## The thrown crescent sheds a fine point of light from each horn.
func crescent(id:int,at:Vector3,dir:Vector3,side:Vector3,t:float):
	if not is_instance_valid(moon):
		moon=MeshInstance3D.new()
		moon.mesh=_moon()
		moon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/arsenal_trail.gdshader")
		m.set_shader_parameter("family",D.WISP-D.CRIMSON)
		m.set_shader_parameter("projectile",true)
		moon.material_override=m
		add_child(moon)
	for key in ["energy","core","deep"]:moon.material_override.set_shader_parameter(key,D.hue(id,key))
	moon.material_override.set_shader_parameter("gain",1.1*(1.-smoothstep(.60,.78,t)))
	moon.material_override.set_shader_parameter("drift",t)
	moon_t=.05
	moon.show()
	var up:=side.cross(dir).normalized()
	var wide:=1.05+.45*minf(1.,t*3.)
	# Tilted a little towards the eye, or it would be a line.
	moon.global_transform=Transform3D(Basis(side,.42)*Basis(side*wide,up*wide,-dir*wide),at)
	var tick:=int(t*36.)
	if tick==moon_step:return
	moon_step=tick
	for sign_:float in [-1.,1.]:
		var tip:=moon.global_transform*Vector3(.952*sign_,0.,.264)
		var v:=dir*6.8+side*sign_*1.26+up*rng.randf_range(-.4,.4)
		var data:=Vector3(.015,0.,4.2)
		sparks.put(Transform3D(Basis(v,data,up),tip),ink(id,2.5),Color(clock,.135,GLINT,rng.randf()))
	if tick%3==0:lamp(at,D.hue(id),1.7,3.8,.13)

static func _moon()->ArrayMesh:
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var idx:=PackedInt32Array()
	for i in 57:
		var u:=(i/56.-.5)*2.
		var a:=u*1.28
		for j in 5:
			var k:=j*.25
			# Outer edge on a circle, inner edge on a flatter one, meeting at the horns.
			var out:=Vector3(sin(a),0.,-cos(a)+.55)
			var inside:=out+Z*(.42*(1.-u*u))
			pos.append(inside.lerp(out,k))
			uv.append(Vector2(u*1.6+3.,k))
			tint.append(Color(.10+.75*pow(absf(u),2.2),1.15,0.,1.))
		if i>0:
			for j in 4:
				var o:=i*5+j
				idx.append_array(PackedInt32Array([o-5,o,o-4,o-4,o,o+1]))
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pos
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=tint
	arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

# ------------------------------------------------------------------ brass
func casing(id:int,at:Vector3,vel:Vector3,scale_:=1.):
	var s:Array=D.SPEC[id].case
	if s.is_empty():return
	var m:MeshInstance3D
	if cases.size()>=22:
		var old:Dictionary=cases.pop_front()
		m=old.node
	else:
		m=MeshInstance3D.new()
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	m.mesh=_shell(id)
	m.visible=true
	m.scale=Vector3.ONE
	m.global_transform=Transform3D(Basis.looking_at(vel.normalized(),Y).scaled_local(Vector3.ONE*scale_),at)
	cases.append({"node":m,"v":vel,"w":_ball()*22.,"t":0.,"rest":false,"id":id,"grow":scale_})

static var shells:={}
static func _shell(id:int)->Mesh:
	if shells.has(id):return shells[id]
	var s:Array=D.SPEC[id].case
	var f:=preload("res://scripts/relay_forge.gd").new()
	var r:float=s[0]
	var L:float=s[1]
	f.paint(Color("b9924a"),.26,.95)
	f.turned(Vector3.ZERO,[Vector2(.0001,-L*.5),Vector2(r*1.08,-L*.5),Vector2(r*1.08,-L*.44),Vector2(r*.88,-L*.43),Vector2(r*.88,-L*.38),Vector2(r,-L*.36)],14,Basis(X,PI*.5))
	f.paint(Color(s[2]),.30,.90 if s[2]=="c9a45a" else .1)
	f.turned(Vector3.ZERO,[Vector2(r,-L*.36),Vector2(r,L*.30),Vector2(r*.82,L*.38),Vector2(r*.80,L*.5),Vector2(r*.62,L*.5),Vector2(r*.60,L*.2)],14,Basis(X,PI*.5))
	var m:=f.mesh()
	m.surface_set_material(0,Mats.sm("relay_prop"))
	shells[id]=m
	return m

func _cases(dt:float):
	if cases.is_empty() or not is_instance_valid(c.p):return
	var up:Vector3=c.p.up_direction
	var space:PhysicsDirectSpaceState3D=c.p.get_world_3d().direct_space_state
	for q in cases:
		q.t+=dt
		var m:MeshInstance3D=q.node
		if q.t>5.:
			m.visible=false
			continue
		if q.grow<1.:
			var g:=minf(1.,q.grow+dt*5.)
			m.scale*=g/q.grow
			q.grow=g
		if q.rest:continue
		q.v-=up*11.*dt
		var from:=m.global_position
		var to:Vector3=from+q.v*dt
		var ray:=PhysicsRayQueryParameters3D.create(from,to-up*.004,1,[c.p.get_rid()])
		var hit:=space.intersect_ray(ray)
		if hit:
			var n:Vector3=hit.normal
			var speed:float=-q.v.dot(n)
			m.global_position=hit.position+n*.006
			q.v=q.v.bounce(n)*.42
			q.w*=.5
			if speed>.9 and q.t>.05:c.voice.casing(q.id,hit.position,clampf(speed/4.,.2,1.))
			if speed<.55 and n.dot(up)>.7:
				q.rest=true
				m.global_basis=(Basis(_plane(n).x,rng.randf()*.2)*_plane(n)*Basis(Z,rng.randf()*TAU)*Basis(X,PI*.5)).orthonormalized()
			continue
		m.global_position=to
		m.global_rotate(q.w.normalized(),q.w.length()*dt)

# ------------------------------------------------------------------ lobbed charges
func lob(id:int,at:Vector3,vel:Vector3,done:Callable):
	var m:=MeshInstance3D.new()
	var f:=preload("res://scripts/relay_forge.gd").new()
	f.paint(Color("c89a45"),.3,.9)
	f.rod(-X*.05,-X*.02,.017,.017,16)
	f.rod(X*.02,X*.055,.017,.006,16)
	f.paint(D.hue(id),.3,0.,6.)
	f.rod(-X*.02,X*.02,.0150,.0150,16)
	m.mesh=f.mesh()
	m.material_override=Mats.sm("relay_prop")
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale=Vector3.ONE*2.
	add_child(m)
	m.global_position=at
	charges.append({"node":m,"v":vel,"t":0.,"id":id,"done":done,"last":Vector3.INF,"trail":1.25})

## Space the wake by distance, leaving the first metre clear of the lens.
## The last segment ends on the surface even when a frame spans the collision.
func _charge_trail(q:Dictionary,from:Vector3,to:Vector3,up:Vector3,landed:bool):
	var distance:=from.distance_to(to)
	var dir:=from.direction_to(to)
	while q.trail<=distance:
		var at:Vector3=from+dir*q.trail
		if q.last.is_finite():streak(LINE,q.last,at,.044,.18,ink(q.id,2.1),.004)
		sparks.put(Transform3D(Basis(_ball()*.4,Vector3(.030,.6,1.4),up),at),ink(q.id,3.2),Color(clock,.60,EMBER,rng.randf()))
		sprite(BLOOM,at,.30,.07,ink(q.id,1.8))
		sprite(STAR,at,.16,.05,ink(q.id,3.2))
		puff(at,_ball()*.12,.040,.22,.30,.7,Color(.30,.28,.26,.12))
		q.last=at
		q.trail+=.72
	q.trail-=distance
	if landed and q.last.is_finite():streak(LINE,q.last,to,.044,.18,ink(q.id,2.1),.004)

func _charges(dt:float):
	if charges.is_empty() or not is_instance_valid(c.p):return
	var up:Vector3=c.p.up_direction
	for i in range(charges.size()-1,-1,-1):
		var q:Dictionary=charges[i]
		q.t+=dt
		q.v-=up*9.8*dt
		var from:Vector3=q.node.global_position
		var to:Vector3=from+q.v*dt
		var hit:Dictionary=c.ray(from,to,[c.p.get_rid()])
		var landed:bool=not hit.is_empty() or q.t>4.
		var end:Vector3=hit.get("position",to)
		_charge_trail(q,from,end,up,landed)
		if landed:
			q.node.queue_free()
			charges.remove_at(i)
			q.done.call(end,hit.get("normal",up),hit)
			continue
		q.node.global_position=to
		q.node.global_basis=(Basis(Quaternion(X,q.v.normalized()))*Basis(X,q.t*14.)).scaled_local(Vector3.ONE*2.)

func clear():
	for q in charges:q.node.queue_free()
	charges.clear()
	for q in cases:q.node.visible=false
