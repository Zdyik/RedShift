extends RefCounted
## Street elevations above the shop datum. A width is always taken from
## the original photograph's column grid, including on return walls.
const Batch := preload("batch.gd")
const Bay := preload("bay_relief.gd")
const Forge := preload("res://scripts/relay_forge.gd")
const Gallery := preload("gallery_iron.gd")
const Planter := preload("gallery_planter.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const IRON:=Color("343a39")
const STONE:=Color("7b7160")
const BRONZE:=Color("89714f")

static func install(b:Batch) -> void:
	if b.palette.has("street_orders"): return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("street_orders.gdshader")
	for key in ["town_rooms","ashlar","grime","brick"]:
		mat.set_shader_parameter(key,b.palette.facade.get_shader_parameter(key))
	for key in ["deposits","oxide_n","scraped","flaking","flaking_n","flaking_arm","scratches","stone_n"]:
		mat.set_shader_parameter(key,b.palette.surface.get_shader_parameter(key))
	b.palette.street_orders=mat
	b.palette.meshes.orders=_orders()
	b.palette.meshes.bow=_bow()
	b.palette.meshes.promenade=Gallery.new().assemble(false)
	b.palette.meshes.gallery_return=Gallery.new().assemble(true)
	Planter.install(b.palette)

# Like Bay._seal, these patterns carry only the part and storey in UV2.
# Avoid generating runtime reduction meshes for these small castings.
static func _seal(f:Forge,levels:Dictionary={}) -> ArrayMesh:
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=f._pos
	arr[Mesh.ARRAY_NORMAL]=f._nor
	arr[Mesh.ARRAY_TEX_UV]=f._uv
	arr[Mesh.ARRAY_TEX_UV2]=f._uv2
	arr[Mesh.ARRAY_INDEX]=f._idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],levels)
	return mesh

# Four samples around an exposed face. The last edge returns into the
# brickwork, so there are no caps hidden in the thickness of the wall.
static func _face(f:Forge,a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3) -> void:
	var k:=f._pos.size()
	var n:=(b-a).cross(c-a).normalized()
	var swap:=n.dot(normal)<0.
	if swap: n=-n
	for p:Vector3 in [a,b,c,d]:
		f._pos.append(p)
		f._nor.append(n)
		f._uv.append(Vector2(p.x,p.y))
		f._uv2.append(f.pivot)
	if swap: f._idx.append_array([k,k+1,k+2,k,k+2,k+3])
	else: f._idx.append_array([k,k+2,k+1,k,k+3,k+2])

# A whole vertical line in one instance. Ground-floor shops remain clear.
# The fine shutters, flower boxes and mouldings take over on approach.
static func _orders() -> ArrayMesh:
	var f:=Forge.new()
	for row in range(1,8):
		var origin:=Y*(4.*row)
		f.pivot=Vector2(0.,row)
		for s:float in BOTH:
			f.box(origin+Vector3(.268*s,2.,.091),Vector3(.047,2.47,.223))
		f.pivot=Vector2(1.,row)
		for i in 6:
			var u:=i/3.-1.
			var v:=(i+1)/3.-1.
			var a:=origin+Vector3(u*.249,3.372-.18*u*u,.254)
			var b:=origin+Vector3(v*.249,3.372-.18*v*v,.254)
			var c:=b+Vector3(v*.054,.313,.0)
			var d:=a+Vector3(u*.054,.313,.0)
			_face(f,a,b,c,d,Z)
			_face(f,a-Z*.271,b-Z*.271,b,a,-Y)
			_face(f,d,c,c-Z*.271,d-Z*.271,Y)
			if i==0: _face(f,a,d,d-Z*.271,a-Z*.271,-X)
			if i==5: _face(f,b,c,c-Z*.271,b-Z*.271,X)
		f.pivot=Vector2(2.,row)
		f.box(origin+Vector3(0.,.697,.191),Vector3(.642,.207,.417))
		f.pivot=Vector2(3.,row)
		f.box(origin+Vector3(0.,3.54,.257),Vector3(.067,.405,.108))
		f.pivot=Vector2(4.,row)
		f.box(origin+Vector3(0.,2.06,.049),Vector3(.018,2.59,.112))
		f.box(origin+Vector3(0.,2.22,.034),Vector3(.503,.071,.105))
	return _seal(f)

