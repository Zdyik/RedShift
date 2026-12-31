extends RefCounted
## Direct sunlight on foot. Keep the authored far reach for terrain.
## 8192 atlas, four 4096² cascades on a single shadow-casting sun.
static func direct(sun: DirectionalLight3D, reach: float, lift := 0.) -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = reach
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = minf(.09,lerpf(2.25,22.,lift)/reach)
	sun.directional_shadow_split_2 = minf(.29,lerpf(10.6,72.,lift)/reach)
	sun.directional_shadow_split_3 = minf(.56,lerpf(53.,184.,lift)/reach)
	sun.light_angular_distance = 0.
	# Keep a sub-texel PCF footprint to integrate moving coverage. A binary
	# nearest sample aliases as soon as a narrow wire crosses a texel.
	sun.shadow_blur = .38
	sun.shadow_bias = .018
	sun.shadow_normal_bias = .43

# A narrow lens keeps small blades readable beyond the normal 53 m
# boundary. Ease out the third cascade for those views without expanding
# the two contact cascades or taking range away from the landscape.
static func focus_canopy(sun:DirectionalLight3D, lift:float, fov:float) -> void:
	var zoom:=1.-smoothstep(12.,44.,fov)
	var edge:=lerpf(53.+22.*zoom,184.,lift)
	sun.directional_shadow_split_3=minf(.56,edge/sun.directional_shadow_max_distance)

# Keep the three inner boundaries in metres. Optical zoom reduces the
# world-space footprint of the fourth split, leaving room for more range.
static func extended(base:float,fov:float,lift:float,far_plane:float)->float:
	var zoom:=1.-smoothstep(11.,45.,fov)
	var survey:=clampf(lift,0.,1.)
	var gain:=maxf(zoom,.55*survey)
	return lerpf(base,maxf(base,minf(far_plane*.86,base*1.72+290.)),gain)

static func horizon(sun:DirectionalLight3D,base:float,fov:float,lift:float,far_plane:float)->void:
	var reach:=extended(base,fov,lift,far_plane)
	direct(sun,reach,lift)
	focus_canopy(sun,lift,fov)
	sun.directional_shadow_fade_start=.86
