extends Node3D
## The first-person weapon. It hangs from the camera at three tenths of its real size, so it is lit and
## reflected by the actual room, never pokes through a wall and keeps its own lens when the view zooms.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const Rig=preload("res://scripts/arsenal_rig.gd")
const Hand=preload("res://scripts/arsenal_hand.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SMALL:=.30
const LENS:=54.
const OWN:=1<<19

# Rearward and angular frequencies (rad/s), then the share of pitch carried by the wrist.
# A light slide clears quickly. A heavy stock drives into the shoulder before the muzzle rises.
const RESPONSE:={
	C.PISTOL:Vector3(47.,31.,.88), C.REVOLVER:Vector3(31.,18.,.82),
	C.RIFLE:Vector3(57.,44.,.85), C.SMG:Vector3(72.,55.,.91),
	C.BURST:Vector3(63.,48.,.84), C.LMG:Vector3(78.,56.,.74),
	C.SHOTGUN:Vector3(34.,23.,.80), C.LAUNCHER:Vector3(26.,19.,.70),
	C.MARKSMAN:Vector3(30.,22.,.69), C.RAIL:Vector3(33.,20.,.62),
	C.ARC:Vector3(42.,28.,.78), C.BEAM:Vector3(58.,40.,.64)
}

## Exact underdamped response for a goal held over one frame. Short impulses keep
## their timing even when an entire bolt stroke fits into two frames.
class Spring:
	var x:=Vector3.ZERO
	var v:=Vector3.ZERO
	var k:=300.
	var d:=24.
	func _init(stiff:float,damp:float):
		k=stiff
		d=damp
	func reset():
		x=Vector3.ZERO
		v=Vector3.ZERO
	func strike(peak:Vector3,omega:float,ratio:float):
		k=omega*omega
		d=2.*ratio*omega
		# Convert a desired isolated peak to velocity. Existing momentum carries through.
		v+=peak*omega*exp(ratio*acos(ratio)/sqrt(1.-ratio*ratio))
	func step(dt:float,goal:=Vector3.ZERO)->Vector3:
		var a:=d*.5
		var w:=sqrt(k-a*a)
		var decay:=exp(-a*dt)
		var sn:=sin(w*dt)/w
		var cs:=cos(w*dt)
		var u:=x-goal
		x=goal+(u*(cs+a*sn)+v*sn)*decay
		v=(v*(cs-a*sn)-u*(k*sn))*decay
		return x

var c
var p:PlayerTP
var gun:=Node3D.new()
var rig:Rig
var right:Hand
var left:Hand
var skin:ShaderMaterial
var fill:OmniLight3D
var edge:OmniLight3D
var push:=Spring.new(420.,25.)     # metres
var turn:=Spring.new(330.,20.)     # degrees: pitch, yaw, roll
var sway:=Spring.new(120.,15.)
var lean:=Spring.new(90.,17.)
var dip:=Spring.new(170.,15.)
var stride:=0.
var run:=0.
var close:=0.
var last_view:=Vector2.ZERO
var falling:=0.
var probe_t:=0.
var wall:=9.
var shown:=false

func setup(system):
	c=system
	name="FirstPerson"
	add_child(gun)
	skin=ShaderMaterial.new()
	skin.shader=load("res://shaders/arsenal.gdshader")
	skin.set_shader_parameter("energy",Color("7fe0ff"))
	right=Hand.new(false,skin)
	left=Hand.new(true,skin)
	for h in [right,left]:gun.add_child(h.root)
	right.snap("trigger")
	add_child(c.fx.near.node)
	add_child(c.fx.near_smoke.node)
	fill=OmniLight3D.new()
	fill.light_color=Color("dfe9f5")
	fill.position=Vector3(-.75,1.1,.55)
	edge=OmniLight3D.new()
	edge.light_color=Color("a9d4ff")
	edge.position=Vector3(1.5,.55,-2.6)
	for l in [fill,edge]:
		l.light_cull_mask=OWN
		l.omni_range=1.6
		l.omni_attenuation=.5
		l.shadow_enabled=false
		l.light_volumetric_fog_energy=0.
		add_child(l)
	fill.light_energy=.20
	edge.light_energy=.20
	hide()

func attach(player:PlayerTP):
	p=player
	if get_parent():get_parent().remove_child(self)
	if is_instance_valid(p):p.cam.add_child(self)
	last_view=Vector2(p.yaw,p.pitch) if p else Vector2.ZERO

func wield(id:int):
	park()
	if rig:
		rig.hide()
		rig.queue_free()
		rig=null
	if id<0 or not D.gun(id):return
	rig=Rig.new()
	gun.add_child(rig)
	rig.setup(id,_layer(),true)
	left.snap(rig.spec.left[3])
	right.snap("trigger")
	right.pull=0.
	skin.set_shader_parameter("energy",D.hue(id).lerp(Color("bfefff"),.35))

func park():
	if not shown:return
	shown=false
	for spring in [push,turn,sway,lean,dip]:spring.reset()
	run=0.
	close=0.
	falling=0.
	probe_t=0.

## Establish a current muzzle before the first trace after changing perspectives.
func prepare(s:Rig.State,ads:float,aiming:bool):
	if shown or not rig:return
	shown=true
	last_view=Vector2(p.yaw,p.pitch)
	update(0.,s,ads,aiming,false)

## Follow the character between the station and the ship, which light different layers.
func dress(l:int):
	if rig:rig.layer_to(l|OWN)
	for h in [right,left]:h.root.get_node("Glove").layers=l|OWN

func _layer()->int:return int(p.get_meta("lyr",17))|OWN if is_instance_valid(p) else OWN|1

func fire(ads:float):
	var k:Array=rig.spec.kick
	var response:Vector3=RESPONSE[rig.id]
	var strength:=1.
	match rig.id:
		C.SMG,C.RIFLE,C.LMG:
			strength-=.14*Rig.ease_(c.streak/5.)
		C.BURST:
			strength=1.23 if c.burst==0 else (.84 if c.burst==1 else 1.)
		C.BEAM:
			strength=.20 # sustained load is carried by the stance below
	# Keep the three existing random draws in order, shared with the combat simulation.
	var r:RandomNumberGenerator=c.rng
	var side:=r.randf_range(-.30,.30)
	var yaw:=r.randf_range(-.40,.40)
	var roll:=r.randf_range(-1.,1.)
	var wrist:=rig.id in [C.PISTOL,C.REVOLVER]
	if wrist:roll=roll*.45-.62
	var rise:float=k[1]*response.z
	var lateral:=lerpf(1.,.10,ads)
	var tip:=lerpf(1.,minf(.24,.55/rise),ads)
	var travel:=Vector3(side*.54*lateral,.11*lateral,lerpf(1.,.54,ads))
	push.strike(travel*float(k[0])*strength,response.x,.65)
	turn.strike(Vector3(rise*tip,yaw*rise*.66*tip,roll*k[2]*lateral)*strength,response.y,.52 if wrist else .61)

func bump(force:Vector3,twist:Vector3):
	push.v+=force
	turn.v+=twist

func land(speed:float):dip.v+=Vector3(0.,-clampf(speed*.055,0.,.55),0.)

func update(dt:float,s:Rig.State,ads:float,aiming:bool,firing:bool):
	if not rig:return
	var spec:Dictionary=rig.spec
	var fov:=deg_to_rad(p.cam.fov)
	scale=Vector3(SMALL,SMALL,SMALL*tan(deg_to_rad(LENS)*.5)/tan(fov*.5))
	var heavy:float=spec.weight
	# Mouse travel drags the weapon behind the view.
	var view:=Vector2(p.yaw,p.pitch)
	var rate:=Vector2(wrapf(view.x-last_view.x,-180.,180.),view.y-last_view.y)/maxf(dt,.001)
	last_view=view
	var calm:=lerpf(1.,.22,ads)
	var drag:=Vector3(clampf(-rate.y*.020,-7.,7.),clampf(-rate.x*.022,-9.,9.),clampf(-rate.x*.020,-8.,8.))*calm*lerpf(.8,1.15,clampf(heavy-.6,0.,1.))
	var sw:=sway.step(dt,drag)
	var vel:Vector3=p.velocity
	var flat:=vel.slide(p.up_direction)
	var speed:=flat.length()
	var local:=p.cam.global_basis.inverse()*flat
	var ln:=lean.step(dt,Vector3(local.x,vel.dot(p.up_direction),local.z)*calm)
	var grounded:=p.is_on_floor() or p._stepping
	var down:=vel.dot(p.up_direction)
	if grounded and falling<-2.:land(-falling)
	elif not grounded and falling>=-.6 and down>2.:dip.v+=Vector3(0.,-.14,0.)
	falling=down if not grounded else 0.
	var dp:=dip.step(dt)
	var sprinting:=speed>p.jog*1.12 and not aiming and not firing and s.reload<0. and grounded
	run=move_toward(run,float(sprinting),dt*(4.4 if sprinting else 7.5))
	stride+=dt*speed*(1.42 if run<.5 else 1.24)
	var step:=clampf(speed/5.,0.,1.25)*(1. if grounded else .15)*calm
	var bob:=Vector3(sin(stride)*.0085,-absf(cos(stride))*.0095+.0045,sin(stride*2.)*.0025)*step*(1.+run*1.35)
	var bob_r:=Vector3(cos(stride*2.)*.42,sin(stride)*.65,sin(stride)*1.15)*step*(1.+run*1.7)
	var breath:=Vector3(sin(s.drawn*1.05)*.0012,sin(s.drawn*2.1)*.0016,0.)*calm
	# A wall straight ahead makes the arms fold instead of letting the barrel vanish into it.
	probe_t-=dt
	if probe_t<=0.:
		probe_t=.05
		var eye:=p.cam.global_position
		var reach:float=C.ARMS[s.id][8]+.42
		var hit:Dictionary=c.ray(eye,eye-p.cam.global_basis.z*reach,[p.get_rid()])
		wall=eye.distance_to(hit.position)-float(C.ARMS[s.id][8]) if hit and c.who(hit)==null else 9.
	var near:=clampf((.42-wall)/.42,0.,1.)*(1.-ads*.6)
	close=lerpf(close,near,1.-exp(-dt*10.))
	var sight:Vector3=rig.mark("sight")
	var hip:Vector3=spec.hip
	var a:=Rig.ease_(ads)
	var pos:=hip.lerp(Vector3(0.,-sight.y,-float(spec.eye)+sight.x),a)
	var rot:Vector3=Vector3(spec.turn)*(1.-a)
	rot.z-=5.5*sin(PI*ads)*(1. if aiming else -.4)
	pos+=Vector3(-.006,-.010,.012)*sin(PI*ads)
	pos+=bob+breath+dp+Vector3(-ln.x*.0022,-ln.y*.0022,ln.z*.0016)
	rot+=bob_r+sw*Vector3(1.,1.,1.)+Vector3(ln.y*.45,0.,-ln.x*.62)
	pos+=Vector3(-sw.y*.0013,-sw.x*-.0011,0.)
	# Carried across the chest at a run.
	var rs:=Rig.ease_(run)
	pos+=Vector3(-.040,-.030,.050)*rs
	rot+=Vector3(-13.,34.,9.)*rs*(1. if s.id not in [C.PISTOL,C.REVOLVER] else .55)
	pos+=Vector3(.015,-.045,.10)*close
	rot+=Vector3(30.,14.,-6.)*close
	# Drawn from below, with a little overshoot.
	if s.drawn<.75:
		var u:=clampf(s.drawn/(.36+.10*heavy),0.,1.)
		var e:=1.-pow(1.-u,3.)*(1.+2.2*u)
		pos+=Vector3(.05,-.30,.10)*(1.-e)
		rot+=Vector3(-42.,16.,24.)*(1.-e)
	if s.look>=0.:
		var L:=_look(s.look)
		pos+=L[0]
		rot+=L[1]
	var rl:Array=rig.reload_pose(s)
	var ads_r:=1.-a*.45
	pos+=rl[0]*ads_r
	rot+=rl[1]*ads_r
	pos+=push.step(dt)
	rot+=turn.step(dt)
	# Let the hands carry the moving mechanism. Only the weapon moves, keeping the
	# sight line steady while aiming. A reload eases out any unfinished action.
	var free:=(1.-a)*(1.-Rig.ease_(s.reload/.06))
	match s.id:
		C.SHOTGUN:
			var pump:=rig._pump(s)*free if s.reload<0. else 0.
			var seat:=Rig.ease_((s.shot-.43)/.06)*(1.-Rig.ease_((s.shot-.49)/.10))*free
			pos+=Vector3(-.010,-.014,.023)*pump-Vector3(0.,-.004,.009)*seat
			rot+=Vector3(-3.4,-2.,-7.)*pump+Vector3(1.7,0.,2.2)*seat
		C.MARKSMAN:
			var cant:=Rig.bolt_reach(s)*(1.-a)
			pos+=Vector3(-.034,-.020,.010)*cant
			rot+=Vector3(-2.,4.,13.)*cant
		C.REVOLVER,C.LAUNCHER:
			var index:=Rig.ease_((s.shot-.10)/(.17 if s.id==C.REVOLVER else .28))
			rot.z+=sin(index*PI)*free*(2.7 if s.id==C.REVOLVER else 3.8)
		C.LMG:
			var spin:=s.spin*s.spin
			pos+=Vector3(sin(s.angle)*.0014*free,cos(s.angle)*.0014*free,.008)*spin
			rot.z-=2.4*spin*free
		C.BEAM:
			var vent:=Rig.ease_((s.open-.35)/.65)*free
			pos+=Vector3(0.,-.018*vent,.012*s.charge)
			rot+=Vector3(-3.,1.,-8.)*vent
		C.RAIL:
			var j:=s.charge*s.charge
			pos+=Vector3(sin(s.drawn*57.)*.0012*free,cos(s.drawn*47.)*.0012*free,.012)*j
			rot+=Vector3(-1.3,.45,-3.5)*free*j
	# Turn about the pistol grip, not the origin under it.
	var b:=Basis.from_euler(Vector3(deg_to_rad(rot.x),deg_to_rad(rot.y),deg_to_rad(rot.z)))*Basis(Y,PI*.5)
	var hub:=Vector3(0.,.135,0.)
	gun.transform=Transform3D(b,pos+Basis(Y,PI*.5)*hub-b*hub)
	rig.animate(s,dt)
	_arms(dt,s)

func _look(t:float)->Array:
	var keys:=[[0.,Vector3.ZERO,Vector3.ZERO],[.16,Vector3(-.085,.055,-.02),Vector3(14.,38.,-16.)],[.40,Vector3(-.090,.060,-.02),Vector3(10.,46.,-22.)],[.55,Vector3(-.030,.075,.0),Vector3(16.,-34.,30.)],[.82,Vector3(-.036,.080,.0),Vector3(12.,-42.,38.)],[1.,Vector3.ZERO,Vector3.ZERO]]
	return [Rig.track(keys,t,1),Rig.track(keys,t,2)]

func _arms(dt:float,s:Rig.State):
	var r:=rig.right_hand(s)
	var reach:=Rig.bolt_reach(s)
	if s.id==C.PISTOL:r.origin+=Vector3(-.004,.004,-.0015)
	elif s.id==C.REVOLVER:r.origin+=Vector3(-.012,-.002,0.)
	elif s.id in [C.SHOTGUN,C.LMG]:r.origin+=Vector3(-.004,0.,.0015)
	right.root.transform=r
	right.pull=s.trigger*(1.-reach)
	right.close_on("handle" if reach>.75 else ("open" if reach>.08 else "trigger"),32. if reach>0. else 22.)
	var l:Array=rig.left_hand(s)
	left.root.transform=l[0]
	left.close_on(l[1],22.)
	right.step(dt)
	left.step(dt)
	var inv:=gun.transform.affine_inverse()
	right.reach(inv*Vector3(.235+.07*reach,-.50+.09*reach,.12))
	left.reach(inv*Vector3(-.26,-.52,.06))

func muzzle()->Transform3D:
	var m:=rig.mark("muzzle")
	return gun.global_transform*Transform3D(Basis.IDENTITY,m)

## The muzzle in the view's own space, for flashes that travel with the weapon.
func muzzle_near()->Transform3D:return gun.transform*Transform3D(Basis.IDENTITY,rig.mark("muzzle"))
func port()->Transform3D:return gun.global_transform*Transform3D(Basis.IDENTITY,rig.mark("eject"))
