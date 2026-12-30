extends SceneTree
## Check the CPU and GPU contract without a graphics driver. Exercise real
## doors, raised geometry, crossing a bin, negative map addresses and rebasing.
const Field = preload("res://scripts/vesper/ground_contacts.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Street = preload("res://scripts/vesper/streetscape.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Access = preload("res://scripts/vesper/access.gd")
var errors := 0

func expect(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

# Mirror support_shadow's tile and page selection, read back the stored
# half floats, then evaluate the unsigned distance to the unrounded seat.
func distance(at: Vector2, map_cell: Vector2i, image: Image) -> float:
	var cell := Vector2i((at/Plan.BLOCK).floor())
	var page := cell-map_cell+Vector2i.ONE
	if page.x<0 or page.y<0 or page.x>2 or page.y>2: return INF
	var p := at-Vector2(cell)*Plan.BLOCK
	var bin := Vector2i((p/Field.SCALE).floor())
	var q := p-(Vector2(bin)+Vector2.ONE*.5)*Field.SCALE
	var result := INF
	for i in Field.LIMIT:
		var bounds := image.get_pixel(bin.x*Field.LIMIT+i,bin.y+(page.y*3+page.x)*Field.CELLS)
		if bounds.b==bounds.r: break
		if bounds.b<bounds.r:
			var centre := Vector2(bounds.r+bounds.b,bounds.g+bounds.a)*.5
			result = minf(result,maxf(0.,q.distance_to(centre)-.5*(bounds.r-bounds.b)))
			continue
		var gap := (Vector2(bounds.r,bounds.g)-q).max(q-Vector2(bounds.b,bounds.a))
		result = minf(result,gap.maxf(0.).length())
	return result

func _initialize() -> void:
	var street := Street.new()
	var b := Batch.new(street.palette)
	b.ground = Field.new()
	b.box(Vector3(60.,.22,64.),Vector3(.26,.2,.6),Color.WHITE)
	b.box(Vector3(49.,.22,53.),Vector3(.26,.2,.6),Color.WHITE,null,PI*.5)
	b.box(Vector3(48.,1.25,65.),Vector3(2.,.1,.4),Color.WHITE)
	b.solid(Vector3(48.,.37,65.),Vector3(2.,.5,.4))
	b.ground.disc(Vector3(32.,.12,37.),.99)
	b.root.set_meta("supports",b.ground.data)
	var id := Vector2i(-22,19)
	var blocks := {id:b.root}
	for shift: Vector2i in [Vector2i.ZERO,Vector2i(-1,0),Vector2i(1,1)]:
		var origin := id+shift
		var base := Vector2(id-origin)*Plan.BLOCK
		# Move centre and origin independently, as in a long street run.
		var center := id-shift
		street.reflect_signs(blocks,center,origin)
		for dx: float in [-.31,-.015,.0001,.28]:
			var actual := distance(base+Vector2(60.+dx,64.),center-origin,street.receivers)
			expect(absf(actual-maxf(absf(dx)-.13,0.))<.002,"overlapping bins, rebased origin")
		expect(distance(base+Vector2(49.21,53.),center-origin,street.receivers)<.001,"turned base")
		expect(absf(distance(base+Vector2(32.8,37.8),center-origin,street.receivers)-.14137)<.002,"round planter")
		expect(is_inf(distance(base+Vector2(48.,65.),center-origin,street.receivers)),"raised bench and invisible collider")
		expect(is_inf(distance(base+Vector2(60.,64.+Plan.BLOCK),center-origin,street.receivers)),"no repeat into adjacent block")
	for i in 4:
		for site in [Vector2i.ZERO,Vector2i(3,7),Vector2i(-8,11)]:
			var entry := Access.entry(site,i)
			var test := Field.new()
			test.walls(site,i,true)
			var slab := Image.create(Field.SIZE.x,Field.SIZE.y*9,false,Image.FORMAT_RGBAH)
			slab.blit_rect(test.data,Rect2i(Vector2i.ZERO,Field.SIZE),Vector2i(0,4*Field.CELLS))
			for offset: float in [0.,-1.,1.,-1.8,1.8]:
				var pos := entry*Vector3(offset,0.,.05)
				var d := distance(Vector2(pos.x,pos.z),Vector2i.ZERO,slab)
				expect((d>.5 if absf(offset)<1.6 else absf(d-.05)<.003),"clear doorway and grounded wall")
	b.root.free()
	print("VESPER CONTACTS ","PASS" if errors==0 else "FAIL")
	quit(int(errors>0))
