// Exterior oiled timber. The scan contains thirteen horizontal boards.
// Use one strip per real slat so the joints always fall on the mesh edges.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oak_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oak_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 cut;
varying flat float board;
varying flat float serial;
varying flat float cap;

void vertex(){
	cut=vec3(UV.x,UV2.x,UV.y);
	board=round(CUSTOM0.w*32.)-1.;
	serial=INSTANCE_CUSTOM.x;
	cap=UV2.y;
}

void fragment(){
	float seed=serial*83.14+board*11.17;
	vec2 shift=hash22(vec2(board+.37,serial*9.));
	float back=step(4.5,board);
	float leading=1.-step(.5,board);
	float end=max(2.392-abs(cut.x),0.);
	float joint=(board==0. || board==6.)?.612:(board==3.?-.612:8.);
	float joint_end=abs(cut.x-joint);
	end=min(end,max(.0,joint_end-.006));
	float side=max(.053-abs(cut.z),0.);
	float depth=.037-abs(cut.y);
	float flank=1.-smoothstep(.002,.009,side);
	float front=smoothstep(.014,.036,cut.y);
	float px=max(.00001,length(fwidth(cut)));
	float near_=1.-smoothstep(.005,.036,px);
	float rim=1.-smoothstep(.002,.017,side);
	// Unroll along the roundover. A separate end chart carries the saw cut.
	float crossgrain=mix(cut.z,sign(cut.z)*(.05-.61*(.037-cut.y)),flank);
	float strip=mod(board*5.+floor(serial*13.),13.);
	vec2 chart=vec2(cut.x/1.81+shift.x,(strip+.36*crossgrain/.054)/13.);
	if(cap>.5)chart=vec2(cut.z*.75+shift.x,(strip+cut.y*7.)/13.);
	float repair=step(joint,cut.x);
	chart.x+=repair*.471;
	vec3 scan=texture(oak,chart).rgb;
	vec2 slopes=texture(oak_n,chart).rg;
	float tooth=texture(oak_r,chart).r;
	float mark=vnoise2(vec2(cut.x*4.31,cut.z*37.)+seed);
	float strand=vnoise2(vec2(cut.x*22.,cut.z*298.)+seed);
	float edge=max(rim,1.-smoothstep(.0,.018,depth));
	float up=front*(1.-back)+back*step(6.5,board)*smoothstep(.019,.051,cut.z);
	// Hands and trouser legs smooth the front rail. Feet shade the inner
	// wood from rain, fasteners trap moisture, exposed ends check first.
	float seat=1.-smoothstep(.31,.82,abs(mod(cut.x+.74+shift.x*.15,1.63)-.82));
	float polished=front*(.23+.75*seat)*(.48+.4*leading+.14*(1.-back));
	float bleed=1.-smoothstep(.03,.24,end);
	float radius=length(vec2(min(abs(abs(cut.x)-2.193),abs(abs(cut.x)-.612)),cut.z));
	if(joint_end<.15)radius=length(vec2(abs(joint_end-.035),cut.z));
	float stain=front*(1.-smoothstep(.018,.043+.022*mark,radius));
	float socket=front*(1.-smoothstep(.015,.023+px,radius));
	float drift=.32*up+.21*bleed+.55*mark+.17*tooth+.09*shift.y;
	float grey=smoothstep(.56,.96,drift)*(.97-.53*polished);
	float chipped=edge*smoothstep(.56,.79,mark*.56+strand*.22+tooth*.29+.19*bleed);
	chipped=max(chipped,smoothstep(.002,.006,.037-cut.y)*rim*front*.68);
	// The board immediately below the crest is protected from the sun.
	vec3 oil=scan*vec3(1.94,1.08,.59)*(.91+.23*shift.y);
	vec3 ash=mix(scan*vec3(1.72,1.51,1.28),vec3(.285,.244,.188),.22);
	vec3 wood=mix(oil,ash,grey);
	wood=mix(wood,vec3(.36,.213,.089)*(.65+scan.r*3.),chipped*.91);
	wood*=1.+polished*.15;
	wood*=1.-.26*stain-.44*socket;
	wood*=1.-.31*(1.-front)*flank;
	// Directional contact inside a joint. Only the two facing edges
	// darken, leaving the exposed nose and crest free to catch light.
	float opposing=step(.5,board)*step(-.001,-cut.z)+step(.001,cut.z)*(1.-step(3.5,board));
	opposing=mix(opposing,.44,back);
	float pocket=opposing*(1.-smoothstep(.002,.017,side));
	float gap=pocket*(1.-smoothstep(.02,.037,cut.y));
	wood*=1.-.22*pocket-.52*gap;
	wood*=mix(vec3(1.),vec3(.88,.77,.68),repair);
	wood*=1.-.34*(1.-smoothstep(.003,.038,end));
	float rough=tooth+.17*grey+.11*stain-.262*polished+.06*chipped;
	float bump=-.00066*chipped;
	// Only a recessed shoulder reveals the split. A long flat side
	// must not inherit a highlight all the way down the slat.
	float shoulder=length(vec2(side,max(.0,depth)));
	float reveal=front*near_*(1.-smoothstep(.005,.024,shoulder));
	float fibres=smoothstep(.31,.76,strand+.22*(mark-.5));
	bump+=edge_finish(cut+vec3(shift,board),vec2(end,shoulder),vec2(2.392,.053),px,CUT_WOOD,.96,wood,rough);
	wood=mix(wood,vec3(.29,.157,.071)*(.54+2.67*scan.r),fibres*reveal*.66);
	bump-=reveal*fibres*.0013;
	rough+=reveal*(fibres-.36)*.19;
	if(cap>.5){
		vec2 from_core=cut.zy+vec2(.02,.094)+.018*shift;
		float ring=.5+.5*cos(1197.*length(from_core)+5.*mark);
		wood=mix(wood,ash,.37)*(.63+.16*ring*near_);
		bump+=.00022*ring*near_;
		rough+=.13;
	}else{
		float check_line=abs(cut.z-(shift.x-.5)*.060-.007*(mark-.5)-.0016*(strand-.5));
		float split=(1.-smoothstep(.0007,.0026+px*.47,check_line))*(1.-smoothstep(.0,.21+shift.y*.17,end));
		split*=front*near_;
		wood*=1.-.84*split;
		bump-=.0012*split;
	}
	NORMAL=bump_dd(VERTEX,NORMAL,bump,near_);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,slopes,(1.-polished*.45)*near_);
	ALBEDO=wood;
	ROUGHNESS=filtered_roughness(clamp(rough,.29,.89),NORMAL);
	SPECULAR=.41;
	AO=clamp(1.-.24*stain-.32*socket-.47*gap,.19,1.);
	AO_LIGHT_AFFECT=.38;
	EMISSION=wood*(.062+.075*front)*AO;
}
