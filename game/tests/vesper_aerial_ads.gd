extends SceneTree
## --headless --script res://tests/vesper_aerial_ads.gd
## Verify actual instances rather than candidate parcels. Streaming must never
## change campaign, plane or phase, even if a public tower gets its own batch.
const Arch=preload("res://scripts/vesper/architecture.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const Access=preload("res://scripts/vesper/access.gd")
const Ads=preload("res://scripts/vesper/aerial_ads.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
var arch:=Arch.new()
var coverage:={}
var installed:=0
var curved:=0
var area:=0.
var tallest:=0.
var widest:=0.
var faults:=0
var towers:=[0,0,0]
var lit:=[0,0,0]
var panels:=[0,0,0]
var high_spots:=0

func check(value:bool,cell:Vector2i,note:String):
	if value:return
	if faults<8:printerr("FAIL ",cell," ",note)
	faults+=1

func inventory(cell:Vector2i,lod:int) -> Dictionary:
	var batch:=Batch.new(palette)
	var public_shell:=Batch.new(palette) if lod==0 and Access.public_corner(cell)>=0 else null
	arch.build(batch,cell,Plan.district(cell),mini(lod,1),public_shell,lod)
	var found:={}
	var earliest:=100.
	var latest:=-100.
	var by_lot:=Vector4i.ZERO
	for shell in [batch,public_shell]:
		if not shell:continue
		for node in shell.root.get_children():
			if node is Ads.ReturnLight:
				var tones:={}
				for index in 6:tones[node.tone(index)]=true
				check(tones.size()==6 and node.tone(0)==node.tone(6),cell,"incomplete reel")
				continue
			if not node is MeshInstance3D or not node.mesh is QuadMesh:continue
			var bank:int=arch.displays.reels.find_key(node.mesh.material) if node.mesh.material in arch.displays.reels.values() else -1
			if bank<0:continue
			var config:Vector4=node.get_instance_shader_parameter(&"cabinet")
			var slot:=Vector2i(bank,int(config.z))
			check(not found.has(slot),cell,"same channel twice")
			check(node.position.y-config.y*.5>=Ads.MIN_FLOOR-.01,cell,"clearance")
			var ratio:=config.x/config.y
			var radius:=float(node.get_instance_shader_parameter(&"radius"))
			var projected:Vector3=node.basis.get_scale()*Vector3(node.mesh.size.x,node.mesh.size.y,1.)
			check(Vector2(projected.x,projected.y).is_equal_approx(Vector2(config.x,config.y)),cell,"incorrect screen geometry")
			if radius>0.:
				check(is_equal_approx(radius*Ads.ARC_ANGLE,config.x) and ratio<=2.151 and ratio>=1.499,cell,"curve")
			elif ratio>2.55:
				var adjacent:=Vector2i(bank,(slot.y+1)%3)
				check(not found.has(adjacent),cell,"ribbon repeat")
				found[adjacent]=slot
				check(is_equal_approx(ratio,3.) and bank>=6,cell,"ribbon aspect")
			else:
				check(is_equal_approx(ratio,1.5 if bank>=6 else 2./3.),cell,"aspect")
			earliest=minf(earliest,config.w)
			latest=maxf(latest,config.w)
			found[slot]=[node.transform,config,node.get_instance_shader_parameter(&"radius")]
			coverage[slot]=true
			if lod==0:
				var lot:=int(node.position.x>Plan.MID)+2*int(node.position.z>Plan.MID)
				by_lot[lot]+=1
				if node.position.y>=180.:high_spots+=1
				installed+=1
				curved+=int(radius>0.)
				area+=config.x*config.y
				widest=maxf(widest,config.x)
				tallest=maxf(tallest,config.y)
		shell.root.free()
	if lod==0:
		for i in 4:
			var plot:=arch._design(cell,Plan.district(cell),i)
			var roof:=plot.deck+4.*plot.stories
			var tier:=0 if roof<140. else (1 if roof<200. else 2)
			towers[tier]+=1
			panels[tier]+=by_lot[i]
			if by_lot[i]:lit[tier]+=1
	check(latest-earliest<18.,cell,"stagger")
	arch.displays.tick(.01)
	return found

func _initialize():
	for stop:Vector2i in Plan.STOPS:
		for x in range(-4,5):
			for y in range(-4,5):
				var cell:=stop+Vector2i.UP+Vector2i(x,y)
				if Plan.square(cell):continue
				var expected:=inventory(cell,0)
				for lod in [1,2]:
					var rendered:=inventory(cell,lod)
					check(expected==rendered,cell,"streaming mismatch at "+str(lod))
	check(coverage.size()==3*Ads.REELS.size(),Vector2i.ZERO,"unreachable channel")
	check(arch.displays.lamps.is_empty(),Vector2i.ZERO,"stale lights")
	print("ROOFS below 140m / 140 to 200m / 200m up: ",towers," with screens ",lit,
		" panels ",panels," screen centres at 180m or above ",high_spots)
	check(float(lit[2])/towers[2]>float(lit[0])/towers[0],Vector2i.ZERO,"skyline emphasis")
	print("AERIAL ",installed," including ",curved," curved, area ",roundi(area)," m2, max w ",widest," h ",tallest,
		" active slots ",coverage.size()," / ",3*Ads.REELS.size(),", three LODs, errors ",faults)
	quit(int(faults>0))
