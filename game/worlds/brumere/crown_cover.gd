extends RefCounted
## Continuous ambient masking from live stands, with a soft cast towards the
## same southeast bearing as weather.gd. No collider, sprite or screen decal.
const SIDE := 1024
const SCALE := 3
const BORDER := 10
const Species = preload("forest_species.gd")
var field := Image.create(SIDE,SIDE,false,Image.FORMAT_RGBA8)
var texture := ImageTexture.create_from_image(field)
var marks: Array[Image] = []
var patches := {}
var dirty := false

func _init() -> void:
	for scale:float in [.75,1.,1.32,1.64]:
		var stamp := Image.create(BORDER*2+1,BORDER*2+1,false,Image.FORMAT_RGBA8)
		for j in range(-BORDER,BORDER+1):
			for i in range(-BORDER,BORDER+1):
				var q := Vector2(i,j)*SCALE/scale
				var along := q.dot(Vector2(.649,.761))
				var across := q.dot(Vector2(-.761,.649))
				var contact := 1.-smoothstep(.6,5.3,q.length())
				var under := 1.-smoothstep(1.2,7.,Vector2(across,along*.7).length())
				var branch := 1.-smoothstep(.24,1.29,Vector2(across*.22,(along-10.1)*.113).length())
				var tone := maxf(.55*contact+.36*under,branch*.94)
				stamp.set_pixel(i+BORDER,j+BORDER,Color(1.,1.,1.,tone))
		marks.append(stamp)

func retire(k: Vector3i) -> void:
	if patches.erase(k): dirty=true

func record(k: Vector3i,batches: Dictionary) -> void:
	retire(k)
	var image: Image
	for kind in Species.KINDS:
		if not batches.has(kind): continue
		for group in batches[kind].values():
			for t:Transform3D in group:
				if not image:
					var edge := k.z/SCALE+2*BORDER
					image=Image.create(edge,edge,false,Image.FORMAT_RGBA8)
				var s:=t.basis.y.length()*(.79 if kind not in ["pine","scots"] else 1.)
				var stamp:=marks[clampi(roundi(s*3.2)-2,0,3)]
				var point:=Vector2i(roundi(t.origin.x/SCALE),roundi(t.origin.z/SCALE))
				image.blend_rect(stamp,Rect2i(Vector2i.ZERO,stamp.get_size()),point)
	if image:
		patches[k]=image
		dirty=true

func publish() -> void:
	if not dirty:return
	field.fill(Color.TRANSPARENT)
	for k:Vector3i in patches:
		var image:Image=patches[k]
		var p:=Vector2i(posmod(k.x/SCALE,SIDE)-BORDER,posmod(k.y/SCALE,SIDE)-BORDER)
		var mask:=Rect2i(Vector2i.ZERO,image.get_size())
		var dx:=SIDE if p.x<0 else (-SIDE if p.x+image.get_width()>SIDE else 0)
		var dy:=SIDE if p.y<0 else (-SIDE if p.y+image.get_height()>SIDE else 0)
		field.blend_rect(image,mask,p)
		if dx:field.blend_rect(image,mask,p+Vector2i(dx,0))
		if dy:field.blend_rect(image,mask,p+Vector2i(0,dy))
		if dx and dy:field.blend_rect(image,mask,p+Vector2i(dx,dy))
	texture.update(field)
	dirty=false
