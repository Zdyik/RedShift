extends MultiMeshInstance3D
## Find the strongest deflected jet on each side of the surveyed boulders.
## Created with the bubble batch only when a lens enters the side channel.
const Reach = preload("gorge.gd")
const FIELD: Image = preload("nature/outcrop/rapid_field.res")
const OCTA := [0,2,4, 0,4,3, 0,3,5, 0,5,2, 1,4,2, 1,3,4, 1,5,3, 1,2,5]

const FACES: Image = preload("gorge_faces.res")

static func face(q: Vector2) -> float:
	var texel := Vector2i(((q+Vector2(6.4,18.))*40.).floor())
	if texel.x<0 or texel.y<0 or texel.x>=512 or texel.y>=1440: return -1.2
	return FACES.get_pixel(texel.x,texel.y).r

func _shoulders() -> PackedColorArray:
	# Scan from the open stream toward the actual triangulated rock.
	# Keep one upstream impact and the two fastest glancing jets. Store
	# their outward normals, not a fixed left/right spray direction.
	var sources := PackedColorArray()
	for rock: Vector4 in Reach.ROCKS:
		if absf(rock.x)>4.5: continue
		var centre := Vector2(rock.x,rock.y)
		for sector in [-1,0,1]:
			var jet := Vector2.ZERO
			var orientation := 0.
			var peak := .59
			for j in 6:
				var normal := Vector2.UP.rotated(sector*1.09+(j-2.5)*.129)
				var distance_m := rock.z*1.03
				var point := centre+normal*distance_m
				var datum := -.011*point.y
				if face(point)>datum: continue
				while distance_m>.05 and face(point)<datum-.018:
					distance_m-=.025
					point=centre+normal*distance_m
				if distance_m<=.05: continue
				point+=normal*.048
				var feed := Reach.sample(FIELD,point+normal*.22-Vector2(0.,.16))
				var v := Vector2(feed.r,feed.g)
				var impact := maxf(.0,-v.dot(normal))
				var score := .34*impact+.31*v.length()+.56*feed.a
				if feed.g>.32 and score>peak and face(point)<datum+.025:
					peak=score
					jet=point
					orientation=normal.angle()
			if jet!=Vector2.ZERO:
				sources.append(Color(jet.x,jet.y,clampf(peak/2.24,.37,1.),orientation))
	return sources

func build(field: Texture2D,fine: bool) -> void:
	var verts := PackedVector3Array()
	var tags := PackedVector2Array()
	var ids := PackedInt32Array()
	# Two thin, curved sheets. Each triangle ages on the same trajectory
	# as detached drops, with a short independently phased launch window.
	var cols := 14 if fine else 8
	var rows := 12 if fine else 8
	for lobe in (2 if fine else 1):
		for j in rows+1:
			for i in cols+1:
				var k := verts.size()
				verts.append(Vector3(float(i)/cols,float(j)/rows,0.))
				tags.append(Vector2(lobe+1,0.))
				if i<cols and j<rows:
					var across := k+cols+1
					ids.append_array(PackedInt32Array([k,k+1,across,k+1,across+1,across]))
	for drop in (122 if fine else 42):
		var k := verts.size()
		for v in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			verts.append(v)
			tags.append(Vector2(drop+1,1.))
		for n in OCTA: ids.append(k+n)
		# The heavier drops carry enough energy to leave a returning
		# crown of bubbles. Share their launch ID and impact time.
		if drop%3==0 and drop<91:
			k=verts.size()
			for x: float in [-1.,1.]:
				for z: float in [-1.,1.]:
					verts.append(Vector3(x,0.,z))
					tags.append(Vector2(drop+1,2.))
			ids.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
			# Secondary ejecta share both the initial drop ID and the
			# impact solve. Only the largest parcels kick up satellites.
			if fine and drop%9==0:
				for lobe in 2:
					k=verts.size()
					for v in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
						verts.append(v)
						tags.append(Vector2(drop+1,3.+lobe))
					for n in OCTA: ids.append(k+n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=tags
	arrays[Mesh.ARRAY_INDEX]=ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader=preload("river_bursts.gdshader")
	mat.set_shader_parameter("rapid_field",field)
	mat.set_shader_parameter("rock_heights",ImageTexture.create_from_image(FACES))
	mat.render_priority=-14
	material_override=mat
	var jets := _shoulders()
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=mesh
	multimesh.instance_count=jets.size()
	for i in jets.size():
		multimesh.set_instance_transform(i,Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i,jets[i])
	custom_aabb=AABB(Vector3(-14.,-1.,-24.),Vector3(28.,3.,48.))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
