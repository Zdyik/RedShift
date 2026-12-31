class_name Actor
extends Node3D
## Stand-in humanoid built from primitives with a procedural pose/animation rig.
## When res://assets/characters/<id>*.glb exists, that model is shown instead and the
## stand-in body is hidden (the rig keeps driving the root motion / facing).

var spec := {}
var J := {}              # joint name -> Node3D
var state := "idle"      # idle, walk, sit, lean_table, sit_bed, float, aim, sit_ledge, talk, crouch
var speed := 0.0         # m/s for walk/run cycle
var phase := 0.0
var tt := 0.0
var head_yaw := 0.0
var blend := {}          # joint -> current Vector3 (degrees)
var model: Node3D = null # imported model when available
var anim: AnimationPlayer = null
var body: Node3D
var cargo_grip:=0
var health:=100.
var max_health:=100.
var shield:=0.
var shield_limit:=0.
var stagger:=0.
var shove:Tween
var impact_time:=0.
var impact_length:=0.
var impact_turn:=Vector3.ZERO
var impact_weight:=0.
var impact_high:=false
var neck_rest:=Vector3.ZERO
var down_time:=0.
var exposed:=0.
var trailing:=100.
var guard_unit:=false
var duck_time:=0.
var weapon_pose:=0
var sight_pitch:=0.
var kick:=0.
var reload_phase:=0.
var slash:=0.
var swing_side:=1.
var guarding:=false
var hit_body:AnimatableBody3D

func incapacitated()->bool:return down_time>0.

func _vitals(dt:float):
	stagger=maxf(0.,stagger-dt)
	exposed=maxf(0.,exposed-dt)
	if stagger<=0.:trailing=move_toward(trailing,health,dt*85.)
	if down_time>0.:
		down_time=maxf(0.,down_time-dt)
		if down_time<=0.:
			if hit_body:
				var player=get_tree().get_first_node_in_group("on_foot_player")
				if player and player.global_position.distance_squared_to(global_position)<.85*.85:
					down_time=.33
					return
			health=max_health
			trailing=health
			shield=shield_limit
			if hit_body:hit_body.collision_layer=1
	elif health<max_health and exposed<=0. and not guard_unit:
		health=move_toward(health,max_health,dt*6.)
var prop_r: Node3D       # attach point (right hand)
var hair_tail: Node3D
var eyes:Node3D
var mouth:Node3D
var speaking:=false
var seed := 0.0

const SKIN := Color(0.72, 0.52, 0.42)

const Tailor=preload("res://scripts/relay_tailor.gd")
var pose_debt:=0.
const CHAR_LAYER := 16

static func make(id: String, s := {}) -> Actor:
	var a := Actor.new()
	a.name = id
	a.spec = s
	a.seed = float(hash(id) % 1000) * 0.01
	a._build(id)
	# characters also live on render layer 5 so a camera-carried fill light can reach only them
	for g in a.find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers |= CHAR_LAYER
	return a

