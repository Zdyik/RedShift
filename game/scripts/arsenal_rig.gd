extends Node3D
## A weapon with its working parts. The first-person view, the character's hands and the
## inventory all drive their copies from one State, so a slide or a drum moves the same everywhere.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

class State:
	var id:=-1
	var shot:=9.          # seconds since the last discharge
	var fired:=0
	var ammo:=0
	var most:=1
	var trigger:=0.
	var reload:=-1.       # 0..1 while reloading
	var from_empty:=false
	var shells:=0         # rounds going in one at a time
	var took:=0.
	var charge:=0.
	var heat:=0.
	# Cosmetic barrel temperature shared across views, independent of Helion's heat meter.
	var barrel:=0.
	var barrel_time:=0.
	var barrel_fired:=0
	var spin:=0.
	var angle:=0.
	var drawn:=9.         # seconds since it was drawn
	var look:=-1.         # 0..1 while inspecting
	var morph:=0.         # charge blade: 0 sword and shield, 1 axe
	var gauge:=0.
	var phials:=0
	var open:=0.          # guards, gills

var id:=-1
var spec:={}
var parts:={}
var pivots:={}
var marks:={}
var material:ShaderMaterial
var flask:ShaderMaterial
var arm:=Transform3D.IDENTITY       # charge blade: where the shield sits while it is worn
var _meshes:Array[MeshInstance3D]=[]

static func ease_(t:float)->float:
	t=clampf(t,0.,1.)
	return t*t*(3.-2.*t)

## Read a list of [time, value, ...] keys at t. Values can be numbers or vectors.
static func track(keys:Array,t:float,col:=1):
	if t<=keys[0][0]:return keys[0][col]
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			var a:Array=keys[i-1]
			var k:=ease_((t-a[0])/maxf(.0001,keys[i][0]-a[0]))
			return a[col]+(keys[i][col]-a[col])*k
	return keys[-1][col]

func setup(weapon:int,layer:=1,view:=false):
	id=weapon
	spec=D.SPEC[id]
	material=D.fresh(id)
	var body:Node3D=D.scene(id).instantiate()
	marks=body.get_meta("marks",{})
	for m in body.get_children():
		body.remove_child(m)
		m.owner=null
		add_child(m)
		parts[m.name]=m
		pivots[m.name]=m.get_meta("pivot",Vector3.ZERO)
		m.layers=layer
		m.material_override=material
		if view:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_meshes.append(m)
	body.free()
	if parts.has("shell"):parts.shell.hide()
	if parts.has("flask"):
		flask=ShaderMaterial.new()
		flask.shader=load("res://shaders/arsenal_glass.gdshader")
		flask.set_shader_parameter("tint",Color(spec.energy))
		parts.flask.material_override=flask
	if parts.has("lens") and D.gun(id):
		var glass:=ShaderMaterial.new()
		glass.shader=load("res://shaders/arsenal_sight.gdshader")
		glass.set_shader_parameter("ink",Color("ff4a2c"))
		glass.set_shader_parameter("shape",{C.RIFLE:0,C.SMG:1,C.LMG:2,C.LAUNCHER:3,C.RAIL:4,C.ARC:2,C.BURST:5,C.BEAM:4}.get(id,0))
		glass.set_shader_parameter("live",view)
		parts.lens.material_override=glass

func mark(key:String)->Vector3:return marks.get(key,Vector3.ZERO)
func layer_to(l:int):
	for m in _meshes:m.layers=l

func _put(part:String,shift:Vector3,turn:=Basis.IDENTITY):
	if parts.has(part):
		var p:Vector3=pivots[part]
		parts[part].transform=Transform3D(turn,p-turn*p+shift)

# Snap back, dwell, run home.
static func _cycle(t:float,span:float)->float:
	if t<0. or t>span:return 0.
	return ease_(t/(span*.21))*(1.-ease_((t/span-.37)/.63))

## Hand off the trigger just before the lift, back after locking the bolt.
static func bolt_reach(s:State)->float:
	if s.id!=C.MARKSMAN or s.shot>=.98:return 0.
	return ease_((s.shot-.10)/.10)*(1.-ease_((s.shot-.86)/.12))*(1.-ease_(s.reload/.06))

