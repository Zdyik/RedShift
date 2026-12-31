shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "bank_contact.gdshaderinc"
#include "condensation.gdshaderinc"
uniform vec2 origin;

uniform sampler2D scale_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 stock;
varying vec3 direction;
varying flat vec3 span;
varying flat vec2 cut;
varying float height;

void vertex() {
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	stock = VERTEX*span;
	direction = NORMAL;
	height = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	cut = fract(INSTANCE_CUSTOM.zz*vec2(27.73,13.87));
}

// Gravity drainage on a vertical face. Each narrow run has its own
// sticking point and release time. Residue on the path fades more slowly
// than the moving head of the drop. Coordinates are in metres.
vec4 drainage(vec2 chart,float reserve,float pixel,float clock){
	float track=chart.x*15.7;
	vec3 seed=drop_seed(vec2(floor(track),37.5));
	float w=.0016+.0033*seed.z;
	float bend=chart.y*22.+seed.z*88.;
	float x=(fract(track)-.26-.48*seed.x)/15.7+.0025*sin(bend)+.0014*sin(bend*1.94);
	float elapsed=fract(clock*(.28+.37*seed.y)+seed.z);
	float source=.48+.25*seed.z;
	float fall=elapsed*elapsed*(.91+.11*seed.x);
	float y=chart.y-source+fall;
	float distance_m=abs(x)/w;
	float aa=clamp(pixel/w,.05,1.);
	float trail=(1.-smoothstep(.45-aa,1.17+aa,distance_m))*smoothstep(.0,.017,y);
	trail*=(1.-smoothstep(.0,.30,y))*(1.-smoothstep(source-.08,source,chart.y));
	vec4 bead=cap_shape(vec2(x*.71,y*.48)/w,aa,.91);
	float wet=smoothstep(.018,.22,reserve-.18*seed.y)*smoothstep(.0,.11,elapsed);
	return vec4(bead.x+.5*trail*clamp(x/w,-1.,1.),bead.y,max(bead.z,.74*trail),bead.w)*wet;
}

