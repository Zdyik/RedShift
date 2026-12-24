extends "res://tests/ch01_districts.gd"
const Finish=preload("res://scripts/relay_finish.gd")
const PHOTOS="res://../qa/evidence/materials/"

func snap(id:String):
	for i in 10:await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path(PHOTOS+id+".jpg")
	if root.get_texture().get_image().save_jpg(path,.96)!=OK:errors+=1
	print("PHOTO ",id)

# Six square views in station coordinates. The shader uses these same camera
# bases. Never bake the atlases back into themselves.
func capture_atlases():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.09
	cam.fov=90.
	var axes:=[Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN]
	game.hud.hide()
	for deck in 7:
		await place_on(st,Q.frame(deck,-153. if deck<2 else 4.,199. if deck<2 else 640.).origin)
		var eye:=Q.frame(deck,-183. if deck<2 else 0.,199. if deck<2 else 640.).origin+Vector3.UP*(7. if deck<2 else 9.5)
		cam.make_current()
		cam.global_position=st.to_global(eye)
		var size:=root.size.x
		if root.size.y!=size:
			push_error("Use a square render target for the station atlas")
			errors+=1
			return
		var atlas:=Image.create(size*3,size*2,false,Image.FORMAT_RGB8)
		for i in 6:
			var up:=Vector3.UP if i<4 else (Vector3.BACK if i==4 else Vector3.FORWARD)
			cam.look_at(st.to_global(eye+axes[i]),st.global_basis*up)
			for j in 15:await RenderingServer.frame_post_draw
			var face:=root.get_texture().get_image()
			face.convert(Image.FORMAT_RGB8)
			atlas.blit_rect(face,Rect2i(Vector2i.ZERO,face.get_size()),Vector2i(i%3,floori(i/3.))*size)
		check(atlas.save_jpg(ProjectSettings.globalize_path(Finish.PATH%deck),.96)==OK,"Atlas "+L.IDS[deck])
		p.cam.make_current()

# Delegate existing test setup/cleanup to Districts. Its default headless
# route tests all the full-size profiles after the storeys have streamed in.
func routes():
	var count:=0
	for deck in 7:
		var choices:={}
		for d in blocks.plots:
			if d.deck!=deck or d.style<0 or d.n<3:continue
			if deck>=2 and (d.z<610. or d.z>=612.):continue
			if not choices.has(d.style) or absf(d.x)<absf(choices[d.style].x):choices[d.style]=d
		check(choices.size()==6,L.DECK[deck]+" full-height profiles "+str(choices.size()))
		for d in choices.values():
			await visit(d,Vector3(B.ENTRY,0.,2.19))
			for floor_index in 2:
				var offset:=Vector3.UP*H*floor_index
				ball.radius=.042
				for x in [-5.37,-3.23,2.876,4.467]:
					for height in [.32,1.51,2.84]:
						expect(basis_node,offset+Vector3(x,height,.063),true,d.address+" fixed light")
				for side in [-1.,1.]:
					for height in [.24,1.6,3.21]:
						expect(basis_node,offset+Vector3(side*7.51,height,-2.35),true,d.address+" side light")
				ball.radius=.31
				for z in [.79,1.29,1.79,2.29]:
					for x in [B.WINDOW-.52,B.WINDOW,B.WINDOW+.47]:
						for y in [2.74,3.11,3.48,3.83]:
							expect(basis_node,offset+Vector3(x,y,z),false,d.address+" window drop")
				for y in [1.,2.69,3.18,3.85]:
					expect(basis_node,offset+Vector3(B.RAIL,y,.74),false,d.address+" ladder")
			count+=1
	print("BUILDINGS ",count,"   CONTACTS ",checks)
	check(count==42,"All six elevations on seven decks")

