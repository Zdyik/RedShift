// Both directions of the orbital cycle track fit on a single inset panel.
// UV is in metres relative to the centre of each gravity facet.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform bool rain_street=false;
#include "res://shaders/relay_sweepings.gdshaderinc"
#include "res://shaders/relay_snow.gdshaderinc"
#include "res://shaders/relay_lane_filter.gdshaderinc"
uniform bool polar=false;
uniform sampler2D asphalt_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt_01_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;

float link_dist(vec2 p, vec2 a, vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
float bike_paint(vec2 p){
	// Wheel centres, crank, saddle, head tube and swept bar.
	float d=abs(length(vec2(abs(p.x)-.55,p.y+.12))-.303);
	vec2 seat=vec2(-.147,.183), head=vec2(.366,.22);
	d=min(d,link_dist(p,vec2(-.55,-.12),seat));
	d=min(d,link_dist(p,vec2(-.55,-.12),vec2(-.048,-.12)));
	d=min(d,link_dist(p,vec2(-.048,-.12),seat+vec2(-.033,.106)));
	d=min(d,link_dist(p,seat,head));
	d=min(d,link_dist(p,vec2(-.048,-.12),head));
	d=min(d,link_dist(p,vec2(.55,-.12),vec2(.292,.37)));
	d=min(d,link_dist(p,vec2(.292,.37),vec2(.477,.37)));
	return min(d,link_dist(p,vec2(-.282,.289),vec2(-.097,.289)));
}
void fragment(){
	vec2 p=vec2(UV.x,-UV.y);
	float z=abs(p.y);
	vec2 pixel=max(fwidth(p),vec2(.0001));
	float px=max(pixel.x,pixel.y);
	float detail=1.-smoothstep(.024,.119,px);
	float verge=smoothstep(2.36-pixel.y*.5,2.36+pixel.y*.5,z);
	float outer=smoothstep(4.28-pixel.y*.5,4.28+pixel.y*.5,z);
	// Uninterrupted scan derivatives at the staggered paving joints.
	vec2 s=vec2(p.x,z-2.36)/vec2(.96,.48);
	s.x+=floor(s.y)*.5;
	vec2 cell=floor(s);
	vec2 edge=(.5-abs(fract(s)-.5))*vec2(.96,.48);
	vec2 road_uv=p*.356;
	vec2 stone_uv=p*.417;
	float grain=texture(asphalt_01_d,road_uv).g-.0804;
	float rock=texture(concrete_floor_d,stone_uv).g-.244;
	float wide=texture(concrete_floor_d,p*vec2(.031,.127)+.71).g-.244;
	float salt=texture(asphalt_01_r,road_uv).r-.7704;
	float stone_r=texture(concrete_floor_r,stone_uv).r-.83;
	vec2 normal_xy=mix(texture(asphalt_01_n,road_uv).rg,texture(concrete_floor_n,stone_uv).rg,verge);
	Sweepings debris=sweepings(p,vec2(.053,.34),px);
	float chips=clamp(grain*18.+salt*11.,-1.,1.);
	float split=min(edge.x,edge.y)+chips*.003;
	float gap=(1.-smoothstep(.002,.009+px,split))*.018/(.018+px);
	float seam=(1.-smoothstep(.005,.015+pixel.y,abs(z-2.36)))*.04/(.04+pixel.y);
	float turn=smoothstep(.022,.38,abs(z-2.36));
	float tread=1.-smoothstep(.13,.73,abs(z-1.19+.13*wide));
	float patina=clamp(.93+.79*wide+.54*rock+.39*chips,.46,1.54);
	vec3 tint=mix(vec3(.062,.079,.084),COLOR.rgb*COLOR.rgb*.52,.19);
	vec3 road=tint*patina*(1.-tread*.157)*(.64+.36*turn);
	float paving=mix(hash12(cell),.5,smoothstep(.24,.91,px));
	vec3 stone=mix(vec3(.153,.14,.123),vec3(.236,.231,.207),paving);
	stone*=clamp(.99+2.12*rock+.81*wide,.45,1.5)*(1.-.73*gap);
	stone=mix(stone,stone*vec3(.32,.371,.412),outer);
	// Ochre ribbed guide tiles with a warning field at the pedestrian crossing.
	float cross_dist=abs(p.x-1.7);
	float run=lane_band(abs(z-3.79),.147,pixel.y);
	vec2 studs=abs(fract((p+vec2(.03,.017))/.06)-.5)*.06;
	float warning=1.-smoothstep(2.14,2.19+pixel.x,cross_dist);
	float rib=(1.-smoothstep(.009,.016+px,mix(studs.y,length(studs),warning)))*detail;
	stone=mix(stone,vec3(.398,.221,.057)*patina*(.89+.22*rib),run*(1.-gap)*.86);
	// Paint wears through to the same aggregate, leaving intact edges.
	float stripe=lane_band(abs(z-2.16),.039,pixel.y);
	float divider=lane_band(z,.023,pixel.y)*lane_repeat(p.x-.815*3.62,.37*3.62,3.62,pixel.x);
	float crossing=lane_band(cross_dist,2.195,pixel.x)*lane_repeat(p.y,.266,.626,pixel.y);
	float symbol=0.;
	if(z>.42 && z<1.96 && px<.12){
		float sign_=p.y>0.?1.:-1.;
		float x=mod(p.x*sign_+10.6,21.28)-10.6;
		vec2 at=vec2((z-1.19)*1.17,-x*.69);
		if(abs(x)<.95)symbol=(1.-smoothstep(.026,.043+px,bike_paint(at)))*detail;
		float arrow=link_dist(vec2(x,abs(z-1.19)),vec2(2.28,0.),vec2(1.85,.44));
		symbol=max(symbol,(1.-smoothstep(.056,.073+px,arrow))*detail);
	}
	// Service cuts end just before the tactile tiles. Some have been
	// resealed in bitumen, leaving a dark, irregular bead around the fill.
	float section=floor((p.x+3.4)/8.64);
	vec2 seed=hash22(vec2(section,sign(p.y)));
	float lateral=abs(mod(p.x+3.4,8.64)-3.21-1.47*seed.x);
	vec2 trench=vec2(lateral-.26-.32*seed.y,abs(z-1.75)-.62-1.04*seed.x);
	float cut=max(trench.x,trench.y)+.019*debris.stone+.052*wide;
	float fill=(1.-smoothstep(-.004,.009+px,cut))*detail;
	float tar=(1.-smoothstep(.014,.034+px,abs(cut)))*detail*.04/(.04+px);
	float strip=1.-smoothstep(.19,.63+px,abs(z-2.31)+.36*wide);
	float drift=smoothstep(.24,.74,vnoise2(p*vec2(.72,2.7))+.24*debris.stone);
	float stain=strip*(.36+.64*drift)*detail;
	float leaf=debris.leaf*clamp(.21+1.24*stain+.54*outer,0.,1.);
	float grit=detail*(.78-.49*tread);
	road*=1.+grit*debris.stone;
	road=mix(road,vec3(.032,.036,.042)*(1.+debris.stone+.26*chips),fill*.88);
	road=mix(road,vec3(.014,.012,.011),tar);
	float loss=smoothstep(.041,.53,abs(rock)*2.2+chips*.54+wide*.55-.51*debris.stone*detail);
	float ink=max(max(stripe,divider),max(crossing,symbol))*(.85-.74*loss)*(.4+.6*detail);
	ink*=1.-.63*fill;
	road=mix(road,vec3(.625,.585,.472),ink);
	float rough=mix(.783-.105*tread+clamp(salt*7.,-.113,.113)-.17*ink,.75+.68*stone_r+.067*gap,verge);
	// Water darkens the old asphalt in the tram district. Tread and
	// paint shed water first. The covered upper cycleways stay dry.
	float film=0.;
	if(rain_street){
		float runoff=clamp(.53+1.46*wide+.24*chips-.21*tread+.22*gap,.0,1.);
		film=smoothstep(.18,.78,runoff)*(1.-ink*.68)*(1.-gap*.65);
		road*=1.-.28*film;
		stone*=1.-.19*film;
		rough=mix(rough,.224+.15*verge,film);
	}
	float margin=(1.-smoothstep(.0,.091+px,split))*detail*verge;
	float fines=margin*clamp(.29+.61*chips+.14*paving,0.,1.);
	stone*=1.-.31*fines;
	rough+=.115*fines-.044*tread*detail;
	float height=verge*(.003*run*rib-.005*gap)-.005*seam+.00062*ink-.0015*margin+.00034*fines;
	float binder=tar*(1.-verge);
	height+=.0021*binder-.0032*fill*(1.-verge)+.0008*leaf;
	float rough_grit=max(leaf,max(.67*stain,grit*(1.-verge)))*(1.-.69*ink);
	rough=mix(rough,.66+clamp((debris.roughness-.875)*4.9,-.16,.16),rough_grit);
	rough=mix(rough,.41,binder);
	normal_xy=mix(normal_xy,debris.normal_xy,.79*rough_grit);
	// Wheel polish meanders along the two directions. Brake dust piles
	// up where cyclists slow for a crossing, not across the whole panel.
	float wheel_d=abs(z-1.19+.46*(vnoise2(vec2(p.x*.24,sign(p.y)))-.5)+.18*wide);
	float tyre=(1.-smoothstep(.061,.316+pixel.y,wheel_d+.063*chips))*(1.-verge);
	float brake=(1.-smoothstep(.45,3.7,abs(cross_dist-3.8)))*tyre;
	road*=1.-(.19*tyre+.17*brake)*(1.-ink*.87);
	rough-=.086*tyre+.067*brake;
	vec3 bed=mix(road,stone,verge)*(1.-.77*seam);
	bed*=1.-vec3(.38,.45,.52)*stain*(.88-debris.stone*.61);
	bed=mix(bed,debris.colour,leaf);
	if(polar){
		float cleared=max(tyre,verge*(1.-smoothstep(.13,.74,abs(z-3.02)+.38*wide)));
		float plough=smoothstep(1.73,2.44,z+.25*wide)*(1.-smoothstep(2.43,3.21,z));
		float mass=.19+.51*plough+.48*outer+.13*verge+.13*drift-.31*cleared;
		mass-=.21*warning+.23*run+.19*ink;
		winter_surface(p,mass,cleared,.12+.43*plough,bed,rough,normal_xy,height);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,height,detail);
	NORMAL=relief_normal(VERTEX,NORMAL,p,normal_xy,detail*mix(1.12,1.05,verge)*(1.-ink*.62)*(1.-.57*film));
	float sun_break=smoothstep(116.,354.,length(VERTEX));
	ALBEDO=bed*(1.-sun_break*.59);
	EMISSION=vec3(.008,.013,.017)*sun_break;
	AO=clamp(1.-.59*max(seam,gap*verge)-.24*fines,.18,1.);
	AO_LIGHT_AFFECT=.57;
	ROUGHNESS=filtered_roughness(clamp(rough,rain_street?.208:.39,.94),NORMAL);
	SPECULAR=.36;
}
