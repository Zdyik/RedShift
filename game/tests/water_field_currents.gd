extends "res://tests/water_field.gd"
## Real RD readbacks, in metres. Render cadence is supplied independently
## of the driver's refresh rate. Add -- baseline to record pre-fix numbers.
const DX := .125
const FAST := Vector2(3.875,-2.375)
const MID := Field.SIDE/2
var results := {}
var baseline := "baseline" in OS.get_cmdline_user_args()

func _packet(current:Vector2,group:int,ticks:int,positive:float=0.) -> Image:
	field.clear()
	field.flow=current
	field.move_to(Vector2.ZERO)
	field.impact(Vector2.ZERO if positive==0. else Vector2(-.625,0.),.46,-.04)
	if positive!=0.:field.impact(Vector2(.625,0.),.46,positive)
	while ticks>0:
		var n:=mini(ticks,group)
		field.tick(n*Field.STEP)
		ticks-=n
	return await _read()

func _moments(image:Image) -> Dictionary:
	var total:=0.
	var weight:=0.
	var volume:=0.
	var peak:=0.
	var slope:=0.
	var x0:=0.
	var y0:=0.
	for j in Field.SIDE:
		for i in Field.SIDE:
			var c:=image.get_pixel(i,j)
			var h:=c.r
			total+=h
			weight+=h*h
			volume+=absf(h)
			slope+=c.g*c.g+c.b*c.b
			x0+=(i+.5-MID)*h*h
			y0+=(j+.5-MID)*h*h
			peak=maxf(peak,absf(h))
	var pos:=Vector2(x0,y0)*(DX/maxf(weight,.000000001))+Vector2(field._domain.x,field._domain.y)
	return {"x":pos.x,"z":pos.y,"absolute_net_ratio":absf(total)/maxf(volume,.000000001),"peak_m":peak,
		"slope_energy":slope,"height_energy":weight}

func _transport() -> void:
	var reference:=_moments(await _packet(Vector2.ZERO,1,60))
	var target:=FAST*(59.*Field.STEP)
	var drift_error:=0.
	var error:=0.
	var rows:=[]
	for group in [1,2,3,4,6]:
		var m:=_moments(await _packet(FAST,group,60))
		var actual:=Vector2(m.x,m.z)
		var displacement:=actual.distance_to(target)
		m["hz"]=60/group
		m["position_error_m"]=displacement
		m["energy_ratio"]=m.slope_energy/reference.slope_energy
		drift_error=maxf(displacement,drift_error)
		error=maxf(error,absf(1.-m.energy_ratio))
		rows.append(m)
		print("FLOW ",60/group," Hz pos ",actual," expected ",target," error ",displacement," m, energy ",m.energy_ratio)
	results["transport"]=rows
	results["no_current"]=reference
	if not baseline:
		_check(drift_error<.001,"Same world-space position at 60/30/20/15/10 Hz")
		_check(error<.004,"Translation without extra smoothing")
		_check(reference.absolute_net_ratio<.001,"Signed volume after one second")
	# Inject into an already moving frame whose accumulated offset is
	# identical at the next source, independent of the grouping of steps.
	var samples:=[]
	for n in [1,4]:
		await _packet(FAST,n,12)
		field.impact(Vector2(-2.25,2.25),.37,.036)
		for i in 12/n:field.tick(n*Field.STEP)
		samples.append(await _read())
	var mismatch:=0.
	for x in range(102,145):
		for y in range(121,153):
			mismatch=maxf(mismatch,absf(samples[0].get_pixel(x,y).r-samples[1].get_pixel(x,y).r))
	print("REENTRY max difference ",mismatch," m")
	results["reentry_max_error_m"]=mismatch
	if not baseline:_check(mismatch<.00003,"Moving-frame re-entry independent of cadence")

