extends "res://tests/ch01_districts.gd"
## Run in a real chapter. The stock used for breadth checks is discarded
## before the shop, controls, held prop and floor reload checks.
const C=preload("res://scripts/cargo_list.gd")
var bag

func snap(id:String):
	if DisplayServer.get_name()=="headless":return
	for j in 9:await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/collection/"+id+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.97)==OK,"PHOTO "+id)

func audit():
	var names:={}
	var meshes:={}
	var counts:=[0,0,0,0,0,0,0]
	for id in C.STOCK.size():
		var model:Mesh=bag.models.get_mesh(id)
		var box:=model.get_aabb()
		var label:=C.title(id)
		counts[C.group(id)]+=1
		check(box.has_volume() and not names.has(label) and not meshes.has(model),C.code(id)+" "+label)
		names[label]=true
		meshes[model]=true
		if id>=C.ARRAY and not C.ARMS.has(id):
			if box.size.x>.24 or box.size.z>.24 or box.position.y<-.002:check(false,"Shelf fit "+label+str(box))
		if C.group(id)==4 and C.archive(id)[1].length()<45:check(false,"Archive text "+label)
		if C.group(id)==2 and (C.duration(id)<1 or C.healing(id)<1):check(false,"Food "+label)
		if C.group(id) in [2,3] and bag.cost(id)<=roundi(C.price(id)*1.15):check(false,"Margin "+label)
	check(counts==[0,9,25,32,16,26,21],"Catalogue "+str(counts))
	var placed:={}
	var kit:={"home":false,"loose":[],"kind":0,"desk":Vector3.ZERO}
	for j in 36:kit.loose.append([C.TEA,Vector3.ZERO,.01])
	for j in 100:
		kit.kind=j%13
		var rows:=C.room_items(kit,j,0,j%7)
		for row in rows:placed[row[0]]=true
		if rows!=C.room_items(kit,j,0,j%7):check(false,"Unstable shelf "+str(j))
	check(kit.loose[1][0]==C.TEA and placed.size()==79,"Shared shelf templates unchanged and all 78 additions spawn "+str(placed.size()))
	for id in C.FORMULAE:
		bag.stock=C.FORMULAE[id].duplicate()
		bag.assemble(id)
		check(bag.stock.size()==1 and bag.stock.get(id,0)==1,"Assemble "+C.title(id))
	bag.stock={C.HARNESS:1,C.BOX:5}
	bag.activate(C.HARNESS)
	check(bag.limit()==34000 and bag.can_fit(C.BOX),"Powered load frame")
	bag.stock[C.BOX]+=1
	bag.vendor=true
	var wallet:int=bag.sh.credits
	bag.sell(C.HARNESS)
	bag._place(C.HARNESS)
	check(bag.stock.has(C.HARNESS) and wallet==bag.sh.credits and bag.next_drop==0,"Prevent loss of load-bearing frame")
	bag.vendor=false
	bag.activate(C.HARNESS)
	check(bag.enabled.has(C.HARNESS) and not bag.can_release(C.HARNESS),"Overload protection")
	bag.stock[C.BOX]-=1
	bag.activate(C.HARNESS)
	check(bag.limit()==24000,"Return to normal load")
	bag.stock={C.TRIAGE:1,C.PASTE:1}
	bag.combat.hp=1.
	bag.activate(C.TRIAGE)
	bag.activate(C.PASTE)
	check(bag.combat.hp==76. and bag.boost==125. and not bag.stock.has(C.PASTE),"Triage and single-use rescue paste")
	bag.activate(C.TRIAGE)
	bag.combat.restore(100.)
	bag.boost=0.
	bag.stock={C.BOX:5,C.BOOK:3}
	bag.vendor=true
	var balance:int=bag.sh.credits
	bag.purchase(C.WATER)
	check(not bag.stock.has(C.WATER) and bag.sh.credits==balance,"Full pack rejects purchases before debiting")
	bag.stock=C.START.duplicate()
	var cash:int=bag.sh.credits
	bag.vendor=false
	bag.purchase(C.WATER)
	check(not bag.stock.has(C.WATER) and cash==bag.sh.credits,"No remote shopping")
	bag.vendor=true
	bag.sh.credits=0
	bag.purchase(C.WATER)
	check(not bag.stock.has(C.WATER) and bag.sh.credits==0,"Insufficient credits")
	bag.sh.credits=cash
	bag.vendor=false

