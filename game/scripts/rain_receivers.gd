extends RefCounted
## Small surfaces missing from the metre-spaced roof field. An oriented
## footprint lives on its owning batch and disappears when the block unloads.
const GROUP:=&"rain_surfaces"
const LIMIT:=16
var _boxes:=PackedVector4Array()
var _axes:=PackedVector4Array()
var _cars:Array[Node]=[]
var _refresh:=.0
var _eye:=Vector3.INF
var _fixed:=0
var _count:=-1

static func register(node:Node3D,pose:Transform3D,half:Vector2)->void:
	if not node.is_in_group(GROUP):
		node.add_to_group(GROUP)
		node.set_meta(GROUP,[])
	# Top centre, tangent and actual half spans. Preserve gaps between boards.
	node.get_meta(GROUP).append(Transform3D(pose.basis.scaled_local(Vector3(half.x,1.,half.y)),pose.origin))

func _init()->void:
	_boxes.resize(LIMIT)
	_axes.resize(LIMIT)

func _put(index:int,top:Vector3,dir:Vector3,half:Vector2,skin:float)->void:
	var tangent:=Vector2(dir.x,dir.z).normalized()
	_boxes[index]=Vector4(top.x,top.y,top.z,skin)
	_axes[index]=Vector4(tangent.x,tangent.y,half.x,half.y)

func update(dt:float,lens:Camera3D,mat:ShaderMaterial)->void:
	var eye:=lens.global_position
	_refresh-=dt
	var dirty:=_refresh<=.0 or eye.distance_squared_to(_eye)>2.25
	if dirty:
		_refresh=.12
		_eye=eye
		_fixed=0
		var tree:=lens.get_tree()
		for node:Node3D in tree.get_nodes_in_group(GROUP):
			if not node.is_visible_in_tree():continue
			var pose:=node.global_transform
			for local:Transform3D in node.get_meta(GROUP):
				var rect:=pose*local
				if eye.distance_squared_to(rect.origin)>144.:continue
				_put(_fixed,rect.origin,rect.basis.x,Vector2(rect.basis.x.length(),rect.basis.z.length()),.24)
				_fixed+=1
				if _fixed>=LIMIT:break
			if _fixed>=LIMIT:break
		_cars.clear()
		for car:Node3D in tree.get_nodes_in_group(&"vesper_vehicles"):
			if car.driver and eye.distance_squared_to(car.global_position)<196.:
				_cars.append(car)
	# Use the current traffic transform every frame, including turns. Avoid
	# scanning the whole fleet at render frequency or creating extra bodies.
	var total:=_fixed
	for car in _cars:
		if total+2>LIMIT:break
		if not is_instance_valid(car) or not car.driver:continue
		for shape:CollisionShape3D in [car.platform,car.upper]:
			var half:Vector3=shape.shape.size*.5
			var pose:=shape.global_transform
			_put(total,pose*Vector3(0.,half.y,0.),pose.basis.x,Vector2(half.x,half.z)*.94,.71)
			total+=1
	if not dirty and total==_fixed and _count==total:return
	if _count!=total:
		mat.set_shader_parameter("receiver_count",total)
		_count=total
	if total:
		mat.set_shader_parameter("receiver_top",_boxes)
		mat.set_shader_parameter("receiver_axis",_axes)