# Group all sides in one culling unit for the district. The three-metre
# walk updates in BayRelief need not touch this stationary buffer.
static func windows(b:Batch,pitches:Array) -> void:
	var houses:PackedFloat32Array=b.buffers.get("box/facade",PackedFloat32Array())
	var out:=PackedFloat32Array()
	var fine:=float(b.root.has_node(^"BayRelief"))
	for i in range(0,houses.size(),20):
		var tag:=roundi(houses[i+15]*256.)
		if tag>=128 or (tag&8)!=0: continue
		var w:=houses[i]
		var h:=houses[i+5]
		var d:=houses[i+10]
		var address:=houses[i+18]
		var edition:=Bay.edition_for(tag>>4,address)
		var storeys:=roundi(h*.25)-1
		var base:=Vector3(houses[i+3],houses[i+7]-.5*h,houses[i+11])
		var mask:=roundi(houses[i+19])
		for side in 4:
			if mask&(1<<side):continue
			var n:Vector3=[Z,X,-Z,-X][side]
			var span:=d if n.x else w
			var run:=w if n.x else d
			var columns:=maxi(2,roundi(span/pitches[tag%8]))
			var right:=Y.cross(n)*(span/columns)
			var centre:=base+n*run*.5
			for col in columns:
				var p:=centre+right*(col-(columns-1)*.5)
				out.append_array(PackedFloat32Array([right.x,0.,n.x,p.x,0.,1.,0.,p.y,right.z,0.,n.z,p.z,
					float(edition),storeys,address,fine]))
	if out.is_empty(): return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=b.palette.meshes.orders
	mm.instance_count=out.size()/16
	mm.buffer=out
	var draw:=MultiMeshInstance3D.new()
	draw.name="StreetOrders"
	draw.multimesh=mm
	draw.material_override=b.palette.street_orders
	draw.visibility_range_end=224.
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(draw)

# One cast-iron storey. The two canted panes and the central sash look
# into one room, so the furniture stays put when crossing a corner post.
static func _bow() -> ArrayMesh:
	var f:=Forge.new()
	var outline:=[Vector3(-1.32,0.,-.03),Vector3(-.857,0.,1.219),
		Vector3(.857,0.,1.219),Vector3(1.32,0.,-.03)]
	for i in 3:
		var a:Vector3=outline[i]
		var b:Vector3=outline[i+1]
		var c:=(a+b)*.5
		var axis:=a.direction_to(b)
		var forward:=axis.cross(Y)
		var length:=a.distance_to(b)
		var frame:=Basis(axis,Y,forward)
		f.pivot=Vector2(13.,0.)
		_face(f,a+Y*.66,b+Y*.66,b+Y*3.825,a+Y*3.825,forward)
		f.pivot=Vector2(12.,0.)
		f.box(c+Y*.346,Vector3(length,.659,.091),frame)
		f.box(c+Y*3.83,Vector3(length,.214,.171),frame)
		f.pivot=Vector2(10.,0.)
		for level:float in [.048,.674,3.92]:
			f.box(c+Y*level,Vector3(length+.123,.125,.284),frame)
		for level:float in [1.993,3.077]:
			f.box(c+Y*level+forward*.033,Vector3(length,.063,.079),frame)
		f.box(c+Y*2.192+forward*.036,Vector3(.054,3.115,.095),frame)
		f.pivot=Vector2(11.,0.)
		for level:float in [.159,.567,3.796]:
			f.box(c+Y*level+forward*.084,Vector3(length+.053,.038,.089),frame)
		f.pivot=Vector2(10.,0.)
		for s:float in BOTH:
			var corner:=c+axis*s*(length*.5-.148)
			f.box(corner+Y*.364+forward*.059,Vector3(.043,.416,.081),frame)
		f.box(c+Y*.369+forward*.074,Vector3(.239,.239,.104),frame*Basis(Z,PI*.25))
		# Each scalloped arch is supported by the turned corner posts.
		for j in 8:
			var u:=j*.25-1.
			var v:=(j+1)*.25-1.
			var p:=c+axis*u*length*.5+Y*(3.71-.551*u*u)+forward*.081
			var q:=c+axis*v*length*.5+Y*(3.71-.551*v*v)+forward*.081
			f.rod(p,q,.052,-1.,5,false)
			_face(f,p,q,q+Y*(.092+.551*v*v),p+Y*(.092+.551*u*u),forward)
	for p:Vector3 in outline:
		f.pivot=Vector2(10.,0.)
		f.rod(p,p+Y*3.938,.103,.083,8,false)
		for y:float in [.623,3.268,3.823]:
			f.rod(p+Y*(y-.112),p+Y*(y+.071),.146,.123,8,false)
			f.pivot=Vector2(11.,0.)
			f.rod(p+Y*(y+.063),p+Y*(y+.125),.129,.153,8,false)
			f.pivot=Vector2(10.,0.)
	for y:float in [.026,3.937]:
		var v:=Y*y
		_face(f,v+outline[0],v+outline[1],v+outline[2],v+outline[3],-Y if y<1. else Y)
	return _seal(f)

