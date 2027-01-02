extends RefCounted
## Broken fuel in the station's wood oven and charcoal grill. Keep the bed in
## the existing opaque batch so the bars, logs and food can occlude each other.
const F=preload("res://scripts/relay_forge.gd")
const COAL:=Vector2(-13.,4.)
const GRATE:=Vector2(-13.,5.)

static func bed(f:F,base:Vector3,size:Vector3,grid:Vector2i,seed_value:int):
	if f.is_cached():return
	var previous:=f.pivot
	f.pivot=COAL
	f.paint(Color("281e19"),.91)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var dx:=size.x/grid.x
	var dz:=size.z/grid.y
	for row in grid.y:
		for col in grid.x:
			var x:=(col+.42+.16*(row%2)+rng.randf_range(-.16,.16))*dx
			var z:=(row+rng.randf_range(.36,.64))*dz
			var foot:=base+Vector3(x-size.x*.5,0,z-size.z*.5)
			var radii:=Vector3(dx*rng.randf_range(.55,.79),size.y*rng.randf_range(.63,1.),dz*rng.randf_range(.52,.77))
			_chunk(f,rng,foot,radii)
	f.pivot=previous

static func _chunk(f:F,rng:RandomNumberGenerator,foot:Vector3,r:Vector3):
	# Three chipped shoulders, no bottom (the base is sunk into the pan).
	# UV.x carries the individual burn stage and UV.y the exposed height.
	var n:=rng.randi_range(5,7)
	var heat:=rng.randf_range(.42,1.)
	var shift:=rng.randf_range(0.,TAU)
	var tilt:=Vector3(rng.randf_range(-.18,.18),0,rng.randf_range(-.19,.19))
	var apex:=f._pos.size()
	f._v(foot+r*(Vector3.UP+tilt),Vector3.UP,Vector2(heat,1.),COAL)
	for i in n:
		var angle:=shift+TAU*(i+rng.randf_range(-.16,.16))/n
		var ray:=Vector3(cos(angle),0,sin(angle))
		var side:=(ray/r).normalized()
		var breadth:=rng.randf_range(.74,1.07)
		var lip:=rng.randf_range(.62,.91)
		var hip:=rng.randf_range(.23,.54)
		var shoulder:=ray*breadth*rng.randf_range(.48,.81)+tilt*.65
		f._v(foot+r*(shoulder+Vector3.UP*lip),(side*.50+Vector3.UP).normalized(),Vector2(heat,lip),COAL)
		f._v(foot+r*(ray*breadth+Vector3.UP*hip),(side+Vector3.UP*.18).normalized(),Vector2(heat,hip),COAL)
		f._v(foot+r*ray*breadth*.79,side,Vector2(heat,0.),COAL)
	for i in n:
		var a:=apex+1+3*i
		var b:=apex+1+3*((i+1)%n)
		f._idx.append_array(PackedInt32Array([apex,a,b,a,a+1,b,b,a+1,b+1,a+1,a+2,b+1,b+1,a+2,b+2]))
