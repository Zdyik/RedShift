extends "res://tests/jing_azure.gd"
## Fixed camera, fixed quality. Identical rock banks, sky, terrain, valley
## clouds and light in every pass. The two opposite orders reduce drift.
## --fixed-fps 30 --resolution 1600x900 --disable-vsync -- photo quality=high

func _sample(label:String)->void:
	var mist:Array[Node3D]=[]
	var sheets:Array[Node3D]=[]
	for item:MultiMeshInstance3D in world.find_children("*","MultiMeshInstance3D",true,false):
		if item.multimesh==world.realm.cloud_walk.wisps or item.multimesh==world.realm.cascades.drops:
			mist.append(item)
		elif item.multimesh and item.multimesh.mesh==world.realm.cascades.puff:
			mist.append(item)
	for item:MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
		if item.mesh==world.realm.cascades.water:sheets.append(item)
	if mist.size()!=15 or sheets.size()!=7:
		printerr("FAIL outlet batch count ",mist.size()," / ",sheets.size())
		faults+=1
		return
	var samples:=[[],[],[]]
	var states:=["all","no-spray","no-spray-no-sheet"]
	for pass_id in [0,1,2,2,1,0,2,1,0,0,1,2]:
		for draw:Node3D in mist:draw.visible=pass_id==0
		for draw:Node3D in sheets:draw.visible=pass_id<2
		for j in 11:await RenderingServer.frame_post_draw
		var block:=[]
		for j in 31:
			await RenderingServer.frame_post_draw
			block.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		block.sort()
		samples[pass_id].append_array(block)
		print(label," ",states[pass_id]," median ",snappedf(block[15],.01))
	for draw:Node3D in mist:draw.show()
	for draw:Node3D in sheets:draw.show()
	for i in 3:
		samples[i].sort()
		print("SPRAY GPU ",label," ",states[i]," p50/p90 ",snappedf(samples[i][62],.01),
			" / ",snappedf(samples[i][111],.01)," ms over ",samples[i].size()," frames")

func run()->void:
	_stage()
	for row in plates():
		if row[0] not in ["stream","bow"]:continue
		await shoot("warm",row)
		await _sample(row[0])
	world.queue_free()
	for j in 28:await process_frame
	print("SPRAY COST ",faults," failures")
	quit(int(faults>0))
