extends RefCounted
## Alternate index buffers for the same cut stones. Keep every arch,
## opening, handrail, spindle and lamp at every projected size. Nothing
## here changes the vertices, joint UVs, walking path or collision.
var _cursor := 0
# Small planing marks merge first. Keep the opening of the carved ring
# and the six petals on each bud longer than the fluting of the posts.
const ERROR := [.026,.055,.109,.205]
var _tiers : Array[PackedInt32Array] = []

func _init() -> void:
	for i in ERROR.size(): _tiers.append(PackedInt32Array())

func _preserve(indices: PackedInt32Array, stop: int) -> void:
	if stop>_cursor:
		var keep := indices.slice(_cursor,stop)
		for tier in _tiers: tier.append_array(keep)
	_cursor = indices.size()

func finish(indices: PackedInt32Array) -> Dictionary:
	_preserve(indices,indices.size())
	var levels := {}
	for i in ERROR.size(): levels[ERROR[i]] = _tiers[i]
	return levels

# Each strip has four independent vertices per face because the adjoining
# stone arrises have different normals. Retain both end rows and all
# the original cross sections, joining only along the length of a strip.
func sweep(indices: PackedInt32Array, first_vertex: int, rows: int, width: int,
		middle: int, distant: int, upright := false) -> void:
	_preserve(indices,indices.size()-6*width*rows)
	for i in ERROR.size():
		var out := _tiers[i]
		# Uprights, long rails and the short oval eye have distinct
		# projected errors. Avoid changing all three on one frame.
		var step := middle
		if i==0 and upright: step=1
		if i==2 and middle>1: step=distant
		if i==3: step=distant
		for row in range(0,rows,step):
			var tail := mini(row+step,rows)-1
			for j in width:
				var a := first_vertex+4*(row*width+j)
				var b := first_vertex+4*(tail*width+j)
				if upright:
					out.append_array(PackedInt32Array([a,b+2,b+1,a,a+3,b+2]))
				else:
					out.append_array(PackedInt32Array([a,b+2,a+1,a,b+3,b+2]))

func turn(indices: PackedInt32Array, start: int, vertex: int, sides: int, profile: Array[Vector2]) -> void:
	_preserve(indices,start)
	for i in ERROR.size():
		var out := _tiers[i]
		var step := 2
		if i==0 and sides!=24: step=1
		if i==3 or (i==2 and sides==24): step=4
		var stride := sides+1
		for row in range(1,profile.size()):
			for j in range(0,sides,step):
				var p := vertex+(row-1)*stride+j
				# The last row of a pointed bud collapses at the apex.
				if profile[row].x>0.:
					out.append_array(PackedInt32Array([p,p+step+stride,p+stride]))
				out.append_array(PackedInt32Array([p,p+step,p+step+stride]))

func petal(indices: PackedInt32Array, start: int) -> void:
	_preserve(indices,start)
	var petals := indices.slice(start)
	for i in ERROR.size()-1: _tiers[i].append_array(petals)
