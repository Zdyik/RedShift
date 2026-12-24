extends "res://tests/ch01_districts.gd"
const OUT_DIR:="res://../qa/evidence/habitats/"
var prefix:=""
func snap(id:String):
	for j in 6:await RenderingServer.frame_post_draw
	var file:=ProjectSettings.globalize_path(OUT_DIR+prefix+id+".jpg")
	check(root.get_texture().get_image().save_jpg(file,.956)==OK,"PHOTO "+prefix+id)

func tour():
	var layer=ch.shore.cargo
	layer.hud.modulate.a=0.
	if game.targs.has("before"):prefix="before_"
	if prefix=="":check_trees(true)
	for deck in range(3,7):
		var code:String=L.IDS[deck]
		var d:Dictionary=street.hubs[deck]
		var frame:Transform3D=d.frame
		var y:=Q.frame(deck,0.,640.).origin.y
		await visit(d,Vector3(B.ENTRY,0,-2.38))
		print("INTERIOR ",code," ",d.address," ",room().kit.title," ",room().kit.wide," ",d.n)
		if prefix=="":p.actor.hide()
		await shoot(code+"_room",frame*Vector3(-3.79,1.61,-1.27),frame*Vector3(.54,1.43,-4.45),76.)
		if prefix=="":
			await shoot(code+"_counter",frame*Vector3(.15,1.64,-1.69),frame*Vector3(-4.82,1.45,-4.1),76.)
			await visit(d,Vector3(B.ENTRY,H,-2.38))
			await shoot(code+"_upper",frame*Vector3(-3.79,H+1.61,-1.27),frame*Vector3(.54,H+1.43,-4.45),76.)
		await visit(d,Vector3(B.ENTRY,0.,2.3))
		if prefix=="" or deck==3:
			await shoot(code+"_front",Vector3(13.9,y+2.12,622.6),Vector3(26.,y+5.53,610.),74.)
		await place_on(st,Q.frame(deck,4.,640.).origin)
		await shoot(code+"_street",Vector3(4.,y+1.78,645.),Vector3(-43.,y+5.1,625.),78.)
		if prefix=="":
			await place_on(st,Q.frame(deck,21.,622.).origin)
			await shoot(code+"_walk",Vector3(15.4,y+1.81,636.),Vector3(34.,y+3.49,619.),68.)
	await place_on(st,Q.frame(3,120.,430.).origin)
	var tr:=Q.frame(3,120.,430.)
	await shoot("park",tr*Vector3(0,1.66,0),tr*Vector3(30,3.55,5),76.)
	if prefix=="":
		var d:Dictionary=street.hubs[2]
		await visit(d,Vector3(B.ENTRY,0.,2.3))
		await shoot("market",d.frame*Vector3(6.,1.98,15.),d.frame*Vector3(-5.,4.1,0.),75.)

func routes():
	# Test every recipe independently of which of the live rooms are in range.
	for deck in range(3,7):
		var layouts:={}
		for theme in 10:
			for variant in 2:
				var k=B.Storey.new().make(true,theme,true,false,B.FULL,0,deck,variant)
				layouts[k.layout]=true
				check(k.loose.size()>=37 and clear_paths(k,true,0),"R%d function %d variant %d"%( [deck,theme,variant] ))
				for j in 36:
					if absf(k.loose[j][1].z+4.87)>.01:check(false,"Shelf order changed")
		check(layouts.size()==5,"R%d five plans"%deck)
	var tr:=Q.frame(3,0.,640.)
	await place_on(st,tr.origin)
	await create_timer(.45).timeout
	check_trees(false)
	await drive(0,-77.,"l","Spring central lane")
	await place_on(st,Q.frame(3,4.,627.).origin)
	await drive(2,652.,"b","Spring crosswalk")
	await visit(street.hubs[3],Vector3(-5.87,0,-2.34))
	await create_timer(.26).timeout
	var bag=ch.shore.cargo
	check(bag.nearby.size()>0,"Stock in reach at the spring counter")

func check_trees(rendered:bool):
	var cherries:=0
	var missing:=0
	var promenade:Node3D=st.city.terrace
	var positions:=[]
	for child in promenade.find_children("YoshinoWood*","MultiMeshInstance3D",true,false):
		cherries+=child.multimesh.instance_count
		if rendered:
			for j in child.multimesh.instance_count:
				positions.append(child.global_transform*child.multimesh.get_instance_transform(j))
	if not rendered:
		# The headless renderer does not retain instance transforms.
		# Sweep the authored planting positions in each gravity frame.
		for i in range(-23,24):
			for x in [-34.,-8.4,12.6,34.]:
				for side in [-1.,1.]:
					positions.append(st.global_transform*Q.frame(3,i*B.G.FACET,640.).translated_local(Vector3(x,.064,side*6.74)))
	for t:Transform3D in positions:
		var ray:=PhysicsRayQueryParameters3D.create(t*Vector3(-.91,.55,0.),t*Vector3(.91,.55,0.),1)
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or hit.collider.name!="Promenade":
			if missing<2:print("MISS ",st.to_local(t.origin)," ",hit.get("collider"))
			missing+=1
	check(cherries==376 and positions.size()==376 and missing==0,"Cherry trunks %d missing colliders %d"%[cherries,missing])

