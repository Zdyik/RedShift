extends RefCounted
## Heights are local metres, including the small scaled courts. Only the
## liquid reads the opaque frame. Crowns, lotus, steps and the bed write depth.
const Forge=preload("res://scripts/relay_forge.gd")
const Lily=preload("pond_lotus.gd")
const UP:=Vector3.UP
const POND:=Vector2(5.68,9.68)
const CANAL:=Vector2(75.64,7.64)
const BOTTOM:=.084
var water:=ShaderMaterial.new()
var stone:=ShaderMaterial.new()

func _init():
	water.shader=preload("basin.gdshader")
	preload("res://scripts/ripple_spectrum.gd").bind(water)
	stone.shader=preload("basin_stone.gdshader")
	stone.set_shader_parameter("slate",preload("materials/mossy_rock_diff_1k.jpg"))
	stone.set_shader_parameter("cut",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	stone.set_shader_parameter("silt",preload("materials/scans/mud_forest_diff_2k.jpg"))
	stone.set_shader_parameter("grit",preload("materials/scans/mud_forest_nor_gl_2k.jpg"))

func bind(ground,light,indirect:bool):
	if indirect:
		water.shader=preload("indirect/basin.gdshader")
		preload("res://scripts/ripple_spectrum.gd").bind(water)
		light.bind_water_sky(water)
	ground.bind_bank(water)

static func build(f:Forge,canal:bool,lod:int):
	var inner:=CANAL if canal else POND
	var outer:=Vector2(76.,8.) if canal else Vector2(6.,10.)
	var top:=.46 if canal else .4
	var rng:=RandomNumberGenerator.new()
	rng.seed=5795 if canal else 2659
	f.paint(Color(.27,.29,.21),.88,0.,0.,1)
	f.box(UP*(BOTTOM*.5),Vector3(outer.x*2.,BOTTOM,outer.y*2.))
	for axis in 2:
		var b:=Basis(UP,axis*PI*.5)
		var reach:=outer.x if not axis else inner.y
		var half:float=outer.y if not axis else outer.x
		var width:float=half-(inner.y if not axis else inner.x)
		for side:float in [-1.,1.]:
			var t:=b*Basis(UP,PI if side<0 else 0.)
			var centre:=t.z*(half-width*.5)
			f.paint(Color(.32,.36,.3),.79,0.,0.,2)
			f.box(centre+UP*(top-.067)*.5,Vector3(2.*reach,top-.067,width-.015),t)
			var count:=ceili(reach*1.75) if lod==0 else (ceili(reach*.67) if lod==1 else 1)
			var x:=-reach
			for i in count:
				var end:=-reach+2.*reach*(i+1)/count
				if i<count-1:end+=rng.randf_range(-.19,.19)
				var c:=centre+t.x*(x+end)*.5+UP*(top-.082+rng.randf_range(-.004,.004))
				var sz:=Vector3(end-x-.006,.164,width+rng.randf_range(-.009,.004))
				f.paint(Color(.58,.6,.52)*rng.randf_range(.76,1.04),.74,0.,0.,3)
				if lod==0:f.bevel(c,sz,t,.014)
				else:f.box(c,sz,t)
				x=end
	if lod>0:return
	# Pockets of gravel at the wall foot leave open silt in the middle.
	f.paint(Color(.48,.45,.37),.79,0.,0.,4)
	for i in (108 if canal else 34):
		var a:=rng.randf_range(-1.,1.)
		var b:=rng.randf_range(-1.,1.)
		if canal or i%2==0:b=signf(b)*rng.randf_range(.76,.957)
		else:a=signf(a)*rng.randf_range(.77,.932)
		var at:=Vector3((inner.x-.32)*a,BOTTOM,(inner.y-.32)*b)
		for j in rng.randi_range(3,8):
			var r:=rng.randf_range(.036,.15)
			var p:=at+Vector3(rng.randf_range(-.3,.3),.004,rng.randf_range(-.32,.32))
			f.ball(p,Vector3(r,r*rng.randf_range(.28,.64),r*.73),7,4,Basis(UP,rng.randf()*TAU))

static func well(f:Forge,lod:int):
	var n:=48 if lod==0 else 20
	f.paint(Color("888675"),.78,0.,0.,5)
	f.turned(Vector3.ZERO,[Vector2(.983,-.025),Vector2(.98,.076),Vector2(.941,.102),
		Vector2(.93,.83),Vector2(.977,.863),Vector2(.977,.928)],n)
	f.paint(Color("555441"),.89,0.,0.,5)
	f.rod(UP*.063,UP*.081,.8,.8,n)
	f.turned(Vector3.ZERO,[Vector2(.736,.06),Vector2(.736,.92)],n,Basis.IDENTITY,true)
	f.paint(Color("a39882"),.75,0.,0.,5)
	f.turned(Vector3.ZERO,[Vector2(.734,.891),Vector2(1.013,.905),Vector2(1.04,.933),
		Vector2(1.04,1.026),Vector2(1.018,1.05),Vector2(.761,1.05),
		Vector2(.731,1.026),Vector2(.73,.916),Vector2(.734,.907)],n)

func finish(mesh:ArrayMesh,kind:String,lod:int):
	var canal:=kind=="s_canal"
	var well_mouth:=kind=="s_well"
	if well_mouth:
		var lining:=Forge.new()
		well(lining,lod)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,lining._arrays(),[],{},Forge.FORM)
		mesh.surface_set_material(mesh.get_surface_count()-1,stone)
	else:
		mesh.surface_set_material(0,stone)
		Lily.append(mesh,canal,lod)
	var inner:=Vector2(.738,.738) if well_mouth else (CANAL if canal else POND)
	var waterline:=.68 if well_mouth else (.303 if canal else .311)
	var grid:float=[.225,.65,2.8][lod]
	var nx:=8 if well_mouth else ceili(inner.x*2./grid)
	var nz:=8 if well_mouth else ceili(inner.y*2./grid)
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var box:=PackedVector2Array()
	var idx:=PackedInt32Array()
	for j in nz+1:
		for i in nx+1:
			var uv:=Vector2(i/float(nx),j/float(nz))*2.-Vector2.ONE
			var p:=uv*(inner+Vector2.ONE*.008)
			if well_mouth:p=p.normalized()*maxf(absf(uv.x),absf(uv.y))*.759
			points.append(Vector3(p.x,waterline,p.y))
			normals.append(UP)
			box.append(inner)
			if i==nx or j==nz:continue
			var k:=j*(nx+1)+i
			idx.append_array(PackedInt32Array([k,k+1,k+nx+1,k+1,k+nx+2,k+nx+1]))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=box
	a[Mesh.ARRAY_INDEX]=idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(mesh.get_surface_count()-1,water)
