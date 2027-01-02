shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "condensation.gdshaderinc"
#include "lamp_flow.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 deck;
varying vec2 board;
varying vec2 margin;
varying vec2 ground;
uniform vec2 jetty;

// Trace the long rail and the lantern pedestals locally. Narrow puddles
// can see these even if their tops are outside the camera frustum. Match
// the bay spacing, rail heights and cylinders in Beacon._rail/_lantern.
vec4 deck_image(vec2 p,vec3 ray,float pixel,float film){
	if(film<.001 || ray.y<.003) return vec4(.0);
	float side=sign(ray.x);
	float t=(side*5.31-p.x)/(abs(ray.x)>.001 ? ray.x : .001);
	vec2 at=vec2(.0,p.y)+t*ray.yz;
	float mask=.0;
	vec3 reflected=vec3(.024,.027,.031);
	if(t>.0 && t<13. && at.x>.0 && at.x<1.41 && at.y<94. && at.y> -8.){
		float z=at.y+8.;
		float pitch=102./36.;
		float bar=abs(z-round(z/pitch)*pitch)-.061;
		float upright=round(z*8./pitch);
		float uprights=abs(z-upright*(pitch/8.))-.024;
		float rods=min(abs(at.x-.172),abs(at.x-.739))-.035;
		float cap=abs(at.x-1.155)-.052;
		float gap=min(min(rods,cap),max(at.x-1.24,bar));
		if(at.x>.17 && at.x<mix(1.16,.74,mod(upright,2.))) gap=min(gap,uprights);
		float blur=min(.16,.008+t*(.024+pixel*.51));
		mask=1.-smoothstep(-blur,blur,gap);
		reflected=mix(reflected,vec3(.17,.092,.034),1.-smoothstep(.0,.05,abs(cap)));
		// The flotation rings sit 142 mm in front of the rail plane.
		float near_t=t-.142/max(.001,abs(ray.x));
		vec2 hoop=vec2(-.828,p.y+8.)+near_t*ray.yz;
		hoop.y-=pitch*(3.5+6.*clamp(round((hoop.y/pitch-3.5)/6.),.0,5.));
		float rim=abs(length(hoop)-.481);
		float orange=1.-smoothstep(.052-blur,.052+blur,rim);
		float bands=1.-smoothstep(.073-blur,.073+blur,abs(abs(hoop.x)-abs(hoop.y)));
		mask=max(mask,orange);
		reflected=mix(reflected,mix(vec3(.25,.039,.019),vec3(.39,.32,.25),bands),orange);
	}
	vec2 centre=vec2(side*4.88,1.+20.*clamp(round((p.y-1.)*.05),.0,4.));
	float along=dot(centre-p,ray.xz)/max(.001,dot(ray.xz,ray.xz));
	vec2 d=p+along*ray.xz-centre;
	float h=ray.y*along;
	float radius=mix(.21,.083,smoothstep(.845,.87,h));
	float width=.026+.019*max(.0,along);
	float post=(1.-smoothstep(radius-width,radius+width,length(d)))
		*smoothstep(.0,.09,along)*(1.-smoothstep(4.45,4.62,h));
	return vec4(mix(reflected,vec3(.024,.018,.012),post),max(mask,post)*film);
}

