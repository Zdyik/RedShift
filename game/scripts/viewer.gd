extends Chapter
## Asset review chapter (test harness only): test=shot view=<model> campos=... camlook=...

func setup() -> void:
	title_key = "c1_title"
	mode = "none"
	var sky := Mats.sm("sky_space", {"neb_a": Color(0.1, 0.22, 0.5), "neb_b": Color(0.18, 0.12, 0.35), "neb_amt": 0.6, "band_dir": Vector3(0.6, 0.6, 0.3), "sun_size": 0.004})
	make_env(sky, {"amb": 0.25, "sky_amb": 0.5, "exposure": 1.0, "glow": 0.6, "bloom": 0.05, "ssao": true, "ssil": false, "contrast": 1.08})
	make_sun(Vector3(-32, 35, 0), Color(1.0, 0.92, 0.82), 3.0, true, 300.0)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(30, -60, 0); fill.light_color = Color(0.45, 0.62, 0.9); fill.light_energy = 0.4; add_child(fill)
	var what: String = game.targs.get("view", "courier")
	match what:
		"courier": add_child(Kit.courier(3, "simple"))
		"station":
			var st := Station.new(); add_child(st); st.build()
		"vessel":
			var v := Vessel.make(game, true); add_child(v)
			v.set_mode(str(game.targs.get("mode", "flight")), true)
			for key in ["shell", "legs", "ramp"]:
				if game.targs.has(key):
					v.ch[key] = float(game.targs[key]); v.target[key] = v.ch[key]
			v._apply()
			v.set_engines(str(game.targs.get("engines", "1")) == "1")
		_:
			var ps: PackedScene = load("res://assets/models/%s.glb" % what)
			var n: Node3D = ps.instantiate(); add_child(n)
			ShipModel.dress(n, load("res://assets/models/%s_masks.png" % what) if ResourceLoader.exists("res://assets/models/%s_masks.png" % what) else null)
	cam = Camera3D.new(); cam.fov = float(game.targs.get("fov", "45")); cam.far = 60000.0; add_child(cam); cam.current = true
	var a: PackedStringArray = str(game.targs.get("campos", "30,12,20")).split(","); var b: PackedStringArray = str(game.targs.get("camlook", "0,0,0")).split(",")
	cam.position = Vector3(float(a[0]), float(a[1]), float(a[2]))
	cam.look_at(Vector3(float(b[0]), float(b[1]), float(b[2])), Vector3.UP)
	player = cam

func render_opts() -> Dictionary:
	return {"grade": "space", "contact": 0.4, "contact_dist": 0.8, "contact_thick": 0.3}
