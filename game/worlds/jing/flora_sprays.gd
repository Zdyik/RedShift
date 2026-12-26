extends RefCounted
## A small cutout atlas painted once, in memory. A card holds a whole spray
## rooted at (.5, 1). R is light, G is twig coverage, B is flower pollen.
enum { PINE, MAPLE, BLOSSOM, BAMBOO, WILLOW, TURF, PLUME, LEAF }
const TILE := 256
var _sheet := Image.create_empty(TILE * 4, TILE * 2, false, Image.FORMAT_RGBA8)
var _rng := RandomNumberGenerator.new()
var _origin := Vector2i.ZERO

func build(photo := false) -> ImageTexture:
	_rng.seed = 720184
	for tile in 8:
		_origin = Vector2i(tile % 4, tile >> 2) * TILE
		if photo and tile in [PINE,MAPLE,BLOSSOM,LEAF]:
			_natural(tile)
			continue
		match tile:
			WILLOW: _curtain()
			TURF: _sedge()
			PLUME: _plume()
			_: _spray(tile)
	_sheet.generate_mipmaps()
	return ImageTexture.create_from_image(_sheet)

func _rand(a: float, b: float) -> float:
	return _rng.randf_range(a,b)

func _stroke(a: Vector2, b: Vector2, width: float, ink: Color, blade := false) -> void:
	var steps := maxi(1, ceili(a.distance_to(b)))
	for i in steps + 1:
		var t := float(i) / steps
		var w := int(width * (4.0*t*(1.0-t) if blade else (1.0-.5*t)))
		var p := Vector2i(a.lerp(b,t)) - Vector2i(w,w)
		if p.x < 3 or p.x+2*w > 252 or p.y < 3 or p.y+2*w > 252:
			continue
		_sheet.fill_rect(Rect2i(_origin+p, Vector2i.ONE*(1+2*w)), ink)

func _spray(tile: int) -> void:
	var base := Vector2(128,252)
	var wood := Color(.5,1,0)
	_stroke(base,Vector2(127,36),2.1,wood)
	# Offset the opposing twigs, and darken the layers towards the stem.
	for row in 14:
		var f := row/13.
		var side := -1.0 if row%2 == 0 else 1.0
		var a := Vector2(128,216-f*155)
		var b := a + Vector2(side*(43 + 52*sin(.37 + f*PI))*_rand(.73,1.16),_rand(-63,-23))
		_stroke(a,b,1.1,wood)
		var hue := .49+.31*f
		for j in 9:
			var t := (j + 1.0)/9.0
			var p := a.lerp(b,t)+Vector2(_rand(-3.,3.),_rand(-4.,4.))
			var angle := _rand(-.63,.63) + (1.26 if j%2 else .11)*side
			var v := Vector2.UP.rotated(angle)
			var tone := Color(clampf(hue+_rand(-.16,.25),.25,1.),0,0)
			match tile:
				PINE:
					for needle in 6:
						var d := Vector2.UP.rotated(_rand(-1.2,1.2)+.36*side)
						_stroke(p,p+d*_rand(8,31),.85,Color(hue+_rand(-.22,.21),0,0))
				MAPLE:
					var size := _rand(8,19)
					for lobe in range(-2,3):
						_stroke(p,p+v.rotated(lobe*.62)*size*(1.-.16*absf(lobe)),2.5,tone,true)
					_stroke(p,p+v*size*.68,.5,Color(tone.r+.12,0,0))
				BLOSSOM:
					var radius := _rand(4.5,9.5)
					for petal in 5:
						_stroke(p,p+v.rotated(petal*TAU/5.)*radius,.37*radius,tone,true)
					_stroke(p,p+v*1.9,2.,Color(.89,0.,.87))
				BAMBOO:
					if j % 2:
						v = Vector2(side*.68,.73).rotated(_rand(-.5,.5))
					_stroke(p,p+v*_rand(28,55),2.4,tone,true)
				_:
					_stroke(p,p+v*_rand(11,24),4.6,tone,true)