void vertex(){
	// Eight separate boards on the scan. Each real board uses a single
	// strip and has its own longitudinal offset.
	float i = float(INSTANCE_ID);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	board = VERTEX.xz*size;
	// Per-board transform is only guaranteed at the MultiMesh vertex.
	// Reduce the centre before interpolating to keep the fine bead chart.
	ground=board+mod(MODEL_MATRIX[3].xz,512.);
	margin = size*.5;
	deck = vec2(VERTEX.z*.109+(mod(i*3.,8.)+.5)*.125,board.x*.395+fract(i*.618));
}
void fragment(){
	// Centre all wetness on the pier, independent of the floating origin.
	float close = 1.-smoothstep(8.,25.,-VERTEX.z);
	float salt = vnoise2(ground*.63);
	float wet = smoothstep(.32,.68,.69*salt+.31*fbm2(ground*2.1,3)+.146*(planet_weather.y-.51));
	vec3 tint = texture(worn,deck).rgb;
	vec2 edge = margin-abs(board);
	float caulk = smoothstep(0.,.017,min(edge.x,edge.y));
	vec2 stud = edge-vec2(.082,.065);
	float pin = 1.-smoothstep(.011,.014+length(fwidth(stud)),length(stud));
	vec3 wood = (COLOR.rgb*.22+tint*1.51)*(.77+.47*salt);
	wood *= (.52+.48*caulk)*(1.-wet*.47);
	float rough = texture(gloss,deck).r;
	vec2 grain=texture(slope,deck).rg;
	vec3 surface=relief_normal(VERTEX,NORMAL,deck,grain,(.21+.71*close)*(1.-wet*.68));
	float pixel=.61*length(fwidth(board));
	vec4 bead=vec4(.0);
	float film=.0;
	float damp=.0;
	vec2 flow=vec2(.0);
	// Derive a stable local position even when the world shifts by 512 m.
	vec2 p=ground-mod(jetty,512.);
	float near_weight=1.-smoothstep(4.5,14.,length(VERTEX));
	if(near_weight>.0 && dot(mat3(INV_VIEW_MATRIX)*NORMAL,vec3(.0,1.,.0))>.81){
		// Spray dries on the crown of each plank. Long grain cuts, countersunk
		// fasteners and the cupped edges retain a separate clear film.
		float fibre=vnoise2(vec2(ground.x*3.5,ground.y*61.));
		float groove=clamp(.55+(.49-rough)*.7+.44*(grain.x-.5)-.74*dot(tint,vec3(.3,.59,.11)),.0,1.);
		float lip=1.-smoothstep(.0,.019+.026*fibre,edge.y);
		float well=1.-smoothstep(.009,.038,length(stud));
		float draw=1.-smoothstep(.0,.059,edge.x);
		float cupping=.29*lip+.19*draw+.43*well;
		float run=vnoise2(ground*vec2(1.72,7.43)+vec2(fibre,.0)*.14);
		float bank=smoothstep(1.7,5.51,abs(p.x));
		vec2 foot=vec2(abs(p.x)-4.88,p.y-1.-20.*clamp(round((p.y-1.)*.05),.0,4.));
		float collar=1.-smoothstep(.21,.41+.27*fibre,length(foot));
		vec2 spill=foot+vec2(.978,-.08);
		float pool=length(spill*vec2(.84,1.39));
		float deposit=1.-smoothstep(.17,.51+.14*fibre,pool);
		float charge=.17*wet+.18*groove+.16*fibre+.39*run+.11*bank+cupping+.34*collar+.43*deposit;
		damp=near_weight*smoothstep(.29,.66,charge+.129*(planet_weather.y-.65));
		float fill=max(paving_water(charge-.071,pixel),deposit*.56);
		if(pixel<.007){
			float density=near_weight*(.12+.5*damp+.19*bank);
			bead=pinned_water(ground,.025,pixel,density,.0);
			if(pixel<.003) bead+=pinned_water(ground+5.7,.013,pixel,density*.61,.0);
			bead*=1.-smoothstep(.24,.91,fill);
			bead.z=min(1.,bead.z);
		}
		float film_weight=near_weight*smoothstep(.003,.011,min(edge.x,edge.y));
		film=fill*film_weight;
		// Sub-millimetre curvature follows the sides of a depression.
		flow=(grain-.5)*.071+vec2(sin(13.*p.x+fibre),cos(48.*p.y+run))*.009;
		if(pool<.35){
			// A drop from the brass drip edge strikes a thin pool. The
			// wave dies at the board gap, even if the next plank is wet.
			float radius=length(spill);
			float age=arrival_clock(p,TIME).x;
			float s=radius-.405*age;
			float impulse=sin(184.*s)*exp(-928.*s*s-5.7*age);
			float energy=(1.-smoothstep(.003,.011,pixel))*(1.-smoothstep(.21,.345,pool));
			float intact=1.-step(margin.y,abs(board.y-spill.y));
			flow+=spill/max(.001,radius)*vec2(sign(p.x),-1.)*(.42*impulse*energy*intact);
		}
	}
	vec2 lip_slope=vec2(dFdx(film),dFdy(film));
	vec3 cap=relief_normal(VERTEX,NORMAL,board,.5+(bead.xy+flow*film)*.5,1.);
	float cover=clamp(film+bead.z,.0,1.);
	vec3 n=normalize(mix(surface,NORMAL,cover*.95)+(cap-NORMAL)+vec3(-lip_slope.x,lip_slope.y,.0)*.23);
	if (film>.001 && pixel<.089) {
		vec2 fall=vec2(sign(p.x),0.);
		vec2 wave=runoff_slope(vec2(abs(p.x),p.y),fall,salt,.28,pixel,film);
		wave+=.174*film*shower_slope(p+jetty,TIME,pixel,film,runoff_velocity(fall,.28,film));
		n=normalize(n+mat3(VIEW_MATRIX)*vec3(wave.x,0.,wave.y));
	}
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	vec4 local=deck_image(p,ray,pixel,film);
	// A thin water layer reflects the overcast sky at a grazing angle.
	// The base layer underneath still receives the normal scene lighting.
	float reflectance=.021+.979*pow(clamp(1.-dot(n,VIEW),.0,1.),5.);
	vec3 sky=mix(vec3(.47,.61,.69),vec3(.22,.32,.41),smoothstep(.0,.69,ray.y));
	sky*=1.-.26*planet_weather.x+.75*planet_weather.w;
	vec3 layer=mix(sky,local.rgb,local.a);
	RADIANCE=vec4(layer,film);
	EMISSION=bead_glint(n,VIEW,mat3(INV_VIEW_MATRIX),bead)+layer*(film*reflectance*.57);
	wood*=mix(vec3(1.),vec3(.52,.43,.37),damp*(1.-.41*wet));
	ALBEDO=mix(wood,vec3(.031,.028,.022),pin*close)*(1.-.31*cover);
	METALLIC=.52*pin*close*(1.-cover);
	SPECULAR=mix(.5,.36,cover);
	float glossiness=mix(rough*.83,.174,wet)+.06*pin;
	ROUGHNESS=filtered_roughness(mix(glossiness,.086+.028*rough+rain_blur(pixel),cover),n);
	NORMAL=n;
}
