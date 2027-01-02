extends RefCounted
## The tree court and the floating gardens have their own level beds.
## The normal terrain population excludes these spaces. Keep one instance
## batch per species, with wet growth alongside, never across, each spillway.
const Plants = preload("wilds_plants.gd")
const GOLDEN := 2.39996323
var plants := Plants.new()

func _init() -> void:
	plants.set_photo(true)

func open_soil(p: Vector2, scale_m: float) -> bool:
	var r := p.length()
	if scale_m==0.:
		# The old tree, its ritual circle, incense table and approach.
		return r>4.65 and r<27. and not (absf(p.x)<5.1 and p.y>8.) and not (
			p.dot(Vector2(.70,-.714))>6. and absf(p.dot(Vector2(.714,.70)))<2.9)
	if r>23.1*scale_m: return false
	if is_equal_approx(scale_m,.72):
		# Two side halls and their bridge landings.
		if absf(p.y)<3. or (absf(p.x)<11.75 and absf(p.y+3.)<7.74): return false
		# Paved incense court and the paths around the corner columns.
		if p.y>0. and p.y<11.34 and r<15.74 and absf(p.x)<(13.83 if p.y<7. else 12.48): return false
		if r<10.: return false
	elif scale_m==1.:
		if r<12. or absf(p.x)<4.61 or absf(p.y)<3.8: return false
		if absf(absf(p.x)-15.)<4.45 and absf(p.y-1.)<4.45: return false
		if absf(p.x)<6. and p.y<0.: return false
	elif scale_m>1.:
		if absf(p.x)<17.6 and absf(p.y)<11.7: return false
	elif absf(p.x)<5.7 and absf(p.y)<5.7:
		return false
	var spill := Vector2(-6.,23.6)*scale_m
	if is_equal_approx(scale_m,.72): spill=Vector2(5.,16.2)
	elif scale_m==1.: spill=Vector2(signf(p.x)*14.,19.6)
	var nearest := Geometry2D.get_closest_point_to_segment(p,spill*.48,spill)
	return p.distance_to(nearest)>1.93

func layout(group: Node3D, scale_m: float, seeds: PackedVector2Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed=3077+roundi(scale_m*108)+roundi(group.position.x)
	var runs := {}
	var giant := scale_m==0.
	var count := (155 if giant else (149 if scale_m>=1. else 89))
	for j in range(count+seeds.size()):
		var angle := j*GOLDEN+.27*sin(j*.44)
		var radius := rng.randf_range(4.8,23.) if giant else scale_m*rng.randf_range(12.,22.7)
		var tree := j<seeds.size()
		var centre := seeds[j] if tree else Vector2.from_angle(angle)*radius
		var lush := rng.randf()
		var cover := smoothstep(.07,.91,lush+.28*float(tree))
		var family := Plants.BRAKE if tree or (giant and radius<9.) else Plants.ROSETTE
		if lush<.26: family=Plants.SHINGLE
		elif lush>.82: family=Plants.BRUSH
		for n in (9 if tree else 6):
			var offset := Vector2.from_angle(n*GOLDEN+angle)*(.28+sqrt(n)*rng.randf_range(.31,.84))
			var q := centre+offset
			if not open_soil(q,scale_m): continue
			var kind := family if n==0 else (Plants.HERBS if n%2==0 else Plants.SEDGE)
			if n==1 and lush>.46: kind=Plants.BRAKE
			if not runs.has(kind): runs[kind]=[]
			var age := rng.randf()
			var size := (.49+.46*age)*(.84+.31*cover)
			if kind==Plants.HERBS: size*=1.28
			if kind==Plants.SHINGLE: size*=.68
			var frame := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,size*(.76+.36*cover),size))
			var ink := Color(1.12,1.,.73).lerp(Color(.57,.88,.82),cover)
			ink.a = -3.-age
			if kind==Plants.SHINGLE: ink=Color(1.,1.,1.,age)
			runs[kind].append([Transform3D(frame,Vector3(q.x,0.,q.y)),ink])
	return runs

func dress(group: Node3D, scale_m: float, seeds: PackedVector2Array) -> void:
	var runs := layout(group,scale_m,seeds)
	for kind in runs:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=plants.mesh(kind,0)
		mm.instance_count=runs[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,runs[kind][i][0])
			mm.set_instance_custom_data(i,runs[kind][i][1])
		var draw:= MultiMeshInstance3D.new()
		draw.name="ShrineGrowth%d"%kind
		draw.multimesh=mm
		draw.visibility_range_end=84.
		group.add_child(draw)
