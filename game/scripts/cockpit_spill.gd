extends RefCounted
## Follow the stream onset, acceleration and final burst of ch01_jump.
## Reuse the pilot's light link. The second lobe hits the lateral bezels,
## never the planet, the HUD or the rest of the cabin.
const COLD:=Color(.43,.74,1.)
const DASH_MASK:=1<<10

static func link(pit:Node3D):
	# The bezels, switches and controls belong to different render layers.
	# Give them the same light link in both flight scenes.
	for surface:GeometryInstance3D in pit.find_children("*","GeometryInstance3D",true,false):
		surface.layers |= DASH_MASK

static func attach(dash:OmniLight3D)->OmniLight3D:
	var rim:=Kit.omni(dash.get_parent(),Vector3.ZERO,COLD,0.,2.95)
	rim.name="CanopyBounce"
	rim.light_cull_mask=dash.light_cull_mask
	rim.light_specular=.33
	rim.light_volumetric_fog_energy=0.
	rim.light_size=.21
	rim.visible=false
	return rim

static func apply(dash:OmniLight3D,rim:OmniLight3D,charge:float,burn:float,exit_fade:float,base:float):
	var run:=smoothstep(.0,.92,burn)
	var burst:=smoothstep(1.66,2.55,burn)
	var tail:=clampf(exit_fade,0.,1.)
	var streak:=run*(1.-burst)
	var level:=charge*charge*(1.-burst)
	var arc:=sin(burn*6.2)*.35+.65*sin(burn*3.1)
	var wash:=maxf(burst,tail)
	dash.light_energy=base+level*1.35+streak*2.72+wash*5.12
	dash.light_color=COLD.lerp(Color(.80,.937,1.),wash)
	dash.position=Vector3(lerpf(-.45,.33,charge)+.43*arc*streak,.44+.13*run,-.81-.42*run)
	rim.visible=level+run+tail>.0005
	if not rim.visible:return
	rim.light_color=Color(.31,.62,1.).lerp(Color(.74,.902,1.),wash)
	rim.position=Vector3(-.93+.82*arc*streak,.235,-.32-.41*run)
	rim.light_energy=.87*level+streak*(2.3+.53*arc)+wash*4.1
