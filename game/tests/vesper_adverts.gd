extends SceneTree
## godot --headless --path game --script res://tests/vesper_adverts.gd
const Plan = preload("res://scripts/vesper/plan.gd")
const Street = preload("res://scripts/vesper/street.gd")
const Scape = preload("res://scripts/vesper/streetscape.gd")
const Piazza = preload("res://scripts/vesper/piazza.gd")
const Lobby = preload("res://scripts/vesper/lobby.gd")
var errors := 0

func check(ok: bool, why: String) -> void:
	if ok: return
	if errors < 8: printerr("FAIL ",why)
	errors += 1

func _initialize() -> void:
	var street := Scape.new()
	var sign: ShaderMaterial = street.shops._sign
	check(sign.get_shader_parameter("fascia")==street.deck.get_shader_parameter("signs"),"reflection atlas")
	check(sign.get_shader_parameter("wall")==street.poster.get_shader_parameter("atlas"),"terminal atlas")
	var sizes := {"wall":Vector2(3072,4096),"shops":Vector2(4096,2048),"fins":Vector2(2048,4096),
		"blades":Vector2(2304,2304),"paper":Vector2(1920,1280)}
	for id in sizes:
		var tex: Texture2D = load("res://assets/vesper/adverts/"+id+".png")
		check(tex!=null and tex.get_size()==sizes[id],"atlas dimensions "+id)
	for page in 128:
		var alpha := roundf((page+.5)/128.*255.)/255.
		check(floori(alpha*128.)==page,"8-bit instance page")
	var all_pages := {}
	var lobby := Lobby.new()
	for district in 6:
		var stop: Vector2i = Plan.STOPS[district]
		check(Scape.board_page(stop+Vector2i.LEFT,district,1)==district*3,"west campaign")
		check(Scape.board_page(stop+Vector2i(-1,-1),district,0)==district*3+1,"corner campaign")
		lobby._prepare(district)
		for seed_id in range(0,160,7):
			var mesh := MeshInstance3D.new()
			mesh.material_override = lobby._surface
			lobby._posters(mesh,seed_id)
			var seen := {}
			for uniform_name in ["entry_prints","rear_prints"]:
				var pages: Vector4 = mesh.get_instance_shader_parameter(uniform_name)
				for idx in 4:
					var p := int(pages[idx])
					check(p>=0 and p<24 and not seen.has(p),"duplicate lobby print")
					check(p!=district*3 and p!=district*3+1,"entrance duplicated indoors")
					seen[p] = true
			check(seen.has(district*3+2),"local poster")
			mesh.free()
		for x in range(-4,5):
			for y in range(-4,5):
				var cell := stop+Vector2i(x,y)
				var flags := {}
				for i in 16: flags[Piazza.fin(hash(cell),district,i)] = true
				check(flags.size()==16,"duplicate plaza fin")
				var block := {}
				for side in 4:
					var p := Scape.board_page(cell,district,side)
					block[p] = true
					all_pages[p] = true
					check(p>=0 and p<Scape.BOARD_COLORS.size(),"missing spill colour")
				check(block.size()==4,"same-block wall repeat")
				for delta in [Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1),Vector2i(1,-1)]:
					var other: Vector2i = cell+delta
					for side in 4:
						check(not block.has(Scape.board_page(other,Plan.district(other),side)),"adjacent wall repeat")
				for axis in 2:
					var road := {}
					var other := cell+(Vector2i.DOWN if axis==0 else Vector2i.RIGHT)
					for i in 16:
						road[Street.tenant(cell,axis,i)] = true
						road[Street.tenant(other,axis+2,i)] = true
					check(road.size()==32,"repeated tenant on opposing sidewalks")
	check(all_pages.size()==24,"reachable campaigns")
	print("VESPER ADS ", "PASS" if errors==0 else "FAIL", "   486 blocks, 972 streets, 138 lobbies, ",errors," errors")
	quit(int(errors>0))