# Keep the same gallery centres used by BayRelief to reserve the doors.
static func _gallery(b:Batch,base:Vector3,axes:Basis,pitch:float,count:int,garden:bool) -> void:
	var cut:=hash(base)
	for i in count:
		var bay:=base+axes.x*pitch*(i-(count-1)*.5)
		var tag:=Color.WHITE
		if garden and i==cut%count:
			# Hang between the centre and end posts, clear of the door.
			var side:=1. if (cut>>8)%2 else -1.
			var hook:=bay+axes.x*(pitch*.25*side)+axes.z*Gallery.FRONT
			b.part("trailing_box",hook,Vector3(pitch/3.2,1.,1.),Color.WHITE,"gallery_plants",axes)
			# G records the presence of the box and R selects its side.
			tag=Color(float(side>0.),0.,1.)
		b.part("promenade",bay,Vector3(pitch/3.2,1.,1.),tag,"street_orders",axes)
	for s:float in BOTH:
		var outside:=base+axes.x*s*count*pitch*.5
		var basis:=Basis(axes.z,Y,-axes.x)
		var centre:=outside+axes.z*Gallery.FRONT*.5-axes.x*s*.032
		b.part("gallery_return",centre,Vector3(Gallery.FRONT/1.6,1.,1.),Color(Color.WHITE,.5),"street_orders",basis)

# The heavy section follows the plumb line below the collector. A dogleg
# carries it past the shop cornice, with a second shoe below the offset.
static func _leader(b:Batch,p:Vector3,axes:Basis,h:float,seed:int,lod:int) -> void:
	var tint:=Color("71503c") if seed%3 else Color("394742")
	var axis:=axes.z
	var at:=p+axis*.437
	var low:=at+Y*4.264
	var high:=at+Y*(h-.8)
	b.rod(low,high,.119,tint,"brass")
	b.part("cone",high+Y*.305,Vector3(.512,.71,.512),IRON,"iron",Basis(X,PI))
	b.part("shaft",high+Y*.639,Vector3(.583,.158,.583),BRONZE,"brass")
	b.rod(low,low-axis*.349-Y*.381,.142,tint,"brass")
	if lod>0: return
	for level in range(5,int(h),4):
		var collar:=at+Y*level
		b.part("shaft",collar,Vector3(.324,.196,.324),IRON,"iron")
		b.part("shaft",collar+Y*.089,Vector3(.358,.052,.358),BRONZE,"brass")
		b.part("box",collar-axis*.216,Vector3(.126,.099,.45),IRON,"iron",axes)
		b.part("box",collar-axis*.157,Vector3(.412,.132,.078),IRON,"iron",axes)
	b.part("shaft",low+Y*.116,Vector3(.344,.17,.344),BRONZE,"brass")
	b.part("shaft",high-Y*.077,Vector3(.356,.143,.356),IRON,"iron")

# Return elevations face the service lanes and the railway. Stay beneath
# the gutter and entirely above the shop line, including on the short lots.
static func service(b:Batch,p:Vector3,n:Vector3,w:float,h:float,pitch:float,seed:int,lod:int) -> void:
	var columns:=maxi(2,roundi(w/pitch))
	var frame:=Basis(Y.cross(n),Y,n)
	var side:=1. if seed%2 else -1.
	var pipe:=p+frame.x*side*(w*.5-w/columns)+n*.296
	var foot:=pipe+Y*4.22
	var top:=pipe+Y*(h-.31)
	b.rod(foot,top,.101,IRON,"iron")
	b.part("shaft",top,Vector3(.238,.286,.238),BRONZE,"brass")
	b.part("shaft",foot,Vector3(.253,.176,.253),IRON,"iron")
	for i in range(2,roundi(h/4.),2):
		var course:=p+Y*(i*4.+.126)
		b.part("box",course+n*.133,Vector3(w+.21,.184,.356),STONE,"stone",frame)
		b.part("shaft",pipe+Y*(i*4.+.178),Vector3(.291,.21,.291),BRONZE,"brass")
	if lod==0:
		for i in range(5,int(h),4):
			b.part("box",pipe+Y*i-n*.103,Vector3(.224,.102,.324),IRON,"iron",frame)
			b.part("shaft",pipe+Y*i,Vector3(.289,.148,.289),BRONZE,"brass")

