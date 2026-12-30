extends RefCounted
## Near-field forest litter and indirect occlusion. All distances in atlas
## metres. A 256 m torus cannot alias inside the 43 m sample radius because
## near district centres stop at 110 m, including the 24 m planning interval.
const PERIOD := 256
const PPM := 4
const PX := PERIOD*PPM
const TRUNKS := ["pine","maple","willow","blossom","jl_tree","bamboo"]
const Log = preload("windfall.gd")
var logs := Log.new()
var stamps: Array[Image] = []
var image := Image.create(PX,PX,false,Image.FORMAT_RGBA8)
var cache: ImageTexture
var dirty := false
var hot := {}
var version := 0

func setup(terrain) -> void:
	# R is sky shelter, G proximity to solid wood/stone and B fallen leaf
	# coverage. Evergreen colonies leave a deeper needle bed than broadleaf.
	for family in 3:
		for width in [.72,1.,1.36]:
			var r := roundi(width*[3.9,3.53,1.29][family]*PPM)
			var stamp := Image.create(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
			for y in range(-r,r+1):
				for x in range(-r,r+1):
					var d := Vector2(x,y).length()/r
					var root := exp(-d*d*(6. if family==2 else 37.))
					var curtain := 1.-smoothstep(.0,1.,d)
					var weight := maxf(root,curtain*.82)
					var shade := .22 if family==2 else 1.
					var deadleaf := .97 if family==1 else (.46 if family==0 else .15)
					stamp.set_pixel(r+x,r+y,Color(shade,root,deadleaf,weight))
			stamps.append(stamp)
	image.fill(Color.BLACK)
	cache = ImageTexture.create_from_image(image)
	terrain.surface.set_shader_parameter("woodland",cache)
	for layer in [terrain.groundcover.tuft,terrain.groundcover.midslope]:
		layer.surface_get_material(0).set_shader_parameter("woodland",cache)

func record(key: Vector2i,start: Vector2,node: Node3D,atlas,ground,batches: Dictionary) -> void:
	var marks := PackedVector3Array()
	var trees := PackedVector3Array()
	var site: Dictionary = atlas.sites[atlas.cell(start+Vector2(32.,32.))]
	for group: Array in batches.values():
		var kind: String = group[0]
		if kind not in TRUNKS and kind!="rock": continue
		for pose: Transform3D in group[2]:
			var at := start+Vector2(pose.origin.x,pose.origin.z)
			var local: Vector2 = (at-site.pos).abs()
			if maxf(local.x,local.y)<(501. if site.city>=0 else 72.): continue
			var size := pose.basis.y.length()
			var code := 6 if kind=="rock" else (0 if kind in ["pine","bamboo"] else 3)
			code += 0 if size<.89 or kind=="jl_tree" else (2 if size>1.21 else 1)
			marks.append(Vector3(at.x,at.y,code))
			if kind!="rock" and kind!="bamboo": trees.append(Vector3(at.x,at.y,size))
	logs.populate(key,start,node,site,atlas,ground,trees,marks)
	hot[key] = marks
	dirty = true

func retire(key: Vector2i) -> void:
	if hot.erase(key): dirty = true

func publish() -> void:
	if not dirty: return
	dirty = false
	version += 1
	image.fill(Color.BLACK)
	# Fixed order keeps the blend identical after leaving and returning.
	var keys := hot.keys()
	keys.sort()
	for key in keys:
		var marks: PackedVector3Array = hot[key]
		for p in marks:
			var stamp := stamps[int(p.z)]
			var rect := Rect2i(Vector2i.ZERO,stamp.get_size())
			var at := Vector2i(posmod(roundi(p.x*PPM),PX),posmod(roundi(p.y*PPM),PX))-rect.size/2
			image.blend_rect(stamp,rect,at)
			var dx := PX if at.x<0 else (-PX if at.x+rect.size.x>PX else 0)
			var dy := PX if at.y<0 else (-PX if at.y+rect.size.y>PX else 0)
			if dx: image.blend_rect(stamp,rect,at+Vector2i(dx,0))
			if dy: image.blend_rect(stamp,rect,at+Vector2i(0,dy))
			if dx and dy: image.blend_rect(stamp,rect,at+Vector2i(dx,dy))
	cache.update(image)
