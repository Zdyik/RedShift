extends RefCounted
## Folded leaves share the solid prop batch. A rib connects the petiole
## through two tapering stations, with the lower surface wound in reverse.
const F=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const BARK:=Color("604738")
const GOLD:=Color("bc9165")

static func blade(f:F,c:Color,base:Vector3,tip:Vector3,span:Vector3,bend:Vector3):
	var k:=f._pos.size()
	var n:=(tip-base).cross(span).normalized()
	if n.y<0.:n=-n
	var h:=base.lerp(tip,.39)+bend
	var points:=[base,h-span,h+n*span.length()*.33,h+span,tip]
	var faces:=[0,1,2,0,2,3,1,4,2,2,4,3]
	for s in 2:
		for j in 5:
			var edge:=j==1 or j==3
			f.paint(c.lightened(.07) if j==2 else (c.darkened(.11) if edge else c),.66,.02)
			f._v(points[j],n if s==0 else -n,Vector2.ZERO,Vector2.ONE)
		for j in 12:f._idx.append(k+5*s+faces[j if s==0 else 11-j])

# Indoor broadleaf. The rib, curl and rolled edges follow a continuous
# arch. A normalized UV chart keeps the veins attached as leaves bend.
static func _frond(f:F,c:Color,start:Vector3,end:Vector3,span:Vector3,rise:float):
	var branch:=end-start
	var side:=span.normalized()
	for face in [1,-1]:
		var root:=f._pos.size()
		for row in 7:
			var t:=row/6.
			var along:=branch+Y*(rise*PI*cos(t*PI))
			var n:=along.cross(side).normalized()
			var mid:=start+branch*t+Y*rise*sin(t*PI)
			var width:=.022+.98*pow(maxf(0.,sin(t*PI)),.69)*(1.12-.27*t)
			for lane in [-1,0,1]:
				var rib:=1.-absf(lane)
				var p:Vector3=mid+span*width*lane+n*width*span.length()*(rib*.21-.15)
				var normal:Vector3=(n+side*(lane*.31+.16*sin(5.*t))).normalized()*face
				var tint:=c.lightened(.039*rib).darkened(.31*(1.-t)+(.095 if face<0 else 0.))
				f.paint(tint,.48,.01,0.,31)
				f._v(p,normal,Vector2(lane,t),Vector2(1.,1.))
		for row in 6:
			for lane in 2:
				var i:=root+row*3+lane
				if face>0:f._idx.append_array(PackedInt32Array([i,i+1,i+3,i+3,i+1,i+4]))
				else:f._idx.append_array(PackedInt32Array([i,i+3,i+1,i+3,i+4,i+1]))

static func tuft(f:F,at:Vector3,size:float,kind:=0,number:=18,curved:=false):
	var hue:Color=[Color("447145"),Color("366759"),Color("748552"),Color("366057")][kind%4]
	for j in number:
		var v:=Vector3(cos(2.4*j),0,sin(2.4*j))
		var t:=(j+.7)/number
		var end:=at+size*(v*(.16+.43*t)+Y*(.94-.63*t+.14*cos(4.3*j)))
		var root:=at+v*size*.054
		var start:=root.lerp(end,.23)
		f.paint(hue.darkened(.19))
		f.rod(root,start,size*.01,size*.006,4,false)
		if curved:
			var c:=hue.lerp(Color("9eae51"),.41*(1.-t)).darkened(.103*(j%3))
			_frond(f,c,start,end,Y.cross(v)*size*(.049+.013*(j%3)),size*(.072+t*.168))
			continue
		blade(f,hue.lightened(.14*(j%4)/3.),start,end,Y.cross(v)*size*(.051+.016*(j%3)),Y*size*(.07+t*.16))
		if j%4==1:
			f.paint(hue.lightened(.23))
			f.rod(start,start.lerp(end,.4)+Y*size*(.07+t*.16),size*.004,.001,4,false)

static func pot(f:F,at:Vector3,h:float,kind:int):
	var clay:Color=[Color("657466"),Color("c3d3c9"),Color("9b5440"),Color("495469")][kind%4]
	f.paint(clay.darkened(.23),.67)
	f.turned(at,[Vector2(.12,0)*h,Vector2(.133,.009)*h,Vector2(.135,.031)*h,Vector2(.134,.04)*h],36)
	# Slip-dipped stoneware. A narrow unglazed foot, wheel rings and a
	# rolled lip give the light distinct edges at a seated viewing height.
	f.paint(clay,.38)
	var profile:=[Vector2(.134,.04)*h,Vector2(.141,.044)*h]
	for band in 18:
		var t:=float(band)/18.
		var r:=.141+.028*t
		var y:=.045+.246*t
		profile.append(Vector2(r,y)*h)
		profile.append(Vector2(r+.0021,y+.004)*h)
		profile.append(Vector2(r+.0023,y+.010)*h)
	profile.append_array([Vector2(.169,.291)*h,Vector2(.166,.302)*h,Vector2(.165,.311)*h])
	f.turned(at,profile,32)
	f.paint(GOLD,.31,.64)
	for q in [.04,.294]:f.ring(at+Y*h*q,Y,h*(.134+.12*q),.003*h,32,6)
	f.paint(Color("352e28"))
	f.rod(at+Y*h*.269,at+Y*h*.308,h*.16,-1.,16)
	# Glazed lip, narrow foot and mineral grains on the compost.
	f.paint(clay.lightened(.08),.27,.08)
	f.ring(at+Y*h*.31,Y,h*.165,.007*h,24,6)
	f.paint(clay.darkened(.33),.47)
	f.rod(at,at+Y*.016*h,h*.121,h*.133,20)
	for i in 14:
		var a:=float(i)*2.39996
		var q:=Vector3(cos(a),0,sin(a))*(.061+.006*i)+Y*.308
		f.paint(Color("574839").lightened(.067*(i%4)),.88)
		f.ball(at+q*h,Vector3(.015,.006,.011)*h,5,3)
	tuft(f,at+Y*h*.304,h*.68,kind,18,true)

