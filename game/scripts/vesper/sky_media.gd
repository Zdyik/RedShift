extends RefCounted
## Station sightlines and local sponsors. Building displays are solid
## cabinets in aerial_ads, including the former window-screen addresses.
const Plan = preload("res://scripts/vesper/plan.gd")
var shows := preload("res://scripts/vesper/exhibition.gd").new()

const BIO := 1
const MARKET := 2
const AXIOM := 3
const MIRA := 4
# Starting at the north-west corner, clockwise around the concourse.
# On each street use only the two addresses with an unobstructed view.
const PROGRAMMES := [
	[MARKET,0, 0,BIO, 0,0, 0,0],
	[AXIOM,0, MIRA,0, 0,0, 0,0],
	[BIO,0, 0,0, 0,MARKET, 0,AXIOM],
	[MIRA,0, MARKET,0, 0,0, 0,0],
	[BIO,0, 0,0, AXIOM,0, 0,0],
	[0,0, 0,AXIOM, 0,0, 0,0],
]
const STREETS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const ADDRESSES := [[2,3],[0,2],[1,0],[3,1]]

func plaza(parent: Node3D, cell: Vector2i, district: int) -> void:
	var main:bool=cell==Plan.STOPS[district]+Vector2i.UP
	if not main:
		# Neighbourhood commissions use the roof of a courtyard tower.
		# Leave interchanges, flight lanes and the six main vistas open.
		if (cell-Vector2i(Plan.STOPS[district])-Vector2i.UP).length_squared()<=16: return
		if Plan.express_x(cell.x) or Plan.express_z(cell.y):return
		if Plan.flyover(cell)>=0 or Plan.exchange(cell):return
		var key:=hash(Vector3i(cell.y,481,cell.x))
		if (key&7)==4:return
		for x in range(-2,3):
			for z in range(-2,3):
				var other:=cell+Vector2i(x,z)
				if Plan.express_x(other.x) or Plan.express_z(other.y):continue
				if hash(Vector3i(other.y,481,other.x))>key and Plan.square(other):return
	shows.place(parent,district,cell,main)
