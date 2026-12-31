extends SceneTree
## Consume tools/spring_flow.cpp output. The one image contains two adjacent
## fields, each sampled with a half-texel guard. No import plugin needed.
const SIZE := Vector2i(128,240)
const DEST := "res://worlds/jing/spring_flow.res"

func read_cell(image:Image,p:Vector2) -> Color:
	var g:=(p+Vector2(2.,7.5))*32.-Vector2(.5,.5)
	g=g.clamp(Vector2.ZERO,Vector2(126.99,238.99))
	var c:=Vector2i(g)
	var t:=g-Vector2(c)
	var a:=image.get_pixel(c.x,c.y).lerp(image.get_pixel(c.x+1,c.y),t.x)
	var b:=image.get_pixel(c.x,c.y+1).lerp(image.get_pixel(c.x+1,c.y+1),t.x)
	return a.lerp(b,t.y)

# Trace the mean current in 1/120 s midpoint steps. A path starts in
# aerated water and ends at a dry cell, the brink or after 1.6 seconds.
func trace(image:Image) -> Image:
	var rng:=RandomNumberGenerator.new()
	rng.seed=1802
	var tracks:=Image.create_empty(96,768,false,Image.FORMAT_RGBAH)
	for i in tracks.get_height():
		var p:=Vector2.ZERO
		for attempt in 50:
			p=Vector2(rng.randf_range(-1.14,1.14),rng.randf_range(-7.19,-.37))
			var cell:=read_cell(image,p)
			var white:=image.get_pixel(int((p.x+2.)*32),int((p.y+7.5)*32)+240)
			if cell.a>.045 and white.r+white.g>rng.randf_range(.23,1.1):break
		var end:=0
		for j in tracks.get_width():
			if p.y>-.02 or p.y< -7.5 or absf(p.x)>1.92:break
			var flow:=read_cell(image,p)
			if flow.a<.018:break
			tracks.set_pixel(j,i,Color(p.x,p.y,flow.g,flow.b))
			end=j+1
			for k in 2:
				var a:=read_cell(image,p)
				var b:=read_cell(image,p+Vector2(a.g,a.b)/240.)
				p+=Vector2(b.g,b.b)/120.
		# Repeat the final coordinate. Fading speed suppresses the stationary tail.
		for j in range(end,tracks.get_width()):
			tracks.set_pixel(j,i,Color(p.x,p.y,0.,0.))
	return tracks

func _initialize() -> void:
	var input:=FileAccess.open("res://../qa/liquids5/spring.bin",FileAccess.READ)
	var bytes:=SIZE.x*SIZE.y*2*16
	if not input or input.get_length()!=bytes+12*5*4:
		printerr("Incomplete spring field")
		quit(1)
		return
	var image:=Image.create_from_data(SIZE.x,SIZE.y*2,false,Image.FORMAT_RGBAF,input.get_buffer(bytes))
	var rocks:=input.get_buffer(12*5*4).to_float32_array()
	image.convert(Image.FORMAT_RGBAH)
	image.set_meta("rocks",rocks)
	image.set_meta("tracks",trace(image))
	var err:=ResourceSaver.save(image,DEST,ResourceSaver.FLAG_COMPRESS)
	print("Spring field ",error_string(err),"  ",image.get_size(),"  rocks ",rocks.size()/5)
	quit(0 if err==OK else 1)
