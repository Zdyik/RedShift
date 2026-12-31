extends SceneTree
## Offline only. Run -- export, then qa/bake_leaf_visibility.exe qa/jing_leaf 64,
## then -- pack. The silhouettes share the rasterizer used by Brumere.
## Use -- verify to check the finished table without the offline inputs.
const Light=preload("crown_light.gd")
const Flora=preload("../flora.gd")
const Banyan=preload("banyan.gd")
const OUT:="res://../qa/jing_leaf/"
const TARGET:="res://worlds/jing/trees/crown_light.res"
const MATERIALS:="res://worlds/jing/materials/"
var garden:=Flora.new()
var fig:=Banyan.new()
var entries:={}
var samples:=PackedByteArray()

func _initialize()->void:
	call_deferred("run")

func run()->void:
	garden.set_photo(true)
	samples.resize(Light.WIDTH) # Row zero is reserved for unbaked draws.
	var args:=OS.get_cmdline_user_args()
	var exporting:="export" in args
	var checking:="verify" in args
	if not exporting and not checking and "pack" not in args:
		quit(1)
		return
	var table:=load(TARGET) as Light if checking else null
	if checking and (not table or not table.visibility or table.visibility.get_width()!=Light.WIDTH):
		quit(1)
		return
	var names:FileAccess
	if exporting:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		if not _masks():
			quit(1)
			return
		names=FileAccess.open(OUT+"trees.txt",FileAccess.WRITE)
	for kind in Flora.WholeTree.SPECIES+Flora.Native.TYPES+["banyan"]:
		for style in 3:
			for lod in 2:
				var key:="%s_%d_%d"%[kind,style,lod]
				var mesh:ArrayMesh=fig.mesh(style,lod) if kind=="banyan" else garden.mesh(kind,style,lod)
				var surface:=1 if kind=="banyan" else 0
				if checking:
					if not _verify(table,key,mesh,surface,kind,style,lod):
						printerr("Invalid crown table ",key)
						quit(1)
						return
					continue
				var data:=mesh.surface_get_arrays(surface)
				if exporting:
					_write_mesh(key,data,mesh if surface else null)
					names.store_line(key)
				elif not _pack(key,data):
					printerr("Stale or missing geometry ",key)
					quit(1)
					return
	if checking:
		print("Jinglan crown light validated ",table.ranges.size()," prototypes")
		quit()
		return
	elif exporting:
		names.close()
	else:
		_save()
		return
	print("Jinglan crowns ready for transfer")
	quit()

func _verify(table:Light,key:String,mesh:ArrayMesh,surface:int,kind:String,style:int,lod:int)->bool:
	if not table.ranges.has(key): return false
	var entry:Vector3i=table.ranges[key]
	var base:=entry.x*Light.WIDTH
	if base<Light.WIDTH or base+entry.y>table.visibility.get_height()*Light.WIDTH: return false
	var row=table.bind(mesh,kind,style,lod,surface)
	var finish:=mesh.surface_get_material(surface) as ShaderMaterial
	var image:=finish.get_shader_parameter("crown_light") as Texture2D
	if row!=entry.x or not image or image.get_size()!=Vector2(table.visibility.get_size()): return false
	var texels:=table.visibility.get_data().slice(base,base+entry.y)
	var low:=255
	var high:=0
	for value in texels:
		low=mini(low,value)
		high=maxi(high,value)
	return high-low>75

