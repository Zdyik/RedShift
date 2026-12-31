extends RefCounted
## Order opaque components once at upload. A single MultiMesh draw uses a
## variable prefix, so zooming never replaces the tower, its crown or lights.
## Each primitive has its own projected threshold, rather than sharing
## the same switch with every other pipe and frame of the same width.
const ENTER:=.398
const LEAVE:=.332
var pool:MultiMesh
var ends:=PackedInt32Array()
var cuts:=PackedFloat32Array()
var active:=-1

# Vertical focal length in output pixels. The projection includes Camera3D's
# aspect policy and the actual viewport, including a changed FOV at rest.
static func focal(lens:Camera3D)->float:
	if not lens or not lens.is_inside_tree():return 0.
	return absf(lens.get_camera_projection().y.y)*lens.get_viewport().get_visible_rect().size.y*.5

func upload(mm:MultiMesh,source:PackedFloat32Array)->void:
	pool=mm
	active=-1
	ends.clear()
	cuts.clear()
	var order:=PackedInt64Array()
	var data:=PackedFloat32Array()
	for i in range(0,source.size(),16):
		var x:=Vector3(source[i],source[i+4],source[i+8]).length()
		var y:=Vector3(source[i+1],source[i+5],source[i+9]).length()
		var z:=Vector3(source[i+2],source[i+6],source[i+10]).length()
		var length:=maxf(x,maxf(y,z))
		# Use the second-largest extent, not the thickness of a panel.
		# Keep all long stock, room envelopes, signs and aircraft beacons.
		var width:=x+y+z-length-minf(x,minf(y,z))
		if length>=6. or width>1.40 or roundi(source[i+15]*32.)!=0:
			data.append_array(source.slice(i,i+16))
			continue
		# Local coordinates survive an origin shift or a block reload. Spread
		# the thresholds towards finer detail only. Long thin stock gets a
		# longer range than a stud of the same diameter.
		var key:=hash(Vector3(source[i+3],source[i+7],source[i+11]))
		var scale:=1.+.24*float(key&65535)/65535.+.067*length
		var inverse:=roundi(1.e6/(maxf(.045,width)*scale))
		order.append((inverse<<32)|i)
	order.sort()
	ends.append(data.size()>>4)
	for item in order:
		var idx:=item&0xffffffff
		data.append_array(source.slice(idx,idx+16))
		cuts.append(float(item>>32)*1.e-6)
		ends.append(data.size()>>4)
	pool.buffer=data
	pool.visible_instance_count=ends[-1]

func project(pixels_per_metre:float)->void:
	# Retain the old prefix between the arrival and departure thresholds.
	# A zoom cut or teleport still updates every eligible part immediately.
	var enter:=cuts.bsearch(pixels_per_metre/ENTER,false)
	var leave:=cuts.bsearch(pixels_per_metre/LEAVE,false)
	var band:=clampi(active,enter,leave)
	if active==band:return
	active=band
	pool.visible_instance_count=ends[band]
