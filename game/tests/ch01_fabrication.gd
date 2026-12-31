extends SceneTree
## godot --headless --path game --script res://tests/ch01_fabrication.gd
## No scene, save, viewport readback or physics steps required.
const Forge = preload("res://scripts/relay_forge.gd")
const Cabin = preload("res://scripts/kestrel_interior.gd")
const Cabinetry = preload("res://scripts/relay_cabinetry.gd")
const Furniture = preload("res://scripts/relay_furniture.gd")
const Field = preload("res://scripts/cargo_field_models.gd")
const EPS := .000002
var errors := 0

func check(ok:bool, detail:String):
	if ok:return
	errors+=1
	if errors<=12:push_error(detail)

# Check in the stock's own coordinates, including when the object is
# tilted in a separately rotated batch. Vertex UVs split at the six faces
# but the welded surface should be closed and smooth at all shared points.
func rolled(label:String,size:Vector3,radius:float,expected:float,turn:=Basis.IDENTITY,at:=Transform3D.IDENTITY):
	var f:=Forge.new()
	f.at=at
	var centre:=Vector3(.162,.221,-.137)
	f.soft_box(centre,size,radius,turn)
	check(f._pos.size()==96 and f._idx.size()==324,label+" topology budget")
	var inv:=(at*Transform3D(turn,centre)).affine_inverse()
	var half_size:=size*.5
	var core:=half_size-Vector3.ONE*expected
	var bounds:=AABB(Vector3.ZERO,Vector3.ZERO)
	var welded:={}
	var ids:=PackedInt32Array()
	for j in f._pos.size():
		var p:=inv*f._pos[j]
		var n:=inv.basis*f._nor[j]
		bounds=bounds.expand(p)
		var radial:=p-p.clamp(-core,core)
		check(p.is_finite() and n.is_normalized(),label+" vertex or normal")
		check((radial-expected*n).length()<EPS,label+" radius or outward normal")
		var uv:=f._uv[j].abs()
		var extent:=f._uv2[j]
		check(uv.x<=extent.x+EPS and uv.y<=extent.y+EPS and extent.x>0. and extent.y>0.,label+" metric UV range")
		var key:=Vector3i((p*1e6).round())
		if not welded.has(key):welded[key]=j
		var first:int=welded[key]
		check(f._nor[first].is_equal_approx(f._nor[j]),label+" discontinuous normal at UV seam")
		ids.append(first)
	check(bounds.position.distance_to(-half_size)<EPS and bounds.end.distance_to(half_size)<EPS,label+" outer dimensions")
	check(welded.size()==56,label+" welded vertices")
	var edges:={}
	for j in range(0,f._idx.size(),3):
		var a:=f._idx[j]
		var b:=f._idx[j+1]
		var c:=f._idx[j+2]
		# Godot's front faces use clockwise winding.
		var cross:=(f._pos[c]-f._pos[a]).cross(f._pos[b]-f._pos[a])
		check(cross.dot(f._nor[a]+f._nor[b]+f._nor[c])>0.,label+" reversed or degenerate triangle")
		for k in 3:
			var u:=ids[f._idx[j+k]]
			var v:=ids[f._idx[j+(k+1)%3]]
			var edge:=Vector2i(mini(u,v),maxi(u,v))
			edges[edge]=edges.get(edge,0)+1
	check(edges.size()==162 and edges.values().all(func(count):return count==2),label+" open edge or non-manifold seam")

