extends RefCounted
## Near-field forest litter and indirect occlusion. All distances in atlas
## metres. A 256 m torus cannot alias inside the 43 m sample radius because
## near district centres stop at 110 m, including the 24 m planning interval.
const PERIOD := 256
const PPM := 4
const PX := PERIOD*PPM
const TRUNKS := ["banyan","dawn_redwood","hackberry","juniper","pine","maple","willow","blossom","jl_tree","bamboo"]
const Log = preload("windfall.gd")
var logs := Log.new()
var root_contacts := preload("trees/root_contacts.gd").new()
var stamps: Array[Image] = []
var image := Image.create(PX,PX,false,Image.FORMAT_RGBA8)
var cache: ImageTexture
var dirty := false
var hot := {}
var cobbles := {}
var version := 0

func setup(terrain) -> void:
	# R is sky shelter, G proximity to solid wood/stone and B fallen leaf
	# coverage. Evergreen colonies leave a deeper needle bed than broadleaf.
	# A banyan shelters ground well beyond its trunk. Its skirt falls off
	# faster toward the branch tips, leaving sun pockets along the margin.
	for family in 4:
		for width in [.72,1.,1.36]:
			var r := roundi(width*[3.9,3.53,1.29,7.9][family]*PPM)
			var stamp := Image.create(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
			for y in range(-r,r+1):
				for x in range(-r,r+1):
					var d := Vector2(x,y).length()/r
					var root := exp(-d*d*(6. if family==2 else (87. if family==3 else 37.)))
					var curtain := 1.-smoothstep(.0,1.,d)
					if family==3:
						curtain=1.-smoothstep(.06,1.,d+.073*d*sin(atan2(y,x)*7.+d*3.))
					var weight := maxf(root,curtain*.82)
					var shade := .22 if family==2 else 1.
					var deadleaf := .97 if family in [1,3] else (.46 if family==0 else .15)
					stamp.set_pixel(r+x,r+y,Color(shade,root,deadleaf,weight))
			stamps.append(stamp)
	image.fill(Color.BLACK)
	cache = ImageTexture.create_from_image(image)
	terrain.surface.set_shader_parameter("woodland",cache)
	for layer in [terrain.groundcover.tuft,terrain.groundcover.silhouette,terrain.groundcover.midslope]:
		layer.surface_get_material(0).set_shader_parameter("woodland",cache)

func record(key: Vector2i,start: Vector2,node: Node3D,atlas,ground,batches: Dictionary) -> void:
	cobbles.erase(key)
	var marks := PackedVector3Array()
	var trees := PackedVector3Array()
	var site: Dictionary = atlas.sites[atlas.cell(start+Vector2(32.,32.))]
	for group: Array in batches.values():
		var kind: String = group[0]
		if kind not in TRUNKS and kind!="rock": continue
		for pose: Transform3D in group[2]:
			var at := start+Vector2(pose.origin.x,pose.origin.z)
			if kind=="banyan": root_contacts.record(at,pose,group[1],ground)
			var local: Vector2 = (at-site.pos).abs()
			if maxf(local.x,local.y)<(501. if site.city>=0 else 72.): continue
			var size := pose.basis.y.length()
			var code := 6 if kind=="rock" else (0 if kind in ["pine","bamboo","dawn_redwood","juniper"] else 3)
			if kind=="banyan": code=9
			code += 0 if size<.89 or kind=="jl_tree" else (2 if size>1.21 else 1)
			marks.append(Vector3(at.x,at.y,code))
			if kind!="rock" and kind!="bamboo": trees.append(Vector3(at.x,at.y,size))
	logs.populate(key,start,node,site,atlas,ground,trees,marks)
	hot[key] = marks
	dirty = true

func retire(key: Vector2i) -> void:
	cobbles.erase(key)
	if hot.erase(key): dirty = true

func record_cobbles(key: Vector2i,start: Vector2,marks: PackedVector3Array) -> void:
	var absolute := PackedVector3Array()
	for p in marks:
		if p.z<.09: continue
		absolute.append(Vector3(p.x+start.x,p.y+start.y,p.z))
	cobbles[key]=absolute
	dirty=true

func _stamp_cobbles(marks: PackedVector3Array) -> void:
	# Reuse the unused alpha of the existing RGBA torus. The RGB channels
	# remain intact. Fertile soil is 1, a solid footprint 0, and the linear
	# sampler interpolates the narrow root zone between them.
	for p in marks:
		var x := p.x*PPM
		var y := p.y*PPM
		var r := (p.z+.105)*PPM
		for v in range(ceili(y-r),floori(y+r)+1):
			var span := sqrt(maxf(0.,r*r-(v-y)*(v-y)))
			var j := posmod(v,PX)
			for u in range(ceili(x-span),floori(x+span)+1):
				var i := posmod(u,PX)
				var c := image.get_pixel(i,j)
				c.a=0.
				image.set_pixel(i,j,c)

func publish() -> void:
	if not dirty: return
	root_contacts.publish()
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
	# Apply after blending the canopy. A neighbouring tree must not
	# overwrite the exclusion mask of another tile.
	for key in keys:
		if cobbles.has(key): _stamp_cobbles(cobbles[key])
	cache.update(image)