## Both rigs follow the same bolt knob through lift, extraction and lock.
func right_hand(s:State)->Transform3D:
	var r:=D.grasp(D.RIGHT)
	var reach:=bolt_reach(s)
	if reach>0.:
		var bolt:Transform3D=parts.bolt.transform
		var knob:=bolt*Vector3(.002,.190,.0545)
		var wrist:=Basis.IDENTITY.slerp(bolt.basis,.55)
		var f:=wrist*Vector3(.94,-.27,.04)
		var back:=wrist*Vector3(.08,.35,.94)
		r=r.interpolate_with(D.grasp([knob-f*.017+back*.006,f,back]),reach)
		r.origin.z+=.036*sin(PI*reach)
	return r

func _barrel_heat(s:State)->float:
	if id not in [C.RIFLE,C.SMG,C.LMG]:return s.heat
	if s.fired>s.barrel_fired:
		# Integrate once per shot, even if both rigs draw this frame.
		var at:=s.drawn-s.shot
		var gain:=.075 if id==C.RIFLE else (.054 if id==C.SMG else .038)
		s.barrel=minf(.88,s.barrel*exp(-.65*maxf(0.,at-s.barrel_time))+gain)
		s.barrel_time=at
		s.barrel_fired=s.fired
	return s.barrel*exp(-.65*maxf(0.,s.drawn-s.barrel_time))