void fragment() {
	bool pile = span.y>15.;
	bool collar = span.y<.3;
	vec2 uv = pile || collar ? vec2(.5*span.x*atan(stock.x,stock.z+.0001),height) : local_chart(stock,direction);
	vec2 map = uv*1.12+cut;
	vec3 flakes = texture(scale_map,map).rgb;
	float stain = texture(salt_map,uv*vec2(3.73,.61)+cut).r;
	float bleed = texture(salt_map,uv*vec2(7.74,1.25)+cut.yx).r;
	float corrosion = smoothstep(.028,.168,flakes.r-flakes.b);
	// The oxidised high-water line survives above a moving band of wash.
	float ring = height-.712-.413*stain-.152*bleed;
	float wet = 1.-smoothstep(-.154,.073,ring);
	float salt = (1.-smoothstep(.021,.139,abs(ring)))*smoothstep(.057,.41,bleed+stain);
	float streak = smoothstep(.114,.455,stain+.23*bleed);
	float seam = min(abs(height-.43),abs(height-3.));
	float trapped = (1.-smoothstep(.11,.42,seam))*streak;
	vec3 scale = vec3(.193,.069,.026)*(.72+flakes.r);
	vec3 base = mix(COLOR.rgb,scale,clamp(.63*corrosion+.49*trapped+.12*streak,0.,.91));
	if(pile){
		float rib = abs(fract(uv.x*4.494)-.5);
		base *= .74+.35*flakes.r+.31*stain;
		base *= 1.-.44*(1.-smoothstep(.003,.028,rib));
	} else if(span.y>1.1){
		float rim = min(span.x*.5-abs(stock.x),span.z*.5-abs(stock.z));
		float edge = abs(direction.x)>.72 ? span.z*.5-abs(stock.z) : span.x*.5-abs(stock.x);
		base = mix(base,vec3(.205,.152,.083),(.35+.56*bleed)*(1.-smoothstep(.001,.012,max(rim,edge))));
	}
	base = mix(base,vec3(.044,.073,.051)*(.58+streak),wet*(span.y>1.1?.68:.34));
	base = mix(base,vec3(.267,.246,.184),salt*.51);
	if(span.y<=1.1) base = mix(base,COLOR.rgb*(.74+.37*stain),.58);
	vec3 local = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float r = distance(CAMERA_POSITION_WORLD.xz,local.xz);
	local.xz += origin;
	float pore = clamp(.29*corrosion+.42*stain+.41*bleed,.0,1.);
	vec2 flood=vec2(.0);
	float reservoir=.0;
	float exposed=.0;
	float close=1.-smoothstep(3.7,8.,length(VERTEX));
	if(close>.0 && height>-.51 && height<1.18){
		// The same tide and up-rush as the water mesh. A short delayed
		// sample catches spray thrown above the crest by the collar.
		float sea=smoothstep(22900.,23900.,local.z);
		float now=bank_level(local.xz,TIME,r,sea,.0)+wake_height(local.xz);
		float prev=bank_level(local.xz,TIME-.33,r,sea,.0);
		float last=bank_level(local.xz,TIME-.83,r,sea,.0);
		float reach=mix(.53,1.,sea);
		float y=height-reach*(.003+.029*pore);
		float high=max(max(now,prev),last-.027*reach);
		float drain=max(now,prev-.038*reach);
		flood.x=1.-smoothstep(-.026,.036,(y-drain)/reach);
		flood.y=1.-smoothstep(-.025,.062+.073*pore,(y-high)/reach);
		flood*=smoothstep(-.125,-.006,height-now);
		exposed=smoothstep(.0,.035,height-now)*close;
		float rush=clamp((high-.05)*2.6+.47*abs(prev-last),.0,1.);
		float spray=high+.09+.37*rush+.19*bleed;
		reservoir=exposed*(.29*(1.-smoothstep(.52,1.1,height))
			+.78*(1.-smoothstep(spray-.09,spray+.14,height))*rush);
	}else{
		flood=bank_contact(local,r,pore);
	}
	float gloss = clamp(.48+.31*corrosion+.13*streak-.14*wet+.22*salt,.29,.88);
	gloss = mix(gloss,.29+.086*pore,flood.y);
	gloss = mix(gloss,.155+.095*pore,flood.x);
	float relief = (.54+1.35*corrosion+.69*salt)*(1.-.39*flood.x);
	vec3 substrate=relief_normal(VERTEX,NORMAL,map,texture(pits,map).rg,relief);
	vec3 facing=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec2 chart=abs(facing.y)>.64 ? stock.xz : vec2(uv.x,height);
	chart.x+=cut.x*3.4;
	float pixel=.58*length(fwidth(chart));
	vec4 bead=vec4(.0);
	float film=.0;
	if(reservoir>.001 && pixel<.013){
		float wall=1.-abs(facing.y);
		float broken=smoothstep(.08,.58,stain+.31*bleed+.12*flakes.r);
		float density=clamp(reservoir*(.39+.57*broken+.29*pore)+.065,.0,.88);
		float coating=smoothstep(.16,.54,.56*stain+.23*bleed+.29*corrosion);
		film=reservoir*(.19+.73*coating);
		bead=pinned_water(chart,.027,pixel,density,wall);
		if(pixel<.003) bead+=pinned_water(chart+vec2(2.,-4.),.010,pixel,density*.74,.0);
		if(wall>.45){
			vec4 run=drainage(chart,reservoir,pixel,TIME);
			bead=bead*(1.-run.z)+run;
			film=max(film,run.z);
		}
		bead*=exposed*(1.-smoothstep(.006,.013,pixel));
		bead.z=min(1.,bead.z);
	}
	float coat=clamp(max(film,flood.x)+bead.z,.0,1.);
	float absorption=clamp(.21*flood.y+.33*film+.13*flood.x,.0,.54);
	vec3 clear=relief_normal(VERTEX,NORMAL,chart,bead.xy*.5+.5,1.);
	NORMAL=normalize(mix(substrate,NORMAL,coat*.81)+clear-NORMAL);
	base*=1.-absorption*(.64+.68*pore);
	ALBEDO=base*(1.-bead.z*.32);
	gloss=mix(gloss,.097+.071*pore,coat);
	ROUGHNESS = filtered_roughness(gloss,NORMAL);
	METALLIC=clamp(.39-.24*corrosion-.17*wet-.32*salt,.06,.47)*(1.-.84*coat);
	SPECULAR=mix(.5,.38,coat);
	EMISSION=bead_glint(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),bead);
}