func _masks()->bool:
	var f:=FileAccess.open(OUT+"masks.bin",FileAccess.WRITE)
	var images:Array[Image]=[]
	for name in ["canopy_detail/LeafSet024_2K-JPG_Opacity","canopy_detail/LeafSet027_2K-JPG_Opacity",
			"forest/island_tree_02_leaves_alpha_1k","forest/pine_tree_01_twig_alpha_1k",
			"botany/island_tree_03_leaves_alpha_1k"]:
		var img:=Image.load_from_file(ProjectSettings.globalize_path(MATERIALS+name+".jpg"))
		if img==null or img.is_empty(): return false
		img.convert(Image.FORMAT_L8)
		images.append(img)
	var extra:=images.pop_back() as Image
	var atlas:=Image.create(1024,2048,false,Image.FORMAT_L8)
	atlas.blit_rect(images[2],Rect2i(0,0,1024,1024),Vector2i.ZERO)
	atlas.blit_rect(extra,Rect2i(0,0,1024,1024),Vector2i(0,1024))
	images[2]=atlas
	for img in images:
		f.store_32(img.get_width())
		f.store_32(img.get_height())
		f.store_buffer(img.get_data())
	var bough:Image=preload("bough_atlas.res").get_image()
	if not bough or bough.get_width()!=1024:
		printerr("Use a rendering device for the packed branch image")
		return false
	bough.clear_mipmaps()
	bough.convert(Image.FORMAT_RGBA8)
	var raw:=bough.get_data()
	var cut:=PackedByteArray()
	cut.resize(1024*1024)
	for i in cut.size(): cut[i]=raw[4*i+3]
	f.store_32(1024)
	f.store_32(1024)
	f.store_buffer(cut)
	return true

func _write_mesh(key:String,data:Array,tree:ArrayMesh)->void:
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var hardwood:=key.begins_with("hackberry")
	# Remap only this offline copy into the five mask slots. Zero is opaque.
	for i in tags.size():
		var t:=tags[i].x
		var mode:=0.
		if tree: mode=1. if t>1.5 else 12.
		elif (t>4.5 and t<5.36) or (t>10.1 and t<10.5):
			mode=8. if t>10.3 or (t>5.1 and t<5.36) else 12.
		elif t>9.5:
			mode=7.
			uv[i].y=uv[i].y*.5+(.5 if hardwood else 0.)
		elif t>3.5 and t<4.5: mode=4.
		elif t>2.5 and t<3.5: mode=1.
		tags[i]=Vector2(mode,0.)
	if tree:
		var bark:=tree.surface_get_arrays(0)
		var stem:PackedInt32Array=bark[Mesh.ARRAY_INDEX]
		for i in stem.size(): stem[i]+=points.size()
		ids.append_array(stem)
		points.append_array(bark[Mesh.ARRAY_VERTEX])
		uv.resize(points.size())
		tags.resize(points.size())
	var f:=FileAccess.open(OUT+key+".mesh",FileAccess.WRITE)
	f.store_32(points.size())
	f.store_32(ids.size())
	f.store_buffer(points.to_byte_array())
	f.store_buffer(uv.to_byte_array())
	f.store_buffer(tags.to_byte_array())
	f.store_buffer(ids.to_byte_array())

func _pack(key:String,data:Array)->bool:
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var mesh:=FileAccess.open(OUT+key+".mesh",FileAccess.READ)
	if not mesh: return false
	var count:=mesh.get_32()
	if count<points.size() or mesh.get_32()<ids.size(): return false
	if mesh.get_buffer(points.size()*12)!=points.to_byte_array(): return false
	mesh.seek(8+count*28)
	if mesh.get_buffer(ids.size()*4)!=ids.to_byte_array(): return false
	var values:=FileAccess.get_file_as_bytes(OUT+key+".vis")
	if values.size()!=count*4: return false
	var base:=samples.size()
	entries[key]=Vector3i(base/Light.WIDTH,points.size(),ids.size())
	samples.resize(base+ceili(points.size()/float(Light.WIDTH))*Light.WIDTH)
	# Hemispherical light with a short-range penalty for close and layered
	# foliage. Keep indirect light under even the densest canopy at runtime.
	for i in points.size():
		var sky:=values[i*4]
		var ground:=values[i*4+1]
		var contact:=values[i*4+2]
		var layers:=maxf(0.,2.*values[i*4+3]-127.5)
		samples[base+i]=clampi(roundi(.71*sky+.29*ground-.38*contact-.14*layers),0,255)
	return true

func _save()->void:
	var light:=Light.new()
	light.ranges=entries
	light.visibility=Image.create_from_data(Light.WIDTH,samples.size()/Light.WIDTH,false,Image.FORMAT_R8,samples)
	var status:=ResourceSaver.save(light,TARGET,ResourceSaver.FLAG_COMPRESS)
	print("Jinglan canopy ",entries.size()," prototypes, ",samples.size()," samples ",error_string(status))
	quit(status)
