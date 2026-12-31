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
		# Splice the replaced lengths directly over a crossmember.
		# Each end needs a screw and a small expansion gap.
		var joint:=.612 if i in [0,6] else (-.612 if i==3 else 0.)
		_plank(slats,anchor,tilt,i,joint)
		if i==7:
			for x:float in SUPPORTS:
				_crown_clip(hardware,anchor+X*x,tilt)
		for x:float in SUPPORTS:
			if x==joint:
				for s:float in [-1.,1.]:
					_bolt(hardware,anchor+X*(x+.035*s)+tilt.y*.036,tilt,i+s*2.26)
			else:
				_bolt(hardware,anchor+X*x+tilt.y*.036,tilt,i*2.47+x*3.83)
	for x:float in SUPPORTS:_shoe(hardware,x)
	var cuts:=[]
	for j in places.size():
		cuts.append(Color(posmod(j*43+deck*9,97)/97.,0.,0.,1.))
	DetailGrid.many(host,"SeasonedSlats",slats.mesh(),Mats.sm("relay_bench",TIMBER),places,cuts,163.,true,0.,92.)
	# Screws below a pixel at 35 m need neither shadow maps nor distant LODs.
	DetailGrid.many(host,"BenchFixings",hardware.mesh(),Mats.sm("relay_prop"),places,[],35.,false,0.,45.)

# A bent strip wraps both sides of the upper board. Its edges clear the
# timber and turn back into the support. The original bolt pins the strip.
static func _crown_clip(f:F,p:Vector3,tilt:Basis):
	var saved:=f.at
	f.at=saved*Transform3D(tilt,p)
	f.paint(Color("58402c"),.47,.64)
	for face:float in [-1.,1.]:
		f.bevel(Vector3(0,.037*face,.005),Vector3(.069,.007,.086),Basis.IDENTITY,.003)
		f.bevel(Vector3(0,.032*face,.045),Vector3(.069,.008,.03),Basis(X,.505*face),.003)
	f.paint(Color("95724e"),.37,.67)
	f.soft_box(Vector3(0,0,.054),Vector3(.069,.062,.01),.0045)
	for x:float in [-.028,.028]:
		f.rod(Vector3(x,.041,-.032),Vector3(x,.041,.037),.0028,-1.,6)
	f.at=saved

static func _plank(f:F,anchor:Vector3,tilt:Basis,id:int,joint:=0.):
	var wear:=1. if id in [0,4,7] else .46
	var depth:=.053+.0014*sin(id*7.4)
	var radius:=(.017 if id in [0,7] else .011)+.002*sin(id*1.738)
	var left:=-2.392-.005*cos(id*3.81)
	var right:=2.391+.005*sin(id*2.2)
	var nick:=-2.126+.29*fmod(id*1.748,1.)
	# Damage is confined to one arris between two bolts.
	var strike:=.86+.67*fmod(id*.617+.48,1.)
	var width:=.086+.051*cos(3.1*id)
	var stations:=[left,left+.008,left+.028,left+.059,-2.193,nick-.05,nick-.013,nick+.023,nick+.062,
		-1.39,-.612,0.,.612,strike-width,strike-.35*width,strike+.17*width,strike+width,2.193,right-.068,right-.028,right-.008,right]
	if joint!=0.:
		var seam:=stations.find(joint)
		var a:=stations.slice(0,seam)+[joint-.056,joint-.012,joint-.006]
		var b:=[joint+.006,joint+.012,joint+.063]+stations.slice(seam+1)
		_length(f,anchor,tilt,id,a,depth,radius,wear,nick,strike,width)
		_length(f,anchor,tilt,id,b,depth,radius,wear,nick,strike,width)
	else:
		_length(f,anchor,tilt,id,stations,depth,radius,wear,nick,strike,width)

static func _length(f:F,anchor:Vector3,tilt:Basis,id:int,stations:Array,depth:float,radius:float,
		wear:float,nick:float,strike:float,width:float) -> void:
	var first:=f._pos.size()
	f.paint(Color.WHITE,.48,0.,0.,id+1)
	# Four quarter rounds. The blows are confined to the leading arris,
	# leaving the underside and the timber under each washer undistorted.
	for j in stations.size():
		var x:float=stations[j]
		var tip:=j==0 or j==stations.size()-1
		var end_slope:=(-1. if j==0 else 1.) if tip else 0.
		var loss:=wear*(.0086 if x==nick-.013 else (.0053 if x==nick+.023 else 0.))
		var bruise:=wear*(.012 if x==strike-.35*width else (.0073 if x==strike+.17*width else 0.))
		var bow:=-.0034*sin((x+.612)*PI/1.58) if absf(x)>.612 and absf(x)<2.193 else 0.
		var inset:=.005 if tip else 0.
		# Rasp back both exposed corners of the crest rail and seat front.
		# Joint ends and the wood under the washers keep their square seats.
		var shoulder:=.0
		if id==0 or id==7:
			shoulder=.023*pow(smoothstep(2.334,2.396,absf(x)),2.)
		for corner in 4:
			var sign_y:=1. if corner==1 or corner==2 else -1.
			var sign_z:=1. if corner<2 else -1.
			var crushed:=corner==2
			var exposed:=corner==(1 if id==4 or id==7 else 2)
			var excess:=(loss if crushed else 0.)+(bruise if exposed else 0.)
			var fillet:=radius*(1.+wear*.25*sin(4.7*x+id*3.29+corner))
			for segment in 3:
				var a:float=PI*(1.-.5*corner-.25*segment)
				var fall:=end_slope
				if exposed and segment==1:fall+=bruise*(14. if x<strike else -21.)
				var n:=Vector3(fall,cos(a),sin(a)).normalized()
				# At a crushed edge the remaining quarter round must stay
				# monotone even on the slat with the smallest fillet.
				var dent:=minf(.46*excess,.64*fillet)
				var y:=sign_y*(.037-fillet-inset)+cos(a)*(fillet-dent)-excess+dent+bow
				var z:=sign_z*(depth-fillet-inset-shoulder)+sin(a)*fillet-sign_z*excess*.76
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
		var x:float=stations[-1] if end==1 else stations[0]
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
