extends Node3D
## What the armed player looks like: the first-person weapon, the same weapon in the character's hands,
## and the armour worn over the suit. Combat asks for things here without caring which view is up.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const F=preload("res://scripts/relay_forge.gd")
const View=preload("res://scripts/arsenal_view.gd")
const Body=preload("res://scripts/arsenal_body.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var c
var view:=View.new()
var body:=Body.new()
var fitted:=[]
var stale:=false

func setup(system):
	c=system
	view.setup(system)
	add_child(body)
	body.setup(system)

func _notification(what:int):
	# A parked chapter temporarily leaves the tree. Keep the detached
	# camera rig and its muzzle pools alive until the chapter is freed.
	if what==NOTIFICATION_PREDELETE and is_instance_valid(view) and not view.get_parent():
		view.free()

func rebind():
	fitted.clear()
	if not is_instance_valid(view):
		view=View.new()
		view.setup(c)
	view.wield(-1)
	view.hide()
	if not is_instance_valid(c.p):return
	view.attach(c.p)
	body.attach(c.p)
	suit()
	change_weapon()

# ------------------------------------------------------------------ armour
func _attach(parent:Node3D,id:int,at:Vector3,scale_factor:=1.):
	var part:=Kit.mi(parent,c.bag.models.get_mesh(id),c.bag.material)
	part.layers=int(c.p.get_meta("lyr",17))
	part.scale=Vector3.ONE*scale_factor
	part.position=at
	fitted.append(part)

func suit():
	for piece in fitted:
		if is_instance_valid(piece):piece.queue_free()
	fitted.clear()
	if not is_instance_valid(c.p):return
	var j:Dictionary=c.p.actor.J
	for id in c.slots.values():
		if id==C.HELMET:_attach(j.head,id,Vector3(0,-.084,-.013))
		elif id==C.BRACERS:
			for side in [-1.,1.]:
				var part:=Kit.mi(j.el_r if side>0 else j.el_l,_bracer(),c.bag.material)
				part.layers=int(c.p.get_meta("lyr",17))
				fitted.append(part)
		else:_attach(j.chest,id,Vector3(0,-.221,-.012),.96)

func _bracer()->Mesh:
	var f:=F.new()
	for j in 4:
		var from:=Y*(-.021-j*.052)
		f.paint(Color("364e5f") if j%2==0 else Color("1c2c39"),.32,.65)
		f.rod(from,from-Y*.046,.072-j*.004,.07-j*.004,12)
		f.paint(Color("68deff"),.3,.32,.85)
		f.box(from-Y*.022-Z*.066,Vector3(.062,.006,.01))
	return f.mesh()

# ------------------------------------------------------------------ the weapon
func change_weapon():
	if not is_instance_valid(view):return
	view.wield(-1)
	body.wield(-1)
	view.hide()
	if c.weapon<0 or not is_instance_valid(c.p):return
	body.wield(c.weapon)
	if c.gun():view.wield(c.weapon)
	_layers()

func _layers():
	var l:=int(c.p.get_meta("lyr",17))
	if is_instance_valid(body.rig):body.rig.layer_to(l)
	view.dress(l)

func suspend():
	if is_instance_valid(view):
		view.park()
		view.hide()
	if is_instance_valid(body.rig):body.rig.hide()
	body.samples.clear()
	body.ribbon.mesh=null
	body.relax()

func close()->bool:return c.gun() and c.p.first_person>.55
func scoped()->bool:return c.weapon==C.MARKSMAN and c.p.optic>.88

func events()->Array:return view.rig.events().duplicate() if view.rig else []

func muzzle()->Vector3:
	if close():return view.muzzle().origin
	if is_instance_valid(body.rig):return body.muzzle().origin
	return c.focus.from

func fire(i:int):
	var ads:float=c.p.optic
	if close():
		view.fire(ads)
		if not scoped():c.fx.muzzle(c.weapon,view.muzzle_near(),true,i,lerpf(1.,.28,ads))
	elif is_instance_valid(body.rig):c.fx.muzzle(c.weapon,body.muzzle(),false,i)
	c.fx.flare(c.weapon,muzzle(),lerpf(.58 if close() else 1.,.20,ads))

func eject(id:int):
	if id!=c.weapon or not is_instance_valid(c.p):return
	var b:Basis=c.p.cam.global_basis
	var r:RandomNumberGenerator=c.rng
	var v:Vector3=b.x*r.randf_range(2.0,2.8)+b.y*r.randf_range(1.2,1.9)+b.z*r.randf_range(-.2,.7)+c.p.velocity
	if id==C.LMG:v=b.x*r.randf_range(1.6,2.6)-b.y*r.randf_range(-.3,.6)+c.p.velocity
	if close():
		if not scoped():c.fx.casing(id,view.port().origin,v,.30)
	elif is_instance_valid(body.rig):c.fx.casing(id,body.port().origin,v,1.)

## Loose things that leave the weapon while it is being loaded.
func reload_event(what:String):
	if what!="dump":return
	var n:=6 if c.weapon==C.REVOLVER else 4
	var b:Basis=c.p.cam.global_basis
	var from:Transform3D=view.port() if close() else body.port()
	for i in n:
		var side:Vector3=b.x*c.rng.randf_range(-.5,.1)+b.z*c.rng.randf_range(.1,.7)+b.y*c.rng.randf_range(-.4,.5)
		c.fx.casing(c.weapon,from.origin+side*.02,side+c.p.velocity,.30 if close() else 1.)

func vent():
	if close():
		var m:=view.muzzle_near()
		for i in 5:c.fx.puff(m.origin+m.basis.x*(-.12-.05*i),Vector3(c.rng.randf_range(-.3,.3),.55,-.1),.04,.24,.34,1.1,Color(.70,.86,.78,.10),true)
	c.fx.sprite(c.fx.RING,muzzle(),.12,.3,c.fx.ink(c.weapon,2.))

func update_pose(dt:float):
	if c.weapon<0 or not is_instance_valid(body.rig):
		body.relax()
		return
	var p:PlayerTP=c.p
	if c.gun():
		var fp:=close()
		view.visible=fp and not scoped()
		body.rig.visible=not fp
		if fp:view.update(dt,c.state,p.optic,c.in_sight,c.state.shot<.18 or c.trigger_held)
		else:
			view.park()
			body.show_gun(dt,c.state,c.in_sight)
		if c.weapon==C.RAIL and c.state.charge>0.:
			c.fx.induction(view.muzzle_near() if fp else body.muzzle(),fp,p.optic,c.state.charge)
	else:
		view.hide()
		body.rig.visible=true
		c.blade.show(dt,c.guard)
