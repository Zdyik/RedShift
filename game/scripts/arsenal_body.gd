extends Node3D
## The weapon as everybody else sees it: in the character's hands, with both arms solved to reach the
## grips, and the ribbon of light that follows a blade.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const Rig=preload("res://scripts/arsenal_rig.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GRIP:=Vector3(0.,.113,0.)
# The right hand round a haft that runs along +X with the edge down, and the left hand behind it.
const FIST:=[Vector3(0.,.113,.0150),Vector3(.60,-.80,-.04),Vector3(.02,.02,1.)]
const FIST_L:=[Vector3(0.,.113,-.0150),Vector3(.60,-.80,.04),Vector3(.02,.02,-1.)]
var c
var p:PlayerTP
var rig:Rig
var alert:=0.
var raised:=0.
var ribbon:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
class Edge:
	var root:Vector3
	var point:Vector3
	var normal:Vector3
	var release:=Vector3.ZERO
	var birth:float
	var weight:float
	var stroke:int
	var phase:float
	var distance:float

var samples:Array[Edge]=[]
var strip:=ArrayMesh.new()
var shed_at:=0.
var lift:=.28
var extension:=1.
var clock:=0.
var life:=.20
var planted:=0.
var posed:=false
var grip_offset:=Vector3.ZERO

func setup(system):
	c=system
	name="Shoulder"
	top_level=true
	paint.shader=load("res://shaders/arsenal_trail.gdshader")
	ribbon.material_override=paint
	ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.custom_aabb=AABB(Vector3.ONE*-2e5,Vector3.ONE*4e5)
	add_child(ribbon)

func attach(player:PlayerTP):
	relax()
	p=player
	wield(-1)

func wield(id:int):
	relax()
	if is_instance_valid(rig):
		rig.hide()
		rig.queue_free()
	rig=null
	samples.clear()
	ribbon.mesh=null
	if id<0 or not is_instance_valid(p):return
	rig=Rig.new()
	p.actor.add_child(rig)
	rig.top_level=true
	rig.setup(id,int(p.get_meta("lyr",17)))
	paint.set_shader_parameter("energy",D.hue(id))
	paint.set_shader_parameter("core",D.hue(id,"core"))
	paint.set_shader_parameter("deep",D.hue(id,"deep"))
	if C.melee(id):
		var fx:int=D.SPEC[id].fx
		# Persistence, roll out of the swing plane, length of the wake.
		var profile:Vector3={
			D.CRIMSON:Vector3(.236,.43,1.17), D.FROST:Vector3(.146,.19,1.48),
			D.DUSK:Vector3(.213,.32,1.13), D.GRAVITY:Vector3(.205,.286,1.16),
			D.WISP:Vector3(.246,.136,1.075)}[fx]
		life=profile.x
		lift=profile.y
		extension=profile.z
		paint.set_shader_parameter("family",fx-D.CRIMSON)

## Bend one arm so that the wrist lands on a frame whose +X runs along the fingers and +Y out of the back of the hand.
static func reach(a:Actor,n:String,wrist:Transform3D,pole:Vector3):
	var k:float=a.spec.get("height",1.75)/1.75
	var u:=.29*k
	var f:=.25*k
	var sh:Node3D=a.J["sh_"+n]
	var el:Node3D=a.J["el_"+n]
	var wr:Node3D=a.J["wr_"+n]
	var to:=wrist.origin-sh.global_position
	var L:=clampf(to.length(),.10,(u+f)*.997)
	var dir:=to.normalized() if to.length()>.01 else -a.global_basis.y
	var side:=pole-dir*pole.dot(dir)
	side=side.normalized() if side.length()>.01 else a.global_basis.z
	var ca:=clampf((u*u+L*L-f*f)/(2.*u*L),-1.,1.)
	var elbow:=dir*ca*u+side*sqrt(1.-ca*ca)*u
	var d1:=elbow.normalized()
	var d2:=(dir*L-elbow).normalized()
	# Limbs hang along -Y and fold towards -Z.
	var z:=d1*d2.dot(d1)-d2
	z=z.normalized() if z.length()>.002 else side
	var x:=(-d1).cross(z).normalized()
	sh.global_basis=Basis(x,-d1,x.cross(-d1))
	el.global_basis=Basis(x,-d2,x.cross(-d2))
	var g:=wrist.basis.orthonormalized()
	wr.global_basis=Basis(g.y,-g.x,g.z) if n=="r" else Basis(-g.y,-g.x,-g.z)

func hands(right:Transform3D,left:Transform3D,lowered:=0.):
	var b:=p.actor.global_basis
	reach(p.actor,"r",right,(-b.y*1.-b.z*-.35+b.x*(.75-.4*lowered)).normalized())
	reach(p.actor,"l",left,(-b.y*1.-b.z*-.20-b.x*.55).normalized())

