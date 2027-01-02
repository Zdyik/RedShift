extends SceneTree
## --headless --path game --script res://tests/vesper_envelopes.gd
const Architecture=preload("res://scripts/vesper/architecture.gd")
const Access=preload("res://scripts/vesper/access.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const Profiles=preload("res://scripts/vesper/window_profiles.gd")

func _initialize():
	var counts:=PackedInt32Array()
	counts.resize(10)
	var sealed:=counts.duplicate()
	var buildings:=Architecture.new()
	# The solid frame must return all the way to the backing glass, leave
	# the centre open and project a drip cap beyond the cladding.
	for kit in 7:
		for zone in 6:
			var custom:=PackedFloat32Array([kit+zone*.125])[0]
			assert(int(custom)==kit and roundi(fposmod(custom,1.)*8.)==zone)
		var frame:=Profiles._die(kit)
		var shell:=frame.get_aabb()
		assert(shell.position.z<0. and shell.end.z>Profiles.THROW[kit]+.08)
		# No full-height pilasters or repeated projecting hoods. The
		# one exception to a 16 cm sill is the refinery's downpipe clip.
		assert(shell.end.z<=Profiles.THROW[kit]+(.22 if kit==1 else .16))
		var data:=frame.surface_get_arrays(0)
		var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var marks:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
		var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		assert(idx.size()%3==0 and pos.size()==marks.size())
		var trims:={}
		for i in pos.size():
			assert(pos[i].is_finite())
			trims[roundi(marks[i].x)]=true
		for original in 6:assert(trims.has(original))
		assert(trims.has(7 if kit in [1,3,4,5] else 8))
		assert(trims.has(9))
		if kit in [1,5]:assert(trims.has(6))
		if kit==1:assert(trims.has(12) and trims.has(13))
		if kit in [3,5]:assert(trims.has(11))
		for i in range(0,idx.size(),3):
			var a:=pos[idx[i]]
			var b:=pos[idx[i+1]]
			var c:=pos[idx[i+2]]
			assert((b-a).cross(c-a).length_squared()>1.e-16)
	print("Window profiles 7 OK")
	# Check packing, swapped lot axes and the break in the skyline
	# across a plaza, including the negative half of the world.
	for cell:Vector2i in Plan.STOPS+[Vector2i(-192,-192),Vector2i(191,191)]:
		for i in 4:
			buildings._opposite=buildings._street_profile(cell,i)
			var profile:=buildings._ink(Color.WHITE,3).srgb_to_linear()
			var x:=roundi(profile.r*65535.)
			var z:=roundi(profile.g*65535.)
			assert(roundi(profile.b*4.)-1==i)
			for side:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var lot:=cell*2+Vector2i(i&1,i>>1)+side
				var block:=Vector2i(floori(lot.x*.5),floori(lot.y*.5))
				var opposite:=(lot.x&1)+2*(lot.y&1)
				var height:=0
				if Plan.valid(block) and not Plan.square(block):
					var neighbour:=buildings._design(block,Plan.district(block),opposite)
					height=roundi((neighbour.deck-9.)*.25)+neighbour.stories
				var data:=x if side.x else z
				assert((data>>8 if side.x+side.y<0 else data%256)==height)
	# Exercise the same float32 custom finish data the batch sends to the GPU.
	var paint:=Color("9a613a")
	var linear:=paint.srgb_to_linear()
	for district in 6:
		buildings._district=district
		for skin in 6:
			buildings._skin=skin
			for key in 10:
				buildings._facade=key
				# Cover every finish through the roof drainage cassettes.
				# Only glazed walls replace paint with a street profile.
				for finish in range(Architecture.GARDEN_WALK+1):
					for age in [0.,.08,.47,.997,1.]:
						buildings._weathering=age
						var colour:Color=buildings._ink(paint,finish).srgb_to_linear()
						var tag:=colour.a*32.
						assert(roundi(tag)==finish)
						if (finish>=1 and finish<=6) or finish==22:
							var value:=roundi((tag-finish)*524288.)
							assert(value>>9==(district*6+skin)*10+key)
							assert(absf((value%512)/511.-age)<.001)
						else:
							assert(Color(colour,1.).is_equal_approx(linear))
							assert(absf((tag-finish)/.375-age)<.0001)
	for x in range(-Plan.LIMIT,Plan.LIMIT):
		for y in range(-Plan.LIMIT,Plan.LIMIT):
			var cell:=Vector2i(x,y)
			if Plan.square(cell):continue
			var district:=Plan.district(cell)
			# A district can share a curtain wall across adjacent plots.
			# The additional themed facade is still unique to the block.
			var glass_slots:int=[2,1,3,2,1,0][district]
			var first:=posmod(hash(Vector3i(x,y,1171))>>4,4)
			var featured:=0
			for corner in 4:
				var plot:=buildings._design(cell,district,corner)
				var key:=Architecture.facade_for(cell,corner,district,plot.kind)
				var rank:=posmod(corner-first,4)
				var office:bool=Architecture.SKINS[district][plot.kind] in [0,2]
				var hotel:=district==3 and plot.kind==3 and rank==0
				if (office and rank<glass_slots) or hotel:
					assert(key==1)
				else:
					if key!=0: featured+=1
					assert(featured<=1)
					assert(key not in [1,4,5,9] or plot.kind in [0,2])
					assert(plot.kind!=5 or key==0)
				assert(key!=6 or plot.kind==1)
				assert(key not in [2,7] or plot.kind==3)
				assert(key not in [3,8] or plot.kind==4)
				counts[key]+=1
				if not Access.is_open(cell,corner):sealed[key]+=1
	print("Envelope counts ",counts)
	print("Closed counts ",sealed)
	assert(not sealed.has(0))
	print("VESPER ENVELOPES OK")
	quit()
