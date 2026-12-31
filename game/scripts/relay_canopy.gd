extends RefCounted
## Canopy foliage in station-local gravity. A single surface per species
## holds folded branch sprays, real secondary shoots, bent individual leaves,
## and (on the habitat decks) curved palm pinnae or snowy spruce needles.
## Coarse index buffers omit small leaves but keep all primary branch tips.
const FOREST := "res://worlds/jing/materials/forest/"
const Forge:=preload("res://scripts/relay_forge.gd")
const UP := Vector3.UP
const LEAF := 4
const SPRUCE := 5
const FROST := 6
const PALM := 7
const BUD := 8
const TWIG := 9
const FAN := 10
const GRAMINOID := 11
const HUSK := 12
const PETIOLE := 13
# Endpoints and half-width at the widest point in the actual 1024² scan.
# Several leaves lean to one side and the last fifth of the top row is empty.
const LEAVES := [
	[Vector2(.091,.398),Vector2(.088,.016),.080],
	[Vector2(.274,.393),Vector2(.274,.016),.096],
	[Vector2(.415,.361),Vector2(.400,.021),.069],
	[Vector2(.593,.362),Vector2(.576,.041),.078],
	[Vector2(.750,.415),Vector2(.695,.014),.077],
	[Vector2(.092,.976),Vector2(.088,.621),.088],
	[Vector2(.266,.996),Vector2(.271,.574),.092],
	[Vector2(.483,.990),Vector2(.500,.593),.087]
]
var pos := PackedVector3Array()
var nor := PackedVector3Array()
var uv := PackedVector2Array()
var data := PackedVector2Array()
var col := PackedColorArray()
var full := PackedInt32Array()
var medium := PackedInt32Array()
var coarse := PackedInt32Array()

# Use the exact same partition and aggregate bounds for both halves of a
# tree. Otherwise an entire row of lightweight crowns could cull before
# the trunks, or outlive them by the difference in cell centres.
static func paired(host:Node3D,poses:Array,trunk:String,crown:String,wood:Mesh,leaves:Mesh,
		bark:Material,leaf:Material,reach:float,cell:float):
	var blocks:=Forge.partition(poses,reach,cell)
	var box:=wood.get_aabb().merge(leaves.get_aabb()).grow(.18)
	for key in blocks:
		var ids:Array=blocks[key]
		var bounds:AABB=poses[ids[0]]*box
		for i in range(1,ids.size()):bounds=bounds.merge(poses[ids[i]]*box)
		var timber:=Forge.batch(host,key,ids,trunk,wood,bark,poses,[],reach,true,0.,blocks.size()==1)
		var foliage:=Forge.batch(host,key,ids,crown,leaves,leaf,poses,[],reach,true,0.,blocks.size()==1)
		timber.custom_aabb=bounds
		foliage.custom_aabb=bounds

static func material(parameters:={})->ShaderMaterial:
	var mat:=Mats.sm("relay_leaf",parameters)
	mat.set_shader_parameter("blade_d",preload(FOREST+"island_tree_02_leaves_diff_1k.jpg"))
	mat.set_shader_parameter("blade_n",preload(FOREST+"island_tree_02_leaves_nor_gl_1k.jpg"))
	mat.set_shader_parameter("blade_a",preload(FOREST+"island_tree_02_leaves_alpha_1k.jpg"))
	mat.set_shader_parameter("needle_d",preload(FOREST+"pine_tree_01_twig_diff_1k.jpg"))
	mat.set_shader_parameter("needle_a",preload(FOREST+"pine_tree_01_twig_alpha_1k.jpg"))
	return mat

func mesh(small:=false)->ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=nor
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=data
	arrays[Mesh.ARRAY_COLOR]=col
	arrays[Mesh.ARRAY_INDEX]=full
	var result:=ArrayMesh.new()
	var lods:={}
	if medium.size()>0 and medium.size()<full.size(): lods[.011 if small else .056]=medium
	if coarse.size()>0 and coarse.size()<medium.size(): lods[.029 if small else .168]=coarse
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	return result

func _v(p:Vector3,n:Vector3,coord:Vector2,code:float,flex:float,tone:Color)->void:
	pos.append(p)
	nor.append(n.normalized())
	uv.append(coord)
	data.append(Vector2(code,flex))
	col.append(tone)

static func _quad(target:PackedInt32Array,k:int,step:int=2)->void:
	target.append_array(PackedInt32Array([k,k+step,k+1,k+1,k+step,k+step+1]))

