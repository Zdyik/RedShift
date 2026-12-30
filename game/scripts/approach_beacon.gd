extends Node3D
## An approach gate is a navigation aid. It has no trigger or travel logic.
## Build repeated pieces in batches, including the two sets of lead-in strobes.
const RADIUS := 205.
var lanes: Array[MultiMeshInstance3D]=[]
var sequence := -1

func _ready() -> void:
	var frame:=Mats.std(Color("334456"),.36,.73)
	var ivory:=Mats.std(Color("dddcd1"),.28,.42)
	var trim:=Mats.std(Color("ad512a"),.27,.6)
	var dark:=Mats.std(Color("121e2f"),.31,.58)
	var ice:=Mats.glow(Color("a4eeff"),4.5)
	var amber:=Mats.glow(Color("ffa65b"),5.2)
	var quarter:=[]
	var radiators:=[]
	var longerons:=[]
	var flashes:=[]
	var chevrons:=[]
	for i in 4:
		var turn:=Basis(Vector3.BACK,i*TAU/4.+PI*.25)
		quarter.append(Transform3D(turn*Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO))
		for j in range(-5,6):
			var rib:=turn*Basis(Vector3.BACK,j*.107)
			radiators.append(Transform3D(rib,rib.x*(RADIUS+8.)))
		for j in [-1,1]:
			var mount:=turn*Basis(Vector3.BACK,j*.614)
			longerons.append(Transform3D(mount,mount.x*(RADIUS+3.)))
			flashes.append(Transform3D(mount,mount.x*(RADIUS+3.)+Vector3.BACK*25.6))
			for k in 2:
				chevrons.append(Transform3D(mount,mount.x*(RADIUS+3.)+Vector3.BACK*(5.+k*11.)))
	Kit.multi(self,Geo.ring_arc(RADIUS,11.,16.,-.63,.63,38),frame,quarter,false)
	Kit.multi(self,Geo.ring_arc(RADIUS-7.,3.,10.,-.585,.585,40),dark,quarter,false)
	Kit.multi(self,Geo.ring_arc(RADIUS-8.,2.,2.,-.48,.48,36),ice,quarter,false)
	Kit.multi(self,Geo.ring_arc(RADIUS+15.,1.3,8.,-.61,.61,40),frame,quarter,false)
	Kit.multi(self,Geo.rbox(Vector3(12.,18.,24.),1.6),ivory,radiators,false)
	Kit.multi(self,Geo.rbox(Vector3(22.,16.,49.),2.8),dark,longerons,false)
	Kit.multi(self,Geo.rbox(Vector3(23.,16.4,5.),.8),trim,chevrons,false)
	Kit.multi(self,Geo.rbox(Vector3(14.,7.,3.),1.),amber,flashes,false)
	for index in 3:
		var strip:=[]
		for x:Transform3D in quarter:
			var side:=x.basis.x
			for j in 2:
				var offset:=100.+(index+3*j)*74.
				strip.append(Transform3D(x.basis,side*(153.+offset*.14)+Vector3.BACK*offset))
		lanes.append(Kit.multi(self,Geo.rbox(Vector3(5.,14.,3.),.7),ice,strip,false))

func signal_inbound(time:float) -> void:
	var next:=posmod(-int(time*5.),3)
	if next==sequence:return
	sequence=next
	for i in lanes.size():lanes[i].visible=i==next

func contact(at:Vector3) -> bool:
	var p:=to_local(at)
	return absf(p.z)<43. and absf(Vector2(p.x,p.y).length()-RADIUS)<48.
