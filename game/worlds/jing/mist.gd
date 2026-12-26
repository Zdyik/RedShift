extends MultiMeshInstance3D
## Drifts are indexed in world metres so that rebasing preserves each bank.
const TILE := 384
var photo := false
var mat := ShaderMaterial.new()
var last := Vector2i(999,999)
var offset := Vector2.INF

func _ready() -> void:
	mat.shader = preload("mist.gdshader")
	material_override = mat
	multimesh = MultiMesh.new()
	multimesh.mesh = QuadMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_period(0)

func set_period(period: int) -> void:
	if photo:
		mat.set_shader_parameter("cloud_tone",Color(["c2c8cd","d6b7a8","4e596c","d9dbd8"][period]))
		mat.set_shader_parameter("strength",[.15,.28,.21,.54][period])
		return
	mat.set_shader_parameter("cloud_tone",Color(["b9d2d6","ffb48e","475885","e6eee6"][period]))
	mat.set_shader_parameter("strength",[.84,.86,.72,1.27][period])

func plan(at: Vector2, world: Node3D) -> void:
	var key := Vector2i((at/TILE).round())
	if key == last and world.offset == offset: return
	last = key
	offset = world.offset
	var rng := RandomNumberGenerator.new()
	var bands := []
	for y in range(key.y-6,key.y+7):
		for x in range(key.x-6,key.x+7):
			var k := Vector2i(x,y)
			if k.distance_squared_to(key)>36: continue
			rng.seed = hash(k)+882765
			var p := (Vector2(k)+Vector2(rng.randf()-.5,rng.randf()-.5))*TILE
			var base: float = world.atlas.elevation(p)
			var w := rng.randf_range(320.,665.)
			var h := rng.randf_range(56.,136.)
			var altitude := base+rng.randf_range(32.,146.)
			var site: Dictionary = world.atlas.sites[world.atlas.cell(p)]
			if site.city>=0 and p.distance_to(site.pos)<620.: altitude = world.atlas.site_y(site)+47.
			bands.append([p,altitude,w,h,rng.randf(),rng.randf_range(.43,.91)])
			if rng.randf() < .51:
				bands.append([p+Vector2(173,32),altitude+127.,w*.87,h*.73,rng.randf(),.67])
	if at.length() < 2100.:
		for i in 13:
			var angle := i*2.4
			bands.append([Vector2(-112+104.*sin(angle),286.+86.*cos(angle)),52.+i*5.1,
				92.+60.*absf(sin(i)),20.+8.*cos(i),i*.13,.63])
	multimesh.instance_count = bands.size()
	for i in bands.size():
		var b: Array = bands[i]
		var p: Vector2 = b[0]-offset
		var turn := Basis.from_scale(Vector3(b[2],b[3],b[2]))
		multimesh.set_instance_transform(i,Transform3D(turn,Vector3(p.x,b[1],p.y)))
		multimesh.set_instance_custom_data(i,Color(b[4],b[5],0.))
