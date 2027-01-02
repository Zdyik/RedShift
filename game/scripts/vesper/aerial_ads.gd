extends RefCounted
## Outboard cabinets share a clock, ten materials and a small set of steel kits.
## The permanent city address, never the streamed node's position, selects a reel.
const Plan=preload("res://scripts/vesper/plan.gd")
const Media=preload("res://scripts/vesper/sky_media.gd")
const Rig=preload("res://scripts/vesper/sky_rig.gd")
const REELS:=[
	preload("res://assets/vesper/adverts/tide_halo.png"),
	preload("res://assets/vesper/adverts/sky_pulse.png"),
	preload("res://assets/vesper/adverts/sky_nocturne.png"),
	preload("res://assets/vesper/adverts/sky_aurora.png"),
	preload("res://assets/vesper/adverts/sky_mist.png"),
	preload("res://assets/vesper/adverts/sky_delta.png"),
	preload("res://assets/vesper/adverts/sky_kiln.png"),
	preload("res://assets/vesper/adverts/sky_meridian.png"),
	preload("res://assets/vesper/adverts/tide_echo.png"),
	preload("res://assets/vesper/adverts/sky_horizon.png"),
]
# Dominant hues in reading order, for the frame and its surroundings.
const WASH:=[
	["ff478f","4082ff","ffac44","a385ff","37eeba","ff8e32"],
	["ff733c","568eff","ffb439","f52162","91f0c9","c856ff"],
	["52baff","fc5488","f7a663","e36dda","efc542","ff5023"],
	["ff9e36","18bcff","ff753e","fa399e","ad84ff","2eecba"],
	["ff8849","ff90a7","ff2532","58efdf","ff36af","ffb43e"],
	["6793ff","ff6323","ff3290","26e8ff","ff3529","65dbbd"],
	["91d9ff","ff473d","7adbcf","ff8437","ed86e4","ffac47"],
	["53baff","2cdc9b","fc305f","a547dc","ff921e","87cfc5"],
	["25cfff","26bdab","ff264e","cc76fa","ff8649","4cb4ff"],
	["ff551c","38e885","ff458f","296bff","f955ca","ff8720"],
]
const TEMPLATES:=[Vector2(24,36),Vector2(45,67.5),Vector2(63,94.5),
	Vector2(42,28),Vector2(63,42),Vector2(63,21)]
const MIN_FLOOR:=53.
var faces:Dictionary[int,QuadMesh]={}
var reels:Dictionary[int,ShaderMaterial]={}
var clock:=0.
var lamps:Array[ReturnLight]=[]
var warm_index:=0

static func _template(size:Vector2)->Vector2:
	if size.y>size.x:return TEMPLATES[0 if size.x<33. else (1 if size.x<54. else 2)]
	if size.x>size.y*2.55:return TEMPLATES[5]
	return TEMPLATES[3 if size.x<51. else 4]

static func _gap(size:Vector2) -> float:
	return 4.8 if size.x>=33. else 3.6

# One kit at a time under the existing arrival panel. The first crossing
# of a streaming boundary should not have to fabricate an entire gallery.
func warm_next():
	if warm_index>=TEMPLATES.size()*6:return
	var index:=warm_index/6
	var size:Vector2=TEMPLATES[index]
	Rig.kit(size,_gap(size),warm_index%3,(warm_index/3)%2)
	warm_index+=1

class ReturnLight extends OmniLight3D:
	var bank:int
	var slot:int
	var phase:float
	var rig:MeshInstance3D
	var last:=-1.
	func tone(step:int) -> Color:
		return Color(WASH[bank][(slot+(step>>1))%3+3*(step&1)])

	func follow(t:float):
		var at:=t+phase
		var step:=floori(at/20.)
		var level:=smoothstep(19.71,19.94,fposmod(at,20.))
		if is_equal_approx(last,step+level):return
		last=step+level
		light_color=tone(step).lerp(tone(step+1),level)
		if rig:rig.set_instance_shader_parameter(&"screen_spill",light_color)

func tick(delta:float):
	clock=fposmod(clock+delta,120.)
	for material:ShaderMaterial in reels.values():
		material.set_shader_parameter(&"broadcast",clock)
	for i in range(lamps.size()-1,-1,-1):
		if not is_instance_valid(lamps[i]):lamps.remove_at(i)
		else:lamps[i].follow(clock)