func animate(s:State,dt:float):
	var t:=s.shot
	var energy:=1.
	var pull:=clampf(s.trigger,0.,1.)*(1.-bolt_reach(s))
	_put("trigger",Vector3.ZERO,Basis(Z,-.34*pull))
	var travel:float=spec.get("travel",0.)
	var cyc:float=spec.get("cycle",.1)
	var back:=_cycle(t,cyc)*travel
	match id:
		C.PISTOL:
			var held:=float(s.ammo<=0)
			if s.from_empty and s.reload>=0.:held=1.-ease_((s.reload-.80)/.03)
			_put("slide",-X*maxf(back,held*travel*.93))
		C.RIFLE,C.SMG:
			var rack:=_rack(s)
			_put("bolt",-X*maxf(back,rack*travel))
			_put("handle",-X*rack*float(spec.handle[1]))
		C.BURST:
			_put("handle",-X*_rack(s)*spec.handle[1])
			var tooth:=float(s.fired)-1.+ease_(t/cyc)
			_put("iris",Vector3.ZERO,Basis(X,-tooth*TAU/6.))
		C.LMG:
			_put("barrels",Vector3.ZERO,Basis(X,s.angle))
		C.SHOTGUN:
			var p:=_pump(s)
			_put("pump",-X*p*.082)
			_put("bolt",-X*p*.034)
		C.MARKSMAN:
			var lift:=ease_((t-.20)/.14)*(1.-ease_((t-.72)/.14)) if t<.9 else 0.
			var run:=ease_((t-.34)/.14)*(1.-ease_((t-.54)/.18)) if t<.9 else 0.
			_put("bolt",-X*run*travel,Basis(X,-lift*.98))
		C.REVOLVER:
			var step:=ease_((t-.10)/.17)
			var turn:=(float(s.fired-1)+step)*TAU/6. if s.fired>0 else 0.
			var out:=_crane(s)
			var spin_:=Basis(X,turn+out*3.4)
			_put("drum",Vector3.ZERO,spin_)
			_swing("drum",out*1.45)
			# Six rounds leave with a shake and come back on the end of a speed loader.
			var d:=_loader(s)
			_put("rounds",-X*(d if d<.2 else 0.),spin_)
			_swing("rounds",out*1.45)
			parts.rounds.visible=s.reload<0. or s.reload<.215 or s.reload>.42
			_put("loader",-X*(d if s.reload<.585 else ease_((s.reload-.585)/.07)*.12),spin_)
			_swing("loader",out*1.45)
			parts.loader.visible=s.reload>.42 and s.reload<.66
			var cock:=1.-ease_(t/.03) if t<.03 else ease_((t-.08)/.16)
			_put("hammer",Vector3.ZERO,Basis(Z,.70*cock*float(s.reload<0. or s.reload>.86)))
		C.LAUNCHER:
			var step:=ease_((t-.10)/.28)
			var turn:=(float(s.fired-1)+step)*TAU/6. if s.fired>0 else 0.
			var out:=_crane(s)
			if s.reload>=0.:turn+=floorf(clampf((s.reload-.30)/.36,0.,.999)*3.)*TAU/3.
			_put("drum",Vector3.ZERO,Basis(X,turn))
			_swing("drum",out*1.05)
		C.RAIL:
			var gap:=s.charge*.0060+.0075*exp(-t*7.)+(sin(t*160.)*.0016*exp(-t*9.) if t<.6 else 0.)
			_put("rail_u",Vector3(-.050*exp(-t*8.)*float(t<1.),gap,0.))
			_put("rail_l",Vector3(-.050*exp(-t*8.)*float(t<1.),-gap,0.))
			energy=.75+s.charge*1.5
		C.ARC:
			_put("rotor",Vector3.ZERO,Basis(X,s.angle))
			_put("core",Vector3.ZERO,Basis(X,s.angle*2.3))
			energy=1.+1.8*exp(-t*7.)
			if flask:flask.set_shader_parameter("surge",exp(-t*6.))
		C.BEAM:
			var wide:=ease_(s.open)
			_put("gill_r",Vector3(0.,.004*wide,.006*wide),Basis(Y,-.42*wide))
			_put("gill_l",Vector3(0.,.004*wide,-.006*wide),Basis(Y,.42*wide))
			energy=.55+1.3*s.charge
		C.KNIFE:
			var snap:=1.-ease_((s.drawn-.10)/.16)
			_put("wing_u",Vector3.ZERO,Basis(Z,1.25*snap))
			_put("wing_l",Vector3.ZERO,Basis(Z,-1.25*snap))
		C.GLAIVE:_put("ring",Vector3.ZERO,Basis(X,s.angle))
		C.ECLIPSE:
			# The shield flies to the blade, bites, and only then do the axe wings spring out.
			var k:=ease_(s.morph/.46)
			var lock:=Transform3D(Basis.IDENTITY,pivots.shield)
			var at:=arm.interpolate_with(lock,k)
			at.origin+=Vector3(-.10,.05,-.16)*sin(PI*k)
			if k>=1.:at.origin.x-=.030*sin(PI*clampf((s.morph-.46)/.10,0.,1.))
			var home:=at*Transform3D(Basis.IDENTITY,-pivots.shield)
			parts.shield.transform=home
			var wide:=ease_((s.morph-.54)/.26)
			for q in [["wing_u",1.],["wing_l",-1.]]:
				var h:Vector3=pivots[q[0]]
				var b:=Basis(X,deg_to_rad(172.)*q[1]*(1.-wide))
				parts[q[0]].transform=home*Transform3D(b,h-b*h)
			_put("haft",-X*.42*ease_((s.morph-.36)/.34))
	if parts.has("mag") and spec.get("style","") in ["mag","pistol","drum"]:
		var o:=_mag(s)
		_put("mag",o[0],o[1])
		parts.mag.visible=o[2]
	if parts.has("shell"):parts.shell.visible=s.reload>=0. and _shell(s)[1]
	if parts.has("shell") and parts.shell.visible:_put("shell",_shell(s)[0])
	# Coils refill from the breech after a magazine goes in, and a shot sends a wave along them.
	var fill:=1.
	if s.reload>=0.:fill=0. if s.reload<.62 else ease_((s.reload-.64)/.30)
	if id==C.RAIL:fill=maxf(.42*fill,s.charge)
	if id in [C.KATANA,C.HAMMER,C.GLAIVE,C.ECLIPSE,C.KNIFE]:fill=s.gauge
	material.set_shader_parameter("charge",fill*1.06)
	material.set_shader_parameter("pulse",t/maxf(.09,cyc*1.2) if t<.6 else 9.)
	material.set_shader_parameter("power",energy)
	material.set_shader_parameter("heat",_barrel_heat(s))
	material.set_shader_parameter("ammo",s.ammo)
	material.set_shader_parameter("gauge",float(s.ammo)/maxf(1.,s.most))
	material.set_shader_parameter("warn",1. if s.ammo<=s.most*.2 and (s.ammo>0 or fmod(s.drawn,.36)<.22) else 0.)

func hue(energy:Color,core:Color):
	material.set_shader_parameter("energy",energy)
	material.set_shader_parameter("core",core)

# ------------------------------------------------------------------ reload timing shared by both views
func _rack(s:State)->float:
	if s.reload>=0. and spec.has("handle"):return ease_((s.reload-.765)/.045)*(1.-ease_((s.reload-.825)/.022))
	if spec.has("handle") and s.drawn<.62:return ease_((s.drawn-.27)/.09)*(1.-ease_((s.drawn-.40)/.05))
	return 0.

