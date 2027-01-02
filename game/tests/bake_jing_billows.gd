extends SceneTree
## Seamless cloud volume used by the Taixu and mountain winds.
## Interleave two scales of cellular turbulence into a stack of RG8 slices.
## A plain Image serializes without a GPU, even on a headless build server.
const N := 96
const COUNT := N*N*N
const PATH := "res://worlds/jing/materials/cloud_billows.res"
var rng:=RandomNumberGenerator.new()

func _initialize()->void:
	rng.seed=4711575
	var shape:=PackedFloat32Array()
	var fray:=PackedFloat32Array()
	shape.resize(COUNT)
	fray.resize(COUNT)
	for layer in [Vector3(4,.58,0.), Vector3(8,.264,0.), Vector3(16,.112,.4),
			Vector3(24,0.,.328), Vector3(32,.044,.20), Vector3(48,0.,.072)]:
		var bubbles:=_cells(int(layer.x))
		for i in COUNT:
			shape[i]+=layer.y*bubbles[i]
			fray[i]+=layer.z*bubbles[i]
	var bytes:=PackedByteArray()
	bytes.resize(COUNT*2)
	_pack(bytes,0,shape,.187)
	_pack(bytes,1,fray,.164)
	var image:=Image.create_from_data(N,N*N,false,Image.FORMAT_RG8,bytes)
	quit(ResourceSaver.save(image,PATH,ResourceSaver.FLAG_COMPRESS))

func _cells(diameter:int)->PackedFloat32Array:
	# Splat compact spheres into a toroidal grid. A gently smoothed maximum
	# creates a round crest with deep crevices where billows meet.
	var volume:=PackedFloat32Array()
	volume.resize(COUNT)
	var spacing:=float(N)/diameter
	var inv:=1./spacing
	for layer in diameter:
		for row in diameter:
			for col in diameter:
				var c:=(Vector3(col,row,layer)+Vector3(rng.randf(),rng.randf(),rng.randf()))*spacing
				var radius:=rng.randf_range(.752,1.01)
				var r:=radius*spacing
				for z in range(ceili(c.z-r),floori(c.z+r)+1):
					var dz:=(z-c.z)*inv
					var base:=posmod(z,N)*N*N
					var zval:=radius*radius-dz*dz
					for y in range(ceili(c.y-r),floori(c.y+r)+1):
						var dy:=(y-c.y)*inv
						var span:=zval-dy*dy
						if span<=.0:continue
						var line:=base+posmod(y,N)*N
						var width:=sqrt(span)*spacing
						for x in range(ceili(c.x-width),floori(c.x+width)+1):
							var dx:=(x-c.x)*inv
							var idx:=line+posmod(x,N)
							var m:=volume[idx]
							var q:=span-dx*dx
							var d:=maxf(.105-absf(q-m),0.)
							volume[idx]=maxf(q,m)+d*d*2.38
	return volume

func _pack(dst:PackedByteArray,channel:int,src:PackedFloat32Array,spread:float)->void:
	var mean:=0.
	var square:=0.
	for v:float in src:
		mean+=v
		square+=v*v
	mean/=COUNT
	var sigma:=sqrt(square/COUNT-mean*mean)
	print("Billows ",channel," raw mean ",mean," stdev ",sigma)
	for j in COUNT:
		var normalized:=.50+(src[j]-mean)*spread/sigma
		dst[2*j+channel]=clampi(roundi(255.*normalized),0,255)
