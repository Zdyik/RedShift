extends RefCounted
## Outdoor slats are swept along X in metres. Each section keeps its cut
## and front face in local coordinates when it is tilted onto the backrest.
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const F=preload("res://scripts/relay_forge.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SUPPORTS=[-2.193,-.612,.612,2.193]
const TIMBER={
	"oak":preload("res://assets/surfaces/weathered_brown_planks_diff_1k.jpg"),
	"oak_n":preload("res://assets/surfaces/weathered_brown_planks_nor_gl_1k.jpg"),
	"oak_r":preload("res://assets/surfaces/weathered_brown_planks_rough_1k.jpg")
}

static func install(host:Node3D,places:Array,deck:int):
	var slats:=F.new()
	var hardware:=F.new()
	for i in 8:
		var back:=i>4
		var anchor:=Vector3(0.,.677+(i-5)*.126,-.244+(i-5)*.024) if back else Vector3(0.,.514,-.694+i*.119)
		var tilt:=Basis(X,-1.382 if back else 0.)
		_plank(slats,anchor,tilt,i)
		for x:float in SUPPORTS:
			_bolt(hardware,anchor+X*x+tilt.y*.036,tilt,i*2.47+x*3.83)
	for x:float in SUPPORTS:_shoe(hardware,x)
	var cuts:=[]
	for j in places.size():
		cuts.append(Color(posmod(j*43+deck*9,97)/97.,0.,0.,1.))
	DetailGrid.many(host,"SeasonedSlats",slats.mesh(),Mats.sm("relay_bench",TIMBER),places,cuts,163.,true,0.,92.)
	# Screws below a pixel at 35 m need neither shadow maps nor distant LODs.
	DetailGrid.many(host,"BenchFixings",hardware.mesh(),Mats.sm("relay_prop"),places,[],35.,false,0.,45.)

static func _plank(f:F,anchor:Vector3,tilt:Basis,id:int):
	var wear:=1. if id in [0,4,7] else .46
	var depth:=.053+.0014*sin(id*7.4)
	var radius:=.009+.002*sin(id*1.738)
	var left:=-2.392-.005*cos(id*3.81)
	var right:=2.391+.005*sin(id*2.2)
	var nick:=-2.126+.29*fmod(id*1.748,1.)
	var stations:=[left,left+.005,left+.059,-2.193,nick-.05,nick-.013,nick+.023,nick+.062,
		-1.39,-.612,0.,.612,1.4,2.193,right-.068,right-.005,right]
	var first:=f._pos.size()
	f.paint(Color.WHITE,.48,0.,0.,id+1)
	# Four quarter rounds. The blows are confined to the leading arris,
	# leaving the underside and the timber under each washer undistorted.
	for j in stations.size():
		var x:float=stations[j]
		var tip:=j==0 or j==stations.size()-1
		var end_slope:=signf(x) if tip else 0.
		var loss:=wear*(.0086 if j==5 else (.0053 if j==6 else 0.))
		var bow:=-.0034*sin((x+.612)*PI/1.58) if absf(x)>.612 and absf(x)<2.193 else 0.
		var inset:=.005 if tip else 0.
		for corner in 4:
			var sign_y:=1. if corner==1 or corner==2 else -1.
			var sign_z:=1. if corner<2 else -1.
			var crushed:=corner==2
			var excess:=loss if crushed else 0.
			for segment in 3:
				var a:float=PI*(1.-.5*corner-.25*segment)
				var n:=Vector3(end_slope,cos(a),sin(a)).normalized()
				var y:=sign_y*(.037-radius-inset)+cos(a)*radius-excess+bow
				var z:=sign_z*(depth-radius-inset)+sin(a)*radius+excess*.56
				var pt:=Vector3(x,y,z)
				f._v(anchor+tilt*pt,tilt*n,Vector2(x,z),Vector2(y-bow,0.))
		if j==0:continue
		var row:=first+(j-1)*12
		for k in 12:
			var l:=row+k
			var r:=row+(k+1)%12
			f._idx.append_array(PackedInt32Array([l,r,l+12,l+12,r,r+12]))
	for end in 2:
		var side:=1. if end==1 else -1.
		var start:=first+end*(stations.size()-1)*12
		var x:float=right if end==1 else left
		var cap:=f._pos.size()
		f._v(anchor+X*x,X*side,Vector2(x,0.),Vector2(0.,1.))
		for k in 12:
			var src:=start+k
			f._v(f._pos[src],X*side,f._uv[src],Vector2(f._uv2[src].x,1.))
		for k in 12:
			var l:=cap+1+k
			var r:=cap+1+(k+1)%12
			f._idx.append_array(PackedInt32Array([cap,l,r] if end==1 else [cap,r,l]))

static func _bolt(f:F,pt:Vector3,turn:Basis,phase:float):
	var out:=turn.y
	f.paint(Color("584736"),.65,.44)
	f.rod(pt,pt+out*.003,.019,.017,10)
	f.paint(Color("a18659"),.41,.78)
	f.rod(pt+out*.003,pt+out*.005,.015,.014,10)
	f.paint(Color("bfad87"),.33,.86)
	f.rod(pt+out*.005,pt+out*.008,.011,.009,6)
	f.paint(Color("352c27"),.61,.18)
	f.box(pt+out*.008,Vector3(.013,.0009,.0028),turn*Basis(Y,phase))

static func _shoe(f:F,x:float):
	var p:=Vector3(x,0.,-.571)
	f.paint(Color("32383b"),.58,.55)
	f.bevel(p+Y*.014,Vector3(.274,.027,.239),Basis.IDENTITY,.009)
	for side in [-1.,1.]:
		var screw:=p+Vector3(.104*side,.026,.079)
		f.paint(Color("7c6750"),.69,.34)
		f.rod(screw,screw+Y*.004,.023,-1.,8)
		f.paint(Color("888178"),.5,.76)
		f.rod(screw+Y*.004,screw+Y*.017,.016,.014,6)
		var joint:=p+Vector3(side*.046,.387,.167)
		f.paint(Color("32383b"),.53,.54)
		f.bevel(joint,Vector3(.018,.123,.142),Basis(X,.15),.006)
		f.paint(Color("928065"),.35,.72)
		f.rod(joint+X*side*.009,joint+X*side*.018,.02,-1.,6)