# A fan of forked twigs with gaps between leaflets. Light and shade vary
# across the same stem so the mip chain still carries a volume cue.
func _natural(tile: int) -> void:
	var stem := Vector2(128,251)
	var wood := Color(.36,1.,0.)
	for i in 13:
		var f := (i+1)/13.
		var s := -1. if i%2 else 1.
		var fork := Vector2(128+sin(4.8*f)*8.,239.-183.*f)
		_stroke(stem,fork,2.23-1.38*f,wood)
		stem = fork
		var reach := (32.+69.*sin(.34+f*2.67))*_rand(.72,1.04)
		var end := stem + Vector2(s*reach,-_rand(31.,64.)*(1.-.31*f))
		var mid := stem.lerp(end,.53) + Vector2(s*7.,_rand(-13,11))
		_stroke(stem,mid,1.32,wood)
		_stroke(mid,end,1.04,wood)
		for j in 5:
			var u := (j+.8)/5.
			var start := stem.lerp(mid,2.*u) if u<.5 else mid.lerp(end,2.*u-1.)
			var direction := (end-stem).normalized().rotated(s*(.83 if j%2 else -.73)+_rand(-.31,.31))
			var t := start+direction*_rand(14.,34.)
			_stroke(start,t,.68,wood)
			for k in 4:
				var p := start.lerp(t,.3+.23*k)
				var dir := direction.rotated((-1. if k%2 else 1.)*_rand(.42,1.27))
				var tone := Color(clampf(.34+.24*u+.17*f+_rand(-.23,.28),.24,1.),0.,0.)
				match tile:
					PINE:
						for a in 5:
							var ray := dir.rotated(_rand(-.92,.92))
							_stroke(p,p+ray*_rand(8.,23.),.73,tone,true)
					MAPLE:
						var length := _rand(7.5,16.)
						for lobe in range(-2,3):
							var ray := dir.rotated(lobe*.57)*length*(1.-.19*absf(lobe))
							_stroke(p,p+ray,1.9,tone,true)
						_stroke(p,p+dir*length*.68,.45,Color(tone.r*.65,0,0))
					BLOSSOM:
						var size := _rand(4.4,8.2)
						for a in 5: _stroke(p,p+dir.rotated(a*TAU/5.)*size,size*.31,tone,true)
						_stroke(p,p+dir,1.4,Color(.52,.0,.79))
					_:
						_stroke(p,p+dir*_rand(9.,19.),3.2,tone,true)

func _curtain() -> void:
	for i in 9:
		var p := Vector2(37 + i*22,3)
		var count := _rng.randi_range(12,20)
		for j in count:
			var q := p+Vector2(3.3*cos(.5*j+i),11.)
			_stroke(p,q,1.2,Color(.41,.53,0))
			var v := Vector2.DOWN.rotated(_rand(.29,.97)*(1. if j%2 else -1.))
			_stroke(p,p+v*_rand(16,32),3.,Color(_rand(.45,.95),0,0),true)
			p = q

func _sedge() -> void:
	for i in 43:
		var dx := _rand(-110,110)
		var length_y := _rand(115,242)-absf(dx)*.48
		var p := Vector2(127+dx*.4,252)
		var a := p
		for j in 10:
			var t := (j+1)/10.
			var q := a+Vector2(dx*.63*t*t,-length_y*(1.34-.34*t)*t)
			_stroke(p,q,3.8*(1.-t*t),Color(.26+.38*t+_rand(.03,.22),0.,0.))
			p = q

func _plume() -> void:
	for j in 100:
		var t := j/100.
		var p := Vector2(128,252-231*t)
		var side := -1. if j%2 else 1.
		var delta := Vector2(_rand(30,113)*side,_rand(-76,-16))*(1.1-.93*t)
		var tone := Color(_rand(.53,.92),0,0)
		_stroke(p,p+delta,1.5,tone)
		for i in 5:
			var q := p+delta*_rand(.23,.92)
			_stroke(q,q+Vector2(13*side,_rand(-21,-8)),1.6,tone)