static func frontage(b:Batch,p:Vector3,axes:Basis,count:int,pitch:float,h:float,
		seed:int,lod:int,oriel:bool,edition:int) -> void:
	var width:=pitch*count
	var floors:=roundi(h/4.)
	var x:=axes.x
	var f:=axes.z
	var left:=p-x*width*.5
	var centre:=floori(count*.5)
	var lintel:=p+Y*(h-.316)
	# Cornice, fascia and alternate floor strings tie the raised bays into
	# each wall. Their projection clears the brick and the near stone skin.
	var cap:=STONE if edition==1 else Color("63594d")
	b.part("box",lintel+f*.31,Vector3(width+.59,.186,.433),cap,"stone",axes)
	b.part("box",lintel+Y*.146+f*.358,Vector3(width+.77,.083,.401),IRON,"iron",axes)
	var skip:=2 if (seed>>13)%4 else 3
	for row in range(2,floors,skip):
		var line:=p+Y*(row*4.+.134)+f*.138
		b.part("box",line,Vector3(width+.113,.136,.437),cap,"stone",axes)
		if lod==0: b.part("box",line+Y*.099,Vector3(width+.115,.073,.484),IRON,"iron",axes)
	var column:=(2 if (seed>>7)%2 else count-3)
	var bow:=not oriel and count>=5 and floors>=4 and (seed>>15)%4!=0 and edition!=2
	if bow:
		var start:=left+x*pitch*(column+.5)+f*.076
		var stop:=mini(floors,3+(seed>>18)%3)
		# Walk through all four rooms before reusing any furnishing. The
		# address controls the first apartment and the direction upstairs.
		var step:=1 if seed%2 else 3
		for row in range(1,stop):
			var room:=((seed>>9)+step*row)%4
			var finish:=Color(Color.WHITE,(room+.5)*.25)
			b.part("bow",start+Y*(4.*row),Vector3(pitch/3.2,1.,1.),finish,"street_orders",axes)
		for s:float in BOTH:
			var bracket:=start+Y*4.+x*(s*pitch*.254)
			b.beam(bracket+f*.119-Y*.49,bracket+f*1.156+Y*.114,.17,.197,IRON,"iron")
	# Keep one open run at the opposite end, clear of both kinds of oriel.
	# A mill receives a maintenance gallery, a residence can have a pair.
	var end_left:=count-1
	var end_right:=count-1
	if oriel:
		end_left=centre-1
		end_right=count-centre-1
	elif bow:
		end_left=column
		end_right=count-column-1
	var mirrored:=end_left<end_right or (end_left==end_right and seed%2==0)
	var available:=end_right if mirrored else end_left
	var length:=mini(available-1,2+(seed>>7)%2)
	if length>=2 and floors>=3:
		var offset:=count-1-length*.5 if mirrored else 1.+length*.5
		var foot:=left+x*pitch*offset
		var row:=mini(floors-1,1+(seed>>12)%2)
		var pair:=row+1<floors and edition!=2 and (seed>>16)%4!=0
		# At most one tended landing per residence. The mills keep their
		# service walkways bare. Keep the same address in both detail rings.
		var planted:=edition!=2 and (seed>>17)%5<3
		var upstairs:=pair and (seed>>19)%3==0
		_gallery(b,foot+Y*row*4.,axes,pitch,length,planted and not upstairs)
		if pair:
			_gallery(b,foot+Y*(row+1)*4.,axes,pitch,length,planted and upstairs)
	var boundary:=count-1 if mirrored else 1
	_leader(b,left+x*pitch*boundary,axes,h,seed,lod)
	if count>5: _leader(b,left+x*pitch*(count-boundary),axes,h,seed+2,lod)
	if lod>0: return
	for col in count:
		if oriel and col in [centre-1,centre]: continue
		var at:=left+x*pitch*(col+.5)+Y*(h-.426)
		for s:float in BOTH:
			var tooth:=at+x*(s*pitch*.375)
			b.part("box",tooth+f*.297,Vector3(.232,.209,.354),cap,"stone",axes)
			b.beam(tooth+f*.426,tooth+f*.196-Y*.347,.132,.161,IRON,"iron")
