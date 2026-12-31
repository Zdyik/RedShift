extends SceneTree
## Check the runtime half-float field, geometry, and its shader interfaces.
const FLOW: Image=preload("res://worlds/jing/spring_flow.res")
var failed:=false
func check(valid:bool,desc:String)->void:
	print(("PASS " if valid else "FAIL ")+desc)
	failed=failed or not valid
func _initialize()->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://worlds/jing/mistfall.gdshader")
	var falls:=preload("res://worlds/jing/spring_falls.gd").new(mat)
	for shader:Shader in [mat.shader,falls.bed.surface_get_material(0).shader,falls.splinters.surface_get_material(0).shader,preload("res://worlds/jing/spring_stone.gdshader")]:
		check(not shader.get_shader_uniform_list().is_empty(),"Shader "+shader.resource_path)
	check(FLOW.get_size()==Vector2i(128,480) and FLOW.get_format()==Image.FORMAT_RGBAH,"Two half-float fields")
	check(FLOW.get_meta("rocks").size()==60,"Twelve bed obstacles")
	var trails: Image=FLOW.get_meta("tracks")
	var running:=0
	for i in 768:
		var first:=trails.get_pixel(0,i)
		var last:=trails.get_pixel(30,i)
		if last.g-first.g>.05: running+=1
	check(running>610,"Downstream foam paths at 0.5 s "+str(running))
	var bad:=0
	var reverse:=0
	var supercritical:=0
	var slow:=0
	var disturbed:=0
	var peak:=0.
	var inlet:=0.
	var outlet:=0.
	for j in 240:
		for i in 128:
			var q:=FLOW.get_pixel(i,j)
			var air:=FLOW.get_pixel(i,240+j)
			if j==0:inlet+=q.b*q.a/32.
			if j==239:outlet+=q.b*q.a/32.
			if q.a<0. or absf(q.r-air.a-q.a)>.0015 or not Vector3(q.r,q.g,q.b).is_finite() or not is_finite(air.r) or air.r<0. or air.r>1.:bad+=1
			if q.a<.016:continue
			var speed:=Vector2(q.g,q.b).length()
			peak=maxf(peak,speed)
			if q.b<-.04:reverse+=1
			if speed>sqrt(9.81*q.a):supercritical+=1
			elif speed>.1:slow+=1
			if air.r>.25:disturbed+=1
	check(bad==0,"Wet/dry states and finite heights")
	check(reverse>3,"Upstream velocity behind stones "+str(reverse))
	check(supercritical>500 and slow>500,"Both regimes "+str(supercritical)+" / "+str(slow))
	check(disturbed>300,"Entrained air islands "+str(disturbed))
	check(peak>3.6 and peak<5.,"Peak speed "+str(peak))
	check(inlet>.5 and absf(inlet-outlet)/inlet<.01,"Inlet / outlet m3/s "+str(inlet)+" / "+str(outlet))
	check(falls.water.surface_get_array_len(0)>40000,"Surface and falling lanes")
	check(falls.splinters.surface_get_array_len(0)>12000,"Airborne droplets and ligaments")
	quit(1 if failed else 0)
