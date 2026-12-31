extends RefCounted
## Beyond the last shadow cascade, project the filtered canopy footprint
## onto the actual ground. Each 64 m owner caches 32 pixels plus a border.
const SIZE := 1024
const PAD := 5
const WIDTH := 32+2*PAD
var tiles := {}
var stamps: Array[Image] = []
var field := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
var texture := ImageTexture.create_from_image(field)
var dirty := false

func _init() -> void:
	for r: float in [1.53,2.1,2.9,3.64]:
		var stamp := Image.create(2*PAD+1,2*PAD+1,false,Image.FORMAT_RGBA8)
		for y in range(-PAD,PAD+1):
			for x in range(-PAD,PAD+1):
				var d := Vector2(x,y).length()/r
				var mask := 1.-smoothstep(.14,1.29,d)
				stamp.set_pixel(x+PAD,y+PAD,Color(1.,1.,1.,mask))
		stamps.append(stamp)

func retire(key: Vector2i) -> void:
	if tiles.erase(key): dirty = true

func record(key: Vector2i,batches: Dictionary) -> void:
	retire(key)
	var layer: Image
	for group: Array in batches.values():
		var kind: String = group[0]
		if kind not in ["banyan","dawn_redwood","hackberry","juniper","pine","willow","maple","blossom","jl_tree","bamboo","sapling","rock"]: continue
		for pose: Transform3D in group[2]:
			if not layer: layer = Image.create(WIDTH,WIDTH,false,Image.FORMAT_RGBA8)
			var size := pose.basis.y.length()
			var rank := 0 if kind in ["rock","sapling","bamboo"] else (1 if size<.93 else (2 if size<1.33 else 3))
			var at := Vector2i(roundi(pose.origin.x*.5),roundi(pose.origin.z*.5))
			layer.blend_rect(stamps[rank],Rect2i(0,0,2*PAD+1,2*PAD+1),at)
	if not layer: return
	tiles[key] = layer
	dirty = true

func publish() -> void:
	if not dirty: return
	field.fill(Color.TRANSPARENT)
	for key: Vector2i in tiles:
		var at := Vector2i(posmod(key.x*32,SIZE),posmod(key.y*32,SIZE))-Vector2i(PAD,PAD)
		var dx := SIZE if at.x<0 else (-SIZE if at.x+WIDTH>SIZE else 0)
		var dy := SIZE if at.y<0 else (-SIZE if at.y+WIDTH>SIZE else 0)
		var rect := Rect2i(0,0,WIDTH,WIDTH)
		field.blend_rect(tiles[key],rect,at)
		if dx: field.blend_rect(tiles[key],rect,at+Vector2i(dx,0))
		if dy: field.blend_rect(tiles[key],rect,at+Vector2i(0,dy))
		if dx and dy: field.blend_rect(tiles[key],rect,at+Vector2i(dx,dy))
	texture.update(field)
	dirty = false
