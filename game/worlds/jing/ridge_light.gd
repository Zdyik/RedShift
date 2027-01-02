extends RefCounted
## World-space relief for slopes beyond the directional shadow cascades.
## Read only the vertices the terrain has already generated. A 4352 m
## half-width plan spans at most six 2048 m roots per axis, even when
## straddling the origin. Each root maps to a unique 128 by 128 page.
const PITCH := 16
const SIDE := 768
const METRES := PITCH*SIDE
var field:=Image.create(SIDE,SIDE,false,Image.FORMAT_RF)
var texture:=ImageTexture.create_from_image(field)
var dirty:=false

func record(tile:Vector3i,heights:PackedFloat32Array,segments:int)->void:
	var pad:=segments+3
	var count:=tile.z/PITCH
	var anchor:=Vector2i(posmod(tile.x,METRES)/PITCH,posmod(tile.y,METRES)/PITCH)
	# Zero offset at the shared (north,west) vertex. Adjacent tiles own
	# their positive edge. The sampler is addressed at texel centres.
	if count==segments:
		var page:=Image.create_from_data(pad,pad,false,Image.FORMAT_RF,heights.to_byte_array())
		field.blit_rect(page,Rect2i(1,1,count,count),anchor)
	elif count<segments:
		var skip:=segments/count
		for z in count:
			var row:=(1+z*skip)*pad+1
			for x in count:
				field.set_pixel(anchor.x+x,anchor.y+z,Color(heights[row+x*skip],0.,0.))
	else:
		# Coarse tiles are never the receiver's contact surface. Store a
		# bilinear estimate to avoid casting a staircase over a valley.
		var scale:=float(segments)/count
		var expanded:=PackedFloat32Array()
		expanded.resize(count*count)
		for z in count:
			var fz:=z*scale
			var row:=(1+int(fz))*pad+1
			var k:=z*count
			for x in count:
				var fx:=x*scale
				var a:=row+int(fx)
				expanded[k+x]=lerpf(
					lerpf(heights[a],heights[a+1],fx-int(fx)),
					lerpf(heights[a+pad],heights[a+pad+1],fx-int(fx)),fz-int(fz))
		var page:=Image.create_from_data(count,count,false,Image.FORMAT_RF,expanded.to_byte_array())
		field.blit_rect(page,Rect2i(0,0,count,count),anchor)
	dirty=true

func publish()->void:
	if not dirty:return
	texture.update(field)
	dirty=false
