extends RefCounted
## Generate only the narrow fracture ribbons around a surviving strike.
## Each scar is built in the sash's local plane from its saved position and
## seed. No offscreen textures, simulation or per-frame CPU work at rest.
const OPTICS=preload("res://shaders/glass_web.gdshader")
const STEPS:=[.008,.022,.035,.045,.062,.086,.116,.155,.21,.288,.395,.54,.72,.91]
var scales
var rng:=RandomNumberGenerator.new()
var mesh:=SurfaceTool.new()

func mount(sheet:MeshInstance3D, scar:Dictionary, fresh:bool) -> Array[PackedVector2Array]:
	rng.seed=scar.seed
	scales=preload("res://scripts/glass_scales.gd").new(scar)
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_network()
	var mark:=MeshInstance3D.new()
	mark.name="Spiderweb"
	mark.mesh=mesh.commit()
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=OPTICS
	material.render_priority=2
	var glass:=sheet.material_override as ShaderMaterial
	for key in ["skyline_map","has_capture"]:
		material.set_shader_parameter(key,glass.get_shader_parameter(key))
	material.set_shader_parameter("strike",scar.point)
	material.set_shader_parameter("entry_side",scar.side)
	material.set_shader_parameter("reach",.0 if fresh else 1.)
	mark.material_override=material
	mark.position=Vector3(scar.point.x,scar.point.y,0.)
	sheet.add_child(mark)
	scales.mount(mark,scar,fresh)
	for other in sheet.get_children():
		if other==mark:continue
		var old:=other.get_node_or_null("RetainedGlass") as MeshInstance3D
		var part:=mark.get_node_or_null("RetainedGlass") as MeshInstance3D
		if old and part:
			old.material_override.set_shader_parameter("neighbour",scar.point)
			part.material_override.set_shader_parameter("neighbour",Vector2(other.position.x,other.position.y))
	if fresh:
		mark.create_tween().tween_property(material,"shader_parameter/reach",1.,.109).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return scales.chips

func _point(p:Vector2,side:float,value:float) -> void:
	mesh.set_uv(Vector2(side,value))
	mesh.add_vertex(Vector3(p.x,p.y,0.))

func _line(a:Vector2,b:Vector2,weight:float,level:int) -> void:
	var span:=b-a
	if span.length_squared()<.000001:return
	if level>0:
		var node:=a.lerp(b,rng.randf_range(.36,.71))+span.orthogonal()*rng.randf_range(-.089,.089)
		_line(a,node,weight,level-1)
		_line(node,b,weight*rng.randf_range(.76,1.09),level-1)
		return
	var normal:=span.orthogonal().normalized()
	var delta:=normal*.006
	var inset:=span.normalized()*.00022
	mesh.set_normal(Vector3(normal.x,normal.y,rng.randf_range(.36,.85)).normalized())
	var w:=clampf(weight*rng.randf_range(.59,1.23),.14,1.)
	var l:=a-inset
	var r:=b+inset
	_point(l-delta,-1.,w)
	_point(l+delta,1.,w)
	_point(r+delta,1.,w)
	_point(l-delta,-1.,w)
	_point(r+delta,1.,w)
	_point(r-delta,-1.,w)

func _network() -> void:
	var start:=rng.randf()*TAU
	var n:=rng.randi_range(17,22)
	var spokes:Array[PackedVector2Array]=[]
	for i in n:
		var bearing:=start+TAU*(i+rng.randf_range(-.38,.38))/n
		var twist:=rng.randf_range(-.063,.063)
		var span:=rng.randf_range(.76,1.15)
		var last:=rng.randi_range(8,13)
		var spoke:=PackedVector2Array()
		for j in range(last+1):
			var length:float=STEPS[j]*span*rng.randf_range(.93,1.09)
			var a:=bearing+twist*float(j)/last+rng.randf_range(-.03,.03)
			var tip:=Vector2.from_angle(a)*length
			if j>0:
				var prev:=spoke[-1]
				var w:=1.-.72*pow(float(j)/last,2.)
				_line(prev,tip,w,3 if j>7 else (2 if j>5 else 1))
				if j>4 and rng.randf()<.24:
					var side:=1. if rng.randf()<.5 else -1.
					var branch:=Vector2.from_angle(a+side*rng.randf_range(.13,.67))
					var fork:=prev+branch*rng.randf_range(.033,.16)
					_line(prev,fork,w*.56,3)
					var split:=prev.lerp(fork,.38)
					_line(split,split+branch.rotated(-side*.31)*rng.randf_range(.015,.086),w*.28,2)
			spoke.append(tip)
		spokes.append(spoke)
	# Interrupted circumferential cracks terminate at neighbouring radial
	# cracks, changing direction at each junction. Outer sectors stay clear.
	for i in n:
		var a:=spokes[i]
		var b:=spokes[(i+1)%n]
		scales.sector(a,b)
		var skip:=rng.randf_range(.42,1.)
		for j in range(1,mini(a.size(),b.size())):
			var density:=lerpf(.98,.035,smoothstep(3.,11.,j))
			if rng.randf()>density*skip:continue
			var k:=clampi(j+rng.randi_range(-1,1),1,b.size()-1)
			var mid:=a[j].lerp(b[k],rng.randf_range(.33,.69))*rng.randf_range(.90,1.02)
			var weight:=lerpf(.72,.24,smoothstep(2.,11.,j))
			_line(a[j],mid,weight,1)
			_line(mid,b[k],weight,1)
