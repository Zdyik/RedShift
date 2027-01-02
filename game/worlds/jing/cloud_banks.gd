extends RefCounted
## Same seamless 3D field for the sky and the depths between the islands.
## R is the cumulus envelope. G is the smaller-scale erosion field.
const SLICES:Image=preload("materials/cloud_billows.res")
static var _field:ImageTexture3D

static func billows()->ImageTexture3D:
	if _field:return _field
	var n:=SLICES.get_width()
	var planes:Array[Image]=[]
	for z in n:
		planes.append(SLICES.get_region(Rect2i(0,n*z,n,n)))
	var volume:=ImageTexture3D.new()
	var result:=volume.create(Image.FORMAT_RG8,n,n,n,false,planes)
	if result!=OK:
		push_error("Cannot create Jinglan cloud field (%s)"%error_string(result))
		return null
	_field=volume
	return _field