func _pump(s:State)->float:
	if s.reload>=0.:
		return ease_((s.reload-.90)/.035)*(1.-ease_((s.reload-.945)/.035)) if s.from_empty else 0.
	if s.drawn<.7 and s.fired==0:return ease_((s.drawn-.26)/.10)*(1.-ease_((s.drawn-.42)/.10))
	if s.shot<.62:return ease_((s.shot-.17)/.13)*(1.-ease_((s.shot-.35)/.14))
	return 0.

func _crane(s:State)->float:
	if s.reload<0.:return 0.
	return ease_((s.reload-.09)/.08)*(1.-ease_((s.reload-.72)/.045))

## How far the speed loader still is behind the drum.
func _loader(s:State)->float:
	return .125*(1.-ease_((s.reload-.49)/.09)) if s.reload>.42 and s.reload<.60 else 0.

func _swung(a:float)->Transform3D:
	var p:=mark("crane")
	var b:=Basis(X,-a)
	return Transform3D(b,p-b*p)

func _swing(part:String,a:float):
	if absf(a)<.001 or not parts.has(part):return
	parts[part].transform=_swung(a)*parts[part].transform

## Offset, tilt and visibility of the magazine.
func _mag(s:State)->Array:
	if s.reload<0.:return [Vector3.ZERO,Basis.IDENTITY,true]
	var out:Vector3=spec.mag[3]
	var t:=s.reload
	var k:=0.
	if t<.40:k=ease_((t-.17)/.17)
	else:k=1.-ease_((t-.46)/.145)
	var straight:=minf(k*3.,1.)
	var shift:=out*k
	shift.x=out.x*maxf(0.,(k-.30)/.70)
	return [shift,Basis(Z,-.42*maxf(0.,(k-.35)/.65))*Basis(X,.30*maxf(0.,(k-.35)/.65)),not(t>.355 and t<.45)]

func _shell(s:State)->Array:
	if id==C.SHOTGUN:
		if s.shells<=0:return [Vector3.ZERO,false]
		var u:=fmod(s.took,.235)/.235
		return [Vector3(-.050,-.150,-.060)*(1.-ease_(u/.62))+Vector3(.030,.020,0.)*ease_((u-.66)/.30),s.took<s.shells*.235 and u<.94]
	if id==C.LAUNCHER:
		var v:=(s.reload-.30)/.36
		if v<0. or v>=1.:return [Vector3.ZERO,false]
		var u:=fmod(v*3.,1.)
		return [Vector3(-.13,-.10,-.16).lerp(Vector3(-.075,.012,-.088),ease_(u/.55))+Vector3(.075,0,0)*ease_((u-.55)/.35),u<.92]
	return [Vector3.ZERO,false]

## Where the left hand is, in weapon space, and what it is doing.
func left_hand(s:State)->Array:
	var hold:=D.grasp(spec.left)
	var grip:String=spec.left[3]
	if id==C.SHOTGUN:hold.origin.x-=_pump(s)*.082
	if s.reload<0.:
		if spec.has("handle") and s.drawn<.62:
			var k:=ease_((s.drawn-.05)/.18)*(1.-ease_((s.drawn-.44)/.18))
			return [hold.interpolate_with(_at_handle(s),k),"pinch" if k>.4 else grip]
		return [hold,grip]
	var t:=s.reload
	var g:Array=spec.mag
	if spec.style=="shells":
		var near:=D.grasp(g)
		if s.shells>0 and s.took<s.shells*.235:
			near.origin+=_shell(s)[0]+Vector3(0.,-.004,0.)
			return [hold.interpolate_with(near,ease_(s.reload/.12)),"pinch"]
		return [near.interpolate_with(hold,ease_((s.reload-.80)/.09)),grip if s.reload>.86 else "relax"]
	if spec.style in ["revolver","barrel"]:
		var near:=D.grasp(g)
		var away:=near.translated(Vector3(-.16,-.20,-.10))
		if spec.style=="barrel" and t>.30 and t<.66:
			# The round lies across the fingers and is pushed home with the thumb.
			var f:=Vector3(.74,.26,.62).normalized()
			var b:=Vector3(-.30,-.60,-.74).normalized()
			return [D.grasp([Vector3(.100,.100,0.)+_shell(s)[0]+b*.017-f*.024,f,b]),"pinch"]
		if spec.style=="revolver" and t>.42 and t<.66:
			var knob:Vector3=_swung(1.45*_crane(s))*Vector3(-.012-(_loader(s) if t<.585 else ease_((t-.585)/.07)*.12),pivots.drum.y,0.)
			var f:=Vector3(.46,-.16,.87).normalized()
			var b:=Vector3(-.62,.76,.10).normalized()
			return [D.grasp([knob-f*.040+b*.012,f,b]),"pinch"]
		var path:=[[0.,hold],[.09,near],[.25,near],[.36,away],[.44,away],[.55,near],[.62,near],[.70,near.translated(Vector3(0,.02,.05))],[.84,hold]]
		return [_walk(path,t),"open" if t<.12 or (t>.30 and t<.5) else (grip if t>.80 else "pinch")]
	var seat:=D.grasp(g)
	var o:=_mag(s)
	var at:=Transform3D(o[1],pivots.mag-o[1]*pivots.mag+o[0])*seat
	if t<.15:return [hold.interpolate_with(seat,ease_(t/.14)),"open" if t<.10 else "pinch"]
	if t<.36:return [at,"pinch"]
	if t<.46:
		var low:=at.translated(Vector3(-.10,-.16,-.06)*sin(PI*clampf((t-.36)/.10,0.,1.)))
		return [low,"relax" if t<.41 else "pinch"]
	if t<.64:return [at,"pinch"]
	if spec.has("handle"):
		var h:=_at_handle(s)
		if t<.76:return [seat.interpolate_with(h,ease_((t-.64)/.11)),"open" if t<.73 else "pinch"]
		if t<.85:return [h,"pinch"]
		return [h.interpolate_with(hold,ease_((t-.85)/.12)),"open" if t<.92 else grip]
	return [seat.interpolate_with(hold,ease_((t-.67)/.15)),"open" if t<.75 else grip]

