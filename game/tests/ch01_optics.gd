extends "res://tests/ch01_arsenal.gd"
## Rendered checks in the live station. Run with test=combat ch=1 q=2 docked=1 manual_dialog=1.
const PATH = "res://../qa/evidence/visor-hd/"
var sheet: Image
var cells := {}
var dir: String

func capture(tag: String, cell := -1):
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var unit := minf(image.get_width()/1600.,image.get_height()/900.)
	if cell<0 or c.weapon==C.REVOLVER or c.weapon==C.ECLIPSE:
		check(image.save_png(dir+tag+".png")==OK,"Saved "+tag)
	if cell>=0:
		var extent := Vector2i(Vector2(408,160)*unit)
		var corner := Vector2i(image.get_size())-extent-Vector2i(0,roundi(unit*19.))
		if not sheet: sheet=Image.create_empty(extent.x*3,extent.y*6,false,image.get_format())
		var area:=Rect2i(corner,extent)
		sheet.blit_rect(image,area,Vector2i(cell%3,cell/3)*extent)
		var icon_area:=Rect2i(image.get_size()-Vector2i(Vector2(378,162)*unit),Vector2i(Vector2(120,120)*unit))
		# Save the actual region for inspection. Different backgrounds alone
		# can change a pixel hash, so don't treat uniqueness as a style test.
		check(image.get_size().x>icon_area.end.x and image.get_size().y>icon_area.end.y,"In frame "+tag)
		cells[tag]=cell

func routes():
	dir=ProjectSettings.globalize_path(PATH)
	DirAccess.make_dir_recursive_absolute(dir)
	bag=ch.shore.cargo
	c=bag.combat
	c.rng.seed=14
	site=Q.frame(3,-4.,616.65,PI*.5)
	await place_on(st,site.origin)
	stable=p.global_position
	await settle(.7)
	person(Vector3(0,0,-8.),"Range")
	await put([Vector3(0,0,-8.)])
	c.invulnerable=9999.
	var list:=C.RACK.duplicate()
	list.erase(C.REVOLVER)
	list.push_front(C.REVOLVER)
	for i in list.size():
		var id:int=list[i]
		await take(id)
		await settle(.94)
		check(c.panel.visible and c.state.id==id,"Visible rig "+C.title(id))
		if id==C.REVOLVER:
			await aim_height(1.24)
			c.patrol.alarm=9.
			await process_frame
		await capture(c.D.SPEC[id].file,i)
		if id==C.REVOLVER:
			p.pitch=24.
			for j in 6:
				await fire(.06)
				await settle(.43)
				if j==2:
					check(c.clip[id]==3,"Three occupied chambers")
					await capture("half")
			check(c.clip[id]==0,"Vesper empty")
			await capture("empty",17)
			await key(KEY_R)
			await settle(.85)
			check(c.clip[id]==0 and c.loading>0.,"No early cartridges")
			await capture("loading")
			await settle(1.72)
			check(c.clip[id]==6 and c.reserve[id]==24,"Vesper reloaded")
			await capture("seated")
			await fresh()
			p.pitch=-3.
			if game.targs.has("short"):break
		elif id==C.SHOTGUN:
			for j in 3:
				await fire(.06)
				await settle(.8)
			await key(KEY_R)
			await settle(.53)
			check(c.loading>0. and c.clip[id]>4 and c.clip[id]<7,"Partial tube")
			await capture("tube")
			await settle(1.3)
		elif id==C.LMG:
			Input.action_press("aim")
			await settle(.68)
			check(c.state.spin>.98,"Barrels spun up")
			await capture("spin")
			Input.action_release("aim")
		elif id==C.RAIL:
			Input.action_press("fire")
			await settle(.4)
			check(c.state.charge>0.,"Charging")
			await capture("charging")
			Input.action_release("fire")
		elif id==C.BEAM:
			Input.action_press("fire")
			await settle(4.5)
			check(c.vent>0.,"Vent opens")
			await capture("vent")
			Input.action_release("fire")
		elif id==C.ECLIPSE:
			await key(KEY_R)
			await settle(1.23)
			check(c.blade.axe,"Axe form")
			await capture("axe")
		elif id==C.HAMMER:
			Input.action_press("fire")
			await settle(2.25)
			check(c.blade.level==3,"Hammer at full charge")
			await capture("gravity")
			Input.action_release("fire")
			await settle(1.3)
	if not game.targs.has("short"):
		check(cells.size()==C.RACK.size()+1,"Whole rack and empty cylinder")
		check(sheet.save_png(dir+"rack.png")==OK,"Contact sheet")
	await key(KEY_H)
	await settle(.52)
	check(c.weapon<0 and c.panel.visible,"Holster restores walking HUD")
	await capture("holster")
	bag.activate(C.CUIRASS)
	c.invulnerable=0.
	c.harm(20.,dummy.global_position)
	await settle(.2)
	check(c.shield>0. and c.shield<c.capacity and c.hp==100.,"Shield absorbs damage before health")
	await capture("armor")
