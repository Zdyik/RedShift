extends SceneTree
## Offline only. Run from the repository with --path game --headless --script res://tests/pack_prints.gd
## Source masters are outside the game export. Only the assembled PNGs ship.
const UI := "res://assets/ui/"
const OUT := UI+"prints/"
const SOURCE := "res://../tools/print_sources/"

func read(path:String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	assert(im != null and not im.is_empty(), "Missing print source "+path)
	im.convert(Image.FORMAT_RGB8)
	return im

func write(im:Image, name:String):
	var error := im.save_png(ProjectSettings.globalize_path(OUT+name+".png"))
	if error != OK:
		push_error("Cannot write "+name)
		quit(1)
	print(name," ",im.get_size())

# Resample individual cells so Lanczos never borrows ink from a different title.
func fit(dst:Image, rect:Rect2i, src:Image):
	src.resize(rect.size.x,rect.size.y,Image.INTERPOLATE_LANCZOS)
	dst.blit_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),rect.position)

func crop(im:Image, index:int, grid:Vector2i, margin:=0) -> Image:
	var step := im.get_size()/grid
	return im.get_region(Rect2i(Vector2i(index%grid.x,index/grid.x)*step,step).grow(-margin))

func slot(index:int, width:int) -> Rect2i:
	return Rect2i((index%width)*512,(index/width)*512,512,512)

func strip(im:Image, cuts:Array, index:int) -> Image:
	return im.get_region(Rect2i(2,cuts[index]+2,im.get_width()-4,cuts[index+1]-cuts[index]-4))

func stock():
	var old := read(UI+"prop_print.png")
	var sheet := Image.create_empty(4096,4096,false,Image.FORMAT_RGB8)
	for cell in range(26,64):
		if cell in range(29,35):continue
		fit(sheet,slot(cell,8),crop(old,cell,Vector2i(8,8)))
	var names := ["drinks","cellar","pantry","grocer","snacks","bindings"]
	for i in names.size():
		var master := read(SOURCE+names[i]+".png")
		for j in 4:
			fit(sheet,slot((21 if i==5 else 4*i)+j,8),crop(master,j,Vector2i(2,2),3))
	var editions := read(SOURCE+"editions.png")
	for j in 3:
		fit(sheet,slot([20,25,34][j],8),crop(editions,j,Vector2i(2,2),3))
	var titles := read(SOURCE+"spines.png")
	for j in 5:
		fit(sheet,slot(29+j,8),strip(titles,[0,252,502,757,1004,1254],j))
	write(sheet,"stock")

func counter():
	# The left square retains the 4 x 4 shop transfer layout. The right
	# column carries 12 embroidered panels, with one crop per design.
	var sheet := Image.create_empty(3072,2048,false,Image.FORMAT_RGB8)
	sheet.blit_rect(read(UI+"shop_transfer.png"),Rect2i(0,0,2048,2048),Vector2i.ZERO)
	fit(sheet,slot(1,4),read(SOURCE+"floret.png"))
	var fabrics := ["ocean","orchard","dusk"]
	var edges := [[0,311,625,938,1254],[0,311,615,907,1312],[0,192,371,546,724]]
	for style in 3:
		var panel := read(SOURCE+"valance_"+fabrics[style]+".png")
		for i in 4:
			var item := strip(panel,edges[style],i)
			# The purple source arrived as a much wider panorama. Select
			# a 4:1 detail, preserving the scale of the weave and subjects.
			if style==2:
				var w := item.get_height()*4
				var centre:float=[.50,.26,.32,.36][i]
				item=item.get_region(Rect2i(roundi(centre*item.get_width())-w/2,0,w,item.get_height()))
			fit(sheet,Rect2i(2048,(4*style+i)*170,1024,170),item)
	var kiln := read(SOURCE+"ceramic.png")
	var glaze := read(SOURCE+"enamel.png")
	for j in 3:
		fit(sheet,slot(9+j,4),strip(kiln,[0,415,831,1254],j))
		fit(sheet,slot(12+j,4),strip(glaze,[0,417,804,1254],j))
	fit(sheet,slot(15,4),crop(read(SOURCE+"editions.png"),3,Vector2i(2,2),3))
	write(sheet,"counter")

func library():
	# The clothbound set in stock has five corresponding portable covers.
	# Five extra shelf-only titles and one oversized inlay share this master.
	var sheet := Image.create_empty(1536,1024,false,Image.FORMAT_RGB8)
	var titles := read(SOURCE+"archive.png")
	for j in 5:
		fit(sheet,Rect2i(0,j*204,1024,204),strip(titles,[0,250,501,754,991,1254],j))
	fit(sheet,Rect2i(1024,0,512,1024),read(SOURCE+"charts.png"))
	write(sheet,"library")

func screens():
	# Keep the original station header, alignment plots and instrument footer.
	var base := read(UI+"optical_bench.png")
	var sheet := Image.create_empty(2048,2208,false,Image.FORMAT_RGB8)
	for i in 2:
		var screen := base.duplicate() as Image
		var photo := read(SOURCE+["optics","sensor"][i]+".png")
		# Same aspect as the live view, with the side calibration visible.
		var frame := Rect2i(36,119,1460,812)
		var size := photo.get_size()
		var scale := minf(float(size.x)/frame.size.x,float(size.y)/frame.size.y)
		var used := Vector2i(Vector2(frame.size)*scale)
		fit(screen,frame,photo.get_region(Rect2i((size-used)/2,used)))
		sheet.blit_rect(screen,Rect2i(0,0,2048,1104),Vector2i(0,i*1104))
	write(sheet,"workstations")

func campaign():
	# Both the ring and Vesper have clients of this exact 3 x 4 layout.
	var sheet := read(UI+"signs/campaign.png")
	var source := read(OUT+"street_provisions.png")
	var targets := [0,4,10,11]
	for i in targets.size():
		var id:int=targets[i]
		fit(sheet,Rect2i(id%3*512,id/3*256,512,256),crop(source,[5,2,3,4][i],Vector2i(2,3),5))
	write(sheet,"campaign")

func _initialize():
	if "counter" in OS.get_cmdline_user_args():
		counter()
		quit()
		return
	stock()
	counter()
	library()
	screens()
	campaign()
	quit()
