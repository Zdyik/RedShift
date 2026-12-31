extends RefCounted
## Centreline bending jig shared by station signs and storefront neon.
const F=preload("res://scripts/relay_forge.gd")
const BORES:=8
const Z:=Vector3.BACK
const RUBBER:=Color("161b20")
const NICKEL:=Color("9b998a")

static func bend(glass: SurfaceTool, frame: F, x: float, run: Array, batch: float) -> void:
	var path := PackedVector2Array([run[0]])
	for j in range(1,run.size()-1):
		var joint: Vector2 = run[j]
		var a: Vector2 = run[j-1]-joint
		var b: Vector2 = run[j+1]-joint
		var radius := minf(.138,minf(a.length(),b.length())*.46)
		var start := joint+a.normalized()*radius
		var end := joint+b.normalized()*radius
		for k in 5:
			var t := k*.25
			path.append(start.lerp(joint,t).lerp(joint.lerp(end,t),t))
	path.append(run.back())
	var length := 0.
	var prev := PackedVector3Array()
	var old_normals := PackedVector3Array()
	for j in path.size():
		var p := Vector3(x+path[j].x,path[j].y,.113)
		var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		var across := Vector3(-tangent.y,tangent.x,0.)
		var next := PackedVector3Array()
		var normals := PackedVector3Array()
		var step_m := path[j].distance_to(path[j-1]) if j>0 else 0.
		for k in BORES:
			var a := TAU*k/BORES
			var radial := across*cos(a)+Z*sin(a)
			normals.append(radial)
			next.append(p+radial*.033)
		if j>0:
			for k in BORES:
				var m := (k+1)%BORES
				for index: int in [k,k+BORES,m,m,k+BORES,m+BORES]:
					var new_ring := index>=BORES
					glass.set_normal(normals[index%BORES] if new_ring else old_normals[index])
					glass.set_uv(Vector2(length+(step_m if new_ring else 0.),batch))
					glass.add_vertex(next[index%BORES] if new_ring else prev[index])
		length+=step_m
		prev=next
		old_normals=normals
		if j==0 or j==path.size()-1:
			var inward := Vector3(tangent.x,tangent.y,0.)*(1. if j==0 else -1.)
			frame.paint(RUBBER,.64)
			frame.rod(p-Z*.185,p,.047,.051,7)
			frame.rod(p-inward*.031,p+inward*.054,.055,.049,8)
			frame.paint(NICKEL,.36,.58)
			frame.rod(p-Z*.126,p-Z*.097,.069,-1.,8)
