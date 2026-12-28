extends RefCounted
## Fixtures are visual children of the relay. No collision meshes, guidance
## paths or particles are added. All dimensions use the station's metre scale.
const F=preload("res://scripts/relay_forge.gd")
const AX=Vector3.RIGHT
const UP=Vector3.UP
const OUT=Vector3.BACK
const GASKET=Color("222930")
const IRON=Color("56616c")
const STRAP=Color("acb1ab")
const COPPER=Color("a57044")
const WARNING=Color("e49a42")

static func _cassette(cooling:bool) -> Mesh:
	var f:=F.new()
	# Backing gasket sits partly inside the rolled shoulder.
	f.paint(GASKET,.79,.14)
	f.box(Vector3.ZERO,Vector3(6.52,9.8,.95))
	f.paint(IRON,.54,.64)
	f.bevel(OUT*.6,Vector3(6.18,9.42,.83),Basis.IDENTITY,.24)
	f.paint(STRAP,.41,.56)
	f.bevel(UP*1.13+OUT*1.04,Vector3(5.67,6.38,.46),Basis.IDENTITY,.14)
	if cooling:
		f.paint(GASKET,.68,.23)
		f.box(UP*1.14+OUT*1.29,Vector3(4.68,5.98,.17))
		for i in 8:
			f.paint(IRON.lightened(.14 if i%3==0 else .04),.37,.69)
			f.box(UP*(-1.32+i*.69)+OUT*1.53,Vector3(4.59,.18,.71),Basis(AX,.47))
	else:
		f.paint(Color("a8a8a0"),.49,.34)
		f.bevel(UP*1.19+OUT*1.37,Vector3(4.65,5.6,.98),Basis.IDENTITY,.32)
		f.paint(IRON,.47,.66)
		f.box(UP*.54+OUT*1.88,Vector3(4.6,.18,.13))
		for x in [-1.73,1.73]:
			f.paint(COPPER,.39,.64)
			f.box(Vector3(x,2.8,1.92),Vector3(.51,1.5,.26))
	for s in [-1.,1.]:
		for y in [-3.89,3.81]:
			var p:=Vector3(2.69*s,y,1.03)
			f.paint(GASKET,.66,.55)
			f.rod(p,p+OUT*.32,.25,-1.,8)
			f.paint(STRAP,.32,.81)
			f.rod(p+OUT*.32,p+OUT*.43,.17,-1.,6)
		var link:=Vector3(.68*s,-2.08,1.38)
		f.paint(COPPER if s<0. else STRAP,.36,.66)
		f.pipe([link-OUT*.6,link,link-UP*1.6,link-UP*2.47+AX*s*.8,link-UP*2.8+AX*s*.8-OUT*1.73],.22)
	f.paint(GASKET,.51,.56)
	f.box(Vector3(0,-3.29,1.37),Vector3(3.15,.52,.63))
	f.paint(Color("ffce85") if cooling else Color("b8e7ff"),.36,.21,1.32)
	f.box(Vector3(0,-3.29,1.71),Vector3(1.42,.25,.11))
	return f.mesh()

# Match each shoe to two adjacent faces of the actual tessellated loft.
# In particular, equal angle steps are *not* equal distances at the corners.
static func _seat(vertices:PackedVector3Array,cols:int,k:int) -> Transform3D:
	var back:=vertices[k-1]
	var front:=vertices[k+1]
	var x:=(back-front).normalized()
	var n:=x.cross(vertices[k+cols]-vertices[k-cols]).normalized()
	return Transform3D(Basis(x,n.cross(x),n),vertices[k])

# Lookup of the nearest gasket under each group of pixels. The stored
# coordinates are continuous UV centres and signed metres per UV unit,
# not pre-lit colours. Only the close-up funnel needs this 256 KiB map.
static func _footprint(lut:Image,xyz:PackedVector3Array,uv:PackedVector2Array,k:int,cols:int,strap:bool):
	var width:=uv[uv.size()-1].y
	var centre:=Vector2(uv[k].x,uv[k].y/width)
	var dx:=xyz[k+1].distance_to(xyz[k-1])/(uv[k+1].x-uv[k-1].x)
	var dy:=xyz[k+cols].distance_to(xyz[k-cols])*width/(uv[k+cols].y-uv[k-cols].y)
	var unit:=Vector2(lut.get_width(),lut.get_height())
	var extent:=Vector2((4.6 if strap else 6.8)/dx,8.5/dy)
	var a:=Vector2i(((centre-extent)*unit).floor())
	var b:=Vector2i(((centre+extent)*unit).ceil())
	lut.fill_rect(Rect2i(a,b-a).intersection(Rect2i(Vector2i.ZERO,lut.get_size())),
			Color(centre.x,centre.y,-dx if strap else dx,dy))

