extends Node3D
## Street addresses, real interiors and vertical travel on both inhabited decks.
## An address owns its state independently of the local visual/physics cache.
const Storey = preload("res://scripts/relay_block_kit.gd")
const Task=preload("res://scripts/task_lighting.gd")
const D = preload("res://scripts/relay_district.gd")
const G = preload("res://scripts/relay_garden.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const L=preload("res://scripts/relay_levels.gd")
const H := Storey.H
const FULL := Vector2(15.2,11.4)
const RAIL := Storey.RAIL
const CAR := Storey.CAR
const ENTRY := Storey.ENTRY
const WINDOW := Storey.WINDOW
const SHAFT := Storey.SHAFT
const INK := Storey.INK
const SILVER := Storey.SILVER
const GOLD := Storey.GOLD
const ICE := Storey.ICE
const RANGE := 24.
var city:RingCity
var shore
var plots:Array[Dictionary]=[]
var plot_counts:Dictionary={}
const Quarters=preload("res://scripts/relay_quarters.gd")
const Architecture=preload("res://scripts/relay_housefronts.gd")
var architecture:=Architecture.new()
var streetscape:=preload("res://scripts/relay_metropolis.gd").new()
var neighbourhoods:=Quarters.new()
var streets:Dictionary={}
var live:Dictionary={}
var memory:Dictionary={}
var kits:Dictionary={}
var _kit_jobs:Dictionary={}
const Plate=preload("res://scripts/relay_floorplate.gd")
const Suite=preload("res://scripts/relay_suite.gd")
var plates:={}
var furniture:={}
var leaves:Dictionary={}
const Finish=preload("res://scripts/relay_finish.gd")
var glass:={}
var cladding:={}
var curtain:={}
var envelope:={}
const ELEVATIONS:={
	"precast_elevation":preload("res://assets/exterior/mineral.png"),
	"maintenance_elevation":preload("res://assets/exterior/alloy.png")}
var previous:=Vector3.INF
var prompt:Dictionary
var focus:Dictionary={}
var interior_deck:=-1
var travel:Dictionary={}
var elapsed:=0.
var parcel:Dictionary={}
const Works=preload("res://scripts/relay_workshops.gd")
var workshops:=Works.new()
var action_text:=""
var facades:Dictionary={}
var devices:Dictionary={}
var crossings:=0
var board:Control

func build(ring:RingCity, loading = null) -> void:
	city=ring
	if DisplayServer.get_name()!="headless":get_viewport().use_occlusion_culling=true
	for deck in 7:
		if loading: await loading.step(0.40 + 0.002 * deck)
		glass[deck]=Finish.material("relay_laminate",deck)
		cladding[deck]=Finish.material("relay_clad",deck)
		# A separate material instance keeps the exterior sheets off the
		# live rooms and shared furniture shader. Both use the same scans.
		envelope[deck]=Finish.material("relay_clad",deck,ELEVATIONS)
		envelope[deck].set_shader_parameter("building_envelope",true)
		curtain[deck]=Finish.material("relay_curtain",deck,ELEVATIONS)
		curtain[deck].set_shader_parameter("office_bays",preload("res://assets/exterior/city.png"))
	for k in range(-23,24):
		for side in [0,1]:
			var yaw:=PI if side else 0.
			for j in range(-2,3):
				if k==0 and j==0 and not side:continue
				_plot(true,k,k*G.FACET+j*18.+(.78 if k==0 and side and j==1 else 0.),497.96 if side else 362.04,yaw,2+posmod(k+j+side,3),.1)
			for j in range(-1,2):
				_plot(true,k,_tower_x(k,j,side),523. if side else 337.,yaw,11+posmod(5*k+7*j+side*8,16))
	for k in range(-26,27):
		for side in [0,1]:
			var yaw:=PI if side else 0.
			for j in range(-2,3):
				if k==0 and not j and not side:continue
				_plot(false,k,k*D.FACET+j*19.,517.4 if side else 346.,yaw,2+posmod(k+j,2))
			if not side and absi(k)<5:continue
			for dx in [-23.,23.]:
				var x:float=k*D.FACET+dx
				if side and absf(x+118.)<24.:continue
				_plot(false,k,x,470. if side else 390.,yaw,13+posmod(7*k+int(dx)+11*side,18))
	for type in D.PLAN:
		if type=="stalls":continue
		for def in D.PLAN[type]:
			_plot(false,roundi(def[0]/D.FACET),def[0],def[1],def[2],1,0.,D.SIZE[type],D.PLAN.keys().find(type))
	for deck in range(4,7):
		for k in range(-23,24):
			for side in [0,1]:
				var yaw:=PI if side else 0.
				for j in range(-2,3):
					if not side and ((k==0 and j==0) or (k==1 and j==1)):continue
					var bay:=posmod(j+2*k+side,3)
					var setback:float=[1.1*bay,.9*(2-bay),1.2*(bay%2)][deck-4]
					var floors:int=[2+bay,3+bay,2+bay*2][deck-4]
					_plot(true,k,k*G.FACET+j*18.+(.78 if k==0 and side and j==1 else 0.),498.-setback if side else 362.+setback,yaw,floors,.1,FULL,-1,deck)
				for j in range(-1,2):
					var levels:=11+posmod((deck-1)*k+7*j+side*8+deck*3,16)
					_plot(true,k,_tower_x(k,j,side),523. if side else 337.,yaw,levels,0.,FULL,-1,deck)
	if loading: await loading.step(0.42)
	await neighbourhoods.build(self, loading)
	var finished := 0
	for key in streets:
		if loading: await loading.step(0.46 + 0.03 * finished / streets.size())
		finished += 1
		# Keep the query index unchanged. The visual batches are shallower,
		# so a window facing the park no longer submits the entire avenue.
		var bands:={}
		for plot in streets[key]:
			var band:=floori(plot.z/298.) if key.x>=0 else 0
			if not bands.has(band):bands[band]=[]
			bands[band].append(plot)
		for band in bands:_batch(bands[band])
	await _courts(loading)
	if loading: await loading.step(0.50)
	await _skywalks(loading)
	if loading: await loading.step(0.51)
	await neighbourhoods.dress(plots, loading)
	if loading: await loading.step(0.52)
	await architecture.build(self, loading)
	if loading: await loading.step(0.53)
	await streetscape.build(self, loading)
	if loading: await loading.step(0.54)

func _skywalks(loading = null) -> void:
	# Bridges stay inside one gravity facet. Portals use local left/right
	# so the same hall fits the two streets that face each other.
	for deck in range(2,7):
		if loading: await loading.step()
		var home:=deck>=3
		var f:=Forge.new(loading,"walkways_%d"%deck)
		var host:Node3D=city.districts.hosts[deck]
		var body:=StaticBody3D.new()
		body.name="HighWalks"
		host.add_child(body)
		var index:=9 if home else 11
		for key in streets:
			if key.x!=deck-2 or key.y%4!=0:continue
			var last:Dictionary={}
			for d in streets[key]:
				if d.n<=index:continue
				if not last.is_empty() and d.z==last.z:
					var right:bool=(last.inv*d.frame.origin).x>0.
					var a:Dictionary=last if right else d
					var b:Dictionary=d if right else last
					a.link=index
					b.link=index
					a.openings|=2
					b.openings|=1
					var width:float=(a.inv*b.frame.origin).x-(a.size.x+b.size.x)*.5
					f.at=a.frame.translated_local(Vector3(a.size.x*.5+width*.5,index*H,-6.95))
					_walkway(f,body,width,home)
					crossings+=1
				last=d
		f.place(body,"Walkways",Mats.sm("relay_prop"),0.,true,loading)

func _walkway(f,body:StaticBody3D,w:float,home:bool) -> void:
	var tr:Transform3D=f.at
	var tone:=GOLD if home else ICE
	var mat:=Storey.OAK if home else Storey.TRIM
	f.paint(INK)
	f.box(Vector3(0,-.25,0),Vector3(w,.5,4.18))
	Kit.box_part(body,tr*Vector3(0,-.25,0),Vector3(w,.5,4.18),tr.basis)
	var n:=ceili(w/.84)
	f.paint(mat,.47,.3)
	for j in n:
		f.box(Vector3((j-(n-1)*.5)*w/n,-.019,0),Vector3(w/n-.018,.054,4.02))
	for side in [-1.,1.]:
		var z:float=side*1.98
		f.paint(SILVER,.31,.56)
		f.box(Vector3(0,.126,z),Vector3(w,.25,.19))
		f.rod(Vector3(-w*.5,1.13,z),Vector3(w*.5,1.13,z),.075)
		Kit.box_part(body,tr*Vector3(0,.585,z),Vector3(w,1.17,.18),tr.basis).set_meta(&"impact_surface","metal")
		for y in [.36,.56,.76,.96]:
			f.rod(Vector3(-w*.5,y,z),Vector3(w*.5,y,z),.026,-1.,6)
		for j in n:
			f.box(Vector3((j-(n-1)*.5)*w/n,.64,z),Vector3(.055,1.,.071))
		f.paint(tone,.41,.3,.84)
		f.box(Vector3(0,.026,z*.58),Vector3(w,.024,.056))
		f.box(Vector3(0,-.19,z*1.061),Vector3(w,.072,.043))
		for j in [-1.,1.]:
			var at:=Vector3(w*.323*j,0,z*.894)
			f.paint(INK)
			f.box(at+Vector3.UP*1.61,Vector3(.16,3.22,.19))
			Kit.box_part(body,tr*(at+Vector3.UP*1.61),Vector3(.16,3.22,.19),tr.basis)
			f.paint(tone,.3,.41,.93)
			f.box(at+Vector3.UP*2.61,Vector3(.19,.89,.22))
			if side>0.:
				f.paint(mat)
				f.box(Vector3(at.x,3.35,0),Vector3(.64,.32,4.1))
				f.paint(tone,.43,.4,.76)
				f.box(Vector3(at.x,3.166,0),Vector3(.23,.052,3.91))

# Keep the through lane on facet zero and the atrium on facet one.
func _tower_x(k:int,j:int,side:int)->float:
	if k==0 and side:return [-32.,-4.5,28.][j+1]
	return k*G.FACET+j*29.

func _footprint(deck:int,z:float,n:int,x:float)->Vector2:
	if deck<2:return Vector2(19.6,14.)
	if z>=1200.:
		if z==1208. and x==0.:return Vector2(80.,80.)
		return [Vector2(52.,50.),Vector2(64.,62.),Vector2(74.,72.)][posmod(n+roundi(x*.01),3)]
	if z>=720.:
		if absf(x)<42.:return Vector2(34.,34.)
		return [Vector2(32.,34.),Vector2(36.,38.),Vector2(40.,40.)][n%3]
	if z>535.:
		return Vector2(16.4 if x>0. and x<42. else 19.6,22.)
	if n>=10:
		if deck==2:return Vector2(16.4 if absf(x+422.)<1. or absf(x)<25. else 24.,18.)
		return Vector2(24.,26. if z<430. else 22.)
	return Vector2(16.4,14. if deck==2 else 16.)

func _plot(home:bool,k:int,x:float,z:float,yaw:float,n:int,up:=0.,size:=FULL,theme:=-1,deck:=-1) -> void:
	if deck<0:deck=3 if home else 2
	var frame:=G.spot(x,z,yaw,up) if home else D.street(x,z,yaw,up)
	if deck<2:frame=Quarters.frame(deck,x,z,yaw)
	else:frame.origin+=L.shift(deck)
	var id:=plots.size()
	plot_counts[deck]=plot_counts.get(deck,0)+1
	var district_seed:=maxi(deck-3,0)
	var d:={"style":([2,0,4,1,3][deck-2] if z==1208. and x==0. else Architecture.style(id,k,deck,z)) if size==FULL else -1,"id":id,"deck":deck,"frame":frame,"inv":frame.affine_inverse(),"home":home,"x":x,"z":z,"n":n,"link":-1,"openings":0,
		"landmark":z==1208. and x==0.,"expanded":deck<2 or z>535.,"theme":theme if theme>=0 else posmod(id*5+k+district_seed*(2+k*3),6 if home else 9),"size":_footprint(deck,z,n,x) if size==FULL else size,
		"address":(("R" if home else "C")+"%03d"%(id+1)) if deck in [2,3] and z<535. else L.DECK[deck]+"-%03d"%plot_counts[deck]}
	plots.append(d)
	var key:=Vector2i(deck-2,k)
	if not streets.has(key): streets[key]=[]
	streets[key].append(d)

func _batch(row:Array) -> void:
	# Group the storeys in one depth band in a single draw.
	var home:bool=row[0].home
	var deck:int=row[0].deck
	var total:=0
	for d in row: total+=d.n
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	if not facades.has(deck):
		var f:=Forge.new()
		f.paint(Color("395461"),.19,.51,0.,Forge.GLASS)
		f.box(Vector3(0,1.9,-5.7),Vector3(15.2,H,11.4))
		f.paint(INK)
		f.box(Vector3(0,3.61,-5.7),Vector3(15.38,.33,11.61))
		f.paint(Color("3d444b"))
		f.box(Vector3(0,3.37,-5.7),Vector3(15.51,.155,11.72))
		f.box(Vector3(0,.049,-5.7),Vector3(15.42,.079,11.63))
		# The street-facing ornament is a separate unscaled assembly.
		facades[deck]=f.mesh()
	mm.mesh=facades[deck]
	mm.use_custom_data=true
	mm.instance_count=total
	var index:=0
	for d in row:
		d.mm=mm
		d.offset=index
		for i in d.n:
			mm.set_instance_transform(index,_far(d,i))
			var tint:Color=Storey.PALETTE[(d.theme+i/4)%6].lightened(.43)
			if home:tint=tint.lerp(GOLD if deck==3 else L.HUE[deck],.44).lerp(Quarters.enamel(d).lightened(.4),.31)
			if (d.id*7+i*3)%11<4:tint=tint.darkened(.56)
			# Float custom data, exact integer fields. Preserve the storey
			# and service alignment when a live room returns to its proxy.
			var service:=Architecture.service(d,i)
			tint.a=d.style+1+8*(i%4)+32*int(i==0)+64*int(i==d.n-1)+128*int(service)
			# Keep the address stable at all distances and during room streaming.
			tint.a+=256*(i+64*d.n+4096*(d.id%8))
			mm.set_instance_custom_data(index,tint)
			index+=1
	var inst:=MultiMeshInstance3D.new()
	inst.multimesh=mm
	inst.material_override=curtain[deck]
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.districts.hosts[deck].add_child(inst)

func _far(d:Dictionary,i:int) -> Transform3D:
	return d.frame.translated_local(Vector3.UP*i*H).scaled_local(Vector3(d.size.x/FULL.x,1.,d.size.y/FULL.y))

func _courts(loading = null) -> void:
	# Lit routes through the gaps between rows. Flush deck inlays keep
	# approaches to the front doors and exterior rails clear.
	for deck in range(2,7):
		if loading: await loading.step()
		var home:=deck>=3
		var f:=Forge.new(loading,"courts_%d"%deck)
		var span:=23 if home else 26
		var width:=G.FACET if home else D.FACET
		for k in range(-span,span+1):
			for side in [0,1]:
				var z:float=[344.,516.][side] if home else [358.,498.][side]
				f.at=G.spot(k*width,z) if home else D.street(k*width,z)
				f.at.origin+=L.shift(deck)
				f.paint(INK)
				f.box(Vector3(0,.009,0),Vector3(width,.014,2.8))
				for s in [-1.,1.]:
					f.paint(GOLD if home else ICE,.5,.13,.45)
					f.box(Vector3(0,.022,s*1.25),Vector3(width,.012,.046))
					for j in 9:
						f.box(Vector3((j-4)*width/9.,.024,s*.99),Vector3(.41,.016,.054))
				for j in [-1.,1.]:
					f.paint(Storey.TRIM)
					f.box(Vector3(j*width*.32,.026,0),Vector3(1.41,.012,2.43))
					f.paint(Storey.IVORY)
					for l in 6: f.box(Vector3(j*width*.32,.039,-.84+l*.34),Vector3(1.16,.012,.14))
		f.place(city.districts.hosts[deck],"Courts",Mats.sm("relay_prop"),0.,false,loading)

func bind(host) -> void:
	shore=host
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	board=Control.new()
	layer.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.hide()
	board.draw.connect(_draw_floor)
	prompt=shore.ch.add_use(Vector3.ZERO,func():return action_text,_use,2.45)
	prompt.on=false

func prepare_landing(at:Vector3) -> void:
	# Both the sill and the first few metres of the exit are visible at
	# door opening. Prepare their exact kits without mounting live rooms.
	_stream(at,false,true)
	_stream(at+Vector3.BACK*3.48,false,true)

func _stream(lp:Vector3,force:=false,preview:=false,spread:=false) -> void:
	var mounted:=false
	if not preview:
		if not force and previous.distance_squared_to(lp)<1.0:return
		previous=lp
	var zone:=city.zone_of(lp)
	var deck:=city.residential_deck(lp) if zone=="terrace" else (L.west(lp) if zone=="west" else 2)
	var keep:Dictionary={}
	if zone in ["terrace","canyon","west"]:
		var k:=roundi(rad_to_deg(atan2(lp.x,Station.AY+L.shift(deck).y-lp.y))/RingCity.STEP)
		if deck<2:k=roundi(lp.x/96.)
		for j in range(k-1,k+2):
			for d in streets.get(Vector2i(deck-2,j),[]):
				var v:Vector3=d.inv*lp
				# Use distance to the occupied rectangle, including its back corners.
				var dist:=Vector2(maxf(absf(v.x)-d.size.x*.5,0.),v.z-clampf(v.z,-d.size.y,0.)).length_squared()
				if dist>31.*31.:continue
				var level:=floori(v.y/H)
				for i in range(maxi(0,level-3),mini(d.n,level+4)):
					var id:=Vector2i(d.id,i)
					if preview:
						if dist<=RANGE*RANGE and absf(i*H+H*.5-v.y)<=H*2.6:
							_storey(d,i,true)
							if d.style>=0:_plate(d,i,true)
						continue
					if not live.has(id):
						if dist>RANGE*RANGE or absf(i*H+H*.5-v.y)>H*2.6:continue
						# The cabin is still sealed. Attach at most one storey
						# per tick and keep the existing rooms until the last.
						if spread and (mounted or not _kit_jobs.is_empty()):
							previous=Vector3.INF
							return
						_spawn(d,i,id)
						mounted=true
					_furnish(live[id],v-Vector3.UP*i*H)
					keep[id]=true
	if preview:return
	for id in live.keys():
		if keep.has(id):continue
		var r:Dictionary=live[id]
		r.d.mm.set_instance_transform(r.d.offset+r.i,_far(r.d,r.i))
		if shore and shore.cargo:
			shore.cargo.unmount("unit/%d/%d"%[id.x,id.y])
			if r.has("suites"):
				for unit in r.suites.values():shore.cargo.unmount(str(unit.name))
		r.node.queue_free()
		live.erase(id)

func _theme(d:Dictionary,i:int)->int:
	var count:=6 if d.home else 9
	if d.expanded:count+=4
	return posmod(d.theme+i,count)

func _storey(d:Dictionary,i:int,preview:=false):
	var ground:=i==0
	var top:bool=i==d.n-1
	var theme:=_theme(d,i)
	# The two passages face the side bays. Only the outer wall uses
	# the actual bridge mask, so room kits stay independent of plot size.
	var exits:=0 if d.style<0 else 3
	var variant:=posmod(int(d.id)/10+int(d.style)+i/2,2) if d.home else 0
	var key:=Vector4i(d.deck,theme,int(ground)+2*variant,int(top)+exits*2)
	if kits.has(key):return kits[key]
	if preview:
		if not _kit_jobs.has(key):
			var kit:=Storey.new()
			# Bind values only. No plot, mutable player state, shared mesh
			# dictionary or scene node is accessible to this job.
			var bake:=kit.make.bind(d.home,theme,ground,top,d.size if d.style<0 else FULL,exits,d.deck,variant,d.style<0,true)
			_kit_jobs[key]=[WorkerThreadPool.add_task(bake),kit]
		return null
	if _kit_jobs.has(key):
		_finish_kit(key)
	else:
		kits[key]=Storey.new().make(d.home,theme,ground,top,d.size if d.style<0 else FULL,exits,d.deck,variant,d.style<0)
	return kits[key]

func _finish_kit(key:Variant) -> void:
	var job:Array=_kit_jobs[key]
	WorkerThreadPool.wait_for_task_completion(job[0])
	var store:=plates if key is Vector3i else kits
	store[key]=job[1].finish_build()
	_kit_jobs.erase(key)

func _exit_tree() -> void:
	for job in _kit_jobs.values():
		WorkerThreadPool.wait_for_task_completion(job[0])
	_kit_jobs.clear()

func _plate(d:Dictionary,i:int,preview:=false):
	var exits:int=d.openings if i==d.link else 0
	var key:=Vector3i(roundi(d.size.x*10.),roundi(d.size.y*10.),exits)
	if plates.has(key):return plates[key]
	if preview:
		if not _kit_jobs.has(key):
			var plate:=Plate.new()
			_kit_jobs[key]=[WorkerThreadPool.add_task(plate.assemble.bind(d.size,exits,true)),plate]
		return null
	if _kit_jobs.has(key):_finish_kit(key)
	else:plates[key]=Plate.new().assemble(d.size,exits)
	return plates[key]

func _collisions(node:StaticBody3D,shapes:Array):
	for shape in shapes:
		var owner_id:=node.create_shape_owner(node)
		node.shape_owner_set_transform(owner_id,shape[1])
		node.shape_owner_add_shape(owner_id,shape[0])

func _extend(r:Dictionary):
	var p=_plate(r.d,r.i)
	r.plate=p
	if p.occlusion:
		var occ:=OccluderInstance3D.new()
		occ.occluder=p.occlusion
		r.node.add_child(occ)
	r.suites={}
	var node:StaticBody3D=r.node
	_collisions(node,p.shapes)
	p.install_contacts(node)
	Kit.mi(node,p.mesh,p.material)
	Kit.mi(node,p.finish_mesh,cladding[r.d.deck])
	for detail in p.details:
		var piece:=Kit.mi(node,detail,cladding[r.d.deck])
		piece.visibility_range_end=64.
		piece.visibility_range_end_margin=5.
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.mi(node,p.glass,glass[r.d.deck]).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if r.i==r.d.n-1:
		_collisions(node,p.roof_shapes)
		Kit.mi(node,p.roof_mesh,cladding[r.d.deck])
	if not p.rooms.is_empty():
		Kit.label(node,"SUITES   /   %02d"%p.rooms.size(),Vector3(-4.,3.23,-11.179),45,GOLD,1.,Vector3.ZERO,Ui.head)
		for j in range(1,p.lanes.size()):
			var sign_pos:=Vector3(0,3.24,-p.lanes[j-1]-1.439)
			Kit.label(node,"COURT   %02d      /      %02d"%( [j+1,p.lanes.size()] ),sign_pos,47,ICE,1.,Vector3.ZERO,Ui.head).visibility_range_end=34.

func _suite_kind(d:Dictionary,i:int,j:int)->int:
	var seed_id:int=d.id*7+d.deck*3+i*5+d.theme
	if d.landmark and i==0 and j==8:return d.deck+6
	var selection:=[0,2,1,3,4,6,7,5] if d.home else [7,5,6,2,1,4,3]
	return selection[posmod(seed_id+j*3,selection.size())]

func _suite(deck:int,kind:int,work:=0):
	var key:=Vector3i(deck,kind,work)
	if not furniture.has(key):furniture[key]=Suite.new().furnish(deck,kind,work)
	return furniture[key]

# Ceiling wash in the local frame of a suite. Lights stream with the unit
# and use the renderer's distance fade, including in the exterior camera.
func _wash(unit:Node3D,deck:int)->SpotLight3D:
	var tint:Color=Storey.IVORY.lerp(L.HUE[deck],.22) if deck!=3 else Color("ffdcaa")
	var lamp:=SpotLight3D.new()
	lamp.position=Vector3(1.29,3.31,-.27)
	lamp.basis=Basis.looking_at(Vector3(-.44,-1.,-.26).normalized(),Vector3.BACK)
	lamp.light_color=tint
	lamp.light_energy=4.08
	lamp.light_specular=.41
	lamp.light_volumetric_fog_energy=0.
	lamp.light_cull_mask=RingCity.MASK
	lamp.spot_angle=51.
	lamp.spot_angle_attenuation=.89
	lamp.spot_range=5.45
	lamp.spot_attenuation=.95
	lamp.add_to_group(&"relay_suite_light")
	lamp.visible=city.st.detail>.5
	lamp.shadow_enabled=city.st.detail>.9
	lamp.shadow_bias=.018
	lamp.shadow_normal_bias=.45
	lamp.shadow_blur=1.48
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=4.36
	lamp.distance_fade_shadow=3.85
	lamp.distance_fade_length=2.16
	unit.add_child(lamp)
	return lamp

func _furnish(r:Dictionary,pt:Vector3):
	if not r.has("plate"):return
	var rooms:Array=r.plate.rooms
	for j in rooms.size():
		var t:Transform3D=rooms[j][0]
		var delta:=pt-t.origin
		var dist:=delta.length_squared()+delta.y*delta.y*16.
		if r.suites.has(j):
			if dist>25.*25.:
				var old:StaticBody3D=r.suites[j]
				if shore and shore.cargo:shore.cargo.unmount(str(old.name))
				old.queue_free()
				r.suites.erase(j)
			continue
		if dist>20.*20.:continue
		var kind:=_suite_kind(r.d,r.i,j)
		# Seven floors repeat the zoning. Use three independent, cached work
		# states so the next studio in the same stack has a different task.
		var work:=0
		if kind==6:
			var exposure:=roundi(atan2(t.basis.z.x,t.basis.z.z)*2./PI)
			work=posmod(r.d.id*2+r.d.deck+r.i+j*2+exposure,3)
		var deco=_suite(r.d.deck,kind,work)
		var unit:=StaticBody3D.new()
		unit.name="Suite_%d_%d_%d"%[r.d.id,r.i,j]
		r.node.add_child(unit)
		unit.transform=t
		var wash:=_wash(unit,r.d.deck)
		r.suites[j]=unit
		_collisions(unit,deco.shapes)
		var props:=Kit.mi(unit,deco.mesh,deco.material)
		var clad:=Kit.mi(unit,deco.finish_mesh,null)
		props.lod_bias=.60
		clad.lod_bias=.60
		deco.install(unit)
		Kit.label(unit,"%02d   /   "%(j+1)+deco.title.to_upper(),Vector3(0,3.18,rooms[j][1].y*.5+.101),37,Storey.IVORY,1.,Vector3.ZERO,Ui.head)
		if shore and shore.cargo:
			shore.cargo.mount(unit,str(unit.name),deco.loose)
			shore.cargo.bind_room(unit,clad,props,wash,kind==0)

func _spawn(d:Dictionary,i:int,id:Vector2i) -> void:
	var ground:=i==0
	var exits:int=d.openings if i==d.link else 0
	var kit=_storey(d,i)
	var node:=StaticBody3D.new()
	node.name="%s_%02d"%[d.address,i+1]
	node.transform=d.frame.translated_local(Vector3.UP*i*H)
	city.districts.hosts[d.deck].add_child(node)
	d.mm.set_instance_transform(d.offset+i,node.transform.scaled_local(Vector3.ONE*.0001))
	_collisions(node,kit.shapes)
	if i==d.n-1 and d.n>=2:Quarters.roof_collision(node,d)
	architecture.attach(node,d,i)
	streetscape.attach(node,d,i)
	Kit.mi(node,kit.mesh,kit.material)
	Kit.mi(node,kit.finish_mesh,cladding[d.deck])
	kit.install(node)
	Kit.mi(node,kit.glass,glass[d.deck]).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var state:Dictionary=memory.get(id,{"door":false,"window":false,"active":false,
		"locked":d.home and not (ground and d.landmark) and (d.id+i+d.deck-3)%3==0})
	var r:={"id":id,"d":d,"node":node,"kit":kit,"i":i,"state":state,"ground":ground,
		"door":float(state.door),"window":float(state.window),"gate":0.,"approval":0.,
		"npc":null,"goal":0.,"wait":0.,"auto":false,"lamp":null}
	live[id]=r
	if not kit.compact:_extend(r)
	if shore and shore.cargo:
		var goods:=preload("res://scripts/cargo_list.gd").room_items(kit,id.x,id.y,d.deck)
		if not kit.compact:goods.append_array(r.plate.loose)
		shore.cargo.mount(node,"unit/%d/%d"%[id.x,id.y],goods,Vector3.INF if d.home else kit.desk+Vector3.UP*.49)
	r.panel=_leaf(node,"entry",d.style)
	r.door_z=0. if ground else -5.66
	r.pane=_leaf(node,"glass",-1,d.deck)
	if state.get("shattered",false):
		_clear_glass(r.pane)
	else:
		r.pane.set_meta("break_pane",_strike_pane.bind(id))
		if state.has("scars"):Relief.new().rebuild(r.pane.get_node("GlassSheet"),state.scars)
		for scar in state.get("scars",[]):
			Fracture.Web.new().mount(r.pane.get_node("GlassSheet"),scar,false)
	const Letters=preload("res://scripts/vesper/typecase.gd")
	if not kit.compact:
		# The elevator number and the landing ID are mechanically attached
		# to the two different faces of the modular backing.
		Letters.raised(node,"%02d"%(i+1),Kit.Type.DATA,Vector3(6.21,2.1,.306 if ground else .344),
			0.,Vector2(.81,.408) if ground else Vector2(.49,.324),.019,Kit.Type.NICKEL,0.,false,50.)
		if ground:Kit.label(node,d.address,Vector3(6.21,1.51,.308),52,Kit.Type.PORCELAIN,1.,Vector3.ZERO,Kit.Type.ADDRESS,"glass")
		Letters.raised(node,"LIFT AND STAIRS",Kit.Type.ADDRESS,Vector3(-1.03,3.06,-5.47),
			0.,Vector2(2.22,.193),.018,Kit.Type.PORCELAIN,.18,false,51.)
		r.shutter=_leaf(node,"gate")
		Kit.label(node,"LIFT    %02d  /  %02d"%[i+1,d.n],Vector3(CAR,3.17,-8.037),50,Kit.Type.PORCELAIN,1.,Vector3.ZERO,Kit.Type.ADDRESS,"glass")
		if exits:
			# The sign faces the approaching passenger. The bridge mask
			# records left and right in this same local frame.
			var sign_text:="SKYWALK   BOTH WAYS" if exits==3 else ("LEFT TO SKYWALK" if exits==1 else "RIGHT TO SKYWALK")
			var legend:=Kit.label(node,sign_text,Vector3(-1.3,2.32,-11.196),62,Kit.Type.BRASS,1.,Vector3.ZERO,Kit.Type.DATA,"glass")
			legend.pixel_size=minf(legend.pixel_size,2.32/legend.font.get_string_size(sign_text,HORIZONTAL_ALIGNMENT_LEFT,-1,62).x)
		Letters.raised(node,"%02d"%(i+1),Kit.Type.DATA,Vector3(4.24,1.83,-.169),PI,
			Vector2(.68,.341),.019,Kit.Type.NICKEL,0.,false,42.)
		Kit.label(node,"STAIRS",Vector3(4.24,1.37,-.172),44,Kit.Type.PORCELAIN,1.,Vector3(0,180,0),Kit.Type.ADDRESS,"glass")
	var face:=Letters.Fonts.shop(kit.title)
	var brand_name:=Letters.Fonts.wordmark(kit.title,face)
	if ground:
		if d.style>=0:
			var awning:bool=d.style in [0,1]
			# Seat the metal backs at the actual outer face of the folded
			# roof valance, including the sloping canvas on lofts.
			var reach:=1.45 if awning else 1.87
			var fascia:=Vector3(-2.782,3.191,.34+reach*.5+.0735)
			fascia+=Basis(Vector3.RIGHT,.231 if awning else 0.).z*(reach*.5)
			var title:String=brand_name if not d.home else Architecture.TYPES[d.style].to_upper()
			Letters.raised(node,title,face if not d.home else Ui.head,fascia,0.,Vector2(5.02,.157),.032,
				Storey.IVORY,.0 if d.home else .59,true,74.)
			Letters.raised(node,d.address,Kit.Type.ADDRESS,fascia+Vector3.RIGHT*6.766,0.,Vector2(2.13,.138),.026,Kit.Type.BRASS,.0,false,65.)
			if d.style in [0,1,5]:
				for side in [-1.,1.]:
					Kit.label(node,d.address,Vector3(6.618+side*.059,2.871,1.178),47,Kit.Type.BRASS,1.,Vector3(0,90.*side,0),Kit.Type.ADDRESS,"brass")
		Letters.raised(node,brand_name,face,Vector3(-3.5,2.115,.25),0.,
			Vector2(2.04,.246 if face in [Letters.Fonts.BRUSH,Letters.Fonts.ITALIC,Letters.Fonts.SCRIPT] else .206),
			.039,Storey.IVORY.lerp(kit.accent,.18),.54 if d.home else .74,false,58.)
		Letters.raised(node,"%s     %02d F"%[d.address,d.n],Kit.Type.ADDRESS,
			Vector3(-3.5,1.78,.266),0.,Vector2(1.32,.105),.012,Color("f1dfba"),.19,false,46.)
	else:
		Kit.label(node,kit.title.to_upper(),Vector3(ENTRY,3.,-5.798),43,Storey.IVORY,1.,Vector3(0,180,0),Kit.Type.DIN,"glass")
	if not d.home:
		Kit.label(node,"OPEN    /    "+kit.title.to_upper(),kit.desk+Vector3(0,1.563,.237),33,Storey.IVORY,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
		var tariff:=Kit.label(node,"WORKBENCH     /     F" if Works.index(r)>=0 else "08 CR     /     DISPATCH   +28",kit.desk+Vector3(0,-.06,.619),60,Kit.Type.NICKEL,1.,Vector3.ZERO,Kit.Type.DATA,"glass")
		tariff.pixel_size=.00132
	var brand:=Kit.label(node,brand_name,kit.desk+Vector3(-.29,-.50,.592 if d.home else .585),64,Color("312820"),1.,Vector3.ZERO,face,"ink")
	brand.pixel_size=minf(.00144,.439/maxf(1.,brand.font.get_string_size(brand.text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x))
	if ground and d.home and not state.locked and d.id%2==1:
		r.npc=Actor.make("Tenant"+str(d.id),{"resident":true,"female":d.id%4==1,"top":kit.accent,"pants":INK})
		node.add_child(r.npc)
		r.npc.add_collider(.235)
		r.npc.position=Vector3(_resident_lane(-3.62),0,-3.62)
		r.goal=2.56
		r.wait=1.+d.id%6
	elif not d.home and (ground or i%3==1):
		r.npc=Actor.make("Host"+str(d.id)+"_"+str(i),{"resident":true,"female":(d.id+i)%2==1,"top":kit.accent,"pants":INK})
		node.add_child(r.npc)
		r.npc.rotation.y=PI
		r.npc.position=kit.desk+Vector3(0,-1.,-.876)
		r.npc.add_collider(.23)
	_pose(r)

func _leaf(parent:Node3D,type:String,style:=-1,deck:=3) -> AnimatableBody3D:
	var b:=AnimatableBody3D.new()
	b.sync_to_physics=false
	parent.add_child(b)
	var key:=type if style<0 else type+str(style)
	if not leaves.has(key):
		var size:=Vector3(2.09,2.8,.084)
		var f:=Forge.new()
		if type=="glass":
			size=Vector3(2.19,2.78,.061)
			for s in [-1.,1.]:
				f.paint(INK,.42,.36)
				f.bevel(Vector3(s*1.046,0,0),Vector3(.088,2.76,.095),Basis.IDENTITY,.008)
				f.bevel(Vector3(0,s*1.36,0),Vector3(2.18,.071,.12),Basis.IDENTITY,.007)
				f.paint(Color("101414"),.78)
				f.box(Vector3(s*.996,0,0),Vector3(.019,2.69,.076))
				f.box(Vector3(0,s*1.319,0),Vector3(2.01,.017,.08))
				f.paint(SILVER,.39,.68)
				f.box(Vector3(s*1.061,0,0),Vector3(.012,2.69,.1))
				for y in [-1.233,1.233]:
					var pin:=Vector3(s*1.041,y,0)
					f.rod(pin-Vector3.BACK*.053,pin+Vector3.BACK*.053,.014,-1.,9)
			f.paint(INK,.42,.38)
			f.bevel(Vector3(-.932,-.55,-.056),Vector3(.254,.106,.057))
			f.paint(GOLD,.36,.19,.41)
			f.box(Vector3(-.921,-.55,-.085),Vector3(.202,.007,.004))
			f.paint(SILVER,.31,.74)
			for x in [-1.013,-.851]:
				var stud:=Vector3(x,-.55,-.083)
				f.rod(stud,stud-Vector3.BACK*.021,.024,.018,10)
				f.rod(stud,stud-Vector3.BACK*.058,.012,-1.,9)
			f.rod(Vector3(-1.029,-.55,-.139),Vector3(-.836,-.55,-.139),.016,-1.,12)
			f.paint(Storey.TRIM,.55,.07)
			f.rod(Vector3(-.99,-.55,-.139),Vector3(-.874,-.55,-.139),.019,-1.,12)
		else:
			if type=="gate":size.x=2.2
			f.paint(INK)
			f.bevel(Vector3.ZERO,size,Basis.IDENTITY,.009)
			if style>=0:Architecture.inlay(f,style)
			else:
				for side in [-1.,1.]:
					f.paint(SILVER if type=="gate" else Storey.TRIM)
					f.bevel(Vector3(0,0,.047*side),Vector3(size.x-.14,2.64,.016),Basis.IDENTITY,.003)
					for y in [-1.23,-.731,.82,1.23]:
						f.paint(Storey.TRIM,.4,.49)
						f.box(Vector3(0,y,side*.056),Vector3(size.x-.211,.01,.006))
					f.paint(INK)
					f.box(Vector3(.36,0,.064*side),Vector3(.034,2.62,.018))
					f.box(Vector3(-.26,.36,.064*side),Vector3(1.,.28,.02))
					f.paint(ICE if type=="gate" else GOLD,.32,.26,.81)
					f.box(Vector3(-.3,.37,.078*side),Vector3(.72,.03,.017))
					f.box(Vector3(.79,.138,.068*side),Vector3(.085,.183,.023))
			for side in [-1.,1.]:
				# A 90 mm pocket from the centre line. Keep the outermost
				# key under the wall finish when the leaf is parked.
				var axis:=Basis(Vector3.UP,0. if side>0. else PI)*Basis.from_scale(Vector3(1,1,.66))
				var lock_pos:=Vector3(.794,-.198,.062*side)
				f.paint(INK,.41,.31)
				f.box(Vector3(.794,-.198,.057*side),Vector3(.165,.348,.012))
				Storey.Furniture.reader(f,lock_pos,axis,ICE if type=="gate" else GOLD,type=="gate")
				if style>=0:continue
				f.paint(Storey.TRIM,.42,.53)
				f.bevel(Vector3(0,-1.16,.072*side),Vector3(size.x-.176,.241,.021),Basis.IDENTITY,.004)
				f.paint(SILVER,.38,.69)
				for j in 3:
					f.box(Vector3(0,-1.236+.074*j,.083*side),Vector3(size.x-.271,.021,.006))
				for x in [-.878,.878]:
					var bolt:=Vector3(x,-1.158,.082*side)
					f.rod(bolt,bolt+axis.z*.009,.014,-1.,8)
		var shape:=BoxShape3D.new()
		shape.size=size
		leaves[key]=[shape,f.mesh(),Mats.sm("relay_prop")]
		if type=="glass":
			var pane:=Forge.new()
			pane.box(Vector3.ZERO,size)
			leaves[key].append(pane.mesh())
	var data:Array=leaves[key]
	b.shape_owner_add_shape(b.create_shape_owner(b),data[0])
	Kit.mi(b,data[1],data[2])
	if type=="glass":
		var sheet:=Kit.mi(b,data[3],glass[deck])
		sheet.name="GlassSheet"
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

# Only the sliding glass in a streamed street room can fail. The pressure
# hull, structural glazing, frame, and any coupled vehicle remain intact.
const Relief=preload("res://scripts/glass_relief.gd")
const Fracture=preload("res://scripts/fracture.gd")
func _strike_pane(at:Vector3,chance:float,roll:float,seed_value:int,id:Vector2i)->int:
	var r:Dictionary=live.get(id,{})
	if r.is_empty() or r.state.get("shattered",false) or r.state.locked:return Fracture.Hit.BLOCKED
	if r.window>.01 or r.state.window or (shore and shore.traffic and shore.traffic.sockets.has(id)):return Fracture.Hit.BLOCKED
	var local:Vector3=r.pane.to_local(at)
	var point:=Vector2(local.x,local.y)
	if absf(point.x)>.985 or absf(point.y)>1.31:return Fracture.Hit.BLOCKED
	if point.x<-.824 and absf(point.y+.55)<.073:return Fracture.Hit.BLOCKED
	var scars:Array=r.state.get("scars",[])
	var result:=Fracture.outcome(scars,point,chance,roll)
	if result==Fracture.Hit.WEB:
		var wound:={"point":point,"seed":seed_value,"side":1. if local.z>=0. else -1.}
		scars.append(wound)
		r.state.scars=scars
		Relief.new().rebuild(r.pane.get_node("GlassSheet"),scars)
		var debris=shore.cargo.fragile if shore and shore.cargo else null
		wound.shed=debris.chip_budget(at) if debris else 0
		var sheet:MeshInstance3D=r.pane.get_node("GlassSheet")
		var loose:=Fracture.Web.new().mount(sheet,wound,true)
		if not loose.is_empty():debris.shed_glass(sheet,wound,loose)
	else:
		r.state.shattered=true
		r.state.erase("scars")
		_clear_glass(r.pane)
	memory[id]=r.state
	return result

func _clear_glass(pane:AnimatableBody3D):
	var sheet:=pane.get_node("GlassSheet") as MeshInstance3D
	sheet.hide()
	Fracture.new().lip(pane,sheet.material_override,hash(pane.get_parent().position))
	if pane.has_meta("break_pane"):pane.remove_meta("break_pane")
	# Do not change the shared BoxShape. Replace only this sash's owner.
	pane.remove_shape_owner(pane.get_shape_owners()[0])
	for side in [-1.,1.]:
		Kit.box_part(pane,Vector3(1.04*side,0,0),Vector3(.11,2.78,.1))
		Kit.box_part(pane,Vector3(0,1.35*side,0),Vector3(1.97,.08,.12))

func _pose(r:Dictionary) -> void:
	r.panel.position=Vector3(ENTRY-2.13*smoothstep(0.,1.,r.door),1.4,r.door_z)
	r.pane.position=Vector3(WINDOW+2.24*smoothstep(0.,1.,r.window),1.71,0)
	if r.has("shutter"):r.shutter.position=Vector3(CAR-2.25*smoothstep(0.,1.,r.gate),1.4,SHAFT)

func tick(dt:float,p:PlayerTP,lp:Vector3) -> void:
	elapsed+=dt
	if not p.passenger or p.passenger==self:
		var normal:=Vector3.UP
		if city.zone_of(lp) in ["canyon","terrace"]:
			var phi:=snappedf(rad_to_deg(atan2(lp.x,Station.AY+L.shift(city.residential_deck(lp)).y-lp.y)),RingCity.STEP)
			normal=(city.global_basis*Station.ring_basis(deg_to_rad(phi))).y.normalized()
		p.deck_up(normal)
	if not _kit_jobs.is_empty():
		for key in _kit_jobs.keys():
			if WorkerThreadPool.is_task_completed(_kit_jobs[key][0]):
				_finish_kit(key)
				break
	# A sealed express cannot see or enter buildings along the shaft.
	# Switch once to the actual destination, with time for rooms to mount.
	if shore and shore.lift_busy and shore.lift.phase=="run":
		var ride=shore.lift
		if ride.duration-ride.time<1.4:_stream(ride.stops[ride.dest],false,false,true)
	else:
		_stream(lp)
	prompt.on=false
	focus={}
	interior_deck=-1
	var nearest:=INF
	for r in live.values():
		var pt:Vector3=r.d.inv*lp-Vector3.UP*H*r.i
		var near:bool=absf(pt.y)<2.1 and absf(pt.x)<r.d.size.x*.5+2. and pt.z> -r.d.size.y-2. and pt.z<4.
		if near and pt.z<-.08 and pt.z> -r.d.size.y and absf(pt.x)<r.d.size.x*.5:
			interior_deck=r.d.deck
		if near and not r.lamp:
			r.lamp=Kit.omni(r.node,Vector3(WINDOW,2.27,-.86),ICE,.4,4.5)
			r.lamp.light_cull_mask=RingCity.MASK
			r.work=Kit.omni(r.node,r.kit.desk+Vector3.UP*1.45,GOLD,.4,3.78)
			r.work.light_cull_mask=RingCity.MASK
			# The existing omni follows the mechanism when it starts.
			# Place the key below the diffuser, clear of its opaque housing.
			var counter:Vector3=r.kit.desk
			var tint:=Color("ffd5a3") if r.d.home else Color("d8eeff")
			var surface:=Color("bc8354") if r.d.home else Color("9cb1bc")
			Task.mount(r.node,r.kit.material,counter+Vector3(-.739,1.39,.121),
				counter+Vector3(.106,.012,-.051),tint,1.87,3.7,52.,.058,surface,1.68)
		if r.lamp:
			r.lamp.visible=near
			r.work.visible=near
			r.lamp.light_energy=.31+r.window*.36
			r.work.light_energy=1.16 if r.state.active else .24
			if near and Works.index(r)>=0:workshops.animate(r,elapsed,travel)
			elif near and (r.state.active or r.has("display")):_operate(r,dt)
		if r.approval>0.:
			r.approval-=dt
			if r.approval<=0.:
				r.state.locked=false
				if not r.get("dock_request",false):r.state.door=true
				r.erase("dock_request")
				shore.hud.show_hint("Visitor access granted  /  "+r.d.address,2.)
		if r.npc and r.d.home and not r.npc.incapacitated(): _tenant(r,dt,pt)
		var a:float=r.door
		var b:float=r.window
		var by_door:bool=near and absf(pt.z-r.door_z)<.69 and absf(pt.x-ENTRY)<1.5
		if r.state.door or not by_door:r.door=move_toward(a,float(r.state.door),dt*1.88)
		var by_window:bool=near and absf(pt.z)<.69 and absf(pt.x-WINDOW)<1.6
		if r.state.window or not by_window:r.window=move_toward(b,float(r.state.window),dt*1.58)
		if a!=r.door or b!=r.window:
			_pose(r)
			if near and a!=r.door and (a==0. or a==1.):
				shore.game.sfx.play_at("door",r.node.to_global(Vector3(ENTRY,1.,r.door_z)),r.node,-9.,1.1 if a==0. else .94,10.)
			if near and b!=r.window and (b==0. or b==1.):
				shore.game.sfx.play_at("hiss",r.node.to_global(Vector3(WINDOW,1.,0)),r.node,-12.,1.16,7.)
		if not near or absf(pt.y)>.92 or not travel.is_empty() or not p.control:continue
		var targets:=[["door",Vector3(ENTRY,.78,r.door_z),2.08]]
		if pt.z<-.33:
			var grab:bool=r.i>0 and (r.window>.99 or r.state.get("shattered",false)) and pt.z>-.96 and absf(pt.x-WINDOW)<.79
			targets.append(["ledge" if grab else "window",Vector3(WINDOW,.72,0),1.87])
		if pt.z<-.35 and pt.z>-5.45:
			targets.append(["desk",r.kit.desk-Vector3.UP*.23,2.22])
		if not r.kit.compact:
			if pt.z>.12:targets.append(["rail",Vector3(RAIL,.78,.42),1.78])
			if pt.z< -5.89:targets.append(["lift",Vector3(CAR,.84,SHAFT),2.12])
		for t in targets:
			var dist:=pt.distance_to(t[1])
			if dist<t[2] and dist<nearest:
				nearest=dist
				focus={"r":r,"type":t[0]}
				prompt.pos=r.node.to_global(t[1])
	if not focus.is_empty():
		prompt.on=true
		action_text=_label(focus.r,focus.type)
	# Roof users can descend from the same edge without having to fall.
	if travel.is_empty() and p.control:
		for r in live.values():
			if r.i!=r.d.n-1 or r.kit.compact:continue
			var edge:Vector3=r.node.to_global(Vector3(RAIL,H+.28,0))
			if p.global_position.distance_to(edge)<1.53:
				focus={"r":r,"type":"descend"}
				prompt.pos=edge
				prompt.on=true
				action_text="Climb down facade"
				break

# Desk accessories only run while someone is in the room. A powered-down
# suite keeps its equipment, but contributes no moving effects or extra lamps.
func _operate(r:Dictionary,dt:float) -> void:
	var k:int=r.kit.kind if r.d.home else 6
	if not r.has("display"):
		var node:=Node3D.new()
		r.node.add_child(node)
		r.display=node
		node.position=r.kit.desk
		if k==0:node.position=Vector3(.66,.012,-3.83)
		if k==5:
			var easel:=Forge.new()
			easel.paint(Storey.OAK,.52)
			easel.bevel(Vector3(0,.343,.033),Vector3(.058,.707,.053),Basis.IDENTITY,.006)
			easel.bevel(Vector3(0,.712,.065),Vector3(.799,.449,.041),Basis.IDENTITY,.013)
			easel.paint(Color("e4cc99"),.81)
			easel.box(Vector3(0,.712,.088),Vector3(.74,.394,.007))
			Kit.mi(node,easel.mesh(),Mats.sm("relay_prop"))
			r.journal=Kit.label(node,"",Vector3(0,.712,.0926),76,Color("332519"),1.,Vector3.ZERO,Kit.Type.SCRIPT,"ink")
			r.journal.pixel_size=.000761
			r.journal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		else:
			if not devices.has(k):
				var f:=Forge.new()
				f.paint(GOLD,.28,.21,.79)
				match k:
					0:
						f.rod(Vector3.ZERO,Vector3(0,1.33,0),.036)
						f.rod(Vector3(0,1.11,0),Vector3(0,1.41,0),.232,.19,14)
					1:
						for j in 3:
							var v:=Vector3(-.52+j*.52,.28,0)
							f.rod(v,v+Vector3.UP*.18,.058,.088,12)
							f.ring(v+Vector3(.083,.09,0),Vector3.FORWARD,.049,.013,12,5)
					2:
						for j in 3:
							var p:=Vector3(-.54+j*.54,.92+.14*j,0)
							f.paint(GOLD,.49,.08,.39)
							f.ball(p,Vector3.ONE*.097,8,5)
							f.paint(Color(.93,.34,.33),.5,.2,.38)
							for i in 6:
								f.ball(p+Vector3(.13*cos(i*PI/3.),.13*sin(i*PI/3.),0),Vector3(.081,.081,.06),8,5)
					3:
						for j in 3:
							f.paint(ICE if j%2 else GOLD,.25,.48,.83)
							var center:=Vector3(0,.64,0)
							f.ring(center,Vector3(.29*j,1,.16),.6+.16*j,.009,32,4)
							f.ball(center+Vector3(0,0,.6+.16*j),Vector3.ONE*(.053+.017*j),10,6)
					4:
						for i in 4:
							f.paint(ICE,.36,.25,.89)
							f.ring(Vector3(0,.95+i*.092,0),Vector3.UP,.19+i*.133,.012,24,5)
					6:
						f.paint(ICE,.28,.24,.62)
						for x in [-1.,1.]:
							f.ring(Vector3(x,.052,0),Vector3.UP,.17,.021,20,5)
							f.rod(Vector3(x,.06,0),Vector3(x,.33,0),.093,.071,8)
				devices[k]=[f.mesh(),Mats.sm("relay_prop")]
			Kit.mi(node,devices[k][0],devices[k][1])
	r.display.visible=r.state.active
	if not r.state.active:return
	match k:
		0:
			r.work.position=Vector3(.66,1.33,-3.83)
			r.work.omni_range=5.8
		2:r.display.scale.y=move_toward(r.display.scale.y,1.,dt*.65)
		3:r.display.rotation.y+=dt*.68
		4:
			r.display.position.y=1.+sin(elapsed*2.)*.13
			r.work.light_energy=.7+.42*sin(elapsed*2.)
		5:
			var entry:int=posmod(r.i+r.d.id,3)
			Kit.Type.update(r.journal,["We keep a light on\nfor the night shift.","The garden is growing\ntoward the far side.","I saw the same courier\nafter thirty years."][entry])

func _resident_lane(z:float)->float:
	return ENTRY-.55-.97*smoothstep(1.05,2.48,absf(z))

func _tenant(r:Dictionary,dt:float,pt:Vector3) -> void:
	var a:Actor=r.npc
	r.wait-=dt
	var z:=a.position.z
	var direction:=signf(r.goal-z)
	var moving:bool=r.wait<=0.
	if moving and absf(z)<1.92 and z*direction<.8:
		if not r.state.door:
			r.auto=true
			r.state.door=true
		if r.door<.95 and absf(z)<1.15:moving=false
	if r.auto and absf(z)>1.32 and z*direction>0. and (absf(pt.z)>.87 or absf(pt.x-ENTRY)>1.48):
		r.auto=false
		r.state.door=false
	# Yield inside the shared capsule path. A bystander next to the
	# stopping point must not prevent the resident from finishing a trip.
	if absf(pt.y)<1.8 and absf(pt.x-a.position.x)<.68 and absf(pt.z-z)<.93 and (pt.z-z)*direction>0.:moving=false
	if moving:
		z=move_toward(z,r.goal,dt*1.23)
		a.rotation.y=PI if direction>0 else 0.
		a.position=Vector3(_resident_lane(z),.23*clampf((1.16-absf(z-.42))/.46,0.,1.),z)
		if is_equal_approx(z,r.goal):
			r.wait=4.5+r.d.id%5
			r.goal=-3.62 if direction>0. else 2.56
	a.state="walk" if moving else "idle"
	a.speed=1.23 if moving else 0.

const HOME_USE:=["Switch bedside lights","Brew tea","Water seedlings","Light the star table","Tune relay beacon","Read the owner's journal"]
const TRADE_USE:=["Order a bowl","Run the rinse drum","Calibrate gyro","Collect seeds","Run a health scan","Start reaction test","Browse logbooks","Choose a fabric","Align lenses"]
const REPORTS:=["Sleep cycle  /  warm reading lights","Tea steeped  /  kettle on standby","Water recycled  /  beds hydrated","Orbits plotted  /  local noon in 7 hours","Clear signal  /  Dock 3 responds","Journal  /  ‘The garden is growing toward the far side.’"]
const GOODS:=["Noodles served","Suit refreshed","Gyro aligned","Seeds collected","Scan complete","Reaction test","Logbook reserved","Fabric sample cut","Optics aligned"]

func _label(r:Dictionary,type:String) -> String:
	match type:
		"door":
			var text:="Close" if r.state.door else "Open"
			if r.state.locked:text="Request access"
			return "%s   /   %s   %s · %02d"%[text,r.kit.title,r.d.address,r.i+1]
		"window":
			if r.state.get("shattered",false):return "Slide frame back" if r.state.window else "Slide empty frame aside"
			return "Slide window shut" if r.state.window else "Slide window open  /  step out"
		"ledge":return "Grab facade rail   /   step out to drop"
		"lift":return "Call lift   ·   %02d floors"%r.d.n
		"rail":return "Climb facade   /   W  S"
		"desk":
			if Works.index(r)>=0:return Works.ACTION[Works.index(r)]
			if r.d.home:
				if r.kit.kind==2 and parcel.get("kind",-1)==3:return "Plant the seed order   /   +28 cr"
				return HOME_USE[r.kit.kind]
			if not parcel.is_empty() and r.kit.kind==parcel.to:return "Hand over delivery   /   +28 cr"
			if r.kit.kind==5:return "Start reaction test"
			return TRADE_USE[r.kit.kind]+("   /   8 cr" if parcel.is_empty() else "   /   deliver to "+Storey.SHOPS[parcel.to])
	return ""

func _use() -> void:
	if focus.is_empty() or not travel.is_empty():return
	var r:Dictionary=focus.r
	memory[r.id]=r.state
	var p:PlayerTP=shore.ch.pl
	var v:Vector3=r.node.to_local(p.global_position)
	match focus.type:
		"door":
			if r.state.locked and ((v.z>0. and r.ground) or (v.z< -5.66 and not r.ground)):
				if r.approval<=0.:
					r.approval=1.12
					shore.hud.show_hint("Intercom  /  checking visitor pass…",1.1)
				return
			if r.state.door and (absf(v.z-r.door_z)<.69 or (r.d.home and r.npc and absf(r.npc.position.z)<1.16)):
				shore.hud.show_hint("Clear the doorway to close.",1.7)
				return
			r.state.locked=false
			r.auto=false
			r.state.door=not r.state.door
		"window":
			if shore.traffic and shore.traffic.sockets.has(r.id):
				shore.hud.show_hint("Airlock linked   /   wait for the vehicle to leave.",2.)
				return
			if r.state.window and absf(v.z)<.69:
				shore.hud.show_hint("Step back from the sill.",1.6)
				return
			r.state.window=not r.state.window
		"desk":_desk(r,p)
		"lift","rail","descend","ledge":_attach(p,r,focus.type)
	shore.game.sfx.play("select",-17.,.73)

func _desk(r:Dictionary,p:PlayerTP) -> void:
	var k:int=r.kit.kind
	if Works.index(r)>=0:
		workshops.start(self,r,p)
		return
	if not parcel.is_empty() and ((r.d.home and k==2 and parcel.kind==3) or (not r.d.home and k==parcel.to)):
		shore._earn(28)
		parcel={}
		r.state.active=true
	elif r.d.home:
		r.state.active=not r.state.active
		if k==2 and r.state.active:
			_operate(r,0.)
			r.display.scale.y=.4
		shore.hud.show_hint(REPORTS[k] if r.state.active else r.kit.title+"   /   standby",3.)
	elif k==5:
		_attach(p,r,"game")
		travel.flash=1.25+randf()*2.
	elif parcel.is_empty():
		if not shore._pay(8):return
		r.state.active=true
		parcel={"kind":k,"to":(k+1)%9}
		var dest:String="Deliver to "+Storey.SHOPS[parcel.to]
		if r.i+1<r.d.n and _theme(r.d,r.i+1)==parcel.to:dest+="  ·  one floor up"
		shore.hud.show_hint(GOODS[k]+"   /   "+dest+"   +28 cr",5.)
	else:
		r.state.active=not r.state.active
		shore.hud.show_hint(GOODS[k]+"   /   Order for "+Storey.SHOPS[parcel.to],3.)

func _attach(p:PlayerTP,r:Dictionary,mode:String) -> void:
	travel={"mode":mode,"d":r.d,"from":r.i,"to":0 if r.i else 1,"time":0.,"repeat":0.,
		"start":r.d.inv*city.to_local(p.global_position),"distance":p.cam_dist,"side":p.shoulder,
		"yaw":deg_to_rad(p.yaw),"y":H*r.i,"node":r.node}
	shore.ch.busy=true
	shore.hud.prompt_txt=""
	p.passenger=self
	p.control=false
	p.mantle_t=-1.
	p.velocity=Vector3.ZERO
	p.actor.state="idle"
	p.actor.speed=0.
	if mode=="descend":travel.y=H*r.d.n
	travel.x=WINDOW if mode=="ledge" else RAIL
	if mode=="rail" or mode=="descend":
		travel.y=clampf(travel.start.y,0.,H*r.d.n)
	if mode=="lift":
		p.cam_dist=0.
		p.shoulder=0.
		board.show()
		_select_floor()

func _select_floor() -> void:
	shore.hud.hint_t=0.
	board.queue_redraw()

func _draw_floor() -> void:
	if travel.is_empty():return
	var scale_factor:=minf(board.size.x/1600.,board.size.y/900.)
	board.draw_set_transform((board.size-Vector2(1600,900)*scale_factor)*.5,0,Vector2.ONE*scale_factor)
	if travel.mode=="bench":
		workshops.draw(board,travel)
		return
	var d:Dictionary=travel.d
	var names:Array=Storey.APARTMENTS if d.home else Storey.SHOPS
	var selected:int=travel.to
	var colour:=GOLD if d.home else ICE
	if travel.mode=="ride":
		Ui.soft(board,Rect2(1024,123,448,99),Color("081521ef"),12.,12.,12.,12.)
		var progress:float=travel.get("progress",0.)
		var floor_no:=roundi(lerpf(travel.from,selected,progress))+1
		Ui.text(board,Vector2(1052,159),"%s     /     %02d   >   %02d"%[d.address,floor_no,selected+1],19,colour,Ui.mono)
		Ui.text(board,Vector2(1052,195),names[_theme(d,selected)],25,Ui.TXT,Ui.head)
		board.draw_rect(Rect2(1052,207,388,3),Color(colour,.27))
		board.draw_rect(Rect2(1052,207,388*progress,3),colour)
		return
	var count:=mini(6,d.n)
	var first:=clampi(selected-2,0,d.n-count)
	var left:=997.
	var top:=360.-count*22.
	Ui.soft(board,Rect2(left,top,474,202+count*51),Color("081521f5"),15.,15.,15.,15.)
	Ui.text(board,Vector2(left+28,top+39),"%s   /   LIFT    %02d OF %02d"%[d.address,travel.from+1,d.n],20,colour,Ui.mono)
	Ui.text(board,Vector2(left+28,top+84),"Select a floor",34,Ui.TXT,Ui.head)
	for j in count:
		var n:=first+count-1-j
		var y:=top+104.+j*51
		if n==selected:board.draw_rect(Rect2(left+18,y,438,48),Color(colour,.19))
		var c:=colour if n==selected else Ui.TXT
		Ui.text(board,Vector2(left+31,y+32),"%02d"%(n+1),22,c,Ui.mono)
		Ui.text(board,Vector2(left+91,y+32),names[_theme(d,n)],23,c,Ui.head)
		if n==travel.from:Ui.text(board,Vector2(left+376,y+31),"HERE",17,Ui.DATA,Ui.mono)
		elif n==d.link:Ui.text(board,Vector2(left+341,y+31),"SKYWALK",17,GOLD,Ui.mono)
	var footer:=top+count*51+145.
	Ui.text(board,Vector2(left+30,footer),"W / S   Select      F   Confirm",19,Ui.TXT,Ui.mono)
	Ui.text(board,Vector2(left+30,footer+32),"SPACE   Cancel",17,Ui.DATA,Ui.mono)

func _car() -> void:
	var car:=Node3D.new()
	city.add_child(car)
	travel.car=car
	var f:=Forge.new()
	f.paint(INK)
	for h in [0.,2.66]:f.box(Vector3(0,h,0),Vector3(2.91,.14,2.87))
	for x in [-1.39,1.39]:
		f.paint(Storey.TRIM)
		f.box(Vector3(x,1.34,0),Vector3(.11,2.66,2.87))
		f.paint(GOLD,.42,.33,.62)
		for z in [-1.2,1.2]:f.box(Vector3(x*.94,1.34,z),Vector3(.04,2.47,.052))
		f.paint(SILVER)
		f.rod(Vector3(x*.86,.98,-1.32),Vector3(x*.86,.98,1.32),.04)
	f.paint(ICE,.3,.18,1.1)
	f.box(Vector3(0,2.56,0),Vector3(1.6,.09,1.9))
	f.paint(SILVER)
	f.rod(Vector3(-1.3,.95,-1.31),Vector3(1.3,.95,-1.31),.043)
	# The moving lift is open-backed. Fix the indicator to a lintel
	# between the two grab rails rather than suspending it in the gap.
	f.paint(SILVER,.37,.54)
	f.box(Vector3(0,2.04,-1.392),Vector3(2.71,.335,.074))
	f.paint(INK,.24,.14)
	f.bevel(Vector3(0,2.04,-1.351),Vector3(1.63,.305,.045),Basis.IDENTITY,.012)
	Kit.mi(car,f.mesh(),Mats.sm("relay_prop"))
	travel.screen=Kit.label(car,"",Vector3(0,2.04,-1.326),43,GOLD,1.,Vector3.ZERO,Kit.Type.DATA,"led")
	travel.duration=1.45+absf(travel.to-travel.from)*H/11.
	travel.mode="ride"
	travel.time=0.

# Called by PlayerTP just before its camera sweep so car, feet and lens
# sample the same motion, including between consecutive physics ticks.
func advance(dt:float,p:PlayerTP) -> void:
	if travel.is_empty():return
	travel.time+=dt
	var t:float=travel.time
	var accept:=t>.18 and Input.is_action_just_pressed("interact")
	var cancel:=Input.is_action_just_pressed("jump")
	var axis:=Input.get_axis("b","f")
	var d:Dictionary=travel.d
	var frame:Transform3D=city.global_transform*d.frame
	match travel.mode:
		"bench":
			workshops.advance(self,p,dt,accept,cancel)
		"game":
			var reaction:float=t-travel.flash
			shore.hud.show_hint("F   NOW" if reaction>=0. else "Wait for the signal    /    Space   quit",1.2)
			if cancel or accept or reaction>1.5:
				if not cancel and accept and reaction>=0. and reaction<.4:
					shore._earn(12)
					_release(p,"%d ms   /   +12 cr"%roundi(reaction*1000.))
				else:_release(p,"Early input" if reaction<0. and not cancel else "Test ended")
		"lift":
			travel.repeat-=dt
			if cancel:
				_release(p,"Lift cancelled")
				return
			if axis==0.:travel.repeat=0.
			elif travel.repeat<=0.:
				travel.to=posmod(travel.to+int(axis),d.n)
				if travel.to==travel.from:travel.to=posmod(travel.to+int(axis),d.n)
				travel.repeat=.18
				_select_floor()
			if accept:
				_car()
				_ride(0.,p,frame)
		"ride":_ride(t,p,frame)
		"rail","descend","ledge":
			var high:float=d.n*H
			var attach:=smoothstep(0.,.48,t)
			var speed:=5.8 if Input.is_action_pressed("sprint") else 3.2
			var side:=Input.get_axis("l","r")
			var landing:=roundi(travel.y/H)
			if attach>=1.:
				if side!=0. and landing>0 and landing<d.n and absf(travel.y-landing*H)<.48:
					travel.y=move_toward(travel.y,landing*H,dt*3.6)
					travel.x=clampf(travel.x+side*dt*speed,RAIL,WINDOW)
				elif travel.x<=RAIL+.01:travel.y=clampf(travel.y+axis*dt*speed,0.,high)
			var y:float=travel.y
			var pos:=Vector3(travel.x,y,.74)
			if travel.mode=="descend" and attach<1.:
				pos.y=high+.12
			var feet:Vector3=travel.start.lerp(pos,attach)
			if travel.mode=="ledge" and attach<1.:feet.y+=.47*sin(attach*PI)
			p.global_position=frame*feet
			p.actor.state="climb"
			p.actor.speed=maxf(absf(axis),absf(side))*1.2
			p._facing=frame.basis.get_euler().y
			var level:=clampi(roundi(y/H),0,d.n-1)
			var at_glass:bool=travel.x>WINDOW-.12
			var hint:="W S   climb    A D   traverse    F   release    Space   jump"
			if at_glass:hint="A   to ladder      F   enter window      Space   jump"
			shore.hud.show_hint(hint+"    /    %02d"%[level+1],1.2)
			if t>.49 and accept and at_glass:
				var r:Dictionary=live.get(Vector2i(d.id,level),{})
				if r.is_empty():return
				if r.state.locked and not r.state.window:
					shore.hud.show_hint("Locked inside   /   request access at the hall door",2.)
					return
				memory[r.id]=r.state
				r.state.window=true
				travel.mode="enter"
				travel.time=0.
			elif t>.49 and (accept or cancel):
				_release(p,"")
				if cancel:p.velocity=frame.basis.z*3.9+p.up_direction*4.1
			elif attach>=1. and y>=high and axis>0.:
				travel.mode="roof"
				travel.time=0.
			elif attach>=1. and y<=0. and axis<0.:_release(p,"Street level")
		"enter":
			var a:=smoothstep(.68,1.32,t)
			p.global_position=frame*Vector3(WINDOW,travel.y+.055+.46*sin(a*PI),lerpf(.74,-1.21,a))
			if a>=1.:_release(p,"Window entry")
		"roof":
			var a:=smoothstep(0.,.55,t)
			p.global_position=frame*Vector3(RAIL,d.n*H+.09+.41*sin(a*PI),lerpf(.74,-1.23,a))
			if a>=1.:_release(p,"Roof   /   approach the ladder to descend")

func _ride(t:float,p:PlayerTP,frame:Transform3D) -> void:
	var start:int=travel.from
	var end:int=travel.to
	var duration:float=travel.duration
	var u:=smoothstep(2.,2.+duration,t)
	var y:=lerpf(start*H,end*H,u)
	var e:=t-2.-duration
	var boarding:=smoothstep(.53,1.51,t)
	var leave:=smoothstep(.52,1.58,e)
	var pos:Vector3=travel.start.lerp(Vector3(CAR,y+.08,-9.65),boarding)
	pos=pos.lerp(Vector3(CAR,end*H+.07,-6.85),leave)
	travel.car.global_transform=frame.translated_local(Vector3(CAR,y,-9.65))
	Kit.Type.update(travel.screen,"%02d   /   %02d"%[roundi(y/H)+1,end+1])
	p.global_position=frame*pos
	p.cam_dist=travel.distance*smoothstep(.72,1.98,e)
	p.shoulder=travel.side*smoothstep(.72,1.98,e)
	travel.progress=u
	board.queue_redraw()
	if t<.92:p.yaw=rad_to_deg(lerp_angle(travel.yaw,frame.basis.get_euler().y,smoothstep(0.,.9,t)))
	_stream(city.to_local(p.global_position))
	for i in [start,end]:
		var r:Dictionary=live.get(Vector2i(travel.d.id,i),{})
		if r.is_empty():continue
		var local:float=t if i==start else e
		r.gate=smoothstep(0.,.51,local)*(1.-smoothstep(1.53,2.,local))
		_pose(r)
	if e>=2.01:
		travel.car.queue_free()
		_release(p,"Floor %02d    /    %s"%[end+1,travel.d.address])

func _release(p:PlayerTP,message:String) -> void:
	board.hide()
	p.passenger=null
	p.control=true
	p.cam_dist=travel.distance
	p.shoulder=travel.side
	p.velocity=Vector3.ZERO
	p.actor.speed=0.
	p.actor.state="idle"
	p._reset_after_warp()
	shore.ch.busy=false
	shore.hud.hint_t=0.
	if message!="":shore.hud.show_hint(message,2.8)
	travel={}
