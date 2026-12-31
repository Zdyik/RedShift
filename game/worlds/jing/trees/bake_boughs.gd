extends SceneTree
## Offline foliage packing. Each sample is cut from the twig or leaf scans,
## including their holes, tips and stems. Coverage weights all three channels
## so transparent texels never introduce a coloured fringe in small mips.
const SRC := "res://worlds/jing/materials/forest/"
const SIZE := 256
var masks: Array[Image] = []
var colors: Array[Image] = []
var rng := RandomNumberGenerator.new()
var target: Image
var origin: Vector2i

func _initialize() -> void:
	rng.seed = 153971
	for base in ["pine_tree_01_twig","tree_small_02_leaves","island_tree_02_leaves"]:
		masks.append(Image.load_from_file(ProjectSettings.globalize_path(SRC+base+"_alpha_1k.jpg")))
		colors.append(Image.load_from_file(ProjectSettings.globalize_path(SRC+base+"_diff_1k.jpg")))
	target = Image.create(SIZE*4,SIZE*4,false,Image.FORMAT_RGBA8)
	for j in 4:
		for i in 4:
			origin = Vector2i(i,j)*SIZE
			_spray(j,i)
	target.generate_mipmaps()
	if "coverage" in OS.get_cmdline_user_args():
		# A read-only survey of the cutouts, no changes to the baked file.
		_measure_coverage()
		quit()
		return
	var err := ResourceSaver.save(ImageTexture.create_from_image(target),
			"res://worlds/jing/trees/bough_atlas.res",ResourceSaver.FLAG_COMPRESS)
	print("Foliage pack 16 groups ",error_string(err))
	quit(err)

# Survey only mips that still contain several texels per branch. Sample
# four subtexel positions to include the bilinear edge seen by a caster.
func _measure_coverage() -> void:
	var data := target.get_data()
	var reference := 0.
	for lod in range(7):
		var side := target.get_width() >> lod
		var offset := target.get_mipmap_offset(lod)+3
		var hist := PackedInt32Array()
		hist.resize(256)
		var fixed_count := 0
		for y in side:
			var a := offset+4*y*side
			var b := offset+4*mini(y+1,side-1)*side
			for x in side:
				var i := x*4
				if lod==0:
					hist[data[a+i]]+=4
					if data[a+i]>=128: fixed_count+=4
					continue
				var j := mini(x+1,side-1)*4
				var left := 3*data[a+i]+data[a+j]
				var right := data[a+i]+3*data[a+j]
				var lower_left := 3*data[b+i]+data[b+j]
				var lower_right := data[b+i]+3*data[b+j]
				for sub in 4:
					var top := right if sub&1 else left
					var bottom := lower_right if sub&1 else lower_left
					var alpha := (top+3*bottom if sub&2 else 3*top+bottom)/16.
					if alpha>=127.5: fixed_count+=1
					if lod>4:
						# Mirror the packing gutter in branch_cut.gdshaderinc.
						var uv := (Vector2(x,y)+Vector2(.25+.5*(sub&1),.25+.5*(sub>>1)))*4./side
						var margin := (uv.posmod(1.)-Vector2(.5,.5)).abs()*2.
						alpha-=255.*.32*smoothstep(4.,6.,lod)*smoothstep(.74,.99,maxf(margin.x,margin.y))
					hist[maxi(0,roundi(alpha))]+=1
		var total := 4.*side*side
		for i in range(254,-1,-1): hist[i]+=hist[i+1]
		if lod==0: reference=hist[128]/total
		var best := 128
		for i in range(1,256):
			if absf(hist[i]/total-reference)<absf(hist[best]/total-reference): best=i
		print("mip ",lod," width ",side," coverage at .5 ",snappedf(fixed_count/total,.0001),
				" matched cutoff ",snappedf((best-.5)/255.,.001)," coverage ",snappedf(hist[best]/total,.0001))

func _spray(row: int,variant: int) -> void:
	var pine := row==0 or row==1
	var count := (10 if row==0 else 14) if pine else (9 if row==2 else 8)
	var start := Vector2(128.,227.)
	var bend := rng.randf_range(-22.,22.)
	for i in count:
		var f := float(i)/count
		var angle := -.27+.53*f+.12*sin(variant+f*6.)
		var p := start+Vector2(bend*sin(PI*f*.84),-149.*f)
		# The lead shoot connects the curved spine. Asymmetrical secondary
		# sprays lean into the main axis, leaving gaps between neighbouring tips.
		_stamp(0 if pine else 1,p,Vector2.UP.rotated(angle*.44)*54.,.69+.27*f,.84)
		for side in [-1.,1.]:
			if rng.randf()<.14: continue
			var spread := (1.11-f*.84+rng.randf_range(-.23,.26))*float(side)
			var axis := Vector2.UP.rotated(spread+angle*.33)
			var reach := (37.+49.*sin((.21+.79*f)*PI))*rng.randf_range(.58,1.18)
			if row==3: reach *= .72
			var ends := 4 if pine else 3
			for k in ends:
				var t := float(k)/ends
				var pt := p+axis*reach*t
				var twist := rng.randf_range(-.41,.41)
				var v := axis.rotated(twist)*rng.randf_range(32.,53.)
				var light := rng.randf_range(.59,1.07)*(.83+.29*t+.16*f)
				_stamp(0 if pine else 1,pt,v,light,rng.randf_range(.79,1.34))
				if row!=0 or i%2==0:
					var alt := v.rotated(float(side)*rng.randf_range(.29,1.21))
					_stamp(0 if pine else 2,pt+v*.27,alt*(.64 if pine else .48),light*1.08,.81 if row==3 else 1.16)

func _stamp(id: int,p: Vector2,v: Vector2,light: float,spread: float) -> void:
	var axis := v.normalized()
	var side := axis.orthogonal()
	var length_m := v.length()
	var radius := length_m*.34*spread
	var left := int(maxf(4.,minf(p.x,p.x+v.x)-radius))
	var right := int(minf(SIZE-4.,maxf(p.x,p.x+v.x)+radius+1.))
	var high := int(maxf(4.,minf(p.y,p.y+v.y)-radius))
	var low := int(minf(SIZE-4.,maxf(p.y,p.y+v.y)+radius+1.))
	var mirror := 1. if rng.randf()>.5 else -1.
	var leaf := rng.randi_range(0,4)
	for y in range(high,low):
		for x in range(left,right):
			var q := Vector2(x,y)-p
			var t := axis.dot(q)/length_m
			var w := side.dot(q)*mirror/radius
			if t<0. or t>1. or absf(w)>1.: continue
			var uv: Vector2
			if id==0:
				uv=Vector2(.135-.006*t+w*(.028+.069*t+.046*sin(PI*t)),lerpf(.444,.039,t))
			elif id==1:
				uv=Vector2(.698-.013*t+w*(.036+.077*t+.067*sin(PI*t)),lerpf(.65,.039,t))
			else:
				uv=Vector2(.081+.17*leaf+.071*w,lerpf(.422,.015,t))
			var a := Vector2i(uv*1024.)
			if masks[id].get_pixelv(a).r<.5: continue
			var color := colors[id].get_pixelv(a)
			var lum := clampf((.27*color.r+.68*color.g+.05*color.b)*light*1.41,.085,.96)
			var warm := clampf(.43+(color.r-color.g)*1.6,0.,1.)
			# Variations below branch scale are retained through the mip chain.
			target.set_pixelv(origin+Vector2i(x,y),Color(lum,light*(.42+.32*t),warm,1.))