func _build(id: String) -> void:
	var h: float = spec.get("height", 1.75)
	var k := h / 1.75
	body = Node3D.new(); body.name = "Standin"; add_child(body)
	var fem: bool = spec.get("female", false)
	var top: Color = spec.get("top", Color(0.12, 0.12, 0.13))
	var pants: Color = spec.get("pants", Color(0.1, 0.1, 0.11))
	var skin: Color = spec.get("skin", SKIN)
	var mt := _cloth(top); var mp := _cloth(pants); var ms := _skin(skin)
	var armor: bool = spec.get("armor", false)
	var am := Mats.sm("hull", {"base_col": spec.get("armor_col", Color(0.62, 0.62, 0.6)), "alt_col": spec.get("armor_col", Color(0.62, 0.62, 0.6)) * 0.88, "accent_col": spec.get("armor_accent", Color(0.15, 0.15, 0.15)), "accent": 0.2, "scale": 6.0, "grime": 0.7, "wear": 0.8, "metal": 0.2, "rough": 0.55, "groove": 0.5})
	var dark := Mats.sm("hull", {"base_col": Color(0.1, 0.1, 0.105), "alt_col": Color(0.08, 0.08, 0.085), "scale": 6.0, "grime": 0.5, "wear": 0.6, "metal": 0.4, "rough": 0.5, "groove": 0.5})
	var sw := 0.17 if fem else 0.2
	# skeleton
	J.root = body
	J.hips = _j(body, "hips", Vector3(0, 0.98, 0) * k)
	J.spine = _j(J.hips, "spine", Vector3(0, 0.1, 0) * k)
	J.chest = _j(J.spine, "chest", Vector3(0, 0.18, 0) * k)
	J.neck = _j(J.chest, "neck", Vector3(0, 0.24, 0) * k)
	J.head = _j(J.neck, "head", Vector3(0, 0.08, 0) * k)
	for sd in [["l", -1.0], ["r", 1.0]]:
		var n: String = sd[0]; var x: float = sd[1]
		J["sh_" + n] = _j(J.chest, "sh_" + n, Vector3(x * sw, 0.2, 0.0) * k)
		J["el_" + n] = _j(J["sh_" + n], "el_" + n, Vector3(0, -0.29, 0) * k)
		J["wr_" + n] = _j(J["el_" + n], "wr_" + n, Vector3(0, -0.25, 0) * k)
		J["hip_" + n] = _j(J.hips, "hip_" + n, Vector3(x * 0.095, -0.04, 0) * k)
		J["kn_" + n] = _j(J["hip_" + n], "kn_" + n, Vector3(0, -0.44, 0) * k)
		J["an_" + n] = _j(J["kn_" + n], "an_" + n, Vector3(0, -0.43, 0) * k)
		# limbs
		var marm: Material = ms if spec.get("sleeveless", false) else mt
		_cap(J["sh_" + n], 0.058 if fem else 0.068, 0.32, marm, Vector3(0, -0.145, 0), k)
		_cap(J["el_" + n], 0.048 if fem else 0.056, 0.28, ms if spec.get("sleeveless", false) or spec.get("rolled", false) else mt, Vector3(0, -0.12, 0), k)
		_cap(J["hip_" + n], 0.085 if fem else 0.09, 0.48, mp, Vector3(0, -0.21, 0), k)
		_cap(J["kn_" + n], 0.062 if fem else 0.068, 0.46, mp, Vector3(0, -0.2, 0), k)
		if armor:
			Kit.box(J["sh_" + n], Vector3(0.15, 0.12, 0.15) * k, am, Vector3(x * 0.02, -0.02, 0) * k, Vector3(0, 0, x * 12.0), 0.03)
			Kit.box(J["hip_" + n], Vector3(0.15, 0.22, 0.08) * k, am, Vector3(0, -0.2, -0.07) * k, Vector3.ZERO, 0.03)
			Kit.box(J["kn_" + n], Vector3(0.11, 0.14, 0.06) * k, am, Vector3(0, -0.02, -0.07) * k, Vector3.ZERO, 0.03)
			Kit.box(J["el_" + n], Vector3(0.1, 0.12, 0.1) * k, dark, Vector3(0, -0.1, 0) * k, Vector3.ZERO, 0.02)
	prop_r = J.wr_r
	Tailor.dress(J,spec,k,mt,mp,id=="C01")
	_cap(J.neck,.054,.144,ms,Vector3(0,.036,0),k)
	var wc := .36 if fem else .42
	if armor:
		Kit.mi(J.chest, Geo.tbox(0.3 * k, wc * 0.95 * k, 0.26 * k, wc * 1.05 * k, 0.26 * k), am, Vector3(0, 0.1, -0.01) * k, Vector3(-90, 0, 0))
		Kit.box(J.chest, Vector3(0.34, 0.42, 0.18) * k, dark, Vector3(0, 0.06, 0.2) * k, Vector3.ZERO, 0.04)
		Kit.box(J.chest, Vector3(0.28, 0.12, 0.16) * k, am, Vector3(0, 0.28, 0.2) * k, Vector3.ZERO, 0.03)
		Kit.box(J.hips, Vector3(0.36, 0.08, 0.24) * k, dark, Vector3(0, 0.05, 0) * k, Vector3.ZERO, 0.02)
		Kit.mi(J.chest, Geo.rbox(Vector3(0.03, 0.03, 0.01) * k, 0.005), Mats.fixture(Color(0.2, 0.8, 0.9), 0.3, 0.0, Color(0.3, 0.9, 1.0), 6.0), Vector3(-0.12, 0.2, -0.14) * k)
	if spec.get("backpack", false):
		Kit.box(J.chest, Vector3(0.3, 0.38, 0.16) * k, Mats.std(Color(0.08, 0.085, 0.09), 0.7), Vector3(0, 0.06, 0.18) * k, Vector3.ZERO, 0.04)
		Kit.box(J.chest, Vector3(0.24, 0.12, 0.1) * k, Mats.std(Color(0.15, 0.13, 0.1), 0.8), Vector3(0, -0.09, 0.26) * k, Vector3.ZERO, 0.03)
		Kit.cyl(J.chest, 0.03 * k, 0.3 * k, Mats.get_m("gunmetal"), Vector3(0.12, 0.08, 0.27) * k)
	# Rounded jaw and temples leave the eyes and nose on a continuous face.
	Tailor.piece(J.head,"Face",[Vector4(-.012,.006,.007,-.052),Vector4(.002,.042,.058,-.038),Vector4(.045,.071,.081,-.021),Vector4(.086,.087,.094,-.008),Vector4(.121,.091,.094,-.004),Vector4(.158,.091,.098,0),Vector4(.196,.077,.089,.005),Vector4(.222,.046,.062,.009),Vector4(.229,.001,.001,.012)],ms,k)
	Kit.mi(J.head,Geo.sphere(.01,10),ms,Vector3(0,.097,-.10)*k,Vector3(-13,0,0),Vector3(1.21,2.31,1.38)*k)
	if not spec.get("helmet",false):
		eyes=_j(J.head,"Eyes",Vector3(0,.115,-.094)*k)
		mouth=Kit.mi(J.head,Geo.sphere(.01,8),Mats.std(Color("542d29"),.68),Vector3(0,.05,-.1015)*k)
		mouth.scale=Vector3(2.12,.263,.31)*k
	for x in [-1.0, 1.0]:
		if eyes:
			var dark_:=Mats.std(Color("28222a"),.48)
			Kit.mi(eyes,Geo.sphere(.01,8),Mats.std(Color("ddd7c8"),.58),Vector3(x*.034,0,.002)*k,Vector3.ZERO,Vector3(1.54,.66,.58)*k)
			Kit.mi(eyes,Geo.sphere(.006,8),dark_,Vector3(x*.034,0,-.003)*k,Vector3.ZERO,Vector3(1.,1.,.62)*k)
			Kit.box(J.head,Vector3(.037,.006,.008)*k,dark_,Vector3(x*.036,.133,-.09)*k,Vector3(0,-x*18.,-x*8.),.002)
			Kit.mi(J.head,Geo.sphere(.014,8),ms,Vector3(x*.091,.091,.004)*k,Vector3.ZERO,Vector3(.74,1.62,1.)*k)
			continue
		var e := SphereMesh.new(); e.radius = 0.012 * k; e.height = 0.02 * k
		Kit.mi(J.head, e, Mats.std(Color(0.05, 0.04, 0.035), 0.2), Vector3(x * 0.035, 0.12, -0.088) * k)
		Kit.box(J.head, Vector3(0.035, 0.006, 0.01) * k, Mats.std(spec.get("hair_col", Color(0.05, 0.04, 0.035)), 0.8), Vector3(x * 0.036, 0.142, -0.09) * k, Vector3(0, 0, -x * 6.0), 0.002)
	if spec.get("helmet", false):
		var hm := SphereMesh.new(); hm.radius = 0.15 * k; hm.height = 0.3 * k
		Kit.mi(J.head, hm, dark, Vector3(0, 0.11, 0.01) * k, Vector3.ZERO, Vector3(0.95, 1.0, 1.05))
		Kit.mi(J.head, Geo.tbox(0.06 * k, 0.2 * k, 0.07 * k, 0.17 * k, 0.05 * k), Mats.fixture(spec.get("visor", Color(0.6, 0.05, 0.03)), 0.15, 0.5, spec.get("visor", Color(0.6, 0.05, 0.03)), 3.0), Vector3(0, 0.12, -0.13) * k, Vector3(0, 180, 0))
	else:
		_hair(spec.get("hair", "short"), spec.get("hair_col", Color(0.05, 0.04, 0.035)), k)
	# rifle prop
	if spec.get("rifle", false):
		var r := Kit.rifle()
		r.scale = Vector3.ONE * 1.0 * k
		r.position = Vector3(0.0, -0.08, -0.06) * k
		r.rotation_degrees = Vector3(-90, 0, 0)
		J.wr_r.add_child(r)
		spec["rifle_node"] = r
	_try_model(id)