func payload():
	var f:=Forge.new()
	f.box(Vector3.ZERO,Vector3.ONE)
	# RGB holds paint. Alpha identifies a relief face, with zero reserved
	# for curved surfaces that cannot carry a rectangular panel.
	var first_face:=f._col.duplicate()
	check(first_face[0].a>Forge.ROUND and first_face[0]==Color(Color.WHITE,first_face[0].a),"box relief tag or colour")
	var start:=f._pos.size()
	var offset:=f._idx.size()
	var colour:=Color("bc5f23")
	var anchor:=Vector2(.142,-.338)
	f.paint(colour,.41,.26,.8,Forge.SPIN_X)
	f.pivot=anchor
	var paint:=f._p.duplicate()
	f.soft_box(Vector3.RIGHT,Vector3(.062,.199,.032),.009)
	check(f._c==colour and f._p==paint and f.pivot==anchor,"builder state changed")
	check(f._col.slice(0,start)==first_face and f._uv2[0]==Vector2(.5,.5),"earlier geometry overwritten")
	for i in range(start,f._pos.size()):
		check(f._col[i]==Color(colour,0.) and f._pay.slice(4*i,4*i+4)==paint,"paint, curvature or motion kind lost")
		check(f._uv2[i]==anchor,"pivot lost")
	for i in range(offset,f._idx.size()):
		check(f._idx[i]>=start and f._idx[i]<f._pos.size(),"batch index offset")
	var accent:=Color(colour,.375)
	f.paint(accent)
	f.box(Vector3.LEFT,Vector3.ONE)
	check(f._col[-1]==accent,"explicit material alpha overwritten by relief tag")

func profile(label:String,f:Forge):
	var count:=f._pos.size()
	check(count>0 and count==f._nor.size() and f._pay.size()==count*4,label+" incomplete channels")
	for j in count:
		check(f._pos[j].is_finite() and f._nor[j].is_normalized(),label+" position or normal")
		check(f._uv[j].is_finite() and f._uv2[j].is_finite(),label+" UV")
	for j in range(0,f._idx.size(),3):
		var a:=f._idx[j]
		var b:=f._idx[j+1]
		var c:=f._idx[j+2]
		var cross:=(f._pos[c]-f._pos[a]).cross(f._pos[b]-f._pos[a])
		if cross.dot(f._nor[a]+f._nor[b]+f._nor[c])<=0.:
			check(false,label+" reversed or degenerate triangle "+str([a,b,c]))

func wear():
	for edition in 5:
		var book:=Forge.new()
		var full:=edition<2
		Field.binding(book,edition,Color.WHITE,.128 if full else .123,.287 if full else .18,
			.069 if full else .022+(edition-2)*.01)
		profile("binding",book)
	for span in [.455,.525,.595]:
		for side in [-1.,1.]:
			var f:=Forge.new()
			Cabinetry.door(f,Vector3.ZERO,span,side,Color.WHITE,fposmod(span*side,1.))
			profile("cabinet",f)
			for v in f._pos:
				# Knuckles have 2.5 mm either side of the centre of the reveal.
				check(absf(v.x)<span*.5+.0025 and absf(v.y)<=.364+EPS,"door overlaps neighbour")
	var grip:=Forge.new()
	Furniture.pull(grip,Vector3.ZERO,.149,Color.WHITE,Basis(Vector3.BACK,PI*.5))
	profile("wrapped pull",grip)
	var rim:=Forge.new()
	rim.paint(Color.WHITE,.47,.012,0.,27)
	var prior:=rim._p.duplicate()
	Cabinetry.stone_lip(rim,Vector3.ZERO,.6,.46,128)
	profile("stone",rim)
	check(rim._p==prior,"damage leaked to next object")
	var exposed:=0
	for j in 7:
		var k:=j*129
		check(rim._pos[k].distance_to(rim._pos[k+128])<EPS and rim._nor[k].distance_to(rim._nor[k+128])<EPS,"rim seam")
		for i in range(k,k+128):
			if rim._pay[i*4+1]>0:exposed+=1
			if j==0 or j==6:
				check(absf(Vector2(rim._pos[i].x,rim._pos[i].z).length()-.583)<EPS,"rim moved off contact ring")
	check(exposed>0 and exposed<128,"damage mask empty or no longer local")

