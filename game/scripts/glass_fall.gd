extends MeshInstance3D
## The deck is curved. Simulate in world space with the local deck normal
## as up, and draw the small set of separated cells in one window-local mesh.
const Fracture=preload("res://scripts/fracture.gd")
const MAX_PIECES:=4 # chip_frames in fracture.gdshader
const LIFE:=1.9
var bodies:Array[Chip]=[]
var frames:Array[Transform3D]=[]
var glass:ShaderMaterial
var age:=.0
var landed:=false
var seated:=Vector4.ZERO

# CCD slows very thin objects just before reporting a surface. Preserve the
# inbound velocity for one small rebound, then seat the glass on the actual
# contact plane, above the solver's penetration tolerance for mm-thick boxes.
class Chip extends RigidBody3D:
	var up:Vector3
	var inbound:=Vector3.ZERO
	var bounced:=false
	var resting:=false

	func _integrate_forces(state:PhysicsDirectBodyState3D):
		if resting:return
		if state.linear_velocity.dot(up)<inbound.dot(up):inbound=state.linear_velocity
		for i in state.get_contact_count():
			var n:=state.get_contact_local_normal(i)
			if n.dot(up)<.64:continue
			var speed:=-inbound.dot(n)
			var pose:=state.transform
			var gap:=n.dot(pose.origin-state.get_contact_collider_position(i))
			if not bounced and speed>1.1:
				bounced=true
				state.linear_velocity=inbound.slide(n)*.5+n*minf(1.27,speed*.22)
				state.angular_velocity*=.57
				inbound=Vector3.ZERO
				return
			if state.linear_velocity.dot(n)>.05:continue
			var face:=pose.basis.z
			if face.dot(n)<0.:face=-face
			pose.basis=Basis(Quaternion(face,n))*pose.basis
			pose.origin+=n*(.0034-gap)
			state.transform=pose
			state.angular_velocity=Vector3.ZERO
			state.linear_velocity=Vector3.ZERO
			resting=true
			state.sleeping=true
			return

func launch(sheet:MeshInstance3D,scar:Dictionary,parts:Array[PackedVector2Array],player:CharacterBody3D) -> void:
	global_transform=sheet.global_transform
	layers=sheet.layers
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng:=RandomNumberGenerator.new()
	rng.seed=scar.seed^0x5743
	var material:=PhysicsMaterial.new()
	material.bounce=.31
	material.friction=.68
	frames.resize(MAX_PIECES)
	frames.fill(Transform3D.IDENTITY)
	var local_parts:Array[PackedVector2Array]=[]
	for i in parts.size():
		var poly:=parts[i]
		var center:=Vector2.ZERO
		var longest:=Vector2.ZERO
		for j in poly.size():
			center+=poly[j]
			var edge:=poly[j]-poly[j-1]
			if edge.length_squared()>longest.length_squared():longest=edge
		center/=poly.size()
		# One thin, oriented box per shard. Inset its sides so the chipped
		# outline, not the corners of a large invisible box, meets the floor.
		var heading:=longest.angle()
		var bounds:=Rect2()
		var local_poly:=PackedVector2Array()
		for point in poly:
			var here:=(point-center).rotated(-heading)
			bounds=bounds.expand(here)
			local_poly.append(here)
		var pivot:=bounds.get_center()
		for j in local_poly.size():local_poly[j]-=pivot
		local_parts.append(local_poly)
		var p:Vector2=scar.point+center+pivot.rotated(heading)
		var shape:=BoxShape3D.new()
		shape.size=Vector3(maxf(.009,bounds.size.x*.83),maxf(.009,bounds.size.y*.83),.006)
		shape.margin=.0005
		var body:=Chip.new()
		body.collision_layer=0
		body.collision_mask=1
		body.continuous_cd=true
		body.gravity_scale=0.
		body.mass=clampf(bounds.get_area()*8.2,.004,.027)
		body.up=global_basis.y.normalized()
		body.constant_force=-body.up*body.mass*9.81
		body.max_contacts_reported=2
		body.angular_damp=.39
		body.linear_damp=.07
		body.physics_material_override=material
		body.shape_owner_add_shape(body.create_shape_owner(body),shape)
		var side:float=scar.side
		body.transform=Transform3D(Basis(Vector3.BACK,heading),Vector3(p.x,p.y,.0355*side))
		var kick:=center.normalized()*rng.randf_range(.27,.88)
		var release:=rng.randf_range(.48,1.54) if i>0 else 1.35
		body.linear_velocity=global_basis*Vector3(kick.x,kick.y+.13,side*release)
		body.angular_velocity=global_basis*Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-.46,.46)).normalized()*rng.randf_range(8.,22.)
		add_child(body)
		if player:body.add_collision_exception_with(player)
		bodies.append(body)
		frames[i]=body.transform
	mesh=Fracture.new().chips(local_parts,scar.seed)
	glass=Fracture.finish(sheet.material_override)
	glass.render_priority=4
	glass.set_shader_parameter("loose",true)
	glass.set_shader_parameter("chip_frames",frames)
	material_override=glass

func advance(dt:float) -> bool:
	age+=dt
	if age>=LIFE:return false
	var changed:=false
	var contacts:=false
	for i in bodies.size():
		var chip:=bodies[i]
		if not landed and (chip.bounced or chip.resting):
			landed=true
			get_parent().chip_sound(chip.global_position)
		if chip.resting and seated[i]==0.:
			seated[i]=1.
			contacts=true
		var pose:=chip.transform
		if frames[i]!=pose:
			frames[i]=pose
			changed=true
	if changed:glass.set_shader_parameter("chip_frames",frames)
	if contacts:glass.set_shader_parameter("seated",seated)
	if age>1.48:glass.set_shader_parameter("age",age)
	return true
