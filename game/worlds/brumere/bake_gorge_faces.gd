extends SceneTree
## Same projected triangle test as bake_gorge.gd, sampled at 25 mm here.
## Run after a scan, rock pose or bed change. Only the side channel uses it.
const Reach = preload("gorge.gd")
const W := 512
const H := 1440
const DX := .025
const SPAN := Vector2(6.4,18.)
var atlas := preload("atlas.gd").new()
var scans := preload("outcrops.gd").new()
var floor_y := PackedFloat32Array()

func _initialize() -> void:
	floor_y.resize(W*H)
	floor_y.fill(-1.2)
	for rock: Vector4 in Reach.ROCKS: _obstacle(rock)
	var raster := Image.create_from_data(W,H,false,Image.FORMAT_RF,floor_y.to_byte_array())
	raster.convert(Image.FORMAT_RH)
	var err := ResourceSaver.save(raster,"res://worlds/brumere/gorge_faces.res",ResourceSaver.FLAG_COMPRESS)
	print("Gorge collision heights, ",W," x ",H,", ",error_string(err))
	quit(0 if err==OK else 1)

# Rasterise the top of the actual mesh into the same datum as the bed.
func _obstacle(rock: Vector4) -> void:
	var p := Reach.site(Vector2(rock.x,rock.y))
	var pose := Reach.pose(rock,Reach.floor_sample(atlas,p))
	var verts := scans.mesh("stone",int(rock.w),0).get_faces()
	for i in range(0,verts.size(),3):
		var a := pose*verts[i]
		var b := pose*verts[i+1]
		var c := pose*verts[i+2]
		var q := Reach.local(Vector2(a.x,a.z))
		var r := Reach.local(Vector2(b.x,b.z))
		var s := Reach.local(Vector2(c.x,c.z))
		var uv := (q+SPAN)/DX
		var lo := Vector2i(((q.min(r).min(s)+SPAN)/DX).floor())
		var hi := Vector2i(((q.max(r).max(s)+SPAN)/DX).ceil())
		r = (r-q)/DX
		s = (s-q)/DX
		var det := r.cross(s)
		if absf(det)<.00001: continue
		for z in range(maxi(0,lo.y),mini(H,hi.y)):
			for x in range(maxi(0,lo.x),mini(W,hi.x)):
				var d := Vector2(x+.5,z+.5)-uv
				var u := d.cross(s)/det
				var v := r.cross(d)/det
				if u>=0. and v>=0. and u+v<=1.:
					var k := x+W*z
					floor_y[k] = maxf(floor_y[k],a.y+(b.y-a.y)*u+(c.y-a.y)*v)
