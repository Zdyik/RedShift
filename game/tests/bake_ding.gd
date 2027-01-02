extends SceneTree
## Original paired horn, eye, jaw and scroll relief. Height in mm. A single
## 1024x512 mould feeds both the displaced casting and the fine relief normals.
const W:=1024
const H:=512
var surface:=PackedFloat32Array()
func stroke(points:Array,r:float,lift:float,cut:=false):
	# Work on the right half and mirror *after* cutting. Sculpt a rounded
	# cross-section on the wax master rather than drawing lines on metal.
	for i in range(1,points.size()/2):
		var a:=Vector2(points[i*2-2],points[i*2-1])*2.
		var b:=Vector2(points[i*2],points[i*2+1])*2.
		var diff:=b-a
		var scale:=1./maxf(.001,diff.length_squared())
		for y in range(maxi(0,int(minf(a.y,b.y)-2*r)),mini(H,ceili(maxf(a.y,b.y)+2*r))):
			for x in range(maxi(0,int(minf(a.x,b.x)-2*r)),mini(W/2,ceili(maxf(a.x,b.x)+2*r))):
				var p:=Vector2(x+.5,y+.5)-a
				var d:=p-diff*clampf(p.dot(diff)*scale,0.,1.)
				var v:=maxf(0.,1.-d.length_squared()/(4.*r*r))
				var h:=lift*v*(1.77-.77*v)
				var k:=y*W+x
				if cut:surface[k]-=h
				else:surface[k]=maxf(surface[k],h)

func _initialize():
	surface.resize(W*H)
	# Fine leiwen ground behind the main relief, broken by larger cast ribs.
	for i in 8:
		for j in 7:
			var p:=Vector2(i*32,j*32+16)
			var loop:=[0,2,28,2,28,29,5,29,5,8,21,8,21,22,12,22,12,15,16,15]
			for k in loop.size()/2:
				loop[k*2]=p.x+loop[k*2]
				loop[k*2+1]=p.y+loop[k*2+1]
			stroke(loop,1.54,1.48)
	for y in [7,16,240,249]:
		stroke([0,y,256,y],2.5,2.55)
	# High swept horn, eyebrow, eye and snout.
	stroke([8,113,18,96,34,83,59,76,91,76,122,57,123,32,82,32,76,46,96,46],10.,8.5)
	stroke([11,109,26,92,56,80,100,80,130,61,130,26,75,26],2.,2.4,true)
	stroke([17,76,17,33,57,33,57,57,35,57,35,46],7.1,6.7)
	stroke([24,125,46,106,76,101,106,106,130,98,155,71,171,49,211,49,211,81,185,81,185,67],8.,6.7)
	stroke([21,148,50,159,77,156,106,135,115,122],6.5,7.6)
	stroke([0,58,0,159,14,180,53,184,52,206,32,206,32,199],11.,10.)
	stroke([2,178,16,194,15,224,77,224,77,190,121,171],5.,4.9)
	stroke([101,155,125,151,177,101,210,101,210,122,189,122],6.3,7.)
	stroke([104,201,133,194,168,156,197,145,220,156,220,185,196,204,171,204,171,177,195,167,195,180],8.6,7.1)
	stroke([121,218,149,211,155,182],4.7,4.2)
	stroke([162,223,215,223,239,193,238,37,208,29,164,29,142,55],6.3,5.6)
	stroke([250,21,250,235],2.,3.2)
	for y in H:
		for x in W/2:
			var d:=Vector2((x-123.)/55.,(y-260.)/46.).length()
			var boss:=maxf(0.,1.-d*d)*10.+6.*exp(-pow((d-.88)*7.7,2.))+4.5*exp(-d*d*28.)
			var k:=x+y*W
			surface[k]=maxf(surface[k],boss)
	for y in H:
		for x in W/2:
			surface[W/2+x+W*y]=surface[x+W*y]
		# Move the central flange to the middle of each repeat.
		for x in W/2:
			surface[W/2-1-x+W*y]=surface[W/2+x+W*y]
	var img:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var k:=y*W+x
			var h:=surface[k]
			var dx:=(surface[y*W+(x+1)%W]-surface[y*W+(x+W-1)%W])*.66
			var dy:=(surface[x+((y+1)%H)*W]-surface[x+((y+H-1)%H)*W])*.71
			var n:=Vector3(-dx,dy,1.).normalized()
			var ridge:=0.
			for scale in [3,9]:
				var around:float=surface[y*W+(x+scale)%W]+surface[y*W+(x+W-scale)%W]+surface[x+((y+scale)%H)*W]+surface[x+((y+H-scale)%H)*W]
				ridge+=(4.*h-around)*.021
			img.set_pixel(x,y,Color(.5+.5*n.x,.5+.5*n.y,clampf(.5+ridge,0.,1.),h/16.))
	img.generate_mipmaps()
	quit(ResourceSaver.save(img,"res://worlds/jing/materials/bronze_relief.res",ResourceSaver.FLAG_COMPRESS))
