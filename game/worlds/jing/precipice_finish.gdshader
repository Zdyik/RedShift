shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/rock_weather.gdshaderinc"
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D peeling : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silk : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vine : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D vine_a : repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool photo = false;
varying vec3 p;
varying flat int kind;
varying vec3 n;
varying vec3 code;
varying float vine_distance;
void vertex(){
	kind = int(CUSTOM0.w*32.+.5);
	n = NORMAL;
	code = CUSTOM0.xyz;
	vine_distance=0.;
	if(kind==7){
		vec3 flow=air_wind((MODEL_MATRIX*vec4(VERTEX,1.)).xz,TIME-.83*UV.y,0.);
		float wave=TIME*2.23+VERTEX.x*.21-UV.y*6.81+UV.x*3.4;
		float ripple=TIME*4.53-UV.y*11.3+UV.x*14.8;
		float power=UV.y*(.21+.79*flow.z);
		vec2 push=flow.xy*UV.y*(1.91+.51*sin(wave));
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(push.x,.16*dot(push,push),push.y);
		VERTEX.z+=power*(.72*sin(wave)+.29*sin(ripple)*UV.y);
		n=normalize(NORMAL+vec3(-.72*cos(wave)-.93*UV.y*cos(ripple),-.39*cos(wave),0.)*power);
		NORMAL=n;
	}else if(kind==8){
		vec3 flow=air_wind((MODEL_MATRIX*vec4(VERTEX,1.)).xz,TIME-.41*UV.y,0.);
		vec2 push=flow.xy*UV.y*UV.y*(.24+.135*sin(TIME*1.88+VERTEX.z*.61+VERTEX.y*.31));
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(push.x,.09*dot(push,push),push.y);
		vine_distance=distance((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	}
	p = VERTEX;
}
void fragment(){
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float rough = code.x;
	float metal = code.y;
	if(kind==6){
		vec3 axis = normalize(n);
		if(photo){
			float crown = (1.-smoothstep(.8,7.,UV.x))*smoothstep(.72,.94,UV.y);
			vec3 stone, grit;
			float height, ao;
			rock_weather(p,axis,length(VERTEX),crown,0.,0.,stone,grit,height,ao,rough);
			base = stone*(.85+base*1.18);
			vec3 slope = mat3(VIEW_MATRIX)*(grit-axis*dot(axis,grit));
			NORMAL = bump_dd(VERTEX,normalize(NORMAL+slope),height,.84);
			AO = ao;
			AO_LIGHT_AFFECT = .36;
			SPECULAR = .27;
		}else{
			vec3 w = tri_w(axis,4.);
			vec3 stone = stone_color(cliff,p*.113,w);
			float crag = vnoise3(p*vec3(.086,.056,.093));
			float flutes = vnoise3(p*vec3(.57,.085,.51));
			float runoff = vnoise3(p*vec3(.228,.024,.232));
			float fold = 3.8*crag+.46*flutes+.28*stone.g;
			float y = p.y+.075*p.x-.112*p.z+fold;
			float bedding = abs(fract(y*.108+.18*sin(y*.28))-.5);
			float joint = abs(fract(dot(p.xz,vec2(.178,-.117))+.037*p.y+.53*crag+.16*flutes)-.5);
			float cracks = (1.-smoothstep(.008,.064,bedding))*(.12+.68*runoff);
			cracks += (1.-smoothstep(.004,.044,joint))*smoothstep(.27,.76,flutes);
			float wash = smoothstep(.32,.74,runoff+.19*flutes);
			float layer = smoothstep(.17,.82,crag+.14*sin(y*.52)+.18*(runoff-.5));
			vec3 shale = mix(vec3(.042,.063,.074),vec3(.25,.238,.188),layer);
			base = (shale*.69+base*.31)*(.48+stone*1.81);
			base *= (.77+flutes*.38)*(1.-.41*wash)*(1.-.67*min(1.,cracks));
			base += vec3(.026,.024,.022)*smoothstep(.438,.49,bedding)*flutes;
			float shelf = smoothstep(.16,.87,n.y);
			float crown = (1.-smoothstep(.9,8.,UV.x))*smoothstep(.64,.89,UV.y);
			float moss = smoothstep(.72,1.32,crag*.62+wash*.34+stone.g*.49+shelf*.61+crown*.55);
			vec3 lichen = mix(vec3(.026,.054,.019),vec3(.116,.146,.042),flutes);
			base = mix(base,lichen*(.42+2.73*stone.g),moss*.91);
			vec2 pores = texture(relief,vec2(p.x+p.z*.73,p.y)*.086).xy*2.-1.;
			vec3 bump = vec3(pores.x*n.z,pores.y,-pores.x*n.x);
			NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(bump,0.)).xyz*.28);
		}
	}else if(kind==8){
		if(photo){
			// A continuous runner with curved shoots on alternate sides.
			// The underlying atlas is the same one as the broadleaf canopy.
			vec2 course = vec2(.5+.48*UV.x,UV.y*5.);
			float row = floor(course.y);
			bool flip=mod(row,2.)<1.;
			if(flip) course.x=1.-course.x;
			vec2 coord=vec2(.694,.126)+(fract(course)-vec2(.5,0.))*vec2(.268,.476);
			// Mirror both anisotropic footprints on alternating leaflets.
			vec2 stride=vec2(flip?-.12864:.12864,2.38);
			vec2 dx=dFdx(UV)*stride,dy=dFdy(UV)*stride;
			float leaf = textureGrad(vine_a,coord,dx,dy).r;
			leaf *= 1.-smoothstep(.74,1.,abs(UV.x));
			float stem = 1.-smoothstep(.024,.091,abs(UV.x));
			if(max(leaf,stem)<mix(.46,.33,smoothstep(14.,117.,vine_distance))) discard;
			vec3 sprig=textureGrad(vine,coord,dx,dy).rgb;
			base=mix(vec3(.053,.034,.019),mix(base,sprig,.46)*(.82+.54*UV.y),smoothstep(.12,.56,leaf));
			BACKLIGHT=base*vec3(.48,.57,.24);
		}else{
			float edges = .65+.22*cos(UV.y*53.)+.17*sin(UV.y*127.+UV.x*2.);
			if(abs(UV.x)>edges) discard;
			base *= .73+.57*vnoise3(p*3.);
		}
	}else if(kind==13 && photo){
		// A separate metre chart for each board. Offset cuts through the scan
		// to avoid copying the same dark knot across several hundred treads.
		float cut = COLOR.a;
		vec2 uv = UV*vec2(.218,.425)+vec2(cut*2.77,cut*5.78);
		vec3 oak = texture(planks,uv).rgb;
		float chip = texture(peeling,uv*vec2(1.29,.75)).r;
		float top = smoothstep(.52,.82,n.y);
		float traffic = top*(1.-smoothstep(.57,1.84,abs(UV.x)+chip*.24));
		base = mix(base,oak*vec3(1.37,1.07,.81),.5)*(.49+.44*top+.21*traffic);
		base *= .81+.24*chip+.14*cut;
		float stud = length(vec2(abs(UV.x)-code.y*4.,UV.y));
		float nearby = 1.-smoothstep(11.,31.,length(VERTEX));
		float iron = top*nearby*(1.-smoothstep(.025,.037,stud));
		float rim = top*nearby*(1.-smoothstep(.042,.084,stud));
		metal = iron*.62;
		base = mix(base*(1.-.67*rim),vec3(.087,.061,.039)+chip*.032,iron);
		rough = .84-.19*traffic-.26*iron+.059*chip;
		NORMAL = bump_dd(VERTEX,NORMAL,.026*oak.r+.006*chip+.012*iron-.005*rim,1.);
	}else if(kind==14 && photo){
		// Rod UVs are circumferential and axial distances in metres. Filter
		// the twists once the strands approach the size of a screen pixel.
		float lay = UV.x*39.+UV.y*22.;
		float fade = 1.-smoothstep(.09,.44,fwidth(lay));
		float winding = .5+.5*cos(lay*6.283185);
		float grain_h = texture(grain,vec2(UV.x*5.,UV.y*.86)).r;
		base *= (.58+grain_h*.86)*mix(.84,.52+.61*winding,fade);
		rough = .89;
		NORMAL = bump_dd(VERTEX,NORMAL,.009*grain_h+.003*winding*fade,1.);
	}else if(kind==11 && photo){
		// Broad quench clouds follow the grind, with finer longitudinal streaks.
		// Use object position because the four old facets have no UV unwrap.
		vec2 steel = vec2(p.x-714.,p.y-84.);
		float folds = vnoise3(vec3(steel.x*.64,steel.y*.097,p.z*.86));
		float grind = texture(grain,steel*vec2(.48,.036)).g;
		float fine = texture(grain,steel*vec2(2.46,.111)+.37).r;
		float width = 3.+4.*clamp(steel.y/87.,0.,1.);
		float bevel = smoothstep(.8,.87,abs(steel.x)/width);
		float contact = 1.-smoothstep(2.04,3.98,abs(steel.y-54.));
		base *= (.52+.59*folds+.86*grind)*(1.-.61*contact);
		base = mix(base,base*1.42+vec3(.064,.136,.17),bevel);
		rough = clamp(.35+.12*folds-.27*fine-.13*bevel+.13*contact,.19,.59);
		NORMAL = bump_dd(VERTEX,NORMAL,.48*grind+.3*fine+.22*folds,.065);
	}else if(kind==12 && photo){
		vec2 chart = UV+vec2(.12,.33);
		float pits = texture(grain,chart*.54).g;
		float scuff = texture(grain,chart*1.81).b;
		float spot = vnoise3(p*vec3(.66,.35,.74));
		float patina = smoothstep(.71,1.08,spot+pits*.66);
		base *= .64+.47*spot+.54*scuff;
		base = mix(base,vec3(.034,.079,.068)*(.64+scuff),patina*.78);
		rough = clamp(rough+.23*patina+.082-.25*pits,.21,.84);
		NORMAL = bump_dd(VERTEX,NORMAL,pits+.27*scuff,.024);
	}else if((kind==9||kind==10) && photo){
		vec2 chart = kind==10 ? UV : UV.yx;
		vec3 wood = texture(planks,chart*vec2(.083,.213)+vec2(.127,.31)).rgb;
		float fibre = texture(peeling,chart.yx*vec2(.19,.46)).r;
		float bleach = smoothstep(.29,.76,vnoise3(p*vec3(.64,.095,.63))+.25*fibre);
		base = mix(base*vec3(.67,.58,.52),wood*vec3(1.42,1.19,.88),.24+.64*bleach);
		if(kind==10){
			float stain = smoothstep(.56,.98,vnoise3(p*vec3(.61,.18,.61))+.28*(1.-fibre));
			base=mix(base,vec3(.041,.047,.019)*(.36+7.*wood.g),stain*.79);
		}
		NORMAL = bump_dd(VERTEX,NORMAL,wood.r+.15*fibre,.028);
		SPECULAR = .16;
	}else if(kind==7 && photo){
		base = texture(silk,vec2(.004+UV.x*.242,UV.y)).rgb;
		base *= .87+.17*sin(21.*UV.x+UV.y*5.);
	}else if(kind==7){
		vec2 q = abs(UV-.5);
		float border = abs(q.x-.444);
		float sun = abs(length(vec2(UV.x-.5,(UV.y-.31)*3.4))-.31);
		float edge = min(border,min(sun,abs(q.x-.14*q.y)*1.67));
		base = mix(base,vec3(.92,.65,.21),1.-smoothstep(.009,.023,edge));
		base *= .89+.13*sin(62.*UV.x+UV.y*5.);
	}else{
		base *= .65+2.3*texture(grain,UV*vec2(.4,.20)).r;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = base*code.z*12.;
}