func board_profile(size:Vector3,pivot:Vector2,finish:float):
	var f:=Forge.new()
	f.at=Transform3D(Basis(Vector3.UP,.291),Vector3(1.7,.31,-.75))
	var turn:=Basis(Vector3.BACK,1.17)
	var mid:=Vector3(.61,.93,-.44)
	f.paint(Color("805840"),.57,0.,0.,Forge.TIMBER)
	f.pivot=pivot
	f.board(mid,size,turn,finish)
	profile("Board",f)
	var ids:={}
	var edges:={}
	var half_size:=size*.5
	var envelope:=Vector3.ZERO
	for i in f._pos.size():
		var v:=turn.transposed()*(f.at.affine_inverse()*f._pos[i]-mid)
		envelope=envelope.max(v.abs())
		if not ids.has(f._pos[i]):ids[f._pos[i]]=ids.size()
		if pivot!=Vector2.INF:check(f._uv2[i]==pivot,"Sill lost part ID")
		check(f._pay[4*i+3]==255,"Board lost paint")
		check(f._nor[i].is_normalized(),"Board normal")
	check((envelope-half_size).abs().length()<EPS,"Board altered supporting plane")
	for i in range(0,f._idx.size(),3):
		for j in 3:
			var a:int=ids[f._pos[f._idx[i+j]]]
			var b:int=ids[f._pos[f._idx[i+(j+1)%3]]]
			var key:=Vector2i(mini(a,b),maxi(a,b))
			edges[key]=edges.get(key,0)+1
	check(edges.values().all(func(n):return n==2),"Board open edge")
	check(f._idx.size()<=192*3,"Board cost")

func _initialize():
	var sections:=preload("res://scripts/relay_sections.gd")
	for shape in [sections.COPING,sections.NOSING,sections.FOLDED]:
		var stock:=Forge.new()
		sections.length_of_stock(stock,Vector3(.3,.2,.4),Vector3(1.3,.14,.19),shape,Basis(Vector3.UP,.8),.009)
		profile("shaped stock",stock)
	var pressing:=Forge.new()
	sections.surround(pressing,Vector3.ZERO,1.91,.98,.109,[Vector2.ZERO,Vector2(.004,.01),Vector2(.011,.014),Vector2(.026,.014),Vector2(.033,.006),Vector2(.034,.0)])
	profile("pressed surround",pressing)
	for side:float in [-1.,1.]:
		var arm:=Forge.new()
		preload("res://scripts/relay_platform_kit.gd")._bend(arm,Vector3.ZERO,side)
		profile("continuous armrest",arm)
	board_profile(Vector3(1.14,.076,.428),Vector2(4.,0.),.008)
	board_profile(Vector3(3.644,.085,.18),Vector2.INF,.01)
	board_profile(Vector3(.721,.193,.034),Vector2.INF,.0045)
	var bench:=preload("res://scripts/relay_bench.gd")
	for j in 8:
		var slat:=Forge.new()
		var joint:=.612 if j in [0,6] else (-.612 if j==3 else 0.)
		bench._plank(slat,Vector3.ZERO,Basis.IDENTITY,j,joint)
		profile("Slat "+str(j),slat)
		if joint!=0.:
			for v in slat._pos:
				check(absf(v.x-joint)>.0059,"Slat crossed expansion joint")
	for shader_name in ["relay_clad","relay_prop","relay_fittings","relay_fleet","relay_bench","ship","cargo_finish","vesper/corner_trim"]:
		var shader:=load("res://shaders/"+shader_name+".gdshader") as Shader
		check(shader!=null and not shader.get_shader_uniform_list().is_empty(),"Edge shader "+shader_name)
	var grip:=Vector3(.062,.199,.032)
	rolled("grip",grip,.009,.009)
	rolled("rotated",grip,.009,.009,Basis(Vector3.RIGHT,-.126),Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(1.,5.,8.)))
	rolled("thin stock",Vector3(.30,.006,.08),1.,.00288)
	var plain:=Forge.new()
	plain.box(Vector3.ZERO,grip)
	for r in [-1.,0.,.0002]:
		var f:=Forge.new()
		f.soft_box(Vector3.ZERO,grip,r)
		check(f._pos==plain._pos and f._nor==plain._nor and f._idx==plain._idx,"sub-threshold radius fallback")
	payload()
	wear()
	var latch:=Cabin.new()._release()
	var envelope:=latch.get_aabb()
	check(latch.get_surface_count()==1,"release should be a single instanced surface")
	check(envelope.size.x<=.185 and envelope.size.y<=.39 and envelope.position.z>=-.003 and envelope.end.z<.08,"release no longer fits the pressure liner")
	print("FABRICATION ", "FAIL" if errors else "PASS", " errors ",errors)
	quit(1 if errors else 0)