func _hair(style: String, c: Color, k: float) -> void:
	var mh := Mats.std(c, 0.55)
	var cap := SphereMesh.new(); cap.radius = 0.108 * k; cap.height = 0.22 * k; cap.is_hemisphere = false
	if eyes:
		# Keep the hairline above the eyes at conversation distance.
		Kit.mi(J.head,cap,mh,Vector3(0,.186,.006)*k,Vector3(9,0,4),Vector3(.94,.49,1.01))
		Kit.mi(J.head,cap,mh,Vector3(0,.121,.043)*k,Vector3.ZERO,Vector3(.93,.94,.76))
	else:
		Kit.mi(J.head, cap, mh, Vector3(0, 0.125, 0.01) * k, Vector3(-8, 0, 0), Vector3(0.97, 0.95, 1.05))
	match style:
		"ponytail":
			hair_tail = Node3D.new(); hair_tail.position = Vector3(0, 0.16, 0.1) * k; J.head.add_child(hair_tail)
			var tie := SphereMesh.new(); tie.radius = 0.035 * k; tie.height = 0.07 * k
			Kit.mi(hair_tail, tie, mh)
			_cap(hair_tail, 0.035, 0.24, mh, Vector3(0, -0.1, 0.03), k)
		"bun":
			var b := SphereMesh.new(); b.radius = 0.05 * k; b.height = 0.09 * k
			Kit.mi(J.head, b, mh, Vector3(0, 0.17, 0.11) * k)
		"long", "white_long":
			Kit.mi(J.head, Geo.tbox(0.44 * k, 0.2 * k, 0.07 * k, 0.27 * k, 0.05 * k, 0.03 * k), mh, Vector3(0, -0.05, 0.085) * k, Vector3(90, 0, 0))
			for x in [-1.0, 1.0]:
				Kit.box(J.head, Vector3(0.03, 0.26, 0.09) * k, mh, Vector3(x * 0.095, 0.04, -0.02) * k, Vector3(0, 0, x * -4.0), 0.015)
		"short":
			pass