# Fold in the entire shoot around its own stem. Each half turns slightly
# out of plane, keeping the silhouette open when seen edge-on.
func spray(start:Vector3,rise:Vector3,span:Vector3,normal:Vector3,tone:Color,kind:int,phase:float)->void:
	var axis:=rise.normalized()
	var first:=pos.size()
	var bend:=normal*rise.length()*.117
	var roll:=.84*sin(phase*31.)
	for j in 3:
		var t:=j*.5
		var c:=start+rise*t+(bend if j==1 else Vector3.ZERO)
		var w:=span.rotated(axis,roll*(t-.5))
		var n:=normal+axis*(t-.39)*.45
		for s:float in [-1.,1.]:
			var point:=c+w*s+normal*(s*roll*.018)
			_v(point,n+w.normalized()*.38*s,Vector2(.5+s*.5,1.-t),kind*2.+phase,.23+.68*t,tone.darkened(.16*(1.-t)))
		if j: _quad(full,first+2*(j-1))
	_quad(medium,first,4)
	_quad(coarse,first,4)

func twig(start:Vector3,tip:Vector3,size:float,hue:Color,phase:float,base_flex:=0.,tip_flex:=.23)->void:
	var axis:=(tip-start).normalized()
	var side:=axis.cross(UP if absf(axis.y)<.89 else Vector3.RIGHT).normalized()
	var first:=pos.size()
	for i in 3:
		var n:=side.rotated(axis,i*TAU/3.)
		_v(start+n*size,n,Vector2.ZERO,TWIG*2.+phase,base_flex,hue)
		_v(tip+n*size*.27,n,Vector2.ONE,TWIG*2.+phase,tip_flex,hue)
	for i in 3:
		var k:=first+i*2
		var l:=first+((i+1)%3)*2
		var face:=PackedInt32Array([k,l,k+1,k+1,l,l+1])
		full.append_array(face)
		if i!=1: medium.append_array(face)
		if i==0: coarse.append_array(face)

# Each terminal leaf is rooted by its petiole. Its centre rib carries a
# different slope from either margin. UV coordinates are in the botanical
# scan and follow the flexing mesh around the curved blade.
func blade(start:Vector3,v:Vector3,wing:Vector3,tone:Color,phase:float,kind:=LEAF,retain:=false,base_flex:=.23)->void:
	var axis:=v.normalized()
	var side:=wing.slide(axis).normalized()
	var n:=side.cross(axis).normalized()
	if n.y<0.: n=-n
	var first:=pos.size()
	var cell:Array=LEAVES[clampi(int(phase*LEAVES.size()),0,LEAVES.size()-1)]
	var origin:Vector2=cell[0]
	var end:Vector2=cell[1]
	var curve:=v.length()*(.08+.12*phase)
	var turns:=3 if kind==PALM else 2
	for j in turns+1:
		var t:=float(j)/turns
		var c:=start+v*t+n*sin(t*PI)*curve
		var width:=wing.length()*(.49+.52*sin(PI*t))
		var normal:=n+axis*(t-.5)*.92
		var stem:=side.rotated(axis,(phase-.53)*1.48*t)
		for s in [-1.,0.,1.]:
			var at:Vector3=c+stem*width*s+n*width*.27*(1.-absf(s))
			var chart:=origin.lerp(end,t)
			chart.x=clampf(chart.x+s*cell[2]*(.51+.49*sin(PI*t)),.002,.998)
			if kind in [SPRUCE,FROST]:
				chart=Vector2(.135-.006*t+s*(.03+.067*t+.051*sin(PI*t)),lerpf(.444,.039,t))
			_v(at,normal+stem*s*.41,chart,kind*2.+phase,base_flex+t*.72,tone.darkened(.22*(1.-t)))
		if j:
			_quad(full,first+3*(j-1),3)
			_quad(full,first+3*(j-1)+1,3)
	if retain:
		var last:=first+turns*3
		var face:=PackedInt32Array([first,last,first+2,first+2,last,last+2])
		medium.append_array(face)
		coarse.append_array(face)

func flower(p:Vector3,axis:Vector3,phase:float,scale:float)->void:
	var n:=(axis+UP*.43).normalized()
	var axis_x:=n.cross(Vector3.RIGHT if absf(n.x)<.92 else UP).normalized()
	for j in 5:
		var k:=pos.size()
		var ray:=axis_x.rotated(n,TAU*(j*.2+phase))
		var across:=n.cross(ray)
		var ray_len:=scale*(.88+.13*sin(j*2.43+phase*6.))
		for sample in [Vector2(0.,0.),Vector2(.4,-.31),Vector2(.4,.31),Vector2(.84,-.39),Vector2(.84,.39),Vector2(1.,-.16),Vector2(1.,.16)]:
			var t:float=sample.x
			var side:float=sample.y
			var fold:=t*t*(.34+.25*cos(j+phase))+side*side*.62
			var tip:=p+(ray*t+across*side+n*fold)*ray_len
			var hue:=Color("b45e45").lerp(Color("ffe6d9"),smoothstep(.0,.73,t))
			_v(tip,n-ray*(.54*t)-across*side,Vector2.ZERO,2.*BUD+phase,.61+.05*t,hue)
		full.append_array(PackedInt32Array([k,k+1,k+2]))
		_quad(full,k+1)
		_quad(full,k+3)
