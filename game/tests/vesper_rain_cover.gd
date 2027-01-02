extends SceneTree
## Headless check of bridge coverage, helical ramp heights and rebasing.
const Weather=preload("res://scripts/vesper/weather.gd")
const Plan=Weather.Plan
const Link=Weather.Link
const Auto=Weather.Auto

func height(atlas:Image,style:int,p:Vector3)->float:
	var origin:=Vector2i(style%3,style/3)*Weather.RAMP_RES
	return atlas.get_pixel(origin.x+floori(p.x*3.),origin.y+floori(p.z*3.)).r

func _initialize():
	var start:=Time.get_ticks_usec()
	var atlas:=Weather._ramp_heights()
	print("Rain atlas build ",(Time.get_ticks_usec()-start)/1000.," ms")
	var failures:=0
	if atlas.get_size()!=Vector2i(3,5)*Weather.RAMP_RES:failures+=1
	for style in 5:
		var path:Link=Link.path(style)
		for j in range(1,path.points.size(),3):
			var p:=path.points[j]
			if path.inside(j)>-.01:continue
			var h:=height(atlas,style,p)
			if h<p.y-.07 or h>Link.HIGH+.02:failures+=1
		if height(atlas,style,Vector3(50.,0.,170.))!=0.:failures+=1
	# Check both shoulders and the uncovered pavement outside them.
	for slot in 4:
		var path:Auto=Auto.path(15+slot)
		for i in range(2,path.points.size()-2):
			var edge:=Auto.LIP+path.flare(i)
			for side:float in [-Auto.LIP-.53,-1.53,0.,1.53,edge-.38,edge+.53]:
				if absf(side-path.inside(i))<.34:continue
				var p:Vector3=path.points[i]+path.rights[i]*side
				var h:=height(atlas,5+slot,p)
				if side>path.inside(i) and side<edge:
					if absf(h-p.y)>.08:failures+=1
				elif h!=0.:failures+=1
	var slots:={}
	for d in [19,20]:
		var path:Auto=Auto.path(d)
		for i in range(1,path.points.size()-1):
			var edge:=Auto.CROSS_LIP+path.flare(i)
			for side:float in [-Auto.CROSS_LIP-.57,-1.41,0.,1.41,edge-.38,edge+.57]:
				if absf(side-path.inside(i))<.34:continue
				var p:=path.points[i]+path.rights[i]*side
				var cell:=Plan.cell_at(p,Vector2i.ZERO)
				var slot:=(Weather._rain_road(Vector2i.ONE+cell)>>11)&7
				var h:=height(atlas,8+slot,p-Plan.offset(cell)) if slot else 0.
				if side>path.inside(i) and side<edge:
					slots[slot]=true
					if absf(h-p.y)>.08:failures+=1
				elif h!=0.:failures+=1
	if slots.size()!=6 or slots.has(0):failures+=1
	for stop:Vector2i in Plan.STOPS:
		var hub:=stop+Vector2i.ONE
		for c:Vector2i in [hub+Vector2i.UP,hub+Vector2i.LEFT,hub+4*Vector2i.LEFT,hub+3*Vector2i.LEFT]:
			var flags:=Weather._rain_road(c)
			var lane:=maxi(Plan.flyover(c),Plan.transfer(c))
			if lane>=0 and ((flags>>4)&15)!=lane-9:failures+=1
			if bool(flags&1)!=Plan.express_x(c.x) or bool(flags&2)!=Plan.express_z(c.y):failures+=1
			if ((flags>>8)&7)!=(Weather.HighLine.line(c.y).kind[c.x+Plan.LIMIT]+1 if Plan.express_z(c.y) else 0):failures+=1
	for c in [Vector2i.ONE,Vector2i(-116,81),Vector2i(60,-115),Vector2i(-5,1),Vector2i(-4,1),Vector2i(0,-4)]:
		var flags:=Weather._rain_road(c)
		if bool(flags&8)!=Weather.Bridge.crossing(c):failures+=1
		if bool(flags&1)!=Plan.express_x(c.x) or bool(flags&2)!=Plan.express_z(c.y):failures+=1
		var style:=Link.variant(c) if Plan.exchange(c) else Plan.feeder(c)
		if ((flags>>4)&15)!=style+1:failures+=1
	for shader in [preload("res://shaders/vesper/drizzle.gdshader"),preload("res://shaders/vesper/impact.gdshader"),preload("res://shaders/vesper/pavement.gdshader")]:
		var names:Array=shader.get_shader_uniform_list().map(func(v):return v.name)
		for key in [&"road_cover",&"ramp_heights",&"collector_heights",&"rain_block",&"roofs"]:
			if not key in names:failures+=1
	var weather:=Weather.new()
	weather.rain.material_override=ShaderMaterial.new()
	weather.rebound=ShaderMaterial.new()
	weather.water.material_override=ShaderMaterial.new()
	weather.rain.material_override.shader=preload("res://shaders/vesper/drizzle.gdshader")
	weather.rebound.shader=preload("res://shaders/vesper/impact.gdshader")
	var deck:=ShaderMaterial.new()
	deck.shader=preload("res://shaders/vesper/pavement.gdshader")
	weather.bind_rain_receiver(deck,preload("res://scripts/vesper/gardens.gd").new())
	var hub:=Vector2i(-116,81)
	for origin in [hub+Vector2i.ONE,hub]:
		weather._rain_blocks(hub,origin)
		for mat:ShaderMaterial in [weather.rain.material_override,weather.rebound,deck]:
			var petals:=mat.get_shader_parameter("collector_heights") as Texture2D
			if not petals or petals.get_size()!=Vector2(576,384):failures+=1
			if mat.get_shader_parameter("roofs")!=deck.get_shader_parameter("roofs"):failures+=1
			if mat.get_shader_parameter("rain_block")!=Vector2(hub-origin):failures+=1
			var roads:PackedInt32Array=mat.get_shader_parameter("road_cover")
			for i in 9:
				if roads[i]!=Weather._rain_road(hub+Vector2i(i%3-1,i/3-1)):failures+=1
	weather.rain.free()
	weather.water.free()
	weather.key.free()
	weather.moon.free()
	weather.free()
	print("Rain cover failures ",failures)
	quit(failures)
