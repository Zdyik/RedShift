extends SceneTree
## Offline material conversion. Input maps are numeric data in scan space.
## RG = signed residual slope, B = centred roughness, A = slope second moment.
const N:=1024
const FILE:="res://shaders/finish_detail.res"
const SOURCES:=[
	# Only the fine pores. Tile joints from marble_01 would cross the carved coping.
	["assets/surfaces/concrete_floor","1k"],
	["assets/surfaces/worn_rock_natural_01","1k"],
	["assets/surfaces/wood_table_worn","1k"],
	["assets/surfaces/metal_plate_02","1k"],
	["worlds/jing/materials/forest/marble_cliff_03","2k"]]

func _initialize()->void:call_deferred("run")

func source(row:Array,channel:String)->Image:
	var name_:="res://%s_%s_%s.jpg"%[row[0],channel,row[1]]
	var img:=Image.load_from_file(ProjectSettings.globalize_path(name_))
	if img.get_width()!=N:img.resize(N,N,Image.INTERPOLATE_LANCZOS)
	return img

func coarse(input:Image)->Image:
	var low:=input.duplicate() as Image
	low.resize(32,32,Image.INTERPOLATE_TRILINEAR)
	low.resize(N,N,Image.INTERPOLATE_CUBIC)
	return low

func build(layer:int)->Image:
	var row:Array=SOURCES[layer]
	var normals:=source(row,"nor_gl")
	var rough:=source(row,"arm" if layer==4 else "rough")
	var low_n:=coarse(normals)
	var low_r:=coarse(rough)
	var channel:=1 if layer==4 else 0
	var avg:=0.
	var rr:=0.
	var power:=0.
	for y in range(0,N,4):
		for x in range(0,N,4):
			var r:float=rough.get_pixel(x,y)[channel]
			avg+=r
			rr+=r*r
			var d:=normals.get_pixel(x,y)-low_n.get_pixel(x,y)
			power+=d.r*d.r+d.g*d.g
	var inv:=16./(N*N)
	avg*=inv
	var stdev:=sqrt(maxf(.0,rr*inv-avg*avg))
	var rms:=sqrt(power*inv)
	# Keep the scan's fine scratches, suppress the scale and lighting
	# bias of the sample. Do not normalise away quiet polished areas.
	var gain:=minf(6.,.19/maxf(stdev,.002))
	var strength:=minf(7.,.23/maxf(rms,.001))
	print(row[0]," rough mean ",avg," deviation ",stdev," slope ",rms)
	var img:=Image.create(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var r:float=rough.get_pixel(x,y)[channel]
			var high:=r-lerpf(avg,low_r.get_pixel(x,y)[channel],.65)
			var d:=normals.get_pixel(x,y)-low_n.get_pixel(x,y)
			var slope:=Vector2(d.r,d.g)*strength
			slope=slope.limit_length(.985)
			img.set_pixel(x,y,Color(.5+.5*slope.x,.5+.5*slope.y,clampf(.5+gain*high,0.,1.),slope.length_squared()))
	img.generate_mipmaps()
	return img

func run()->void:
	if not RenderingServer.get_rendering_device():quit(1);return
	var layers:Array[Image]=[]
	for i in SOURCES.size():layers.append(build(i))
	var tex:=Texture2DArray.new()
	if tex.create_from_images(layers)!=OK or ResourceSaver.save(tex,FILE,ResourceSaver.FLAG_COMPRESS)!=OK:
		printerr("FAIL texture save")
		quit(1)
		return
	var saved:=ResourceLoader.load(FILE,"Texture2DArray",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
	for i in layers.size():
		if not saved or not saved.has_mipmaps() or saved.get_layer_data(i).get_data()!=layers[i].get_data():
			printerr("FAIL linear image round trip ",i)
			quit(1)
			return
	print("PASS ",saved.get_layers()," finishes, ",layers[0].get_mipmap_count()+1," levels")
	quit()