func _irregular() -> void:
	# A 200 ms hitch (12 ticks) takes two frames to process. A later
	# flow reversal tests carries with both signs and camera scrolling.
	var current:=Vector2(8.875,-5.625)
	var target:=Vector2.ZERO
	field.clear()
	field.move_to(Vector2.ZERO)
	field.impact(Vector2.ZERO,.46,-.04)
	field.tick(Field.STEP)
	for v in [current,-current,FAST]:
		field.flow=v
		field.move_to(target)
		for duration in [.5,12.,1.,.5,2.25,3.75]:
			field.tick(duration*Field.STEP)
		target+=v*(20.*Field.STEP)
		var moments:=_moments(await _read())
		var delta:=Vector2(moments.x,moments.z).distance_to(target)
		results.get_or_add("irregular",[]).append({"target_x":target.x,"target_z":target.y,
			"error_m":delta,"peak_m":moments.peak_m,"net_ratio":moments.absolute_net_ratio})
		_check(delta<.001 and moments.peak_m>.001 and moments.absolute_net_ratio<.001,
			"200 ms hitch, scroll and current "+str(v)+", error "+str(delta)+" m")

# Independent area integral of the compact immersion impulse, sampled at
# 24 x 24 subpoints per cell. Never used in production or in the solver.
func _integral(p:Vector2,r:float) -> float:
	var q:=0.
	for j in 24:
		for i in 24:
			var d:=(p+Vector2(i+.5,j+.5)/24.).length_squared()/(r*r)
			if d<1.:q+=(1.-d)*(1.-d)*(1.-4.*d)
	return q/(24.*24.)

func _source() -> void:
	var rows:=[]
	field.flow=Vector2.ZERO
	for radius in [1.65,2.24,2.88,3.68,5.76]:
		var worst:=0.
		var min_energy:=INF
		var max_energy:=0.
		var score:=0.
		var truth:=0.
		var profile_error:=0.
		for f in [Vector2.ZERO,Vector2(.25,.25),Vector2(.5,.5),Vector2(.5,.0),Vector2(.149,.681)]:
			field.clear()
			field.impact(f*DX,radius*DX,.04)
			field.tick(Field.STEP)
			var image:=await _read()
			var net:=0.
			var mass:=0.
			var energy:=0.
			for j in range(-7,8):
				for i in range(-7,8):
					var observed:=image.get_pixel(MID+i,MID+j).r/.04
					var expected:=_integral(Vector2(i,j)-f,radius)
					if radius>=4.:
						var s:float=(Vector2(i+.5,j+.5)-f).length_squared()/(radius*radius)
						var point:=pow(maxf(0.,1.-s),2.)*(1.-4.*s)
						profile_error=maxf(profile_error,absf(observed-point))
					net+=observed
					mass+=absf(observed)
					energy+=observed*observed
					score+=pow(observed-expected,2.)
					truth+=expected*expected
			worst=maxf(worst,absf(net)/mass)
			min_energy=minf(min_energy,energy)
			max_energy=maxf(max_energy,energy)
		var relative:=sqrt(score/truth)
		rows.append({"radius_cells":radius,"peak_net_ratio":worst,"relative_l2":relative,"energy_range":max_energy/min_energy})
		print("IMPULSE ",radius," cells, net/absolute ",worst,", relative L2 ",relative," phase energy range ",max_energy/min_energy)
		if not baseline and radius<4.:
			_check(worst<.001 and relative<.01,"Balanced subcell force "+str(radius))
		if radius>=4.:
			_check(profile_error<.001,"Resolved footprint preserves the original depression and lip")
	results["source"]=rows

func _mode(image:Image,k:Vector2) -> float:
	var h:=0.
	for j in range(-48,48):
		for i in range(-48,48):
			h+=image.get_pixel(MID+i,MID+j).r*cos((i+.5)*k.x+(j+.5)*k.y)
	return h