func show_gun(dt:float,s:Rig.State,aiming:bool):
	clock+=dt
	alert=maxf(0.,alert-dt)
	if aiming or s.shot<.5:alert=2.6
	var up:=p.up_direction
	var speed:=p.velocity.slide(up).length()
	var ready:=alert>0. and s.reload<0. or p.first_person>.2
	if speed>p.jog*1.15 and not aiming and s.shot>.5:ready=false
	raised=move_toward(raised,float(ready),dt*(6.5 if ready else 3.2))
	var r:=Rig.ease_(raised)
	var a:=p.actor
	var fwd:Vector3=c.focus.dir
	var flat:=fwd.slide(up).normalized()
	var side:=flat.cross(up)
	var chest:Vector3=a.J.chest.global_position
	var heavy:float=rig.spec.weight
	var short:bool=c.weapon in [C.PISTOL,C.REVOLVER]
	var up_grip:=chest+up*(.120 if not short else .165)+side*(.125 if not short else .030)+flat*(.150 if not short else .40)
	var low_grip:=chest+up*(-.075-.03*heavy)+side*.130+flat*(.155 if not short else .24)
	var aim_basis:=Basis.looking_at(fwd,up)
	var rest_dir:=(flat*.74-side*.52-up*(.30 if not short else .62)).normalized()
	var rest_basis:=Basis.looking_at(rest_dir,up)
	var view:=Basis(Quaternion(rest_basis).slerp(Quaternion(aim_basis),r))
	var grip:=low_grip.lerp(up_grip,r)
	var bob:=sin(a.phase*2.)*.010*clampf(speed/4.,0.,1.)
	grip+=up*(bob+sin(clock*1.7)*.0025)
	var k:Array=rig.spec.kick
	var hit:=exp(-s.shot*15.)*minf(1.,s.shot*60.+.4) if s.shot<.6 else 0.
	grip-=view.z*-1.*k[0]*.75*hit
	view=view*Basis(X,deg_to_rad(k[1]*.55*hit))
	if s.reload>=0.:
		var q:Array=rig.reload_pose(s)
		grip+=view*(Vector3(q[0])*.8)
		view=view*Basis.from_euler(Vector3(q[1])*deg_to_rad(1.)*.62)
	if s.drawn<.4:
		var e:=1.-Rig.ease_(s.drawn/.4)
		grip+=-up*.22*e+side*.10*e
		view=view*Basis(X,-.8*e)
	var turn:=view*Basis(Y,PI*.5)
	rig.global_transform=Transform3D(turn,grip-turn*GRIP)
	# Never hold a rifle through a wall the shoulder camera can see past.
	var tip:Vector3=rig.global_transform*rig.mark("muzzle")
	var wall:Dictionary=c.ray(chest,tip,[p.get_rid()])
	if wall and c.who(wall)==null:
		var back:float=(tip-wall.position).dot(-view.z)
		if back>.02:
			var fold:=clampf(back/.5,0.,1.)
			view=view*Basis(X,.95*fold)*Basis(Y,.35*fold)
			grip-=view.z*-1.*minf(back,.14)
			turn=view*Basis(Y,PI*.5)
			rig.global_transform=Transform3D(turn,grip-turn*GRIP)
	rig.animate(s,dt)
	hands(rig.global_transform*rig.right_hand(s),rig.global_transform*rig.left_hand(s)[0],1.-r)

func muzzle()->Transform3D:return rig.global_transform*Transform3D(Basis.IDENTITY,rig.mark("muzzle"))
func port()->Transform3D:return rig.global_transform*Transform3D(Basis.IDENTITY,rig.mark("eject"))