func _j(parent: Node3D, n: String, p: Vector3) -> Node3D:
	var j := Node3D.new(); j.name = n; j.position = p; parent.add_child(j)
	return j

func _cap(parent: Node3D, r: float, h: float, mat: Material, off: Vector3, k: float) -> void:
	var c := CapsuleMesh.new(); c.radius = r * k; c.height = h * k; c.radial_segments = 14; c.rings = 4
	Kit.mi(parent, c, mat, off * k)

func _cloth(c: Color) -> Material:
	return Mats.sm("relay_canvas",{"dye":c})

func _skin(c: Color) -> Material:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.55
	m.subsurf_scatter_enabled = false
	m.rim_enabled = true; m.rim = 0.25; m.rim_tint = 0.6
	return m

func _try_model(id: String) -> void:
	var dir := "res://assets/characters/"
	var da := DirAccess.open(dir)
	if da == null: return
	for f in da.get_files():
		var ff := f.trim_suffix(".import").trim_suffix(".remap")
		if ff.begins_with(id) and ff.ends_with(".glb"):
			var ps = load(dir + ff)
			if ps is PackedScene:
				model = ps.instantiate()
				add_child(model)
				body.visible = false
				anim = _find_anim(model)
				var h: float = spec.get("height", 1.75)
				var aabb := _aabb(model)
				if aabb.size.y > 0.01: model.scale = Vector3.ONE * (h / aabb.size.y)
				model.rotation_degrees.y = spec.get("model_yaw", 180.0)
			return

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a: return a
	return null

func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi_ := c as MeshInstance3D
		var bb := mi_.global_transform * mi_.get_aabb() if mi_.is_inside_tree() else mi_.get_aabb()
		if first: out = bb; first = false
		else: out = out.merge(bb)
	return out

