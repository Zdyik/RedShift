extends RefCounted
## Metres relative to the adjacent city. The landing is the centre of the
## outer gate's forecourt, on the same continuous map as the main town.
const NAMES := ["凌霄剑宗","百草丹谷","摘星阁"]
const THRONES := [Vector3(-811,383,-742),Vector3(787,264,-739),Vector3(-515,397,-748)]
const VALES := [Vector3(365,46,-33),Vector3(-367,71,-28),Vector3(342,48,69)]
const VALE_NAMES := ["照花洞","叠玉泉","悬星台"]
const VALE_KEYS := [KEY_Z,KEY_X,KEY_L]
const FORECOURT := Vector3(0,-15,125)
const KEYS := [KEY_U,KEY_I,KEY_O]

static func foot(i:int)->Vector3:
	return THRONES[i]+FORECOURT

static func mark(atlas,i:int)->Vector2:
	var p:=foot(i)
	return atlas.sites[atlas.CITIES[i]].pos+Vector2(p.x,p.z)

static func vale_entry(i:int)->Vector3:
	return THRONES[i]+VALES[i]+Vector3(0,0,15)

static func vale_mark(atlas,i:int)->Vector2:
	var p:=vale_entry(i)
	return atlas.sites[atlas.CITIES[i]].pos+Vector2(p.x,p.z)
