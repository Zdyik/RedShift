extends SceneTree
## Forward+ isolation fixture. The only nonblack object the camera
## can see is the production air shader. The occluder is above the frame.
const Air=preload("res://scripts/local_air.gd")
const DIR="res://../qa/evidence/air/"
func _initialize():
	run.call_deferred()

func run():
	Air.resolution(2)
	var lens:=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=8.
	lens.position=Vector3(0,0,10)
	lens.far=40.
	root.add_child(lens)
	lens.current=true
	var e:=Environment.new()
	lens.environment=e
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color.BLACK
	e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	e.volumetric_fog_enabled=true
	e.volumetric_fog_density=0.
	e.volumetric_fog_anisotropy=.15
	e.volumetric_fog_length=23.
	e.volumetric_fog_sky_affect=1.
	e.volumetric_fog_ambient_inject=0.
	e.volumetric_fog_temporal_reprojection_enabled=false
	var light:=DirectionalLight3D.new()
	light.rotation_degrees.x=-90.
	light.shadow_enabled=true
	light.light_energy=4.4
	light.directional_shadow_max_distance=30.
	root.add_child(light)
	var fog:=Air.pocket(root,Vector3.ZERO,Vector3(18.,13.,14.),.034,Color.WHITE,0.)
	var bars: Array[MeshInstance3D]=[]
	for i in range(-2,3):
		var bar:=MeshInstance3D.new()
		var slab:=BoxMesh.new()
		slab.size=Vector3(1.18,.4,17.)
		bar.mesh=slab
		bar.position=Vector3(i*2.4,6.8,0.)
		root.add_child(bar)
		bars.append(bar)
	for i in 16:await RenderingServer.frame_post_draw
	var folder:=ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(folder)
	Engine.time_scale=0.
	var fails:=0
	var scores:=[]
	for mode in ["empty","dark","open","bars"]:
		fog.visible=mode!="empty"
		light.visible=mode!="dark"
		for bar in bars:bar.visible=mode=="bars"
		for i in 18:await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if frame.save_png(folder+"shafts_"+mode+".png")!=OK:fails+=1
		var values:=Vector2.ZERO
		var divisors:=Vector2.ZERO
		for y in range(frame.get_height()/4,frame.get_height()*3/4,4):
			for x in range(0,frame.get_width(),3):
				var wx:float=8.*(x+.5-.5*frame.get_width())/frame.get_height()
				var phase:=absf(wrapf(wx,-1.2,1.2))
				if absf(wx)>4.1 or (phase>.3 and phase<.9):continue
				var side:=0 if phase<.5 else 1
				values[side]+=frame.get_pixel(x,y).get_luminance()*255.
				divisors[side]+=1.
		var score:=values/divisors
		scores.append(score)
		print("Shaft ",mode," blocked / gap ",score)
	Engine.time_scale=1.
	if scores[0].length()>1. or scores[1].length()>1.:fails+=1
	if scores[2].x<20. or scores[3].x>scores[2].x*.65 or scores[3].y<scores[2].y*.74:fails+=1
	print("SHAFTS ",fails," failures")
	quit(int(fails>0))
