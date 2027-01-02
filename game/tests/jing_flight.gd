extends SceneTree
## Exercise the live orbit code through the long ray circuit and almost
## two palace flock turns. No GPU readback is needed on the headless renderer.
const Realm = preload("res://worlds/jing/realm.gd")
const Cliff = preload("res://worlds/jing/precipice.gd")
const Peaks = preload("res://worlds/jing/peak_sites.gd")
const STEP := .05
const FRAMES := 2101
class Perch extends Node3D:
	var photo := false
	var atlas := preload("res://worlds/jing/atlas.gd").new()
	var offset := Vector2.ZERO

class Flight extends "res://worlds/jing/skylife.gd":
	var center := Vector3.ZERO
	var heading := Vector3.ZERO
	var bank := 0.
	var stroke := 0.
	var size_factor := 0.
	var travelers := {}
	func _pose(i:int, at:Vector2, h:float, dir:Vector3, roll:float, size:float, phase:float) -> void:
		center=Vector3(at.x,h,at.y)
		heading=dir
		bank=roll
		stroke=phase
		size_factor=size
		if i>=12:travelers[i]=[center,size,dir]
		super._pose(i,at,h,dir,roll,size,phase)

var failures:=0
var obstacles:Array[AABB]=[]

func check(ok:bool, issue:String) -> void:
	if ok:return
	failures+=1
	if failures<=6:printerr("FAIL ",issue)

func protect(base:Vector3,half_width:float,depth:float,height:float) -> void:
	var half:=Vector3(half_width,0.,half_width)
	obstacles.append(AABB(base-half-Vector3.UP*depth,2.*half+Vector3.UP*(height+depth)))

func palace() -> void:
	# Conservative bounds in city space from Realm._shrine. Include the
	# outcrop below each landing, the upper hall, finials and armillary.
	var shrine:=Realm.SHRINE
	var tip:=Realm.Art.SPIRE.get_aabb().end.y
	protect(shrine,30.,61.,16.)
	protect(shrine+Vector3(0,0,-12),11.,0.,tip)
	protect(shrine+Vector3(0,20.7,-23),9.,9.,9.)
	for side in [-1,1]:
		protect(shrine+Vector3(side*68.,0,0),22.,41.,17.)
	for ledge:Vector4 in Realm.Heights.REAR:
		var base:=shrine+Vector3(ledge.x,ledge.y,ledge.z)
		protect(base,30.*ledge.w,61.*ledge.w,15.)
		if ledge==Realm.Heights.REAR[Realm.Heights.CROWN]:
			protect(base,19.,0.,24.)
			protect(base+Vector3(0,8,-19),13.,13.,13.)
		else:
			protect(base,11.,0.,tip)

func clearance(p:Vector3,reach:float) -> float:
	var gap:=INF
	for box in obstacles:
		gap=minf(gap,p.distance_to(p.clamp(box.position,box.end))-reach)
	return gap

func crossings(sky:Flight,h:float,radii:PackedFloat32Array,photo:bool) -> void:
	# Sample the first phoenix crossing, later passes of the wrapping
	# migration lanes, and each of the two long-range formations.
	var routes:=[[13,21.],[12,836.],[14,507.]]
	if photo:routes.append_array([[17,64.],[24,4393.]])
	for route in routes:
		var index:int=route[0]
		var gap:=INF
		var worst:=0.
		var last:={}
		var error:=0.
		for tick in range(-420,421):
			sky._time=route[1]+tick*STEP
			sky.travelers.clear()
			if index<sky.SPECIES.size():
				for i in range(index,17 if index==14 else index+1):
					sky._migration(i,Vector2(-112.,231.))
			else:
				sky._distant(0 if index==17 else 1,Vector2(0.,-560.))
			check(not sky.travelers.is_empty(),"missing crossing")
			for i in sky.travelers:
				var pose:Array=sky.travelers[i]
				var p:Vector3=pose[0]-Vector3.UP*h
				var distance:=clearance(p,radii[i]*pose[1]+.82)
				if distance<gap:
					gap=distance
					worst=sky._time
				if i in last:
					var travel:Vector3=pose[0]-last[i][0]
					error=maxf(error,travel.angle_to(pose[2]+last[i][2]))
					check(travel.length()<1.1,"migration position jump")
				last[i]=pose
		check(is_finite(gap) and gap>0.,"crossing %d clearance %.2fm at %.2fs"%[index,gap,worst])
		# Check every individual's heading, including motion within the
		# formation. Allow for float precision after a long migration.
		check(rad_to_deg(error)<1.,"migration pitch")
		print("Crossing ",index," closest ",gap," m at ",worst," s, tangent error ",rad_to_deg(error)," deg")