# ------------------------------------------------------------------ blades
## pose: the weapon in the character's own space. two: the left hand joins it on the haft.
func show_blade(dt:float,s:Rig.State,pose:Transform3D,two:bool,arm:Transform3D,body:Dictionary):
	clock+=dt
	var a:=p.actor
	_posture(body,dt)
	var frame:=a.body.global_transform
	var weapon:=frame*pose
	var right:=weapon*D.grasp(FIST)
	var left:=frame*arm
	if two:
		var g:=FIST_L.duplicate()
		g[0]=rig.mark("hand_l")+Vector3(float(body.get("slide",0.)),0.,-.015)
		left=weapon*D.grasp(g)
	# Shift the whole haft into reach of both shoulders before solving the arms.
	# Clamping wrists independently leaves a floating handle in wide sweeps.
	var radius:=.536*float(a.spec.get("height",1.75))/1.75
	var shift:=Vector3.ZERO
	for i in (3 if two else 1):
		var d:Vector3=right.origin+shift-a.J.sh_r.global_position
		shift+=d.limit_length(radius)-d
		if two:
			d=left.origin+shift-a.J.sh_l.global_position
			shift+=d.limit_length(radius)-d
	weapon.origin+=shift
	rig.global_transform=weapon
	grip_offset=frame.basis.inverse()*shift
	right.origin+=shift
	if two:left.origin+=shift
	var b:=frame.basis
	var spread:float=body.get("elbow",.78)
	reach(a,"r",right,(-b.y+b.z*.25+b.x*spread).normalized())
	reach(a,"l",left,(-b.y+b.z*.15-b.x*spread).normalized())
	if c.weapon==C.ECLIPSE:
		# The shield rides on the outside of the left forearm until it is called for.
		var el:Vector3=a.J.el_l.global_position
		var wr:Vector3=a.J.wr_l.global_position
		var along:=(wr-el).normalized()
		var out:=(-b.x-b.z*.55)
		out=(out-along*out.dot(along)).normalized()
		rig.arm=rig.global_transform.affine_inverse()*Transform3D(Basis(along,out.cross(along),out),el.lerp(wr,.66)+out*.062)
	rig.animate(s,dt)

## Keep the soles level while weight moves between the feet. Locomotion owns
## the stride again as the character runs or leaves the ground.
func _plant(n:String,side:float,frame:Transform3D,k:float,stride:Transform3D):
	var joints:=p.actor.J
	var hip:Node3D=joints["hip_"+n]
	var knee:Node3D=joints["kn_"+n]
	var ankle:Node3D=joints["an_"+n]
	var foot:=stride.origin.lerp(frame*(Vector3(side*.176,.071,side*.155)*k),planted)
	var delta:=foot-hip.global_position
	var dir:=delta.normalized()
	var axis:=dir.cross(-frame.basis.z+frame.basis.x*side*.32).normalized()
	var l:=clampf(delta.length()/k,.15,.8699)
	var along:=(.44*.44+l*l-.43*.43)/(2.*l)
	var thigh:=dir*along+axis.cross(dir)*sqrt(maxf(0.,.44*.44-along*along))
	var shin:=dir*l-thigh
	var sole:=frame.basis.orthonormalized()*Basis(Y,-side*.16)
	var foot_basis:=stride.basis.orthonormalized().slerp(sole,planted)
	var upper:=Basis(axis,-thigh.normalized(),axis.cross(-thigh).normalized())
	var lower:=Basis(axis,-shin.normalized(),axis.cross(-shin).normalized())
	hip.basis=(joints.hips.global_basis.inverse()*upper).orthonormalized()
	knee.basis=(upper.inverse()*lower).orthonormalized()
	ankle.basis=(lower.inverse()*foot_basis).orthonormalized()

func _posture(b:Dictionary,dt:float):
	var J:Dictionary=p.actor.J
	posed=true
	p.actor.body.rotation.y=float(b.get("spin",0.))
	# Take the unmodified gait's ankle targets before lowering or turning the
	# pelvis. A heavy strike during a running step must not bury either boot.
	J.hips.position=Vector3(0.,J.hips.position.y,0.)
	var left:Transform3D=J.an_l.global_transform
	var right:Transform3D=J.an_r.global_transform
	var twist:float=b.get("twist",0.)
	var lean:float=b.get("lean",0.)
	var pivot:float=b.get("pivot",twist*.28)
	J.hips.rotation_degrees.y+=pivot
	J.spine.rotation_degrees+=Vector3(-lean*.45,(twist-pivot)*.38,0.)
	J.chest.rotation_degrees+=Vector3(-lean*.55,(twist-pivot)*.62,float(b.get("roll",0.)))
	J.head.rotation_degrees+=Vector3(lean*.7,-twist*.72,0.)
	var k:float=p.actor.spec.get("height",1.75)/1.75
	var speed:=p.velocity.slide(p.up_direction).length()
	var grounded:=p.is_on_floor() or p._stepping
	var stand:=1.-smoothstep(.6,3.,speed) if grounded else 0.
	planted=move_toward(planted,stand,dt*8.)
	var offset:Vector3=b.get("shift",Vector3.ZERO)
	var low:=maxf(float(b.get("crouch",0.)),.034*planted)
	J.hips.position=Vector3(offset.x*k,J.hips.position.y-low*k,offset.z*k)
	if grounded or planted>0.:
		var frame:=p.actor.body.global_transform
		_plant("l",-1.,frame,k,left)
		_plant("r",1.,frame,k,right)

