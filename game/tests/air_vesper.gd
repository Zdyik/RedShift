extends "res://tests/vesper_optics.gd"
const Check=preload("air_audit.gd")
func _run()->void:
	seed(83041)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	p.process_mode=Node.PROCESS_MODE_DISABLED
	p.actor.hide()
	var lens:=p.cam
	lens.current=true
	lens.near=.08
	var failures:=0
	var args:=OS.get_cmdline_user_args()
	for item in [
		["gutter",Vector3(6.9,.43,68.2),Vector3(7.63,.07,70.4),47.,false],
		["kerb",Vector3(6.65,.71,66.7),Vector3(7.7,.11,71.68),54.,false],
		["lamp",Vector3(3,1.68,63),Vector3(7.6,4.45,72),62.,true],
		["street",Vector3(4,1.76,62),Vector3(11,3,87),60.,true],
		["alley",Vector3(11,1.82,92),Vector3(19,2.9,79),57.,true],
		["roses",Vector3(269.,24.32,186.16),Vector3(271.,23.76,186.92),43.,true],
		["verge",Vector3(265.2,24.17,188.02),Vector3(265.,23.87,186.95),42.,true]]:
		if item[0]=="gutter" and not "impacts" in args:continue
		if item[0]=="kerb" and not "downpour" in args:continue
		if "pick" in args and not item[0] in args:continue
		p.position=item[1]-Vector3.UP*1.65
		if item[1].z>170.:
			for i in 4:await process_frame
			await _settle()
		lens.look_at_from_position(item[1],item[2])
		lens.fov=item[3]
		failures+=await Check.capture(root,lens,"vesper_"+item[0],item[4] and not "still" in args)
	city.queue_free()
	for i in 12:await process_frame
	print("VESPER AIR ",failures," failures")
	quit(int(failures>0))
