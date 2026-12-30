extends RefCounted
## One column of up to three brush marks per surveyed site. The codepoints
## belong to Atlas, so renaming a generated village requires no new atlas.
const Atlas = preload("res://worlds/jing/atlas.gd")
const SACRED := "千愿树"
const TEMPLE := "太虚宫"
const GRID := Vector2i(8,10)
const CELL := 256
var alphabet := ""

func _init() -> void:
	for list in [Atlas.PREFIX,Atlas.SUFFIX,Atlas.KINDS,Atlas.TITLES,[SACRED,TEMPLE]]:
		for word: String in list:
			for letter in word:
				if not alphabet.contains(letter): alphabet += letter
	assert(alphabet.length()<=GRID.x*GRID.y)

func indices(title: String) -> Vector4:
	assert(title.length()<=3 and not title.is_empty())
	var result := Vector4(0,0,0,title.length())
	for i in title.length():
		var slot := alphabet.find(title[i])
		assert(slot>=0,"Missing tablet glyph on "+title)
		result[i] = float(slot)
	return result
