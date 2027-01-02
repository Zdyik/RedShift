extends SceneTree
## A repeatable front for the three cameras. Use the live forecast's solver,
## including its gusts, storage, runoff, discharge and post-storm decay.
const Forecast=preload("res://scripts/planet_forecast.gd")
var failures:=0

static func storm(region:int)->Forecast:
	var f:=Forecast.new(region,103)
	f._values.clear()
	f._stops.clear()
	f._fog.clear()
	for interval in [[0.,15.,Forecast.LOW],[25.,43.,Forecast.DRIZZLE],
			[54.,70.,Forecast.RAIN],[80.,97.,Forecast.HEAVY],
			[108.,149.,Forecast.STORM],[158.,162.,Forecast.RAIN],
			[171.,178.,Forecast.DRIZZLE],[185.,5400.,Forecast.LOW]]:
		for i in 2:f._key(interval[i],Forecast.STATES[interval[2]],0.)
	f._bake_water()
	return f

func check(ok:bool,message:String)->void:
	if not ok:
		printerr("FAIL ",message)
		failures+=1

func _initialize()->void:
	for region in [0,1,3]:
		var f:=storm(region)
		var levels:=[]
		for t in [8.,42.,69.,96.,112.,144.,185.,214.,305.,630.,5300.]:
			f.sample(t)
			levels.append(f.runoff)
			print("BASIN ",region," t=",t," mm/h=",snappedf(f.mm_hour,.1)," wet=",snappedf(f.front.y,.01)," pond/flow/travel/deep=",f.runoff)
		check(levels[0].x<.001 and levels[1].x>.01 and levels[1].x<.11,"dry, then thin film")
		check(levels[2].x>.15 and levels[2].x<.34 and levels[3].x>.4 and levels[3].x<.69,"rain bands")
		check(levels[4].x<levels[5].x and levels[5].x>.9 and levels[5].y>.75,"storm takes time to flood")
		check(levels[6].x>.06 and levels[7].x<levels[6].x and levels[7].w>levels[7].x*2.,"deep water outlasts exposed paving")
		check(levels[8].x<.01 and levels[8].y<.02 and levels[9].w>.04,"slow storage after flow subsides")
		check(levels[10].w<.005 and f.front.y<.005,"eventual drainage and evaporation")
		f.sample(96.)
		check(f.runoff==levels[3],"seek reproduces stored water")
		f=Forecast.new(region,200)
		var prev:=Vector4.ZERO
		var continuous:=true
		var wrap:=false
		for i in range(-5,int(f._stops[-1])*4+8):
			f.sample(i*.25)
			var w:=f.runoff
			var d:=w-prev
			if d.z< -100.:wrap=true
			d.z=wrapf(d.z,-64.,64.)
			if not w.is_finite() or minf(w.x,minf(w.y,w.w))<0. or maxf(w.x,maxf(w.y,w.w))>1.:continuous=false
			if i> -5 and (d.z<-.0001 or d.z>.1 or absf(d.x)>.031 or absf(d.w)>.012):continuous=false
			prev=w
		check(continuous and wrap,"no reversals or jumps at 128 m wrap or forecast loop")
	var station:=Forecast.new(2,88)
	station.sample(140.)
	check(station.runoff==Vector4.ZERO,"dry station")
	for path:String in ["shaders/precipitation","shaders/vesper/drizzle","shaders/vesper/pavement",
			"shaders/vesper/impact","worlds/jing/street_photo","worlds/jing/settlement_street",
			"worlds/jing/land","worlds/jing/bridge","worlds/brumere/patina","worlds/brumere/terminal_square",
			"worlds/brumere/flags","worlds/brumere/moor","worlds/brumere/quay","worlds/brumere/ballast"]:
		var shader:=load("res://"+path+".gdshader") as Shader
		check(shader and not shader.get_shader_uniform_list().is_empty(),path+" compiles")
	print("POND HISTORY ",failures," failures")
	quit(int(failures>0))
