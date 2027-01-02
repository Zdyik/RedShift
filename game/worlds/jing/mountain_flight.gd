extends Node3D
## New territories use their own fixed batch slots. Two adults can be
## visible at once — a river drake and a higher one at the sect's pass.
const Sites=preload("peak_sites.gd")
const Serpent=preload("azure_drake.gd")
const Raptors=preload("mountain_birds.gd")
const KINDS:=["drake","eagle","bluebird"]
var batches:Array[MultiMesh]=[]
var world:Node3D
var clock:=0.

func setup(host:Node3D)->void:
	world=host
	process_priority=13
	for k in 3:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=Serpent.build(world.photo) if k==0 else Raptors.build(KINDS[k],world.photo)
		mm.instance_count=([2,7,10] if world.photo else [2,4,6])[k]
		var draw:=MultiMeshInstance3D.new()
		draw.name=KINDS[k]+"_patrol"
		draw.multimesh=mm
		draw.extra_cull_margin=14.
		draw.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(draw)
		draw.set_instance_shader_parameter("flight_batch",true)
		batches.append(mm)
		for slot in mm.instance_count:hide_slot(k,slot)

func hide_slot(k:int,i:int)->void:
	batches[k].set_instance_transform(i,Transform3D.IDENTITY)
	batches[k].set_instance_custom_data(i,Color.TRANSPARENT)

func pose(k:int,i:int,center:Vector3,direction:Vector3,bank:float,size:float,data:Color)->void:
	var basis:=Basis.looking_at(direction,Vector3.UP)*Basis(Vector3.BACK,bank)
	var local:=center-Vector3(world.offset.x,0.,world.offset.y)
	batches[k].set_instance_transform(i,Transform3D(basis.scaled(Vector3.ONE*size),local))
	batches[k].set_instance_custom_data(i,data)

func _process(dt:float)->void:
	if world.paused_play():return
	clock+=dt
	var at:Vector2=world.at()
	var atlas=world.atlas
	var cell:Vector2i=atlas.cell(at)
	var site:Dictionary=atlas.sites[cell]
	var city:int=site.city
	var h:float=atlas.site_y(site)
	var center:=Vector3(site.pos.x,h,site.pos.y)
	var local:Vector2=at-site.pos
	var sect:=-1
	for c in 3:
		if at.distance_squared_to(Sites.mark(atlas,c))<1350.*1350.:
			sect=c
			break
	for k in 3:
		var count:=batches[k].instance_count
		for i in count:
			var pass_by:=i>=(count>>1)
			var focus:=center
			var weight:=1.-smoothstep(655.,910.,local.length())
			if pass_by:
				if sect<0:
					hide_slot(k,i)
					continue
				var s:Dictionary=atlas.sites[atlas.CITIES[sect]]
				focus=Vector3(s.pos.x,atlas.site_y(s),s.pos.y)+Sites.THRONES[sect]
				weight=1.-smoothstep(949.,1310.,at.distance_to(Sites.mark(atlas,sect)))
			elif city<0:
				# The river serpent is territorial. Eagles and bluebirds also
				# circle the clearings in the open country.
				weight=0. if k==0 else 1.-smoothstep(366.,553.,local.length())
			if weight<.007:
				hide_slot(k,i)
				continue
			_track(k,i,focus,pass_by,city,weight)

func _track(k:int,i:int,focus:Vector3,pass_by:bool,city:int,fade:float)->void:
	var seed:=fposmod(.37+i*.618+k*.133,1.)
	var offset:=Vector3(0,81,470)
	var radius:=Vector2(277.,170.)
	var spin:=.086
	var start:=-.31
	var height:=24.
	var size:=4.7
	var rate:=2.14
	var breeze:=clock*(.62+.29*seed)+seed*TAU
	var power:=.74+.17*sin(breeze)
	var j:=i-(batches[k].instance_count>>1) if pass_by else i
	if k==1:
		offset=Vector3(-12.,68.+7.*j,386.+56.*j)
		radius=Vector2(104.+53.*seed,84.+85.*seed)
		spin=-.102-.036*seed
		start=2.75*j+.13
		size=1.04+seed*.29
		height=10.
		rate=7.4+.3*seed
		power=.07+.9*smoothstep(.27,.91,sin(breeze))
	elif k==2:
		offset=Vector3(-19.,23.+1.42*j,582.)
		radius=Vector2(87.,49.)
		spin=.143
		start=.05-.104*j
		size=.79+seed*.22
		height=5.
		rate=11.6+seed*.97
		power=.13+.85*smoothstep(-.68,.46,sin(breeze))
	if pass_by:
		# Stay over the pass in front of the needles. The outer gate lies
		# at +109 m. Avoid the spires and allow the wings to clear its roof.
		offset=[Vector3(0,51,174),Vector3(0,46.,122.),Vector3(0,15.,79.)][k]
		radius=[Vector2(139.,52.),Vector2(81.,49.),Vector2(39.,23.)][k]
		height=[16.,13.,3.35][k]
		if k==0:
			size=4.22
			spin=.14
		if k==1:
			spin=-.184
			offset.y+=j*6.
		if k==2:
			spin=.298
			start-=j*.082
			offset.y+=j*1.25
	elif city<0:
		offset=Vector3(0,70. if k==1 else 29.,0)
		radius*=.54
		spin*=1.48
	var a:=spin*clock+start
	var b:=a*2.+seed
	var swing:=.45*clock+seed*TAU
	var shift:=Vector3(sin(a)*radius.x,height*sin(b)+1.44*cos(swing),cos(a)*radius.y)
	var v:=Vector3(cos(a)*radius.x*spin,height*cos(b)*spin*2.-.648*sin(swing),-sin(a)*radius.y*spin)
	var center:=focus+offset+shift
	if city<0 and not pass_by:
		center.y=maxf(center.y,world.atlas.sample(Vector2(center.x,center.z)).x+24.)
	var bank:=atan(radius.x*radius.y*spin*spin*spin/maxf(1.,Vector2(v.x,v.z).length())/9.81)
	var beat:=clock*rate+4.17*seed+.21*sin(swing)
	pose(k,i,center,v.normalized(),clampf(bank,-.54,.54)+.037*sin(breeze),size*fade,Color(beat,power,seed,1.))
