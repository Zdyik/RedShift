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
	"hall":[.161,2.02,.926,1.061,1.16,2.57,.42,.972],
	"lounge":[.137,2.22,.936,1.068,.69,2.63,.43,.82],
	"transfer":[.124,2.39,.905,1.061,.73,2.63,.46,.864],
	"airlock":[.235,1.65,.956,1.088,1.18,2.44,.34,1.015],
	"canyon":[.166,2.14,.916,1.074,.72,2.61,.46,.947],
	"terrace":[.152,2.24,.923,1.064,.61,2.69,.51,.957]}
var env: Environment
var base := []
var now := []
var settled := ""

func _init(environment: Environment):
	env = environment
	env.fog_enabled = false
	for k in KEYS: base.append(env.get(k))
	now = base.duplicate()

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
	var id := district(st,st.to_local(camera.global_position)) if st.visible else "space"
	# Preserve the long view from the pilot's chair during approach.
	if aboard and id in ["hall","space"]: id = "cabin"
	if camera.cull_mask==Lift.INSIDE: id="transfer"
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