func sword(sky:Flight,perch:Perch,ray_radius:float) -> void:
	var site:Dictionary=perch.atlas.sites[perch.atlas.CITIES[2]]
	var h:=perch.atlas.site_y(site)
	var cliff:=Cliff.new()
	cliff._photo=perch.photo
	cliff._sword(Cliff.HEART)
	var apex:=0.
	for p:Vector3 in cliff._geo._pos:apex=maxf(apex,p.y)
	cliff.free()
	var target:Vector2=site.pos+Vector2(Cliff.HEART.x,Cliff.HEART.z)
	var altitude:=sky._overflight(target,Vector2.RIGHT,h+119.)
	var gap:=altitude.x-h-apex-ray_radius*6.6-2.82
	check(gap>0.,"ray under sword hilt")
	check(sky._overflight(site.pos,Vector2.RIGHT,h+119.)==Vector2(h+119.,0.),"climb outside the gorge")
	print("Sword hilt ",apex," m, ray clearance ",gap," m")

func summits(sky:Flight,perch:Perch) -> void:
	for i in Peaks.THRONES.size():
		var site:Dictionary=perch.atlas.sites[perch.atlas.CITIES[i]]
		var peak:Vector3=Peaks.THRONES[i]
		var h:=perch.atlas.site_y(site)
		var aim:Vector2=site.pos+Vector2(peak.x,peak.z)
		var forward:=Vector2(.68,.73).normalized()
		var last:=Vector2(h+72.,0.)
		for t in range(-930,931):
			var current:=sky._overflight(aim+forward*t,forward,h+72.)
			if abs(t)<=208:check(current.x>=h+peak.y+115.,"low flight over sect")
			check(absf(current.x-last.x)<1.1 and absf(current.y-last.y)<.01,"sect altitude discontinuity")
			last=current

func exercise(photo:bool) -> void:
	var perch:=Perch.new()
	perch.atlas.photo=photo
	perch.photo=photo
	var sky:=Flight.new()
	perch.add_child(sky)
	if photo:sky.set_photo()
	sky.setup(perch)
	check(sky._birds.size()==(31 if photo else 17),"incorrect flight count")
	var site:Dictionary=perch.atlas.sites[perch.atlas.CITIES[0]]
	var h:=perch.atlas.site_y(site)
	var radii:=PackedFloat32Array()
	for flock in sky._birds:
		var mesh:=flock.mesh.get_aabb()
		radii.append(mesh.position.abs().max(mesh.end.abs()).length())
	var prior:=PackedVector3Array()
	prior.resize(12)
	var gap:=INF
	var max_error:=0.
	var max_turn:=0.
	var min_gap:=INF
	var nearest:=-1
	var previous_direction:=PackedVector3Array()
	var previous_roll:=PackedFloat32Array()
	var previous_phase:=PackedFloat32Array()
	previous_direction.resize(12)
	previous_roll.resize(12)
	previous_phase.resize(12)
	var altitude:=Vector2(INF,-INF)
	for tick in FRAMES:
		sky._time=tick*STEP
		if tick==FRAMES/2:perch.offset=Vector2(512.,-512.)
		for i in 12:
			sky._orbit(i,site.pos,h,true,1.)
			var p:=sky.center-Vector3.UP*h
			check(p.is_finite() and sky.heading.is_normalized() and absf(sky.bank)<.62,"invalid flight transform")
			if tick>0:
				var travel:=p-prior[i]
				var delta:=sky.stroke-previous_phase[i]
				check(travel.length()>.12 and travel.length()<1.15 and delta>.04 and delta<.55,"speed or stroke jump on %d at %.2fs"%[i,sky._time])
				check(absf(sky.bank-previous_roll[i])<.03,"bank jump")
				max_turn=maxf(max_turn,sky.heading.angle_to(previous_direction[i]))
				max_error=maxf(max_error,travel.angle_to(sky.heading+previous_direction[i]))
			# Use a sphere around the drawn animal, allowing for wing motion,
			# body heave and half a simulation step between samples.
			var distance:=clearance(p,radii[i]*sky.size_factor+.82)
			if distance<gap:
				gap=distance
				nearest=i
			if i>=4 and i<9:
				for j in range(4,i):min_gap=minf(min_gap,p.distance_to(prior[j]))
				if i==4:altitude=Vector2(minf(altitude.x,p.y),maxf(altitude.y,p.y))
			prior[i]=p
			previous_direction[i]=sky.heading
			previous_roll[i]=sky.bank
			previous_phase[i]=sky.stroke
	check(gap>0.,"palace clearance")
	check(min_gap>3.4,"flock overlap")
	var dip:=altitude-Vector2.ONE*Realm.SHRINE.y
	check(dip.x>14. and dip.x<21. and dip.y>49. and dip.y<58.,"missing dive or pagoda climb")
	check(rad_to_deg(max_turn)<1.5 and rad_to_deg(max_error)<4.,"heading continuity or pitch")
	print("photo ",photo," clearance ",gap," m at bird ",nearest,", flock ",min_gap," m, turn ",rad_to_deg(max_turn)," deg, tangent error ",rad_to_deg(max_error)," deg, altitude ",altitude)
	crossings(sky,h,radii,photo)
	sword(sky,perch,radii[12])
	summits(sky,perch)
	perch.free()

func _initialize() -> void:
	palace()
	for photo:bool in [false,true]:exercise(photo)
	print("JING FLIGHT ",failures," failures")
	quit(int(failures!=0))
