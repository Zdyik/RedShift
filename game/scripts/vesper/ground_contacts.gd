extends RefCounted
## A spatial index of real ground-level support faces. One row of eight
## rectangles per 4 m bin, in bin-local metres, with a margin for penumbrae.
## Coordinates stay small in half floats, even at the far edge of the city.
const CELLS := 48
const SCALE := 4.
const LIMIT := 8
const SOURCES := 3
enum { SEAT = 1, BOOTH = 2, FEEDER = 8 }
const REACH := .64
const Access = preload("res://scripts/vesper/access.gd")
# Keep the footprint rows intact. Three local source frames per 4 m bin
# follow them in the same image, so origin shifts reuse the existing upload.
const SIZE := Vector2i(CELLS*(LIMIT+SOURCES),CELLS)
var data := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBAH)
var counts := PackedByteArray()
var sources := PackedByteArray()

func _init() -> void:
	counts.resize(CELLS*CELLS)
	sources.resize(CELLS*CELLS)

func runoff(pose:Transform3D, half_span:Vector2, profile:float) -> void:
	# Profiles match supports.gdshaderinc. There are only four cardinal
	# facings. Store translation relative to the bin, with no world offset.
	var face := roundi(atan2(pose.basis.z.x,pose.basis.z.z)*2./PI)&3
	var extent := (half_span if face%2==0 else Vector2(half_span.y,half_span.x))+Vector2.ONE*.85
	var mid := Vector2(pose.origin.x,pose.origin.z)
	var a := Vector2i(((mid-extent)/SCALE).floor()).maxi(0)
	var b := Vector2i(((mid+extent)/SCALE).floor()).mini(CELLS-1)
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var i := z*CELLS+x
			if sources[i]>=SOURCES: continue
			var p := mid-Vector2(x+.5,z+.5)*SCALE
			data.set_pixel(CELLS*LIMIT+x*SOURCES+sources[i],z,Color(p.x,p.y,profile,face))
			sources[i]+=1

func walls(cell: Vector2i, corner: int, open: bool) -> void:
	var door := Access.side(cell,corner) if open else -1
	for face in 4:
		var turn := Basis(Vector3.UP,face*PI*.5)
		var gap := Access.DOOR if face==door else 0.
		var span := Access.DEPTH-gap
		var edge := Access.centre(corner)+turn.z*(Access.DEPTH-.15)
		for s: float in [-1.,1.]:
			put(edge+turn.x*s*(gap+span*.5),turn.x.abs()*span+turn.z.abs()*.3)

func disc(at: Vector3, radius: float) -> void:
	put(at,Vector3(radius*2.,0.,radius*2.),true)

func put(at: Vector3, size: Vector3, circular := false, elevated_seat := false) -> void:
	# Kerbs and lane furniture have their own sub-centimetre profiles.
	var mid := Vector2(at.x,at.z)
	var extent := Vector2(size.x,size.z)*.5
	if minf(extent.x,extent.y)<.023 or maxf(extent.x,extent.y)>20.: return
	if minf(minf(at.x,at.z),192.-maxf(at.x,at.z))<9.85: return
	var lo := mid-extent
	var hi := mid+extent
	var a := Vector2i(((lo-Vector2.ONE*REACH)/SCALE).floor()).maxi(0)
	var b := Vector2i(((hi+Vector2.ONE*REACH)/SCALE).floor()).mini(CELLS-1)
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var index := z*CELLS+x
			var idx := counts[index]
			if idx>=LIMIT: continue
			var base := Vector2(x+.5,z+.5)*SCALE
			var p := lo-base
			var q := hi-base
			# Reverse X for circular feet, Y for the elevated seat canopy.
			var packed := Color(q.x,p.y,p.x,q.y) if circular else Color(p.x,p.y,q.x,q.y)
			if elevated_seat: packed=Color(p.x,q.y,q.x,p.y)
			data.set_pixel(x*LIMIT+idx,z,packed)
			counts[index] = idx+1
