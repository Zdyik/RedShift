#include "res://shaders/relay_diode.gdshaderinc"
// A light somebody could change the tube in: an extruded channel and end caps round a frosted diffuser.
// 'uv' is metres from the middle of the face and 'r_half' its half size. Returns how bright the diffuser is
// here, about 1 on average, and how much of the pixel is housing.
float lamp_lens(vec2 uv, vec2 r_half, float px, float pitch, out float housing){
	housing=0.;
	float narrow=min(r_half.x,r_half.y);
	if(narrow<.0035) return 1.;
	bool lies=r_half.x>=r_half.y;
	float long_=max(r_half.x,r_half.y);
	float lip=clamp(narrow*.17,.0012,.011);
	float cap=long_>narrow*4.?clamp(narrow*.9,.005,.045):lip;
	vec2 rim=lies?vec2(cap,lip):vec2(lip,cap);
	vec2 d=r_half-abs(uv);
	float aa=px*.7+.0003;
	vec2 inside_=smoothstep(rim-aa,rim+aa,d)*step(rim*.4,r_half);
	housing=1.-inside_.x*inside_.y;
	// Light has to come round the lip, so the edge of a diffuser is always a little darker.
	vec2 fall=clamp((d-rim)/max(vec2(narrow*.55),vec2(1e-4)),0.,1.);
	float even=.62+.38*min(sqrt(fall.x),1.)*min(sqrt(fall.y),1.);
	float run=lies?uv.x:uv.y;
	float transverse=lies?uv.y:uv.x;
	float die_pitch=max(.002,min(pitch,long_*1.4));
	float dies=relay_dies(vec2(run,transverse),vec2(max(px,.00001)),die_pitch,narrow);
	float seal=abs(abs(transverse)-narrow+lip);
	float groove=(1.-smoothstep(.0,.34*lip+aa,seal))*min(1.,.56*lip/aa);
	float wide=smoothstep(.083,.25,narrow);
	float barrel=exp2(-3.*transverse*transverse/(narrow*narrow));
	float tint_shift=mix(.64+.69*barrel,1.,wide);
	float reveal=1.-smoothstep(.49,1.42,px/narrow);
	housing*=reveal;
	return mix(.84,even*tint_shift*mix(dies,1.,.21+.48*wide)*(1.-.8*groove),reveal);
}