func _at_handle(s:State)->Transform3D:
	var h:Vector3=spec.handle[0]-X*_rack(s)*float(spec.handle[1])
	return D.grasp([h+Vector3(-.006,.006,-.010),Vector3(.62,-.10,.77),Vector3(-.22,.86,-.46),"pinch"])

static func _walk(path:Array,t:float)->Transform3D:
	if t<=path[0][0]:return path[0][1]
	for i in range(1,path.size()):
		if t<=path[i][0]:return path[i-1][1].interpolate_with(path[i][1],ease_((t-path[i-1][0])/(path[i][0]-path[i-1][0])))
	return path[-1][1]

const TILT:={
	"mag":[[0.,Vector3.ZERO,Vector3.ZERO],[.13,Vector3(-.045,.060,.030),Vector3(15.,13.,-32.)],[.33,Vector3(-.052,.050,.034),Vector3(11.,15.,-37.)],[.45,Vector3(-.045,.056,.030),Vector3(13.,13.,-33.)],[.595,Vector3(-.040,.050,.026),Vector3(12.,12.,-30.)],[.625,Vector3(-.036,.078,.014),Vector3(18.,11.,-33.)],[.69,Vector3(-.018,.044,.014),Vector3(9.,4.,-8.)],[.76,Vector3(-.012,.030,.012),Vector3(6.,-7.,17.)],[.805,Vector3(-.012,.026,.034),Vector3(8.,-8.,19.)],[.85,Vector3(-.010,.026,.004),Vector3(3.,-7.,15.)],[1.,Vector3.ZERO,Vector3.ZERO]],
	"plain":[[0.,Vector3.ZERO,Vector3.ZERO],[.13,Vector3(-.045,.060,.030),Vector3(15.,13.,-32.)],[.33,Vector3(-.052,.050,.034),Vector3(11.,15.,-37.)],[.45,Vector3(-.045,.056,.030),Vector3(13.,13.,-33.)],[.595,Vector3(-.040,.050,.026),Vector3(12.,12.,-30.)],[.625,Vector3(-.036,.078,.014),Vector3(18.,11.,-33.)],[.72,Vector3(-.020,.030,.014),Vector3(6.,4.,-12.)],[.90,Vector3(0.,.004,0.),Vector3(-1.5,0.,2.)],[1.,Vector3.ZERO,Vector3.ZERO]],
	"pistol":[[0.,Vector3.ZERO,Vector3.ZERO],[.13,Vector3(-.050,.075,.020),Vector3(20.,14.,-30.)],[.30,Vector3(-.052,.070,.022),Vector3(17.,16.,-36.)],[.595,Vector3(-.046,.068,.020),Vector3(18.,14.,-32.)],[.625,Vector3(-.042,.098,.010),Vector3(25.,13.,-34.)],[.74,Vector3(-.020,.045,.010),Vector3(10.,5.,-10.)],[.795,Vector3(-.018,.040,.006),Vector3(7.,4.,-6.)],[.83,Vector3(-.018,.046,.022),Vector3(13.,4.,-5.)],[1.,Vector3.ZERO,Vector3.ZERO]],
	"revolver":[[0.,Vector3.ZERO,Vector3.ZERO],[.12,Vector3(-.060,.080,.030),Vector3(18.,12.,-26.)],[.21,Vector3(-.040,.150,.040),Vector3(58.,8.,-22.)],[.27,Vector3(-.040,.120,.030),Vector3(54.,8.,-24.)],[.43,Vector3(-.050,.085,-.150),Vector3(-33.,-14.,-14.)],[.56,Vector3(-.050,.083,-.150),Vector3(-35.,-14.,-15.)],[.60,Vector3(-.050,.066,-.144),Vector3(-30.,-13.,-14.)],[.70,Vector3(-.050,.070,.0),Vector3(2.,6.,-30.)],[.75,Vector3(-.010,.060,.0),Vector3(4.,-16.,30.)],[.86,Vector3(0.,.020,.004),Vector3(3.,-3.,8.)],[1.,Vector3.ZERO,Vector3.ZERO]],
	"barrel":[[0.,Vector3.ZERO,Vector3.ZERO],[.12,Vector3(-.060,.070,.030),Vector3(16.,13.,-30.)],[.22,Vector3(-.050,.110,.040),Vector3(34.,12.,-34.)],[.30,Vector3(-.070,.090,.034),Vector3(4.,18.,-36.)],[.66,Vector3(-.070,.086,.034),Vector3(3.,18.,-36.)],[.71,Vector3(-.050,.080,.020),Vector3(8.,10.,-30.)],[.76,Vector3(-.010,.050,.0),Vector3(5.,-10.,18.)],[.88,Vector3(0.,.012,.004),Vector3(2.,-2.,5.)],[1.,Vector3.ZERO,Vector3.ZERO]],
	"shells":[[0.,Vector3.ZERO,Vector3.ZERO],[.12,Vector3(-.050,.085,.020),Vector3(20.,10.,24.)],[.80,Vector3(-.050,.085,.020),Vector3(19.,10.,24.)],[.90,Vector3(-.010,.030,.010),Vector3(4.,3.,4.)],[.935,Vector3(-.006,.022,.036),Vector3(9.,2.,2.)],[.975,Vector3(0.,.012,.0),Vector3(-1.,0.,0.)],[1.,Vector3.ZERO,Vector3.ZERO]]}

