extends RefCounted
## Ironwork shared by the street sectors. The small cast patterns are built
## once per city palette, never as a separate node per window or flue.
const Batch := preload("batch.gd")
const Forge := preload("res://scripts/relay_forge.gd")
const Instruments := preload("instruments.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const IRON := Color("394043")
const LEAD := Color("646968")
const OXIDE := Color("76513d")
const BRASS := Color("a38052")

static func install(b:Batch, fronts:ShaderMaterial) -> void:
	if b.palette.has("roof_skin"): return
	var skin:=ShaderMaterial.new()
	skin.shader=preload("roof_skin.gdshader")
	for slot in ["brick","brick_n","brick_r","grime"]:
		skin.set_shader_parameter(slot,fronts.get_shader_parameter(slot))
	for slot in ["oxide_n","deposits"]:
		skin.set_shader_parameter(slot,b.palette.surface.get_shader_parameter(slot))
	skin.set_shader_parameter("plate",b.palette.surface.get_shader_parameter("scraped"))
	b.palette.roof_skin=skin

# A four-foot rhythm of hoops, turned collars and alternating spearheads.
# The pattern includes its own continuous iron sole to bed into the ridge.
static func _rail() -> ArrayMesh:
	var f:=Forge.new()
	f.box(Y*.02,Vector3(3.6,.138,.208))
	f.box(Y*.634,Vector3(3.6,.058,.081))
	for i in 4:
		var post:=X*(i*.9-1.35)
		var tall:=i==0 or i==3
		var tip:=post+Y*(1.04 if tall else .79)
		f.rod(post,tip,.046 if tall else .031,.026,6,false)
		f.rod(tip-Y*.075,tip+Y*.047,.073,.053,6,false)
		f.rod(tip+Y*.037,tip+Y*(.367 if tall else .214),.054,.003,5,false)
		f.box(post+Y*.139,Vector3(.136,.125,.137))
		# Forged leaves sprout from each collar, with a taller, tied
		# terminal at the ends of each cast ridge section.
		for side:float in BOTH:
			var fold:=tip+X*side*.133-Y*.081
			f.rod(tip-Y*.257,fold,.021,.034,4,false)
			f.rod(fold,fold+Y*.109-X*side*.039,.04,.009,4,false)
		if tall:f.rod(tip+Y*.131,tip+Y*.182,.068,.071,5,false)
		if i==3: continue
		var centre:=post+X*.45+Y*.36
		f.ring(centre,Z,.267,.032,12,4)
		for s:float in BOTH:
			f.rod(centre+X*.442*s,centre+X*.224*s,.037,.027,4,false)
			var knee:=centre+X*.117*s-Y*.045
			f.rod(centre-Y*.213,knee,.027,.034,4,false)
			f.rod(knee,centre+Y*.217,.034,.018,4,false)
	return f.mesh()

static func crest(b:Batch, p:Vector3, axis:Vector3, length:float, seed:int) -> void:
	if length<3.1: return
	if not b.palette.meshes.has("ridge_iron"): b.palette.meshes.ridge_iron=_rail()
	var frame:=Basis(axis,Y,axis.cross(Y))
	var count:=clampi(roundi(length/3.8),1,4)
	var step:=minf(length/count,4.62)
	var tint:=IRON if seed%3 else Color("43534f")
	for i in count:
		var centre:=p+axis*(i-(count-1)*.5)*step
		b.part("ridge_iron",centre,Vector3(step/3.6,.84+float((seed>>4)%5)*.053,1.),tint,"iron",frame)

# The moulded hood bears on the two jambs, with a fan of iron fillets
# and a small zinc cap above the spring of the arch.
static func _hood() -> ArrayMesh:
	var f:=Forge.new()
	for s:float in BOTH:
		var jamb:=X*s*.789
		f.box(jamb-Y*.81,Vector3(.142,1.61,.184))
		f.box(jamb-Y*.195,Vector3(.237,.175,.243))
		f.box(jamb-Y*1.478,Vector3(.245,.215,.225))
	f.box(-Y*1.581,Vector3(1.986,.129,.241))
	f.box(Y*.018,Vector3(2.23,.149,.352))
	var centre:=Y*.041
	f.ring(centre,Z,.682,.077,18,6,PI,TAU)
	f.ring(centre,Z,.461,.032,14,4,PI,TAU)
	for i in range(1,6):
		var a:=PI*i/6.
		f.rod(centre,centre+(X*cos(a)+Y*sin(a))*.69,.033,-1.,4,false)
	f.rod(centre-Z*.116,centre+Z*.16,.112,-1.,8)
	f.box(Y*.693,Vector3(.205,.203,.215))
	f.rod(Y*.785,Y*1.089,.072,.007,6,false)
	return f.mesh()

static func dormer(b:Batch, p:Vector3, f:Vector3, yaw:float) -> void:
	if not b.palette.meshes.has("dormer_hood"): b.palette.meshes.dormer_hood=_hood()
	b.part("dormer_hood",p+f*1.052,Vector3.ONE,Color("656660"),"iron",Basis(Y,yaw))

# The long axis lies directly on the pitch, not its horizontal projection.
# Each partial batten ends at the folded hip, including the short runs
# near the corners. The shader uses the same pair of widths for the sheet.
static func pans(b:Batch, eave:Vector3, apex:Vector3, extent:float, seed:int, hip:=0.) -> void:
	if extent<2.45: return
	var length:=eave.distance_to(apex)
	var up:=eave.direction_to(apex)
	var across:=up.cross(Y).normalized()
	var outward:=across.cross(up)
	var centre:=(eave+apex)*.5+outward*.022
	var tint:=Color("414947") if seed%3 else Color("414850")
	var frame:=Basis(across,up,outward)
	var width:=extent+hip*2.
	b.part("box",centre,Vector3(width,length,.052),Color(tint,extent/width),"roof_skin",frame)
	var count:=ceili(width/(2.*.791))
	for k in range(-count,count):
		var run:=(k+.5)*.791
		var reach:=width*.5-absf(run)
		if reach<.11: continue
		var cut:=length*minf(1.,reach/maxf(hip,.001))
		var at:=centre+across*run+outward*.037-up*(length-cut)*.5
		b.part("box",at,Vector3(.044,cut,.051),LEAD if k%3 else IRON,"iron",frame)
	if hip>0.: return
	for side:float in BOTH:
		var lip:=centre+across*extent*.5*side+outward*.025
		b.part("box",lip,Vector3(.083,length+.012,.088),LEAD,"iron",frame)

# Retaining ties in the two mortar beds nearest the shoulder. Some stacks
# have a replacement cowl fitted to just one of the three adjacent pots.
static func tie(b:Batch, p:Vector3, seed:int, side:float) -> void:
	b.box(p-Y*.426,Vector3(1.581,.088,1.402),IRON,"iron")
	for z:float in BOTH:
		var plate:=p-Y*.424+Z*z*.713
		b.box(plate,Vector3(.431,.143,.048),LEAD,"iron")
		for x:float in BOTH:
			var nut:=plate+X*x*.143
			b.part("shaft",nut+Z*z*.043,Vector3(.082,.071,.082),IRON,"iron",Basis(X,PI*.5))
	if (seed>>3)%3!=int(side>0.): return
	var index:=(seed>>18)%3
	var vent:=p+X*(index-1)*.443+Y*(1.19 if index==(seed>>8)%5 else .94)
	b.part("shaft",vent-Y*.087,Vector3(.397,.062,.397),LEAD,"iron")
	for x:float in BOTH:
		b.box(vent+X*x*.159+Y*.074,Vector3(.038,.312,.068),IRON,"iron")
	b.part("cone",vent+Y*.306,Vector3(.47,.186,.47),OXIDE,"brass")

# A tapering brick shaft with three corbelled courses, a rolled coping
# and a return into the throat. The final course closes deep inside.
static func _kiln() -> ArrayMesh:
	var f:=Forge.new()
	var profile:=[
		Vector2(1.74,0.),Vector2(1.209,26.27),Vector2(1.238,26.29),
		Vector2(1.248,26.53),Vector2(1.324,26.56),Vector2(1.332,26.82),
		Vector2(1.401,26.87),Vector2(1.417,27.48),Vector2(1.526,27.63),
		Vector2(1.531,27.91),Vector2(1.447,28.),Vector2(.986,28.),
		Vector2(.924,27.84),Vector2(.918,25.),Vector2(.002,24.83)]
	f.turned(Vector3.ZERO,profile,32)
	for i in f._uv.size():
		f._uv[i].x=float(i%33)/32.
		f._col[i].a=.036 if i>=12*33 else 1.
	return f.mesh()

# Two handrails leave an opening for the outside ladder on +Z. The
# floor plates run back into the masonry, with a knee under each joint.
static func _walk() -> ArrayMesh:
	var f:=Forge.new()
	var span:=PI/9.
	f.turned(Vector3.ZERO,[Vector2(1.198,-.137),Vector2(2.29,-.137),
		Vector2(2.33,-.064),Vector2(2.31,.008),Vector2(1.198,.008)],26)
	for i in 18:
		var turn:=Basis(Y,span*i)
		var radial:=turn.z
		if i==0: continue
		var pole:=radial*2.246
		f.rod(pole-Y*.17,pole+Y*1.124,.046,-1.,5,false)
		f.rod(pole-Y*.143,radial*1.285-Y*1.312,.083,.112,5,false)
		f.box(pole-Y*.173,Vector3(.154,.19,.18),turn)
	for y:float in [.478,1.09]:
		f.ring(Y*y,Y,2.246,.044,24,5,-PI+span,PI-span)
	f.ring(-Y*.132,Y,2.317,.073,26,5)
	return f.mesh()

static func mill(b:Batch, foot:Vector3, height:float, seed:int, lod:int) -> void:
	var top:=foot+Y*height
	if lod>1:
		# Distant mill groups use the existing shared pipe draw. Preserve
		# the flared mouth and silhouette of the maintenance balcony.
		b.part("cylinder",foot+Y*height*.5,Vector3(2.85,height,2.85),Color("633f32"),"brick")
		b.part("cylinder",top-Y*.35,Vector3(3.1,.75,3.1),IRON,"iron")
		if lod==2:
			b.part("cylinder",top-Y*5.2,Vector3(4.64,.31,4.64),IRON,"iron")
		return
	if not b.palette.meshes.has("mill_shaft"):
		b.palette.meshes.mill_shaft=_kiln()
		b.palette.meshes.mill_walk=_walk()
	b.part("mill_shaft",foot,Vector3(1.,height/28.,1.),Color("644639"),"roof_skin")
	var turn:=Basis(Y,((seed>>13)%5-2)*.291)
	var rise:=height-5.2
	var deck:=foot+Y*rise
	b.part("mill_walk",deck,Vector3.ONE,Color("4e5351"),"iron",turn)
	var pipe:=turn*Z.rotated(Y,-.98)
	var centre:=foot+pipe*2.02
	var end:=centre+Y*(rise-1.91)
	b.rod(centre,end,.189,OXIDE,"brass")
	b.rod(end,end-pipe*.88,.188,OXIDE,"brass")
	b.part("stud",end,Vector3.ONE*.419,OXIDE,"brass")
	var ladder:=foot+turn.z*2.391
	for s:float in BOTH:
		var stile:=ladder+turn.x*s*.379
		b.rod(stile,stile+Y*(rise+1.24),.057,IRON,"iron")
		b.rod(stile+Y*(rise+1.13),deck+turn.z*2.11+turn.x*s*.773+Y*1.094,.054,BRASS,"brass")
	for j in range(5,int(height)-2,4):
		var at:=foot+Y*j
		var diameter:=3.48-1.062*j*28./(26.27*height)+.146
		b.part("cylinder",at,Vector3(diameter,.202,diameter),LEAD,"iron")
		if j>rise-.73: continue
		b.beam(at+turn.z*1.29,at+turn.z*2.4,.277,.136,IRON,"iron")
		b.part("box",at+turn.z*2.38,Vector3(.904,.124,.171),IRON,"iron",turn)
		if j>rise-2.3: continue
		b.beam(at+pipe*1.28,at+pipe*2.035,.202,.15,IRON,"iron")
		b.part("cylinder",centre+Y*j,Vector3(.524,.19,.524),LEAD,"iron")
	if lod>0: return
	Instruments.flange(b,end-Y*.46,Y,.187)
	for j in range(1,ceili(rise/.366)):
		var rung:=ladder+Y*(rise-j*.366)
		b.part("box",rung,Vector3(.774,.053,.061),LEAD,"iron",turn)
	var tip:=top+turn.x*1.34
	b.rod(deck+turn.x*1.47,tip+Y*1.945,.042,BRASS,"brass")
	b.rod(tip+Y*1.925,tip+Y*2.39,.023,LEAD,"iron")

static func brace(b:Batch, centre:Vector3, span:float) -> void:
	# Gusseted tie between the paired shafts, clear of the gallery knees.
	var left:=centre-X*2.002
	var right:=centre+X*2.002
	for x:float in BOTH:
		for z:float in BOTH:
			var a:=centre+X*x*1.901+Z*z*.603
			b.box(a,Vector3(.35,span+.35,.223),IRON,"iron")
	for z:float in BOTH:
		var front:=Z*z*.603
		for s:float in BOTH:
			b.box(centre+front+Y*s*span*.5,Vector3(4.052,.166,.16),LEAD,"iron")
			var from:=left+front+Y*s*span*.5
			b.beam(from,right+front-Y*s*span*.5,.105,.102,IRON,"iron")

# The access ladder runs outside both inspection walks. Its brackets pick
# up the five structural hoops and the cage opens towards the shell.
static func _ladder() -> ArrayMesh:
	var f:=Forge.new()
	for side:float in BOTH:
		var stile:=X*side*.375
		f.rod(stile-Y*.21,stile+Y*13.14,.067,-1.,6)
		for y:float in [.0,2.4,5.75,9.1,11.5]:
			var length:=.54 if y==.0 or y==11.5 else 1.42
			f.box(stile+Y*y-Z*(length*.5-.073),Vector3(.166,.131,length))
		for y:float in [1.63,13.13]:
			f.rod(stile+Y*y,X*side*.576+Y*y-Z*.36,.058,-1.,6)
	for j in 32:
		f.box(Y*(.17+j*.36),Vector3(.774,.065,.102))
	for i in 6:
		var centre:=Y*(2.6+i*1.77)
		f.ring(centre,Y,.603,.04,12,4,PI*.5,PI*1.5)
		for s:float in BOTH:
			f.rod(centre+X*s*.375,centre+X*s*.611,.043,-1.,4,false)
	for i in 5:
		var ray:=Z.rotated(Y,(i-2)*PI*.25)
		f.rod(ray*.607+Y*2.57,ray*.607+Y*11.51,.035,-1.,4,false)
	return f.mesh()

static func reservoir(b:Batch, base:Vector3, deck:Vector3, cap:Vector3, lod:int) -> void:
	if not b.palette.meshes.has("tank_ladder"): b.palette.meshes.tank_ladder=_ladder()
	var frame:=Basis(Y,PI*.25)
	b.part("tank_ladder",deck+frame.z*8.34,Vector3.ONE,LEAD,"iron",frame)
	for i in 12:
		var radial:=Z.rotated(Y,i*PI/6.)
		var next:=radial.rotated(Y,PI/6.)
		for y:float in [0.,11.5]:
			var seat:=deck+Y*y
			var start:=seat+radial*8.
			var end:=seat+next*8.
			b.rod(start,start+Y*1.63,.061,IRON,"iron")
			if i==1:
				# Leave a clear landing at both ends of the outside ladder.
				for s:float in BOTH:
					var gate:=seat+frame.z.rotated(Y,s*.072)*8.
					var post:=start if s<0. else end
					b.rod(gate,gate+Y*1.63,.065,IRON,"iron")
					b.rod(gate+Y*1.63,post+Y*1.63,.069,BRASS,"brass")
					b.beam(gate+Y*.876,post+Y*.876,.067,.073,LEAD,"iron")
			else:
				b.rod(start+Y*1.63,end+Y*1.63,.069,BRASS,"brass")
				b.beam(start+Y*.876,end+Y*.876,.067,.073,LEAD,"iron")
		# Divert the brackets around the two risers. A straight radial
		# console here would pass right through the expansion flange.
		if i in [2,4]:
			var pipe_ray:=Vector3(5.6,0.,2.9 if i==2 else -2.9).normalized()
			for s:float in BOTH:
				var fork:=pipe_ray.rotated(Y,s*.231)
				b.beam(deck+fork*4.06-Y*5.,deck+fork*7.89,.327,.514,IRON,"iron")
		else:
			b.beam(deck+radial*4.-Y*5.,deck+radial*7.9,.45,.61,IRON,"iron")
		if i not in [1,2,3,4]:
			b.beam(deck+radial*4.31-Y*5.,deck+next*7.68-Y*.31,.139,.162,LEAD,"iron")
		b.beam(deck+radial*7.33-Y*.611,deck+next*7.33-Y*.611,.224,.273,IRON,"iron")
	for side:float in BOTH:
		var line:=X*5.6+Z*2.9*side
		var ray:=line.normalized()
		var length:=deck.y-base.y
		b.part("turned",base+line+Y*length*.5,Vector3(1.44,length,1.44),OXIDE,"brass")
		for i in range(6,int(length)-2,3):
			b.part("turned",base+line+Y*i,Vector3(1.66,.26,1.66),IRON,"iron")
		for j in range(6,int(deck.y-base.y)-3,6):
			var seat:=base+Y*j
			b.beam(seat+ray*4.18,seat+line,.375,.253,LEAD,"iron")
			b.beam(seat+ray*4.12-Y*1.98,seat+line,.221,.254,IRON,"iron")
		var joint:=deck+line-Y*1.66
		b.part("turned",joint,Vector3(1.71,.96,1.71),IRON,"iron")
		for s:float in BOTH:
			b.part("turned",joint+Y*s*.156,Vector3(2.156,.247,2.156),Color("8c7257"),"brass")
			b.part("turned",joint+Y*s*.285,Vector3(2.098,.052,2.098),LEAD,"iron")
		for i in 10:
			var stud:=joint+X.rotated(Y,TAU*i/10.)*.922
			b.part("shaft",stud,Vector3(.164,.814,.164),IRON,"iron")
	b.part("turned",cap+Y*4.47,Vector3(2.45,.67,2.45),LEAD,"iron")
	for j in 3:
		b.part("turned",cap+Y*(7.76+j*.4),Vector3(1.82,.166,1.82),OXIDE,"brass")
	b.part("cone",cap+Y*9.22,Vector3(2.41,.96,2.41),IRON,"iron")
	if lod==0: Instruments.flange(b,cap+Y*5.42,Y,.646)

static func valve(b:Batch,p:Vector3) -> void:
	# Split bonnet and rising stem. The wheel bears on the spindle nut.
	b.part("sphere",p+Y*1.566,Vector3(1.214,1.393,1.478),OXIDE,"brass")
	Instruments.flange(b,p+Y*2.098,Y,.373)
	b.part("cylinder",p+Y*2.454,Vector3(.72,.412,.72),IRON,"iron")
	b.part("cylinder",p+Y*2.687,Vector3(.84,.135,.84),BRASS,"brass")
	b.rod(p+Y*2.66,p+Y*3.921,.122,LEAD,"iron")
	for j in 5:
		b.part("shaft",p+Y*(2.84+j*.094),Vector3(.298,.046,.298),OXIDE,"brass")
	var wheel:=p+Y*3.684
	var paint:=Color("753c31")
	b.part("torus",wheel,Vector3(1.526,1.672,1.526),paint,"iron")
	b.part("cylinder",wheel-Y*.045,Vector3(.488,.29,.488),paint,"iron")
	b.part("shaft",wheel+Y*.139,Vector3(.352,.156,.352),BRASS,"brass")
	for j in 6:
		var axis:=X.rotated(Y,j*PI/3.)
		b.rod(wheel+axis*.15-Y*.105,wheel+axis.rotated(Y,.31)*.691,.057,paint,"iron")
