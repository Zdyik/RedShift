extends SceneTree
## Actual bark mesh against a level floor and the same mesh lifted clear.
const Contacts = preload("res://worlds/jing/trees/root_contacts.gd")
class Soil:
	var surface:=ShaderMaterial.new()
	func height(_p:Vector2)->float: return 0.

func _initialize()->void:
	var marks:=Contacts.new()
	var ground:=Soil.new()
	var pose:=Transform3D(Basis(Vector3.UP,.61),Vector3(0.,-.144,0.))
	var begin:=Time.get_ticks_usec()
	marks.record(Vector2(43.,907.),pose,0,ground)
	print("First imprint us ",Time.get_ticks_usec()-begin)
	marks.record(Vector2(43.,907.),pose,0,ground)
	pose.origin.y+=2.
	marks.record(Vector2(61.,905.),pose,0,ground)
	if not marks.lines or marks.sites.size()!=2:
		printerr("FAIL duplicate or missing contact")
		quit(1)
		return
	var touched:=0
	var leaked:=0
	var outlying:=0
	for y in Contacts.SIDE:
		for x in Contacts.SIDE:
			if marks.lines.get_pixel(x,y).r>.1:
				touched+=1
				if Vector2(x-128,y-128).length()>32.:outlying+=1
			if marks.lines.get_pixel(x+Contacts.SIDE,y).r>0.:leaked+=1
	print("Contact texels ",touched," beyond 1 m ",outlying," suspended ",leaked)
	marks.publish()
	marks.set_enabled(false)
	var failed:=touched<100 or touched>=16384 or leaked>0 or outlying==0 or not marks.lines.has_mipmaps()
	if failed:printerr("FAIL root contact extent, support clearance or mips")
	quit(1 if failed else 0)
