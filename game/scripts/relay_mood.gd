extends RefCounted
## Grade each district without adding a distance veil. Local fog volumes
## (vents, breath and engine effects) remain independent of this profile.
const Lift=preload("res://scripts/relay_lift.gd")
const KEYS := ["glow_intensity","glow_hdr_threshold","adjustment_saturation",
	"adjustment_contrast","ssao_radius","ssao_intensity","ssao_light_affect",
	"tonemap_exposure"]
# Scale contact to the photographed space. Lift the midtones in the
# transfer passages, hold highlights in the ship and the glazed garden.
const LOOK := {
	"cabin":[.132,2.15,.939,1.055,.48,2.62,.49,.866],
	"hall":[.149,2.24,.911,1.054,1.16,2.57,.42,.972],
	"lounge":[.137,2.22,.936,1.068,.69,2.63,.43,.82],
	"transfer":[.124,2.39,.905,1.061,.73,2.63,.46,.864],
	"airlock":[.182,2.05,.931,1.062,1.18,2.44,.34,.981],
	"canyon":[.122,2.52,.914,1.047,.865,2.78,.53,.916],
	"terrace":[.133,2.37,.936,1.058,.78,2.76,.55,.957]}
var env: Environment
var planet: DirectionalLight3D
var orbit_energy: float
var sky_energy: float
var base := []
var now := []
var settled := ""

func _init(environment: Environment, planetshine: DirectionalLight3D):
	env = environment
	planet = planetshine
	orbit_energy = planet.light_energy
	sky_energy = env.ambient_light_energy
	env.fog_enabled = false
	for k in KEYS: base.append(env.get(k))
	now = base.duplicate()

func set_space_occlusion(high: bool):
	# A preset change must not overwrite the current district's look.
	base[KEYS.find("ssao_light_affect")] = .15 if high else .28
	if settled == "space": settled = ""

static func district(st: Station, eye: Vector3) -> String:
	var zone: String = (st.city as RingCity).zone
	if zone!="": return zone
	if absf(eye.x)<Station.HALL_X and eye.y>Station.HALL_Y0-2. and eye.y<Station.HALL_Y1:
		if eye.z>100. and eye.z<Station.HALL_Z1:
			if eye.z>=Station.HALL_Z0: return "hall"
			if eye.x< -29. and eye.z>136. and eye.z<186. and eye.y< -188.: return "lounge"
			return "transfer"
	if absf(eye.x)<Station.TUN_HX and absf(eye.y-Station.TUN_CY)<Station.TUN_HY \
			and eye.z>=Station.HALL_Z1 and eye.z<Station.PORTAL_Z: return "airlock"
	return "space"

func tick(st: Station, camera: Camera3D, delta: float, aboard := false):
	if not camera: return
	var eye := st.to_local(camera.global_position)
	var id := district(st,eye) if st.visible else "space"
	# Preserve the long view from the pilot's chair during approach.
	if aboard and id in ["hall","space"]: id = "cabin"
	if camera.cull_mask==Lift.INSIDE: id="transfer"
	# The mouth closes over the last span of the airlock. Keep updating
	# during the crossing even when the colour grade has already settled.
	var aperture := 1. if id == "space" else 0.
	if id == "airlock":
		aperture = smoothstep(Station.PORTAL_Z - 56., Station.PORTAL_Z, eye.z)
	if planet.light_energy != orbit_energy * aperture:
		RingCity.fade_source(planet, orbit_energy * aperture, delta)
		env.ambient_light_energy = sky_energy * (planet.light_energy / orbit_energy)
	if settled==id: return
	var want: Array = LOOK.get(id,base)
	var pull := 1.-exp(-delta*3.9)
	var done := true
	for i in KEYS.size():
		if now[i]==want[i]: continue
		now[i] = lerpf(now[i],want[i],pull)
		if absf(now[i]-want[i])<maxf(.0001,absf(want[i])*.002):
			now[i] = want[i]
		else: done = false
		env.set(KEYS[i],now[i])
	settled = id if done else ""
