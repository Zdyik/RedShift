class_name RenderFx
extends RefCounted
## Rendering upgrade applied to every chapter after it is built:
##  · soft, contact-hardening shadows (PCSS light sizes, ultra filtering)
##  · baked voxel GI + box-projected reflection probes for interiors (baked at load)
##  · contact shadows under everything: the engine's for the sun, ours for the lamps (native/src/local_shadows.cpp)
##  · per-chapter colour grade as a 3D LUT
##  · film post (grain, vignette, lens fringing) on a canvas layer under the HUD

const GRADES := {
	"relay":   {"shadow": Color(.035, .047, .063), "high": Color(1., .987, .965), "contrast": .067, "sat": 1., "lift": .003},
	# What a camera balanced for the lamps of the place records: neutral greys, blacks that stay black.
	"camera":  {"shadow": Color(0.022, 0.026, 0.031), "high": Color(1.0, 0.98, 0.95), "contrast": 0.13, "sat": 0.97, "lift": 0.0},
	"space":   {"shadow": Color(0.04, 0.09, 0.14), "high": Color(1.0, 0.93, 0.84), "contrast": 0.12, "sat": 1.05, "lift": 0.0},
	"dusk":    {"shadow": Color(0.12, 0.1, 0.16), "high": Color(1.0, 0.9, 0.78), "contrast": 0.1, "sat": 1.04, "lift": 0.01},
	"warm":    {"shadow": Color(0.14, 0.07, 0.04), "high": Color(1.0, 0.9, 0.75), "contrast": 0.14, "sat": 1.06, "lift": 0.005},
	"desert":  {"shadow": Color(0.08, 0.09, 0.12), "high": Color(1.0, 0.86, 0.7), "contrast": 0.12, "sat": 1.05, "lift": 0.01},
	"steel":   {"shadow": Color(0.05, 0.08, 0.1), "high": Color(0.98, 0.96, 0.92), "contrast": 0.16, "sat": 0.92, "lift": 0.0},
	"verdant": {"shadow": Color(0.06, 0.1, 0.1), "high": Color(1.0, 0.92, 0.78), "contrast": 0.1, "sat": 1.06, "lift": 0.01},
	"golden":  {"shadow": Color(0.12, 0.08, 0.1), "high": Color(1.0, 0.88, 0.7), "contrast": 0.1, "sat": 1.08, "lift": 0.01},
}

static func apply(ch: Node3D, opts: Dictionary) -> void:
	var q: int = ch.game.quality
	# soft shadows: physical light sizes give penumbrae that widen with distance from the caster
	for l in ch.find_children("*", "Light3D", true, false):
		if l is OmniLight3D: (l as OmniLight3D).light_size = maxf((l as OmniLight3D).light_size, opts.get("omni_size", 0.15))
		elif l is SpotLight3D: (l as SpotLight3D).light_size = maxf((l as SpotLight3D).light_size, opts.get("spot_size", 0.12))
		elif l is DirectionalLight3D:
			var d := l as DirectionalLight3D
			d.light_angular_distance = opts.get("sun_angle", 0.8)
			d.directional_shadow_blend_splits = true
			d.shadow_normal_bias = 1.2; d.shadow_bias = 0.03
			if q >= 2 and d.shadow_enabled:
				preload("res://scripts/micro_sun.gd").direct(d,d.directional_shadow_max_distance)
	var env: Environment = ch.env
	if env:
		env.adjustment_enabled = true
		env.adjustment_color_correction = lut(GRADES.get(opts.get("grade", "space")))
		env.tonemap_exposure *= opts.get("exposure_boost", 1.12)
		if q >= 2:
			env.ssao_enabled = true; env.ssao_detail = 0.6; env.ssao_horizon = 0.08; env.ssao_light_affect = 0.15
			env.ssil_enabled = opts.get("ssil", true); env.ssil_radius = 4.0; env.ssil_intensity = 1.1
	# contact shadows (needs TAA path, i.e. high quality without MSAA)
	if q >= 2 and opts.get("contact", 0.0) > 0.0 and ch.sun_light and ch.world_env:
		var cs := ContactShadows.new()
		cs.light = ch.sun_light
		cs.strength = opts.get("contact", 0.5)
		cs.max_dist = opts.get("contact_dist", 1.2)
		cs.thickness = opts.get("contact_thick", 0.45)
		var far_cs := preload("res://scripts/contact_horizon.gd").new()
		far_cs.span=Vector4(60.,120.,370.,730.)
		var comp := Compositor.new(); comp.compositor_effects = [cs,far_cs]
		ch.world_env.compositor = comp
		# A SceneTree outlives the chapter. Disconnect before its camera is freed.
		var frames := ch.get_tree().process_frame
		var sync_camera := func():
			far_cs.sync(ch.sun_light,.24)
			var c := ch.get_viewport().get_camera_3d()
			if c: cs.cam_near = c.near; cs.cam_far = c.far
		frames.connect(sync_camera)
		ch.tree_exiting.connect(func(): frames.disconnect(sync_camera))
		# Reattach the same callback when a surface visit ends.
		ch.tree_entered.connect(func(): frames.connect(sync_camera))
	if ch.world_env: _lamp_shadows(ch)
	# interior GI + reflections
	for v in (opts.get("gi", []) if not ch.game.targs.has("novgi") else []):
		var parent: Node3D = v[0]
		var vg := VoxelGI.new(); vg.size = v[2]; vg.position = v[1]
		vg.subdiv = v[3] if v.size() > 3 else VoxelGI.SUBDIV_128
		var data := VoxelGIData.new(); data.energy = opts.get("gi_energy", 0.8); data.propagation = 0.8; data.bias = 1.5; data.normal_bias = 0.0; data.interior = true; data.use_two_bounces = true
		vg.data = data
		parent.add_child(vg)
		if q >= 1: ch.get_tree().process_frame.connect(func(): if is_instance_valid(vg): vg.bake(parent), CONNECT_ONE_SHOT)
		var rp := ReflectionProbe.new(); rp.size = v[2]; rp.position = v[1]
		rp.box_projection = true; rp.interior = true; rp.enable_shadows = true; rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; rp.intensity = 1.0; rp.max_distance = v[2].length()
		parent.add_child(rp)
	film(ch, opts)

