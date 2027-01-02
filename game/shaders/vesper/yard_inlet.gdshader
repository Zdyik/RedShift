shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
uniform sampler2D scale_map : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pits : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap,repeat_enable;
varying vec3 place;
varying flat vec2 finish;
varying vec2 surface;
varying flat float seed;
varying flat int part;

void vertex(){
	part=int(CUSTOM0.w*32.+.5);
	place=VERTEX;
	finish=CUSTOM0.rg;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=mod(MODEL_MATRIX[3].xz,vec2(192.))+(mat3(MODEL_MATRIX)*VERTEX).xz;
	seed=hash12(floor(mod(MODEL_MATRIX[3].xz,vec2(192.))*4.));
	if(part>1){
		float r=hash12(vec2(seed,float(part)));
		if(r<(part>=18?.56:.46))VERTEX.y-=.045;
		VERTEX.x+=(r-.5)*.071;
	}
	// The far road draws matching apertures. Sink the iron into its seat
	// before the whole pair of rows is culled.
	VERTEX.y-=.036*smoothstep(7.,10.,distance(p,CAMERA_POSITION_WORLD));
}

void fragment(){
	float px=max(.0001,.47*length(fwidth(place)));
	float age=.66+.34*seed;
	vec2 tc=surface*.5585;
	vec3 stain=texture(scale_map,tc).rgb;
	vec2 grit=texture(pits,tc).rg*2.-1.;
	float patch=texture(rough_map,surface*1.43).r;
	vec2 cast=texture(pits,surface*1.257).rg*2.-1.;
	float speck=mix(.5,vnoise2(surface*303.41),1.-smoothstep(.0012,.0046,px));
	float scale=texture(scale_map,surface*.894+vec2(.1,.54)).r;
	float rain=clamp(planet_weather.y+.25*planet_weather.x,0.,1.);
	float high=smoothstep(.0002,.014,place.y);
	float fillet=1.-smoothstep(.001,.012,abs(abs(place.z)-.145));
	float joint=1.-smoothstep(.0,.026,.385-abs(place.x));
	vec2 offset=abs(place.xz)-vec2(.355,.1275);
	float recess=1.-smoothstep(.009,.014+px,length(offset));
	float grit_edge=clamp(.23*joint+.31*fillet+.26*recess+.77*(1.-high),0.,1.);
	float metal=finish.g;
	float rough=finish.r;
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	if(part<2){
		float patina=age*(.26+.24*patch+.23*speck+.34*scale-stain.g);
		float oxide=smoothstep(.35,.79,patina+.25*grit.x+grit_edge*(.58+speck));
		float polish=(1.-smoothstep(.0021,.0059,abs(place.y-.0117)))*(.21+.59*patch);
		if(part==0)base*=1.-.86*recess;
		if(part==1){
			// The oxide collects inside a worn screwdriver recess.
			float angle=seed*5.3+step(.0,place.z)-step(.0,place.x)*2.;
			float slot=1.-smoothstep(.0007,.0013+px,abs(dot(offset,vec2(cos(angle),sin(angle)))));
			base*=1.-.94*slot;
			metal*=1.-.81*slot;
			rough+=.41*slot;
			oxide*=.39;
		}
		base*=.45+.47*patch+.34*stain.r;
		base=mix(base,vec3(.043,.019,.009)+stain*vec3(.63,.36,.11),.9*oxide);
		base+=vec3(.074,.082,.088)*polish*(.32+speck);
		base*=.5+.55*speck+.51*scale;
		metal=mix(metal,.13,oxide);
		rough+=.21*oxide-.16*polish;
	}else if(part>=18){
		float vein=1.-smoothstep(.0,.17,UV.y);
		float rib=pow(abs(cos(UV.x*27.-UV.y*2.2)),8.);
		base*=.27+.44*speck+.34*vein+.17*rib+.14*patch;
	}
	float film=rain*(.74+.26*high)*(.73+.48*patch);
	float sheltered=part>1?1.:.08+.92*high;
	float wet=film*(part>1?.44:1.);
	vec4 drops=pinned_rain(surface,px,TIME,.029,4.1);
	vec2 slope=(grit*.28+cast*.43)*(.99-.43*wet)+drops.xy*drops.z;
	vec3 lift=mat3(VIEW_MATRIX)*vec3(slope.x,.0,slope.y);
	NORMAL=normalize(NORMAL+lift-dot(NORMAL,lift)*NORMAL);
	ROUGHNESS=clamp(mix(rough+.28*(patch-.52),.071+.143*speck,wet)-.24*drops.z,.062,.94);
	ALBEDO=base*sheltered*(1.-.36*film);
	METALLIC=metal*sheltered;
	AO=sheltered*(1.-.37*grit_edge);
	AO_LIGHT_AFFECT=.81;
	SPECULAR=(.34+.21*film)*sheltered;
	// A broken line of sky is visible over the opposite building. Beads
	// pin this reflection to the casting even when the eye moves.
	float glint=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float lobe=glint*wet*high;
	vec3 wash=vec3(.156,.219,.289)*lobe*(.36+.64*speck);
	EMISSION=wash*(.43+2.74*drops.z)*max(.0,.72+.89*cast.r);
	RADIANCE=vec4(vec3(.018,.032,.047),.76);
}