## How far the whole weapon leaves its resting place during a reload: metres and degrees in view space.
func reload_pose(s:State)->Array:
	if s.reload<0.:return [Vector3.ZERO,Vector3.ZERO]
	var style:String=spec.style
	if style in ["mag","drum"]:style="mag" if spec.has("handle") else "plain"
	var keys:Array=TILT[style]
	var pos:Vector3=track(keys,s.reload,1)
	var rot:Vector3=track(keys,s.reload,2)
	if style=="shells" and s.shells>0 and s.took<s.shells*.235:
		var u:=fmod(s.took,.235)/.235
		pos.y+=.010*ease_((u-.66)/.14)*(1.-ease_((u-.80)/.2))
		rot.x+=2.6*ease_((u-.66)/.14)*(1.-ease_((u-.80)/.2))
	return [pos,rot]

## Things that happen at a moment in the reload: [phase, name].
func events()->Array:
	match spec.get("style",""):
		"mag":return [[.03,"cloth"],[.165,"mag_out"],[.605,"mag_in"],[.79,"rack_back"],[.835,"rack_home"]] if spec.has("handle") else [[.03,"cloth"],[.165,"mag_out"],[.605,"mag_in"],[.70,"boot"]]
		"drum":return [[.03,"cloth"],[.165,"mag_out"],[.605,"drum_in"],[.72,"boot"]]
		"pistol":return [[.03,"cloth"],[.165,"mag_out"],[.605,"mag_in"],[.80,"slide_home"]]
		"revolver":return [[.10,"crane_out"],[.215,"dump"],[.58,"mag_in"],[.735,"crane_in"],[.87,"cock"]]
		"barrel":return [[.10,"crane_out"],[.20,"dump"],[.39,"round_in"],[.51,"round_in"],[.63,"round_in"],[.735,"crane_in"],[.80,"boot"]]
	return []