func _dispersion() -> void:
	# Four samples of each Fourier coefficient give the two roots of
	# the damped wave recurrence without requiring an FFT or a peak fit.
	var frames:=[await _packet(Vector2.ZERO,1,1)]
	for n in 3:
		field.tick(3.*Field.STEP)
		field.tick(3.*Field.STEP)
		frames.append(await _read())
	var rows:=[]
	for q in [.65,1.25,1.95]:
		var analytic:=sqrt(9.81/DX*q*tanh(1.8*q))
		var min_speed:=INF
		var max_speed:=0.
		for angle in [0.,22.5,45.,90.]:
			var k:Vector2=Vector2.from_angle(deg_to_rad(angle))*q
			var a:=_mode(frames[0],k)
			var b:=_mode(frames[1],k)
			var c:=_mode(frames[2],k)
			var d:=_mode(frames[3],k)
			var decay:=(c*c-b*d)/(b*b-a*c)
			# h2 = 2*sqrt(decay)*cos(omega*dt)*h1 - decay*h0
			var freq:=acos(clampf((c+decay*a)/(2.*sqrt(decay)*b),-1.,1.))/.1
			var speed:float=freq*DX/q
			min_speed=minf(min_speed,speed)
			max_speed=maxf(max_speed,speed)
			rows.append({"q":q,"degrees":angle,"speed_m_s":speed,"theory_m_s":analytic*DX/q,"amplitude_1s":pow(decay,5.)})
			_check(absf(freq/analytic-1.)<.06 and decay>0. and decay<1.,"Gravity dispersion and damping "+str(q)+" at "+str(angle))
		print("MODE ",q," phase speed [",min_speed,",",max_speed,"] theory ",analytic*DX/q)
		_check(max_speed/min_speed<1.04,"Directional spread "+str(q))
	results["dispersion"]=rows

func _interference() -> void:
	# Exactly 24 and -12 cells of translation after 60 transport steps.
	var v:=Vector2(3.,-1.5)
	var like:=await _packet(v,1,61,-.04)
	var opposite:=await _packet(v,1,61,.04)
	var one:=0.
	var both:=0.
	var residual:=0.
	var single:=await _packet(v,1,61)
	for j in range(87,145):
		both+=absf(like.get_pixel(151,j).r+like.get_pixel(152,j).r)
		residual+=absf(opposite.get_pixel(151,j).r+opposite.get_pixel(152,j).r)
		one+=absf(single.get_pixel(156,j).r+single.get_pixel(157,j).r)
	print("PAIR coherent ",both/one," cancellation ",residual/one)
	results["superposition"]={"coherent":both/one,"residual":residual/one}
	_check(absf(both/one-2.)<.06 and residual/one<.02,"Superposition under strong flow")

func _benchmark() -> void:
	# Include submission, driver, final readback and two frame waits.
	# A batch is intentionally long so that the waits are amortised.
	var runs:=[]
	await _packet(FAST,1,4)
	for trial in 8:
		field.clear()
		var start:=Time.get_ticks_usec()
		for frame in 120:
			if frame%6==0:
				field.impact(Vector2(.01,.09),.28,-.04)
				field.impact(Vector2(.29,.14),.21,.023)
			field.tick(Field.STEP*2.)
		await _read()
		if trial>0:runs.append((Time.get_ticks_usec()-start)/120.)
	runs.sort()
	results["two_ticks_and_resolve_us"]={"median":runs[3],"samples_sorted":runs}
	print("PERF throughput ",runs[3]," us per two steps + resolve incl. CPU and amortised readback")

func _run() -> void:
	if not RenderingServer.get_rendering_device():
		printerr("This regression requires an actual rendering device.")
		quit(2)
		return
	var shader:=Shader.new()
	shader.code='shader_type spatial;\n#include "res://shaders/water_field.gdshaderinc"\nvoid fragment(){ ALBEDO=vec3(wake_height(UV)); }'
	material.shader=shader
	field.bind(material,DX)
	await _transport()
	await _source()
	await _dispersion()
	await _interference()
	if not baseline:await _irregular()
	await _benchmark()
	field.release()
	for i in 4:await process_frame
	var path:=ProjectSettings.globalize_path("res://../qa/liquids5/field/")
	if "fidelity" in OS.get_cmdline_user_args():
		path=ProjectSettings.globalize_path("res://../qa/liquids7/field/")
	DirAccess.make_dir_recursive_absolute(path)
	var out:=FileAccess.open(path+("before.json" if baseline or "before" in OS.get_cmdline_user_args() else "after.json"),FileAccess.WRITE)
	if out:out.store_string(JSON.stringify(results,"  "))
	else:failed=true
	quit(int(failed))