## Hardly any of the hundreds of lamps can afford a shadow map, so nothing under them touched the floor. This
## traces the few that matter at each pixel through the depth buffer. High only: it needs resolved buffers,
## and TAA to settle the dither. The game runs without the extension.
static func _lamp_shadows(ch: Node3D) -> void:
	if ch.game.targs.has("nols") or not ClassDB.class_exists("LocalShadowEffect"): return
	var fx: CompositorEffect = ClassDB.instantiate("LocalShadowEffect")
	fx.enabled = ch.game.quality >= 2
	var passes: Compositor = ch.world_env.compositor
	if not passes:
		passes = Compositor.new()
		ch.world_env.compositor = passes
	var effects := passes.compositor_effects
	effects.append(fx)
	passes.compositor_effects = effects
	ch.lamp_shadows = ClassDB.instantiate("LocalShadowRig")
	ch.lamp_shadows.name = "LampShadows"
	ch.lamp_shadows.set("effect", fx)
	ch.add_child(ch.lamp_shadows)

## Colour grade: split-toning (shadow/highlight tints), filmic S-curve contrast, saturation, lift.
static func lut(g: Dictionary) -> ImageTexture3D:
	var n := 33
	var imgs: Array[Image] = []
	var sh: Color = g.shadow; var hi: Color = g.high
	for b in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		for gg in n:
			for r in n:
				var c := Vector3(float(r), float(gg), float(b)) / float(n - 1)
				var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = c.lerp(Vector3(l, l, l), 1.0 - g.sat)
				# S-curve around mid grey
				var k: float = g.contrast
				c = Vector3(_s(c.x, k), _s(c.y, k), _s(c.z, k))
				# split toning weighted by luminance
				var ws := pow(1.0 - l, 3.0) * 0.6
				var wh := pow(l, 2.0) * 0.18
				c = c + Vector3(sh.r, sh.g, sh.b) * ws * 0.5
				c = c * Vector3(lerpf(1.0, hi.r, wh), lerpf(1.0, hi.g, wh), lerpf(1.0, hi.b, wh))
				c += Vector3.ONE * g.lift
				img.set_pixel(r, gg, Color(clampf(c.x, 0, 1), clampf(c.y, 0, 1), clampf(c.z, 0, 1)))
		imgs.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, imgs)
	return t

static func _s(x: float, k: float) -> float:
	var y: float = x + k * (x - 0.5) * (1.0 - absf(2.0 * x - 1.0)) * 2.0
	return clampf(y, 0.0, 1.0)

static func film(ch: Node3D, opts: Dictionary) -> void:
	var cl := CanvasLayer.new(); cl.layer = 4
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = Mats.sm("film", {"grain": opts.get("grain", 0.035), "vignette": opts.get("vignette", 0.2), "fringe": opts.get("fringe", 0.0015)})
	r.material.set_shader_parameter("adaptive_detail",opts.get("adaptive_detail",false))
	cl.add_child(r)
	ch.add_child(cl)