func _picture(size:Vector2,bank:int,curved:bool) -> QuadMesh:
	if not curved and faces.has(bank):return faces[bank]
	if not reels.has(bank):
		var material:=ShaderMaterial.new()
		material.shader=preload("res://shaders/vesper/sky_display.gdshader")
		material.set_shader_parameter(&"reel",REELS[bank])
		material.set_shader_parameter(&"framing",bank)
		material.set_shader_parameter(&"grime",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		material.set_shader_parameter(&"broadcast",clock)
		reels[bank]=material
	var front:=QuadMesh.new()
	front.size=size if curved else Vector2.ONE
	if curved:front.subdivide_width=ARC_SEGMENTS-1
	front.material=reels[bank]
	if not curved:faces[bank]=front
	return front

# Reject recessed faces behind other floors or wings. Only use the continuous
# portion of the wedge below the low end of its sloping roof.
static func _walls(rows:PackedFloat32Array,first:int) -> Array[AABB]:
	var walls:Array[AABB]=[]
	for i in range(first,rows.size(),16):
		if rows[i+5]<7. or rows[i+2]!=0. or rows[i+8]!=0.:continue
		var finish:=roundi(rows[i+15]*32.)
		if not (finish in [1,2,3,4,5,6,22]):continue
		var size:=Vector3(rows[i],rows[i+5],rows[i+10])
		var at:=Vector3(rows[i+3],rows[i+7],rows[i+11])-size*.5
		if finish==22:size.y-=32.
		if size.y>0.:walls.append(AABB(at,size))
	return walls

# Convert each real section to the frame of the chosen street. x runs along
# the frontage, z points out. The rows already contain any slip-road recess.
static func _frontage(walls:Array[AABB],axes:Basis,linked:bool) -> Array[AABB]:
	var bays:Array[AABB]=[]
	var near:=-INF
	for wall in walls:
		var local:AABB=Transform3D(axes.transposed(),Vector3.ZERO)*wall
		if local.size.y<10. or local.size.x<3.:continue
		bays.append(local)
		near=maxf(near,local.end.z)
	if linked:
		# Facing the ends of the wings, mount to the nearer wing only.
		# Looking into the court, preserve the gap between the two towers.
		bays=bays.filter(func(b:AABB):return b.end.z>=near-10.)
		var tallest:=AABB()
		for b in bays:
			if b.size.x>=17. and b.size.y>tallest.size.y:tallest=b
		bays=bays.filter(func(b:AABB):return b.position.x<tallest.end.x and b.end.x>tallest.position.x)
	return bays

# Find the continuous silhouette over the full mounting height, including
# receding setbacks and shallow returns. Nothing hangs across an empty court.
static func _span(bays:Array[AABB],bottom:float,top:float) -> AABB:
	var envelope:=AABB()
	for b in bays:
		if b.position.y>=top or b.end.y<=bottom:continue
		envelope=b if not envelope.has_volume() else envelope.merge(b)
	return envelope

static func _format(width:float,height:float,vertical:bool)->Vector2:
	# Keep the printed aspect at every scale. Low-rise ribbon cabinets carry
	# two landscape spots side by side without a blank margin or crop.
	if vertical and height>=width*1.5:return Vector2(width,width*1.5)
	if height>=width/1.5:return Vector2(width,width/1.5)
	if height>=width/3.:return Vector2(width,width/3.)
	return Vector2.ZERO

# Reserve a handful of lower concourse addresses visible from the street.
# Away from them, a tower's height above the nearby roofline matters as
# much as its absolute height. Short rows of shops keep their own signs.
static func selected(cell:Vector2i,district:int,corner:int,roof:float,relief:float)->bool:
	var side:=Media.STREETS.find(cell-Vector2i(Plan.STOPS[district])-Vector2i.UP)
	if side>=0:
		var entry:int=Media.ADDRESSES[side].find(corner)
		if entry>=0 and (Media.PROGRAMMES[district][2*side+entry] or roof>=170.):return true
		if district==0 and side==0 and corner==3:return true # Curved market entrance.
	if roof<111.:return false
	var rank:=smoothstep(8.,80.,relief)
	var rate:=.035+.87*smoothstep(124.,258.,roof)+.49*rank*smoothstep(108.,146.,roof)
	if roof>=275. or (roof>165. and relief>=52.):return true
	return (hash(Vector3i(cell.x,cell.y,516+corner))%1000)<int(1000.*rate)

func place(batch,rows:PackedFloat32Array,first:int,cell:Vector2i,district:int,
		corner:int,used:Dictionary,lod:int,restricted:bool,lighting:bool,linked:bool,
		terrace_axis:float,depth:float,roof:float,relief:float)->void:
	var key:=hash(Vector3i(cell.x,cell.y,516+corner))
	var plaza:=cell-Vector2i(Plan.STOPS[district])-Vector2i.UP
	var side:=Media.STREETS.find(plaza)
	var flagship:bool=side>=0 and corner in Media.ADDRESSES[side]
	var prominent:=roof>=275. or (roof>=170. and relief>=42.)
	var secondary:=prominent and (key>>15)%100<74
	var x:=Vector3.RIGHT if corner&1 else Vector3.LEFT
	var z:=Vector3.BACK if corner&2 else Vector3.FORWARD
	var normal:Vector3=x if key&256 else z
	if flagship:normal=-Vector3(plaza.x,0,plaza.y)
	var walls:=_walls(rows,first)
	var installed:=false
	for n:Vector3 in [normal,z if normal==x else x]:
		var axes:=Basis(Vector3.UP.cross(n),Vector3.UP,n)
		var bays:=_frontage(walls,axes,linked)
		if bays.is_empty():continue
		var total:=_span(bays,0.,INF)
		var bottom:=maxf(66. if restricted else MIN_FLOOR,total.position.y+3.)
		var top:=total.end.y-5.8
		var high:=top-bottom
		if high<15. or total.size.x<17.:continue
		var vertical:=not installed and (prominent or flagship or (key>>11)%100<81)
		var size:=_format(total.size.x+.24,high,vertical)
		if not size:continue
		var fraction:=float((key>>8)&255)/255.
		var target:=lerpf(bottom,top,.34+.42*fraction)
		if prominent:
			target=lerpf(bottom,top,.58+.24*fraction)
			if installed:target=lerpf(bottom,top,.19+.21*fraction)
		# Re-evaluate across the actual occupied floors so that narrower upper
		# terraces also finish flush with their two outside corners.
		var y:=clampf(target,bottom+size.y*.5,top-size.y*.5)
		var face:=_span(bays,y-size.y*.5-2.,y+size.y*.5+4.)
		if not face.has_volume() or face.size.x<17.:continue
		size=_format(face.size.x+.24,size.y+.001,size.y>size.x)
		if not size:continue
		var wall:=Vector3(face.get_center().x,y,face.end.z)
		# Set the mounting rails outside the projecting winter-garden core.
		# Return rods still land in the broad load-bearing bays behind it.
		if terrace_axis and n.z:
			wall.z=maxf(wall.z,n.z*terrace_axis+(depth+1.)*.5)
		var distance:=_gap(size)
		var frame:=Transform3D(axes,axes*(wall+Vector3.BACK*distance))
		if not _brackets(batch,bays,axes,wall,size,lod):continue
		_show(batch,cell,district,corner,used,lod,lighting,frame,size,0.)
		if installed or high<85. or not secondary:break
		installed=true

# Level the three mounting rails across stepped facades. The cast plates on
# the kit seat into these rails. Each return rod terminates inside a solid bay.
static func _brackets(batch,bays:Array[AABB],axes:Basis,wall:Vector3,size:Vector2,lod:int)->bool:
	var sy:=size.y/_template(size).y
	var lower:=size.y*.5-1.32*sy
	var levels:=[-lower,lower,size.y*.5+1.99*sy]
	var rods:Array[AABB]=[]
	var yaw:=atan2(axes.z.x,axes.z.z)
	for level:float in levels:
		var y:=wall.y+level
		var count:=0
		var posts:=maxi(4,ceili(size.x/7.))
		for i in posts:
			var x:=wall.x+size.x*((i+.5)/posts-.5)
			var nearest:=-INF
			for b in bays:
				if x<=b.position.x+.28 or x>=b.end.x-.28:continue
				if y<=b.position.y+.22 or y>=b.end.y-.22:continue
				nearest=maxf(nearest,b.end.z)
			if nearest==-INF or wall.z-nearest>14.:continue
			count+=1
			if lod<2 and nearest<wall.z-.1:
				var depth:=wall.z-nearest+.4
				rods.append(AABB(Vector3(x,y,wall.z-depth*.5),Vector3(.52,.42,depth)))
		if count<2:return false
	if lod<2:
		for rod in rods:
			batch.box(axes*rod.position,rod.size,Rig.IRON,null,yaw)
		for i in 3:
			var centre:=wall+Vector3(0.,levels[i],-.26)
			batch.box(axes*centre,Vector3(size.x,(3.15 if i==2 else 1.45)*sy,.52),Rig.STEEL,null,yaw)
	return true

func _show(batch,cell:Vector2i,district:int,corner:int,used:Dictionary,lod:int,lighting:bool,
		frame:Transform3D,size:Vector2,radius:float)->void:
	var wide:=size.x>size.y
	var split:=size.x/size.y>2.55
	var key:=hash(Vector3i(cell.x,cell.y,corner+int(frame.basis.z.x*19.)+616))
	var groups:=4 if wide else 6
	var start:=6 if wide else 0
	# The harbour and the market share a grid parity. Give the port its own
	# landscape reel so the two main arrival views don't repeat each other.
	var rotation:=2 if wide and district==1 else 0
	var bank:=start+posmod(cell.x+2*cell.y+district+rotation,groups)
	var pair:=posmod(floori(cell.x*.5)+floori(cell.y*.5)+corner+district,3)
	for attempt in groups*3:
		if not used.has(Vector2i(bank,pair)) and (not split or not used.has(Vector2i(bank,(pair+1)%3))):break
		pair=(pair+1)%3
		if attempt%3==2:bank=start+(bank-start+1)%groups
	used[Vector2i(bank,pair)]=true
	if split:used[Vector2i(bank,(pair+1)%3)]=true
	var phase:=float(hash(cell)%40)+float((key>>11)%1470)*.01
	var distance:=_gap(size)
	if lod>=2 and not radius:
		var yaw:=atan2(frame.basis.z.x,frame.basis.z.z)
		batch.box(frame*Vector3(0.,0.,-.47),Vector3(size.x+.5,size.y+.56,.78),Rig.IRON,null,yaw)
		for s:float in [-1.,1.]:
			batch.box(frame*Vector3(.0,size.y*.45*s,-distance*.5),Vector3(size.x*.84,.65,distance),Rig.STEEL,null,yaw)
	_install(batch.root,frame,size,distance,bank,pair,phase,(key>>16)%3,lod,lighting,radius)

func _install(parent:Node3D,frame:Transform3D,size:Vector2,distance:float,bank:int,pair:int,
		phase:float,trim:int,lod:int,lighting:bool,radius:=0.) -> void:
	var tint:=Color(WASH[bank][pair])
	var next:=Color(WASH[bank][pair+3])
	var rig:MeshInstance3D
	if not radius:
		var template:=_template(size)
		var scale_xy:=size/template
		var mount:=frame.scaled_local(Vector3(scale_xy.x,scale_xy.y,1.))
		rig=Rig.build(parent,mount,template,distance,trim,lod,tint.lerp(next,.5))
	if lod==0 and lighting:
		var light:=ReturnLight.new()
		light.name="Cabinet bounce"
		light.rig=rig
		light.phase=phase
		light.bank=bank
		light.slot=pair
		light.position=frame*Vector3(.0,-size.y*.3,4.5)
		light.light_energy=clampf(size.x*1.42,40.,92.)
		light.omni_range=clampf(size.x*.78,31.,52.)
		light.light_size=3.6
		light.light_specular=.02
		light.light_volumetric_fog_energy=.19
		light.distance_fade_enabled=true
		light.distance_fade_begin=166.
		light.distance_fade_length=97.
		light.follow(clock)
		parent.add_child(light)
		lamps.append(light)
	var picture:=MeshInstance3D.new()
	picture.name="Sky display"
	picture.transform=frame if radius else frame.scaled_local(Vector3(size.x,size.y,1.))
	picture.mesh=_picture(size,bank,radius>0.)
	picture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	picture.set_instance_shader_parameter(&"cabinet",Vector4(size.x,size.y,pair,phase))
	picture.set_instance_shader_parameter(&"radius",radius)
	if radius>0.:
		var half:=radius*sin(ARC_ANGLE*.5)
		var deep:=radius*(1.-cos(ARC_ANGLE*.5))
		picture.custom_aabb=AABB(Vector3(-half,-size.y*.5,-deep),Vector3(half*2.,size.y,deep+.1))
	parent.add_child(picture)

# A curved LED ribbon hugs the twelve-sided drums. Viewed head-on,
# the end caps must project beyond both outer corners of the drum.
const ARC_SEGMENTS:=60
const ARC_ANGLE:=PI*5./6.
const ARC_CABINETS:=ARC_SEGMENTS>>1

func wrap(batch,cell:Vector2i,district:int,corner:int,origin:Vector3,r:float,roof:float,
		used:Dictionary,lod:int,lighting:bool,inset:Vector3,relief:float) -> void:
	var key:=hash(Vector3i(cell.y,corner+184,cell.x))
	var side:=Media.STREETS.find(cell-Vector2i(Plan.STOPS[district])-Vector2i.UP)
	var flagship:bool=side>=0 and corner in Media.ADDRESSES[side]
	var radius:=r+3.05
	var width:=radius*ARC_ANGLE
	# The top twelve metres house the sky bar, with inclined knees below it.
	var sill:=maxf(MIN_FLOOR,53.)
	var top:=roof-19.
	var height:=minf(width/1.5,top-sill)
	if height<width/2.15:return
	var half:=height*.5
	var high:=top-half
	var bias:=.54 if roof>=275. or relief>=42. else .32
	var y:=lerpf(sill+half,high,bias+.35*float(key&255)/255.)
	var x:=Vector3.RIGHT if corner&1 else Vector3.LEFT
	var z:=Vector3.BACK if corner&2 else Vector3.FORWARD
	var yaw:=atan2(x.x,z.z)
	if flagship:
		var street:Vector2i=-Media.STREETS[side]
		yaw=lerp_angle(atan2(street.x,street.y),yaw,.36)
	if inset:
		# Face along the reserved road and turn the outer lip inwards.
		# Even the widest ribbon stays 21 m back from the road axis.
		var direction:Vector3=(x if inset.z else z)+inset*.23
		yaw=atan2(direction.x,direction.z)
	var at:=origin+Vector3.UP*y
	var axes:=Basis(Vector3.UP,yaw)
	var frame:=Transform3D(axes,at+axes.z*radius)
	var step:=ARC_ANGLE/ARC_CABINETS
	# Each backing case spans two LED chords. Meet the folded edges at
	# their true tangent lines, keeping the outer skin behind the LEDs.
	var pitch:=2.*(radius-.14)*tan(step*.5)
	for i in ARC_CABINETS:
		var a:=yaw+(i+.5)*step-ARC_ANGLE*.5
		var ray:=Vector3.BACK.rotated(Vector3.UP,a)
		var middle:=at+ray*(radius-.55)
		batch.box(middle,Vector3(pitch,height+.54,.82),Rig.IRON,null,a)
		for s:float in [-1.,1.]:
			var rim:=middle+Vector3.UP*((half+.21)*s)
			batch.box(rim,Vector3(pitch+.04,.32,1.45),Rig.STEEL,null,a)
			if i%2==0 or i==ARC_CABINETS-1:
				# Longer ties reach behind the remapped panels at road setbacks.
				var reach:=5.15 if inset else 4.36
				batch.box(rim-ray*(reach*.5),Vector3(.51,.51,reach),Rig.IRON,null,a)
				if not lod:
					batch.beam(rim-ray*.3,rim-ray*(reach-.22)-Vector3.UP*s*1.74,.23,.24,Rig.ZINC)
		if i==0 or i==ARC_CABINETS-1:
			var edge:=Vector3.RIGHT.rotated(Vector3.UP,a)*(pitch*.5+.08)*(1. if i else -1.)
			batch.box(middle+edge,Vector3(.27,height+.74,1.43),Rig.STEEL,null,a)
	_show(batch,cell,district,corner,used,lod,lighting,frame,Vector2(width,height),radius)