const Canopy=preload("res://scripts/relay_canopy.gd")
static func tree(f:F,deck:int,leaves:Canopy):
	# Banded palm, dry umbrella tree and layered spruce.
	var rng:=RandomNumberGenerator.new()
	rng.seed=deck*831
	var height:float=[5.22,4.11,10.62][deck-4]
	f.paint(BARK,.89)
	f.rod(-Y*.09,Y*height,.395,.115,12)
	for i in 10:
		var a:=Vector3(cos(i*2.4),0,sin(i*2.4))
		f.rod(a*.66,Y*.9+a*.18,.056,.127,5,false)
	if deck==4:
		for j in 23:
			f.paint(Color("876449").darkened(.15*rng.randf()))
			var r:=.389-.0118*j
			f.rod(Y*(.09+j*.209),Y*(.17+j*.209),r,r+.024,10,false)
		for j in 19:
			var a:=Vector3(cos(j*2.4),0,sin(j*2.4))
			var v:=a.cross(Y)
			var start:=Y*height
			var length:=rng.randf_range(2.68,4.1)
			var rise:=rng.randf_range(.15,2.24)
			for m in 11:
				var u:=float(m+1)/11.
				var q:=Y*height+Y*(sin(3.2*u)*1.19+rise*u-.39*u*u)+a*u*length
				f.paint(Color("677f44"))
				f.rod(start,q,.045*(1.1-u),.03*(1.1-u),4,false)
				for s in [-1.,1.]:
					var tip:Vector3=q+a*.45+s*v*(.25+.43*sin(PI*u))-Y*(.27+u*.31)
					var shade:=Color("246249").lightened(rng.randf()*.14)
					leaves.blade(start,tip-start,a*.15,shade,rng.randf(),Canopy.PALM,true)
					leaves.blade(start.lerp(q,.55),tip-start+v*s*.11,a*.127,shade.darkened(.21),rng.randf(),Canopy.PALM,m%2==0)
				start=q
	elif deck==5:
		for i in 10:
			var a:=Vector3(cos(2.4*i),0,sin(2.4*i))
			var q:=Y*(2.5+.16*i)
			var mid:=q+a*1.28+Y*.99
			f.paint(BARK)
			f.rod(q,mid,.162,.08,7,false)
			for j in 4:
				var end:=mid+a*rng.randf_range(.36,2.37)+a.cross(Y)*rng.randf_range(-1.24,1.24)+Y*rng.randf_range(.65,1.25)
				f.paint(BARK)
				f.rod(mid,end,.075,.023,5,false)
				for m in 15:
					var v:=Vector3(cos(m*2.4),0,sin(m*2.4))
					var p:=end+Y*rng.randf_range(-.14,.54)
					var tone:=Color("904524").lerp(Color("d39c45"),rng.randf())
					var axis:=p+v*rng.randf_range(.55,1.56)-end
					var phase:=rng.randf()
					var u:=Y.cross(v)
					var joint:=end+axis*.42
					leaves.twig(end,joint,.018,BARK,phase)
					leaves.spray(joint,axis*.76,u*.44,(v+Y).normalized(),tone,0,phase)
					for side in [-1.,1.]:
						var leaf_base:=end+axis*.31
						leaves.blade(leaf_base,(v*.39+u*.31*side+Y*.07),u*.19,tone,phase,Canopy.LEAF,m%4==0)
	else:
		for i in 10:
			for j in 9:
				var a:=Vector3(cos(j*2.4+i),0,sin(j*2.4+i))
				var base:=Y*(2.81+i*.776+.18*cos(j))
				var end:=base+a*(3.32-i*.3)*rng.randf_range(.77,1.14)-Y*.57
				f.paint(BARK)
				f.rod(base,end,.081,.02,5,false)
				for m in 5:
					var q:=base.lerp(end,m*.19)
					var w:=.42*(1.37-m*.15)*(1.-i*.054)
					for s in [-1.,1.]:
						var tip:Vector3=q+a*.72+Y.cross(a)*w*s-Y*.44
						var phase:=rng.randf()
						var shade:=Color("23483e").lightened(.083*phase)
						leaves.blade(q,tip-q,a*w*.75,shade,phase,Canopy.SPRUCE,true)
						var comb:Vector3=(tip-q).rotated(a,.55*s)
						leaves.blade(q,comb,a*w*.56,shade.lightened(.036),1.-phase,Canopy.SPRUCE,m%2==0)
						if j%3!=0:
							leaves.blade(q+Y*.022,tip-q+Y*.088,a*w*.61,shade,.93*phase,Canopy.FROST,true)