# A short uncapped camera pass, with the local street and actual apartments
# streamed around the player.
func measure():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	game.hud.hide()
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.086
	cam.fov=76.
	print("DEVICE ",RenderingServer.get_video_adapter_name()," ",root.size," quality ",game.quality)
	print("ROUTE   avg_fps  1%_low  avg_ms  worst_ms  gpu_ms  draws  triangles")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for i in 3:
		var deck:=2 if i==0 else 3
		var h:Dictionary=street.hubs[deck]
		var eye:float=1.92 if i<2 else h.n*H+5.68
		await visit(h,Vector3(B.ENTRY,0.,2.19) if i<2 else Vector3(-6.52,h.n*H,-2.54))
		var a:Vector3=h.frame*Vector3(14.,eye,8.84)
		var b:Vector3=h.frame*Vector3(-.6,eye,8.84)
		var c:Vector3=h.frame*Vector3(.8,eye+2.,-1.)
		var e:Vector3=h.frame*Vector3(-18.,eye+2.,-1.)
		if i==2:
			c.y-=8.
			e.y-=8.
		cam.make_current()
		var route:String=["market","lofts","roofs"][i]
		for warm in [true,false]:
			var t:=0.
			var span:=1.65 if warm else 5.
			var samples:=[]
			var last:=Time.get_ticks_usec()
			var draws:=0
			var tris:=0
			var gpu:=0.
			while t<span:
				var u:=0. if warm else t/span
				cam.global_position=st.to_global(a.lerp(b,u))
				cam.look_at(st.to_global(c.lerp(e,u)),st.global_basis.y)
				await RenderingServer.frame_post_draw
				var now:=Time.get_ticks_usec()
				var ms:=(now-last)*.001
				last=now
				t+=ms*.001
				samples.append(ms)
				draws=maxi(draws,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				tris=maxi(tris,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
				gpu+=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			if warm:continue
			samples.sort()
			var slow:=0.
			var n:=samples.size()
			var tail:=samples.slice(n-maxi(1,floori(n*.01)))
			for time in tail:slow+=time
			print("%-10s  %7.1f  %7.1f  %7.2f  %7.2f  %7.2f  %7d  %9d"%[route,n/t,1000.*tail.size()/slow,1000.*t/n,samples[-1],gpu/n,draws,tris])
		p.cam.make_current()

func tour():
	ch.shore.cargo.hud.modulate.a=0.
	if game.targs.has("timing"):
		await measure()
		return
	if game.targs.has("bake"):
		await capture_atlases()
		return
	for deck in range(7):
		var street_id:String=L.IDS[deck]
		var h:Dictionary=street.hubs[deck]
		var y:float=L.LANDINGS[deck] if deck<2 else Q.frame(deck,0.,640.).origin.y
		await visit(h,Vector3(B.ENTRY,0.,2.19))
		await shoot(street_id+"_front",h.frame*Vector3(8.4,2.08,12.),h.frame*Vector3(-4.1,6.78,0.),81.)
		if deck in [1,2,3,5,6]:
			await shoot(street_id+"_lobby",h.frame*Vector3(.28,1.56,-5.07),h.frame*Vector3(-2.,1.47,.2),79.)
			await shoot(street_id+"_door",h.frame*Vector3(4.9,1.72,3.38),h.frame*Vector3(-2.89,1.84,.05),76.)
		if deck<2:
			await shoot(street_id,Vector3(-127.,y+2.36,201.),Vector3(-189.,y+6.,186.))
			await shoot(street_id+"_wide",Vector3(-141.,y+34.,208.),Vector3(-188.,y+17.,152.))
		else:
			await place_on(st,Q.frame(deck,4.,640.).origin)
			if deck>=3:
				await shoot(street_id+"_neighbours",Vector3(0.,y+6.1,646.8),Vector3(0.,y+8.8,608.),78.)
				await visit(h,Vector3(B.ENTRY,0.,2.3))
				await shoot(street_id+"_pair",Vector3(25.,y+1.91,621.4),Vector3(27.9,y+5.19,610.),84.)
				await shoot(street_id+"_corner",Vector3(13.9,y+2.12,622.6),Vector3(26.,y+5.53,610.),74.)
				await shoot(street_id+"_row",Vector3(42.,y+3.1,620.6),Vector3(8.,y+7.2,608.),77.)
				await place_on(st,Q.frame(deck,4.,640.).origin)
			await shoot(street_id,Vector3(4.,y+1.78,645.),Vector3(-43.,y+7.4,625.),78.)
			await shoot(street_id+"_wide",Vector3(4.,y+64.,611.),Vector3(71.,y+22.,676.),78.)
			await shoot(street_id+"_edge",Vector3(2.,y+39.,438.) if deck==2 else Vector3(16.,y+39.,454.),Vector3(9.,y+22.,582.) if deck==2 else Vector3(41.,y+22.,582.),74.)
	for d in profiles(3).values():
		await visit(d,Vector3(B.ENTRY,0.,2.3))
		await shoot("style"+str(d.style),d.frame*Vector3(3.38,3.04,11.64),d.frame*Vector3(0.,6.39,0.),76.)
		if d.style in [0,1,2,4,5]:
			await shoot("detail"+str(d.style),d.frame*Vector3(-2.963,4.42,5.39),d.frame*Vector3(3.68,6.12,.2),66.)
		if d.style in [0,2]:
			var high:float=d.n*H
			await shoot("roof"+str(d.style),d.frame*Vector3(9.41,high+4.39,7.83),d.frame*Vector3(-.69,high+2.11,-2.46),74.)