func relax():
	if not posed:return
	posed=false
	grip_offset=Vector3.ZERO
	planted=0.
	if is_instance_valid(p) and is_instance_valid(p.actor):
		p.actor.body.rotation.y=0.
		p.actor.J.hips.position.x=0.
		p.actor.J.hips.position.z=0.

# Store distance at birth. Retiring an old point must not slide the texture
# along the surviving arc. Different cuts can overlap but never share a face.
func sweep(pose:Transform3D,from:Vector3,to:Vector3,when:float,power:float,stroke:int,phase:float,thrust:bool):
	var f:=p.actor.body.global_transform*pose
	var last:Edge=samples.back() if not samples.is_empty() else null
	if last and last.stroke==stroke and phase-last.phase<.006 and phase<1.:return
	var q:=Edge.new()
	q.root=f*from
	q.point=f*to
	if thrust:
		# A thrust would sweep out an edge-on line. Spread a pair of
		# shoulders perpendicular to the point as it pierces the air.
		q.root=q.point-f.basis.y*.185-f.basis.x*.112
		q.point+=f.basis.y*.074
	q.stroke=stroke
	q.birth=when
	q.phase=phase
	q.weight=power
	q.normal=f.basis.z
	if last and last.stroke==stroke:
		var travel:=q.point-last.point
		q.distance=last.distance+travel.length()
		var axis:=(q.point-q.root).cross(travel)
		if axis.length_squared()>.0000001:
			axis=axis.normalized()
			if axis.dot(last.normal)<0.:axis=-axis
			q.normal=last.normal.lerp(axis,.41).normalized()
		else:q.normal=last.normal
		if c.weapon==C.GLAIVE:
			# Keep a little of the tip's speed in world space, independent of
			# later turns. Limit the carry even across a hitch or hit stop.
			var dt:=maxf(.00015,when-last.birth)
			var tangent:=travel*(5.1/(travel.length()+dt*32.))
			q.release=last.release.lerp(tangent,1.-exp(-dt*325.))
		if q.distance>=shed_at and power>.36:
			if c.weapon==C.GLAIVE:
				shed_at=q.distance+.14
				c.fx.wisp_trace(q.root,q.point,q.release,q.normal,power)
			else:
				shed_at=q.distance+(.048 if c.weapon==C.KNIFE else .083)
				c.fx.edge_spray(c.weapon,q.root,q.point,travel.normalized(),q.normal,power)
	else:
		shed_at=.09
	samples.append(q)

# A bowed wake diverges from the blade only after it has passed. The lip rolls
# back over the main current so slashes keep their silhouette even edge-on.
const ROWS:=[0.,.28,.56,.77,.9,1.,1.095,1.21]
func draw_ribbon():
	while not samples.is_empty() and clock-samples[0].birth>life:samples.pop_front()
	if samples.size()<2:
		ribbon.mesh=null
		return
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var idx:=PackedInt32Array()
	var width:=ROWS.size()
	var n:=samples.size()
	pos.resize(n*width)
	uv.resize(n*width)
	tint.resize(n*width)
	idx.resize((n-1)*(width-1)*6)
	var count:=0
	for i in n:
		var q:=samples[i]
		var age:=clampf((clock-q.birth)/life,0.,1.)
		var swell:=smoothstep(0.,.36,age)
		var force:=minf(q.weight,1.2)
		var bow:=lift*swell*(1.-age*.38)*force
		var radius:=q.point-q.root
		var drift:=radius*(extension-1.)*swell*force
		# The outer filament clears the edge first. Its travel is bounded even at low frame rates.
		var pace:=1.
		var carry:=Vector3.ZERO
		if c.weapon==C.GLAIVE:
			pace=clampf(q.release.length()*.28,0.,1.)
			carry=q.release*((1.-exp(-8.*age*life))*.125*force)
		var ink:=Color(age,q.weight*.5,q.phase,pace)
		for j in width:
			var h:float=ROWS[j]
			var o:=i*width+j
			var curl:=sin(h*2.92-.94+age*1.37)+.28*sin(q.distance*1.75+age*5.)
			pos[o]=q.root+radius*h+drift*h+q.normal*bow*curl+carry*(h*h)
			uv[o]=Vector2(q.distance,h)
			tint[o]=ink
		if i==0 or q.stroke!=samples[i-1].stroke:continue
		for j in width-1:
			var o:=i*width+j
			idx[count]=o-width
			idx[count+1]=o
			idx[count+2]=o-width+1
			idx[count+3]=o-width+1
			idx[count+4]=o
			idx[count+5]=o+1
			count+=6
	idx.resize(count)
	if count==0:
		ribbon.mesh=null
		return
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pos
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=tint
	arr[Mesh.ARRAY_INDEX]=idx
	strip.clear_surfaces()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	ribbon.mesh=strip
