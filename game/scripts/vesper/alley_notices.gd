extends RefCounted
## A paste-up board, rain hood, drain stacks and two cast kerb posts.
## Frame origin is the loading wall. Billboard numbers travel with the rack.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Avenue=preload("res://scripts/vesper/avenue.gd")
const Cast=preload("res://scripts/vesper/street_cast.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const JADE=Color("295451")
const PIPE=Color("374f53")
const BLACK=Color("171916")
const STEEL=Color("8b8476")
const PAPER=1
const BOARD=4
const GLASS=5
const POST=6
const REFLECTOR=7
const STACK=8
const HOOD=9
const WATER=10
const CLIP=11
const FLANGE=13
const TUBE=Vector3(0,2.58,.528)
# Centre, width, loose corner, detached length and rotation.
const PRINTS=[
	[Vector3(0.,1.68,.365),2.8,Vector2(-1.,1.),.201,-.009],
	[Vector3(-1.78,1.24,.373),1.16,Vector2(1.,-1.),.18,.028],
	[Vector3(1.43,.88,.374),1.32,Vector2(-1.,1.),.236,-.022]
]
static var finish:ShaderMaterial
static var rack:ArrayMesh
static var fittings:ArrayMesh

static func install(b:Batch,frame:Transform3D,lead:int,light:Color) -> void:
	if not rack:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://shaders/vesper/alley_notices.gdshader")
		Avenue.bind_wear(finish)
		finish.set_shader_parameter("paper",preload("res://assets/vesper/adverts/paper.png"))
		finish.set_shader_parameter("pulp",preload("res://assets/surfaces/white_plaster_02_nor_gl_1k.jpg"))
		finish.set_shader_parameter("metal_r",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		finish.set_shader_parameter("metal_n",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		var f:=F.new()
		var near:=F.new()
		_frame(f,near)
		_lamp(f,near)
		for side:float in [-1.,1.]:
			_stack(f,near,side)
			_bollard(f,near,side)
		rack=_prints(f)
		fittings=Batch.near_mesh(near)
	var ink:=light.srgb_to_linear()
	for die:ArrayMesh in [rack,fittings]:
		var part:=Kit.mi(b.root,die,finish)
		part.transform=frame
		part.set_instance_shader_parameter("issue",Vector4(ink.r,ink.g,ink.b,lead))
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end=68. if die==rack else 24.
	if b.ground:
		for side:float in [-1.,1.]:
			b.ground.disc(frame*Vector3(side*3.6,.12,.78),.214)
			b.ground.disc(frame*Vector3(side*3.6,.12,.29),.136)

# The last few centimetres of each edge need most of the samples.
static func _grid(span:float,count:int) -> PackedFloat32Array:
	var line:=PackedFloat32Array([0.,.012,.027,.043,.061,.081,.104,.132,.163,.194,.229])
	for i in range(1,count):
		line.append(.229+(span-.458)*i/count)
	for i in 11:line.append(span-line[10-i])
	return line

# Bend a loose corner around a diagonal axis without stretching its print.
# The second pass closes the sheet with a thin return and a fibrous back.
static func _sheet(f:F,p:Vector3,width:float,slot:int,corner:Vector2,depth:float,angle:float):
	var span:=Vector2(width,width*.5)
	var xs:=_grid(span.x,22 if slot==0 else 11)
	var ys:=_grid(span.y,12 if slot==0 else 6)
	var cols:=xs.size()
	var rows:=ys.size()
	var points:=PackedVector3Array()
	var chart:=PackedVector2Array()
	var edge:=PackedInt32Array()
	var axis:=(corner*Vector2(.66,.75)).normalized()
	var turn:=Basis(Z,angle)
	for j in rows:
		for i in cols:
			var u:=Vector2(xs[i],ys[j])
			var d:=u-span*.5
			var q:=Vector3(d.x,d.y,.00052*sin(17.*d.x+9.*d.y))
			var proximity:=minf(minf(u.x,span.x-u.x),minf(u.y,span.y-u.y))
			var tear:=sin(47.*d.x+38.*d.y)+.61*sin(186.*d.x+297.*d.y)
			if i==0 or i==cols-1:q.x+=tear*.0035
			if j==0 or j==rows-1:q.y+=tear*.0037
			q.z+=(.003+.0014*tear)*(1.-smoothstep(0.,.06,proximity))
			var advance:=maxf(0.,depth-(span*.5*corner-d).dot(axis))
			var radius:=depth*(.284+.011*tear)
			var arc:=advance/radius
			q+=Vector3(axis.x,axis.y,0.)*(radius*sin(arc)-advance)
			q.z+=radius*(1.-cos(arc))
			points.append(p+turn*q)
			chart.append(Vector2(u.x/span.x,1.-u.y/span.y))
	var first:=f._pos.size()
	var count:=points.size()
	f.paint(Color.WHITE,.75,0.,0.,PAPER+slot)
	for layer in 2:
		for j in rows:
			for i in cols:
				var t:=j*cols+i
				var a:=points[t+int(i<cols-1)]-points[t-int(i>0)]
				var b:=points[t+cols*int(j<rows-1)]-points[t-cols*int(j>0)]
				var n:=a.cross(b).normalized()
				f._v(points[t]-n*.00121*layer,n*(1.-2.*layer),chart[t],Vector2(layer,span.x))
				if i==0 or j==0:continue
				var k:=first+count*layer+t
				if layer==0:
					f._idx.append_array([k-cols-1,k-1,k-cols,k-cols,k-1,k])
				else:
					f._idx.append_array([k-cols-1,k-cols,k-1,k-cols,k,k-1])
	for i in cols:edge.append(i)
	for j in range(1,rows):edge.append(j*cols+cols-1)
	for i in range(cols-2,-1,-1):edge.append((rows-1)*cols+i)
	for j in range(rows-2,0,-1):edge.append(j*cols)
	for i in edge.size():
		var u:=first+edge[i-1]
		var v:=first+edge[i]
		var n:=(f._pos[v]-f._pos[u]).cross(f._nor[u]+f._nor[v]).normalized()
		var k:=f._pos.size()
		for t:int in [u,v,u+count,v+count]:
			f._v(f._pos[t],n,f._uv[t],Vector2(1.,span.x))
		f._idx.append_array([k,k+1,k+2,k+1,k+3,k+2])

static func _prints(f:F) -> ArrayMesh:
	# The same surface and issue remain visible down the alley. Once the
	# rolled edges are small on screen, switch only the paper indices.
	var distant:=f._idx.duplicate()
	for i in PRINTS.size():
		var page:Array=PRINTS[i]
		var p:Vector3=page[0]
		var w:float=page[1]
		var turn:=Basis(Z,page[4])
		_sheet(f,p,w,i,page[2],page[3],page[4])
		var start:=f._pos.size()
		for c:Vector2 in F.CORNERS:
			var pos:=p+turn*Vector3(c.x*w*.5,c.y*w*.25,0.)
			f._v(pos,Z,Vector2(.5+c.x*.5,.5-c.y*.5),Vector2(0.,w))
		distant.append_array([start,start+2,start+1,start+1,start+2,start+3])
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{.021:distant},F.FORM)
	return result

static func _frame(f:F,near:F):
	f.paint(Color("9c9780"),.68,.09,0.,BOARD)
	f.panel(Vector3(0.,1.327,.361),Vector2(4.898,2.421))
	f.paint(JADE,.46,.39)
	for s:float in [-1.,1.]:
		var x:=s*2.453
		f.bevel(Vector3(x,1.33,.352),Vector3(.096,2.424,.084))
		f.bevel(Vector3(0.,1.33+1.168*s,.356),Vector3(4.823,.089,.078))
		for h:float in [.238,.889,1.61,2.337]:
			Cast.screw(near,Vector3(x,h,.394),Z,.021,STEEL)
		near.paint(JADE.lightened(.09),.41,.58)
		near.rod(Vector3(x-.041*s,.204,.39),Vector3(x-.041*s,2.485,.39),.009,-1.,10)
		near.rod(Vector3(-2.419,1.33+1.13*s,.39),Vector3(2.419,1.33+1.13*s,.39),.009,-1.,10)
	# Small bent staples. Leave the lifted corners free.
	for p:Vector3 in [Vector3(-1.336,1.04,.367),Vector3(1.36,2.311,.366),Vector3(1.349,1.337,.367),
			Vector3(-2.287,1.432,.374),Vector3(-1.27,1.49,.374),Vector3(.816,.607,.376),
			Vector3(2.04,1.268,.375),Vector3(1.918,.566,.376),Vector3(1.054,1.164,.376)]:
		var dir:=Vector3(.022,.003*sin(p.x*18.),0.)
		near.paint(Color("a37b53"),.38,.65,0.,CLIP)
		near.rod(p-dir,p+dir,.0024,-1.,8,false)
		for s:float in [-1.,1.]:
			near.rod(p+dir*s-Z*.013,p+dir*s+Z*.001,.0022,-1.,8,false)

static func _nut(f:F,p:Vector3,axis:Vector3,r:float):
	f.paint(BLACK,.61,.19)
	f.rod(p-axis*.002,p+axis*.006,r*1.36,-1.,14)
	f.paint(STEEL,.42,.67)
	f.rod(p+axis*.006,p+axis*(.006+r*.72),r,r*.95,6)

static func _lamp(f:F,near:F):
	f.paint(JADE,.45,.42,0.,HOOD)
	f.bevel(Vector3(0.,2.683,.411),Vector3(5.075,.035,.609),Basis(X,.125),.006)
	f.bevel(Vector3(0.,2.608,.717),Vector3(5.076,.086,.022),Basis(X,.14),.004)
	f.paint(STEEL,.43,.56)
	f.bevel(TUBE+Y*.082,Vector3(3.735,.062,.137))
	f.paint(Color.WHITE,.27,.05,0.,GLASS)
	f.rod(TUBE-X*1.795,TUBE+X*1.795,.071,-1.,28,false)
	for s:float in [-1.,1.]:
		var a:=TUBE+X*s*1.78
		f.paint(BLACK,.5,.31)
		f.rod(a,a+X*s*.019,.074,-1.,24)
		f.paint(Color("877d68"),.48,.4,0.,HOOD)
		f.rod(a+X*s*.016,a+X*s*.088,.082,.076,26)
		near.paint(STEEL,.41,.67)
		near.ring(a+X*s*.069,X,.074,.006,22,6)
		Cast.screw(near,a+X*s*.047+Z*.077,Z,.011)
		_nut(near,a+X*s*.087,X*s,.036)
		var bend:=Vector3(s*2.05,2.58,.422)
		near.paint(BLACK,.61,.17)
		near.rod(a+X*s*.113,bend+Z*.106,.017,-1.,10,false)
		var start:=PI if s>0. else PI*.5
		near.ring(bend,Y,.106,.017,10,10,start,start+PI*.5)
		var plug:=bend+X*s*.106
		near.rod(plug,plug-Z*.191,.017,-1.,10,false)
		near.paint(STEEL,.47,.51)
		near.bevel(plug-Z*.116+Y*.029,Vector3(.112,.204,.068))
		near.rod(plug-Z*.107,plug-Z*.041,.031,-1.,8)
		near.paint(JADE,.47,.56,0.,HOOD)
		near.bevel(Vector3(2.492*s,2.579,.36),Vector3(.037,.153,.48),Basis(X,.114),.006)
		near.rod(Vector3(2.464*s,2.356,.39),Vector3(2.464*s,2.602,.662),.02,-1.,12)
	for h:float in [-1.422,-.42,.53,1.507]:
		var a:=TUBE+X*h
		near.paint(STEEL,.36,.69)
		near.rod(a-X*.016,a+X*.016,.074,-1.,20,false)
		near.soft_box(a+Vector3(0.,.059,.063),Vector3(.039,.061,.023),.005)
		Cast.screw(near,a+Vector3(0.,.048,.074),Z,.008)
	near.paint(STEEL,.33,.71)
	near.rod(Vector3(-2.538,2.567,.713),Vector3(2.538,2.567,.713),.009,-1.,10)
	for j in 32:
		var p:=Vector3(-2.44+j*.157+.07*sin(10.92*j),2.562,.714)
		var r:float=.0019+.0041*pow(absf(sin(j*4.32)),2.)
		near.paint(Color("9ecaca"),.15,.0,.0,WATER)
		near.turned(p,[Vector2(.001,-2.4*r),Vector2(.86*r,-2.*r),Vector2(r,-1.4*r),Vector2(.61*r,-.45*r),Vector2(r,.03*r)],8)

static func _stack(f:F,near:F,side:float):
	var p:=Vector3(3.6*side,0.,.29)
	f.paint(PIPE,.43,.55,0.,STACK)
	f.rod(p+Y*.12,p+Y*5.83,.11,-1.,22,false)
	f.turned(p,[Vector2(.131,.119),Vector2(.13,.167),Vector2(.123,.187),Vector2(.112,.191)],22)
	for h:float in [.296,1.38,2.51,4.392,5.65]:
		var a:=p+Y*h
		f.paint(PIPE.lightened(.13),.39,.62,0.,FLANGE)
		f.rod(a-Y*.037,a+Y*.037,.127,-1.,22)
		f.bevel(a-Z*.199,Vector3(.12,.084,.202))
		near.paint(BLACK,.57,.18)
		for dx:float in [-1.,1.]:
			near.rod(a+Y*dx*.035,a+Y*dx*.044,.118,-1.,18,false)
			var lug:=a+X*.145*dx
			near.paint(STEEL,.42,.65)
			near.bevel(lug-Z*.021,Vector3(.08,.076,.031))
			near.bevel(lug+Z*.021,Vector3(.08,.076,.031))
			near.rod(lug-Z*.045,lug+Z*.039,.014,-1.,12)
			near.rod(lug+Z*.029,lug+Z*.036,.03,-1.,18)
			_nut(near,lug+Z*.036,Z,.02)
			near.paint(BLACK,.57,.18)
		near.paint(PIPE,.45,.57,0.,FLANGE)
		near.bevel(a-Z*.25,Vector3(.228,.174,.067))
		Cast.screw(near,a+Z*.126,Z,.021,STEEL)
		for dy:float in [-1.,1.]:
			near.ring(a+Y*dy*.033,Y,.126,.0038,22,5)

static func _bollard(f:F,near:F,side:float):
	var p:=Vector3(3.6*side,0.,.78)
	f.paint(Color("223d45"),.38,.52,0.,POST)
	f.turned(p,[Vector2(.216,.119),Vector2(.216,.157),Vector2(.213,.171),Vector2(.198,.177),
		Vector2(.164,.18),Vector2(.152,.205),Vector2(.149,.237),Vector2(.148,.958),
		Vector2(.149,.978),Vector2(.142,.982)],32)
	f.turned(p,[Vector2(.142,1.041),Vector2(.15,1.047),Vector2(.15,1.084),Vector2(.147,1.111),
		Vector2(.135,1.144),Vector2(.107,1.178),Vector2(.07,1.203),Vector2(.036,1.214),Vector2(.012,1.217)],32)
	f.rod(p+Y*1.213,p+Y*1.217,.014,-1.,16)
	f.paint(Color("d48a23"),.31,.16,0.,REFLECTOR)
	f.rod(p+Y*.979,p+Y*1.045,.143,-1.,32,false)
	near.paint(BLACK,.57,.16)
	for h:float in [.984,1.039]:
		near.ring(p+Y*h,Y,.145,.0045,32,5)
	near.paint(PIPE,.39,.58,0.,FLANGE)
	near.ring(p+Y*.229,Y,.147,.007,32,6)
	for j in 5:
		var a:=TAU*j/5.+side*.473
		_nut(near,p+Y*.177+Vector3(cos(a),0,sin(a))*.186,Y,.017)