static func fit(root:Node3D,funnel:MeshInstance3D,cols:int) -> void:
	var material:=Mats.sm("relay_fittings",{
		"tool_stock":preload("res://assets/exterior/alloy.png"),
		"gasket":preload("res://assets/exterior/heat.png")})
	var arrays:=funnel.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var contact:=Image.create(256,64,false,Image.FORMAT_RGBAF)
	contact.fill(Color(0.,0.,0.,0.))
	var clamps:=F.new()
	var seats:=[[],[]]
	for row in [4,5,6,7,8,10]:
		for j in cols-1:
			var k:int=row*cols+j
			var a:=vertices[k]
			var b:=vertices[k+1]
			# The radial light comb lies between courses 6 and 7.
			if row==6 or row==7:
				var tube:=.48 if row==6 else .63
				var along:=(b-a).normalized()
				clamps.paint(COPPER if row==6 else IRON,.41,.78)
				clamps.rod(a-along*.11,b+along*.11,tube,-1.,8,false)
				if j%2==0:
					clamps.paint(STRAP,.35,.79)
					clamps.rod(a-along*.4,a+along*.4,tube*1.26,-1.,8)
				continue
			if j==0 or j%40==0:continue
			var step_size:=5 if row==4 else 4
			if (j+row)%step_size!=0:continue
			var seat:=_seat(vertices,cols,k)
			# Keep the backing gasket sunk in the curved surface and out of the lane.
			var strap:bool=(j*13+row*19)%17<7
			_footprint(contact,vertices,uvs,k,cols,strap)
			if strap:
				clamps.at=seat
				clamps.paint(GASKET,.64,.29)
				clamps.box(OUT*.16,Vector3(2.43,9.65,.75))
				clamps.paint(WARNING if j%3==1 else STRAP,.45,.61)
				clamps.bevel(OUT*.6,Vector3(1.96,8.31,.89),Basis.IDENTITY,.21)
				clamps.paint(IRON,.47,.67)
				for end in [-3.2,3.2]:
					clamps.box(Vector3(0,end,1.06),Vector3(2.16,1.04,.34))
			else:
				seats[(j+row*7)%3%2].append(seat)
		clamps.at=Transform3D.IDENTITY
	var finish:=funnel.material_override as ShaderMaterial
	finish.set_shader_parameter("supports",ImageTexture.create_from_image(contact))
	clamps.place(funnel,"FlangeClamps",material,2410.)
	for i in 2:
		F.many(funnel,"BayCassettes%d"%i,_cassette(i==1),material,seats[i],[],2370.)
	_outstations(root,material)

# A different silhouette at viewing distances where a single hatch is
# subpixel. Fit the equipment within the existing station approach envelope.
static func _outstations(root:Node3D,mat:Material):
	var f:=F.new()
	f.paint(GASKET,.73,.17)
	f.box(Vector3.ZERO,Vector3(43.,80.,8.))
	f.paint(IRON,.55,.59)
	f.bevel(OUT*4.,Vector3(39.,77.,8.),Basis.IDENTITY,2.6)
	f.paint(STRAP,.54,.37)
	f.bevel(Vector3(-3.,-11.,9.),Vector3(26.,44.,7.7),Basis.IDENTITY,2.)
	f.paint(GASKET,.71,.25)
	f.box(Vector3(-3.,-13.,13.),Vector3(21.,34.,1.4))
	for i in 7:
		f.paint(IRON,.45,.68)
		f.box(Vector3(-3.,-27.+4.6*i,14.),Vector3(21.,1.37,2.53),Basis(AX,.44))
	for x in [-16.,13.,16.]:
		f.paint(COPPER if x>14. else STRAP,.42,.62)
		f.rod(Vector3(x,-38.,8.),Vector3(x,36.,8.),1.4,-1.,7)
	f.paint(STRAP,.38,.58)
	f.bevel(Vector3(-3.,23.,8.7),Vector3(24.,21.,8.4),Basis.IDENTITY,1.34)
	f.paint(WARNING,.52,.3)
	f.box(Vector3(-3.,19.,13.1),Vector3(24.,2.7,.73))
	f.paint(Color("fee4bb"),.3,.16,2.)
	f.box(Vector3(-3.,27.,13.1),Vector3(13.,1.,.8))
	var spots:=[]
	for i in range(1,48):
		for s in [-1,1]:
			var angle:=deg_to_rad(i*7.5+s*(1.37+.25*(i%3)))
			var y: float = 282.+(i*27+s*9)%54
			var frame:=Transform3D(Station.ring_basis(angle),Station.ring_at(angle,4000.-y,880.))
			if (i+s)%3==0:frame.basis=frame.basis.rotated(OUT,PI)
			spots.append(frame)
	F.many(root,"UtilityStacks",f.mesh(),mat,spots,[],6400.,false,0.,3400.)