func tour():
	await routes()

func routes():
	bag=ch.shore.cargo
	await create_timer(.5).timeout
	await key(KEY_I)
	if not bag.menu:
		check(false,"Open inventory")
		return
	await snap("backpack")
	await key(KEY_7)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await snap("workshop")
	await key(KEY_5)
	await key(KEY_RIGHT)
	await key(KEY_F)
	check(bag.menu.reading and bag.menu.selected==C.LETTER,"Read an acquired letter")
	await snap("letter")
	await key(KEY_ESCAPE)
	await key(KEY_6)
	await key(KEY_RIGHT)
	await key(KEY_SPACE)
	check(bag.menu.expanded and bag.menu.selected==C.WATCH,"Inspect pilot watch")
	await snap("watch")
	await key(KEY_SPACE)
	await key(KEY_8)
	check(bag.menu.items.size()==21,"Arsenal remains isolated")
	await snap("arsenal")
	await key(KEY_ESCAPE)
	await create_timer(.3).timeout
	audit()
	await visit(street.hubs[3],Vector3(-5.85,0.,-2.26))
	p.pitch=-12.
	await create_timer(.52).timeout
	await key(KEY_Z)
	await create_timer(.24).timeout
	await snap("nearby")
	var prior:int=bag.weight()
	bag._collect(false,"unit/invalid#00")
	check(prior==bag.weight(),"Never substitute a different pickup")
	await key(KEY_C)
	if not bag.menu:
		check(false,"Inspect nearby items")
		return
	check(bag.menu.probe and paused,"World paused for inspection")
	var original:int=bag.menu.cursor
	await key(KEY_X)
	check(original!=bag.menu.cursor,"Cycle between nearby props")
	var target:Dictionary=bag.menu.candidates[bag.menu.cursor]
	var grams:int=bag.weight()
	await snap("identify")
	await key(KEY_Q)
	await create_timer(.46).timeout
	check(bag.hand==target.id and bag.consumed.has(target.token) and bag.weight()==grams+C.weight(target.id),"Recover exact inspected object once")
	await snap("held")
	await key(KEY_E)
	await key(KEY_Z)
	await visit(street.hubs[2],Vector3(-5.85,0.,-2.26))
	await create_timer(.4).timeout
	check(bag.vendor,"At a trade counter")
	await key(KEY_I)
	await key(KEY_9)
	check(bag.menu.items.size()==57,"Supply exchange 57 products")
	bag.menu._select(bag.menu.items.find(C.COFFEE))
	await snap("market")
	var old:int=bag.stock.get(C.COFFEE,0)
	var cash:int=bag.sh.credits
	await key(KEY_F)
	check(bag.stock[C.COFFEE]==old+1 and bag.sh.credits==cash-bag.cost(C.COFFEE),"Buy one measured unit")
	bag.stock[C.BROKER]=1
	bag.activate(C.BROKER)
	var offer:int=bag.offer(C.COFFEE)
	bag.sell(C.COFFEE)
	check(bag.stock[C.COFFEE]==old and offer>C.price(C.COFFEE) and bag.sh.credits==cash-bag.cost(C.COFFEE)+offer,"Broker bonus and no resale loop")
	bag.menu.status_t=0.
	bag.menu._select(bag.menu.items.find(C.ROTOR))
	await snap("parts")
	await key(KEY_SPACE)
	await key(KEY_D)
	check(bag.menu.selected==C.VENT,"Inspect next component")
	await key(KEY_SPACE)
	# Simulate a full catalogue for the last set of category renders.
	bag.stock.clear()
	for id in C.STOCK.size():
		if C.group(id) in [1,4,5]:bag.stock[id]=1
	await key(KEY_6)
	await key(KEY_PAGEDOWN)
	bag.menu._select(bag.menu.items.find(C.SEXTANT))
	await snap("objects")
	await key(KEY_5)
	bag.menu._select(bag.menu.items.find(C.SKETCH))
	await snap("archives")
	await key(KEY_2)
	bag.menu._select(bag.menu.items.find(C.TRIAGE))
	await snap("gear")
	await key(KEY_ESCAPE)
	if bag.menu: await create_timer(.34).timeout
	check(not paused and bag.menu==null,"Restore chapter input")