# ------------------------------------------------------------------ animation
func _process(delta: float) -> void:
	tt += delta
	if duck_time>0.:duck_time=maxf(0.,duck_time-delta)
	if health<max_health or exposed>0. or down_time>0. or stagger>0. or trailing!=health:_vitals(delta)
	if anim and model:
		var want := "Idle"
		if state == "walk": want = "Run" if speed > 4.0 else "Walk"
		for nm in anim.get_animation_list():
			if nm.to_lower().contains(want.to_lower()):
				if anim.current_animation != nm: anim.play(nm, 0.25)
				break
		return
	# Distant residents keep their travel, dialogue and clocks at full rate.
	# Only evaluate their joint transforms as often as the silhouette needs.
	if spec.get("resident",false) and not speaking and impact_length<=0.:
		var camera:=get_viewport().get_camera_3d()
		if camera:
			var range2:=global_position.distance_squared_to(camera.global_position)
			if range2>80.*80.:return
			if range2>25.*25.:
				pose_debt+=delta
				if pose_debt<.067:return
				delta=pose_debt
			pose_debt=0.
	var p := _pose(delta)
	if eyes:
		var blink:=fposmod(tt+seed,3.45+fmod(seed,1.2))
		eyes.scale.y=clampf(absf(blink-.081)*13.,.1,1.)
		var open:=.26+absf(sin(tt*12.)*cos(tt*3.8))*.77 if speaking else .26
		mouth.scale.y=lerpf(mouth.scale.y,open*spec.get("height",1.75)/1.75,1.-exp(-delta*20.))
	var a := clampf(delta * 10.0, 0.0, 1.0)
	for jn in p:
		var cur: Vector3 = blend.get(jn, Vector3.ZERO)
		cur = cur.lerp(p[jn], a)
		blend[jn] = cur
		if jn == "hips_y":
			J.hips.position.y = 0.98 * spec.get("height", 1.75) / 1.75 + cur.x
		elif J.has(jn):
			J[jn].rotation_degrees = cur
	if impact_length>0.:
		impact_time+=delta
		if impact_time>=impact_length:
			impact_length=0.
		else:
			neck_rest=to_local(J.neck.global_position)
			_impact_pose()
	if hair_tail:
		hair_tail.rotation_degrees = Vector3(-10 + sin(tt * 2.0) * 4.0 - speed * 3.0, 0, sin(tt * 1.3 + seed) * 6.0 + sin(phase) * speed * 2.0)

## Keep the critical-hit plane still through a flurry or a shotgun volley.
func hit_neck()->Vector3:
	return to_global(neck_rest) if impact_length>0. else J.neck.global_position

## Apply on the contact frame, after locomotion. A slash carries the shoulders
## along the edge, while a shot twists them around the point of entry.
func react_to_hit(at:Vector3,incoming:Vector3,edge:Vector3,force:float,high:bool):
	if model or blend.is_empty():return
	if impact_length<=0.:neck_rest=to_local(J.neck.global_position)
	var local:=global_basis.inverse()
	var d:=local*incoming.normalized()
	if not edge.is_zero_approx():d=d.lerp(local*edge.normalized(),.78).normalized()
	var offset:Vector3=local*(at-J.chest.global_position)
	var twist:=clampf(offset.cross(d).y*4.5,-1.,1.)
	var same_frame:=impact_length>0. and impact_time==0.
	impact_weight=minf(1.25,force+(.72*impact_weight if same_frame else 0.))
	impact_high=high or (same_frame and impact_high)
	impact_time=0.
	impact_length=.20+.14*impact_weight
	impact_turn=Vector3(21.*d.z+17.*d.y,31.*twist,-26.*d.x)*impact_weight
	_impact_pose()

func _impact_pose():
	var u:=impact_time/impact_length
	# Punch in, hold the silhouette, recoil past rest, then settle.
	var swing:=(.72+.28*smoothstep(0.,.14,u))*(1.-smoothstep(.21,.69,u))
	swing-=.13*smoothstep(.50,.71,u)*(1.-smoothstep(.71,1.,u))
	var lag:=smoothstep(.02,.26,u)*(1.-smoothstep(.29,.92,u))
	var turn:=impact_turn*swing
	J.spine.rotation_degrees=blend.spine+turn*.33
	J.chest.rotation_degrees=blend.chest+turn*.67
	J.head.rotation_degrees=blend.head+impact_turn*((.65 if impact_high else -.43)*swing+.51*lag)
	var brace:=impact_weight*(.38*swing+.62*lag)
	J.sh_l.rotation_degrees=blend.sh_l+Vector3(22.*brace+turn.y*.44,0.,-19.*brace)
	J.sh_r.rotation_degrees=blend.sh_r+Vector3(22.*brace-turn.y*.44,0.,19.*brace)

