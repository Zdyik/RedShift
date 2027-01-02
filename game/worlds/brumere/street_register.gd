extends RefCounted
## The occupancy survey counts actual ordinary lots, excluding the station,
## minster and double-width industrial buildings. Reuse the same row plan
## as construction. Only the few hundred occupied addresses need caching.
const Atlas:=preload("atlas.gd")
const SHOP:=1
const HOME:=2
var addresses:Dictionary={}
var totals:Dictionary={}

static func style_at(city:int,cell:Vector2i,key:int)->int:
	var quarter:=hash(Vector3i(floori(cell.x/4.),city,floori(cell.y/4.)))%5
	return city if cell.length()<4. or key%5<3 else quarter

# Number of lots on each side. A single lot spans a whole row.
static func rows(cell:Vector2i,key:int,style:int)->Vector2i:
	var yard:=cell.y!=0 and cell.length()>2. and key%11<(4 if style==2 else 2)
	var shed:=cell.length()>2. and (key%7==0 or (style==1 and key%3==0))
	var square:=absi(cell.x)==1 and cell.y in [1,2]
	var wide:=shed or ((key>>16)%5==0 and not square)
	return Vector2i(1 if wide else 2,0 if yard else (1 if shed else 2))

func survey(city:int,atlas:Atlas)->void:
	if addresses.has(city):return
	var places:Dictionary={}
	# The two south lots face one another across the station approach.
	places[Vector2i(1,1)]=Vector2i(2,SHOP)
	places[Vector2i(-1,1)]=Vector2i(3,HOME)
	var candidates:Array[Vector3i]=[]
	var total:=0
	for x in range(-23,24):
		for z in range(-23,24):
			if x==0 and z in [0,1,2]:continue
			var cell:=Vector2i(x,z)
			if not atlas.occupied(cell,city):continue
			var key:=hash(Vector3i(x,city+361,z))
			var size:=rows(cell,key,style_at(city,cell,key))
			for j in 2:
				if size[j]!=2:continue
				total+=2
				# Keep the shallow buildings at railway clearances closed.
				if z==0 or places.has(cell):continue
				for i in 2:candidates.append(Vector3i(x,z,j*2+i))
	# A local shuffle leaves the city's decoration RNG untouched. Draw at
	# most one house in a block and spread the two types evenly by address.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(city,571103))
	var target:=roundi(total*.1)
	for i in candidates.size():
		if places.size()>=target:break
		var swap:=rng.randi_range(i,candidates.size()-1)
		var pick:=candidates[swap]
		candidates[swap]=candidates[i]
		var cell:=Vector2i(pick.x,pick.y)
		if places.has(cell):continue
		places[cell]=Vector2i(pick.z,SHOP if places.size()%2==0 else HOME)
	addresses[city]=places
	totals[city]=total

func address(city:int,cell:Vector2i)->Vector2i:
	return addresses[city].get(cell,Vector2i(-1,0))