func _pose(delta: float) -> Dictionary:
	var br := sin(tt * 1.7 + seed) # breathing
	var p := {
		"hips": Vector3.ZERO, "spine": Vector3(br * 0.8, 0, 0), "chest": Vector3(br * 1.2, 0, 0), "neck": Vector3.ZERO, "head": Vector3(0, head_yaw, 0),
		"sh_l": Vector3(2, 0, -7), "sh_r": Vector3(2, 0, 7), "el_l": Vector3(12, 0, 0), "el_r": Vector3(12, 0, 0), "wr_l": Vector3.ZERO, "wr_r": Vector3.ZERO,
		"hip_l": Vector3(0, 0, -2), "hip_r": Vector3(0, 0, 2), "kn_l": Vector3(-3, 0, 0), "kn_r": Vector3(-3, 0, 0), "an_l": Vector3(3, 0, 0), "an_r": Vector3(3, 0, 0), "hips_y": Vector3.ZERO,
	}
	match state:
		"climb":
			phase += delta * speed * 4.2
			var grip := sin(phase)
			p.spine.x = 5.
			p.sh_l = Vector3(104.+grip*24.,0,-9)
			p.sh_r = Vector3(104.-grip*24.,0,9)
			p.el_l.x = 33.-grip*12.
			p.el_r.x = 33.+grip*12.
			p.hip_l.x = 43.-grip*27.
			p.hip_r.x = 43.+grip*27.
			p.kn_l.x = -53.+grip*29.
			p.kn_r.x = -53.-grip*29.
			p.head.x = -14.
		"walk":
			var run := clampf((speed - 2.0) / 3.0, 0.0, 1.0)
			phase += delta * (speed * 1.35 + 1.0) * (1.0 - run * 0.2)
			var s := sin(phase); var c := cos(phase)
			var amp := clampf(speed / 1.6, 0.0, 1.0) * (1.0 + run * 0.5)
			p.hip_l = Vector3(s * 28 * amp, 0, -2); p.hip_r = Vector3(-s * 28 * amp, 0, 2)
			p.kn_l = Vector3(-(maxf(0.0, -c) * 50 + 8) * amp - 3, 0, 0); p.kn_r = Vector3(-(maxf(0.0, c) * 50 + 8) * amp - 3, 0, 0)
			p.an_l = Vector3(-s * 10 * amp, 0, 0); p.an_r = Vector3(s * 10 * amp, 0, 0)
			p.sh_l = Vector3(-s * 24 * amp, 0, -8); p.sh_r = Vector3(s * 24 * amp, 0, 8)
			p.el_l = Vector3(20 + 25 * run + maxf(0, s) * 15, 0, 0); p.el_r = Vector3(20 + 25 * run + maxf(0, -s) * 15, 0, 0)
			p.spine = Vector3(4 + 8 * run, s * 4 * amp, 0); p.chest = Vector3(2 + 4 * run, -s * 6 * amp, 0)
			p.hips = Vector3(0, s * 5 * amp, 0)
			p.hips_y = Vector3(-absf(s) * 0.035 * amp + 0.01, 0, 0)
		"sit":
			p.hip_l = Vector3(85, 0, -4); p.hip_r = Vector3(85, 0, 4); p.kn_l = Vector3(-85, 0, 0); p.kn_r = Vector3(-85, 0, 0)
			p.sh_l = Vector3(25, 0, -5); p.sh_r = Vector3(25, 0, 5); p.el_l = Vector3(50, 0, 0); p.el_r = Vector3(50, 0, 0)
			if speaking:
				p.el_r.x=82.+br*16.
				p.head.x=sin(tt*3.)*4.
			p.hips_y = Vector3(-0.47, 0, 0)
		"lean_table":
			p.hip_l = Vector3(80, 0, -6); p.hip_r = Vector3(80, 0, 6); p.kn_l = Vector3(-80, 0, 0); p.kn_r = Vector3(-80, 0, 0)
			p.hips_y = Vector3(-0.47, 0, 0)
			p.spine = Vector3(14 + br, 0, 0); p.chest = Vector3(12 + br, 8, 4)
			p.sh_l = Vector3(70, 0, 10); p.el_l = Vector3(70, 0, 0)
			p.sh_r = Vector3(55, 0, 22); p.el_r = Vector3(140, 0, 0); p.wr_r = Vector3(-20, 0, 0)
			p.neck = Vector3(6, 0, 10); p.head = Vector3(-8, -12 + head_yaw, 14)
		"sit_bed":
			p.hip_l = Vector3(80, 0, -10); p.hip_r = Vector3(80, 0, 10); p.kn_l = Vector3(-95, 0, 0); p.kn_r = Vector3(-95, 0, 0)
			p.hips_y = Vector3(-0.5, 0, 0)
			p.spine = Vector3(18 + br, 0, 0); p.chest = Vector3(16 + br, 0, 0); p.neck = Vector3(12, 0, 0); p.head = Vector3(14, head_yaw, 0)
			p.sh_l = Vector3(55, 0, -4); p.sh_r = Vector3(55, 0, 4); p.el_l = Vector3(65, 0, 0); p.el_r = Vector3(65, 0, 0)
		"sit_ledge":
			p.hip_l = Vector3(88, 0, -5); p.hip_r = Vector3(80, 0, 5); p.kn_l = Vector3(-70, 0, 0); p.kn_r = Vector3(-60, 0, 0)
			p.hips_y = Vector3(-0.47, 0, 0)
			p.spine = Vector3(6 + br, 0, 0); p.chest = Vector3(4 + br, 0, 0); p.head = Vector3(-4, head_yaw, 0)
			p.sh_l = Vector3(12, 0, -18); p.sh_r = Vector3(30, 0, 14); p.el_l = Vector3(20, 0, 0); p.el_r = Vector3(55, 0, 0)
		"float":
			var f := sin(tt * 0.9 + seed)
			p.hip_l = Vector3(25 + f * 5, 0, -8); p.hip_r = Vector3(-5 - f * 5, 0, 10); p.kn_l = Vector3(-50, 0, 0); p.kn_r = Vector3(-25, 0, 0)
			p.an_l = Vector3(-20, 0, 0); p.an_r = Vector3(-30, 0, 0)
			_aim_arms(p)
		"aim":
			_aim_arms(p)
			p.hip_l = Vector3(10, 0, -6); p.hip_r = Vector3(-10, 0, 6); p.kn_l = Vector3(-15, 0, 0); p.kn_r = Vector3(-10, 0, 0)
		"talk":
			p.sh_r = Vector3(25 + sin(tt * 2.3) * 10, 0, 10); p.el_r = Vector3(60 + sin(tt * 3.1) * 15, 0, 0)
			p.head = Vector3(sin(tt * 1.6) * 3, head_yaw + sin(tt * 0.9) * 5, 0)
		"read":
			p.sh_l=Vector3(36,0,-3)
			p.el_l=Vector3(60,0,0)
			p.sh_r=Vector3(43,6,-19)
			p.el_r=Vector3(64+sin(tt*4.)*9,0,-25)
			p.head=Vector3(-22+br*2,head_yaw+5,0)
		"radio":
			p.sh_r=Vector3(35,0,26)
			p.el_r=Vector3(134+br*6,0,-47)
			p.head=Vector3(-5,head_yaw+sin(tt)*16,-7)
		"wave":
			p.sh_r=Vector3(42,0,94)
			p.el_r=Vector3(12,0,77+sin(tt*6.)*22)
			p.head=Vector3(br*4,head_yaw,-5)
		"serve":
			p.spine=Vector3(-7,9*sin(tt*1.6),0)
			p.sh_l=Vector3(23,0,-4)
			p.el_l=Vector3(46,0,0)
			p.sh_r=Vector3(52+br*16,0,-8)
			p.el_r=Vector3(39-br*12,0,-19)
			p.wr_r=Vector3(-8,0,21*sin(tt*3.))
			p.head=Vector3(-13,head_yaw,0)
		"listen":
			p.head=Vector3(-4+sin(tt*3)*3,head_yaw,5)
			p.sh_l=Vector3(8,0,-12)
			p.el_l=Vector3(25,0,0)
		"stretch":
			p.spine=Vector3(-7,26*br,0)
			p.sh_l=Vector3(68,0,29)
			p.sh_r=Vector3(68,0,-29)
			p.el_l=Vector3(34,0,0)
			p.el_r=Vector3(42,0,0)
		"crouch":
			p.hip_l = Vector3(70, 0, -8); p.hip_r = Vector3(20, 0, 8); p.kn_l = Vector3(-110, 0, 0); p.kn_r = Vector3(-110, 0, 0)
			p.hips_y = Vector3(-0.42, 0, 0); p.spine = Vector3(20, 0, 0)
			p.sh_l = Vector3(40, 0, -5); p.sh_r = Vector3(60, 0, 5); p.el_l = Vector3(40, 0, 0); p.el_r = Vector3(60, 0, 0)
	# A hand-sized object sits above the palm. Carry wide freight on
	# both forearms while keeping the walking cycle in the legs.
	if cargo_grip>0 and state in ["walk","idle","run"]:
		p.sh_r=Vector3(36.,-4.,12.)
		p.el_r=Vector3(58.,0.,0.)
		p.wr_r=Vector3(-94.,0.,0.)
		if cargo_grip==2:
			p.sh_r=Vector3(24.,-4.,14.)
			p.el_r=Vector3(54.,0.,0.)
			p.sh_l=Vector3(24.,4.,-14.)
			p.el_l=Vector3(54.,0.,0.)
			p.wr_l=Vector3(-94.,0.,0.)
	if weapon_pose!=0:
		var lift:=sight_pitch
		if weapon_pose==1:
			var mag:=sin(reload_phase*PI)
			p.chest=Vector3(-lift*.35+3.,-9.-mag*13.,-3.)
			p.head=Vector3(lift*.66,7.,3.)
			p.sh_r=Vector3(61.+lift+kick*12.-mag*19.,6.,-7.)
			p.el_r=Vector3(52.+mag*34.,0.,-3.)
			p.sh_l=Vector3(76.+lift-mag*58.,-19.,-11.)
			p.el_l=Vector3(29.+mag*48.,0.,20.)
		else:
			var arc:=sin(slash*PI)
			var sweep:=(smoothstep(.12,.68,slash)*2.-1.)*swing_side*arc
			p.chest=Vector3(-4.+arc*17.,sweep*54.,-arc*14.)
			p.sh_r=Vector3(28.+arc*81.,sweep*36.,14.+swing_side*arc*35.)
			p.el_r=Vector3(48.-arc*37.,0.,0.)
			p.sh_l=Vector3(37.-arc*22.,0.,-32.)
			p.el_l.x=63.
			if guarding:
				p.sh_r=Vector3(44.,28.,4.)
				p.el_r=Vector3(79.,0.,0.)
				p.sh_l=Vector3(57.,-18.,-17.)
				p.el_l.x=71.
	if duck_time>0. and not speaking:
		p.sh_l=Vector3(99.,-17.,-22.)
		p.sh_r=Vector3(99.,17.,22.)
		p.el_l.x=99.
		p.el_r.x=99.
		p.spine.x=18.
		p.head.x=16.
	if stagger>0. and impact_length<=0.:
		p.chest.x-=stagger*92.
		p.head.z+=stagger*49.
	if down_time>0.:
		p.hips_y=Vector3(-.46,0,0)
		p.hip_l=Vector3(62.,0.,-13.)
		p.hip_r=Vector3(13.,0.,8.)
		p.kn_l.x=-105.
		p.kn_r.x=-111.
		p.spine=Vector3(42.,0.,-6.)
		p.chest=Vector3(18.,0.,0.)
		p.head.x=22.
		p.sh_l=Vector3(-32.,0.,-14.)
		p.sh_r=Vector3(-16.,0.,15.)
		p.el_l.x=18.
		p.el_r.x=49.
	return p

func _aim_arms(p: Dictionary) -> void:
	p.chest = Vector3(4, -18, 0); p.spine = Vector3(2, -8, 0); p.head = Vector3(4, 22 + head_yaw, 0)
	p.sh_r = Vector3(55, 0, 30); p.el_r = Vector3(85, 0, 0); p.wr_r = Vector3(-30, 0, 0)
	p.sh_l = Vector3(80, 0, -35); p.el_l = Vector3(35, 0, 0)

## Give this character a solid capsule so the player can't walk through it.
func add_collider(r := 0.3) -> void:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false
	hit_body=b
	add_to_group("combatants")
	if spec.get("armor",false):
		shield_limit=32.
		shield=shield_limit
	b.add_to_group("resident_body")
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = r; s.height = spec.get("height", 1.75)
	if state in ["sit", "lean_table", "sit_ledge"]: s.height -= .4
	c.shape = s; c.position.y = s.height * 0.5; b.add_child(c); add_child(b)
