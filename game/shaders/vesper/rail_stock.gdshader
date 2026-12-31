shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"

uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D brushing : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : source_color,filter_linear_mipmap, repeat_enable;
uniform sampler2D upholstery : filter_linear_mipmap, repeat_enable;
uniform sampler2D placards : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray frontage : source_color,filter_linear_mipmap, repeat_enable;
uniform sampler2D instruments : source_color,filter_linear_mipmap, repeat_disable;
varying vec3 paint;
varying vec3 finish;
varying vec3 local;
varying vec3 axis;
varying vec3 eye;
varying flat int family;
varying flat float carriage;

void vertex(){
	family=int(CUSTOM0.w*32.+.5);
	vec3 rgb=family==14 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
	carriage=INSTANCE_CUSTOM.a;
	finish=CUSTOM0.xyz;
	// The pressings are identical. The upper service uses a copper waist
	// and a petrol blue crown instead of the local's brushed silver.
	bool high=carriage>=2.;
	if(distance(rgb,vec3(.827,.859,.886))<.012 && family!=14){
		rgb=high ? (VERTEX.y>2.31 ? vec3(.17,.344,.389) : vec3(.683,.728,.717)) : vec3(.748,.772,.769);
		finish.g=.44;
	}
	if(distance(rgb,vec3(.082,.329,.467))<.013){
		rgb=high ? vec3(.754,.326,.121) : vec3(.128,.309,.368);
	}
	paint=pow(rgb,vec3(2.2));
	local=VERTEX;
	axis=NORMAL;
	// The high line uses different longitudinal and transverse scales.
	eye=transpose(MODELVIEW_NORMAL_MATRIX)*-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Distant coaches keep their 22 window openings. At 106 metres a
// strip is only a few pixels high. Filter the fixtures into their bands.
vec3 distant_cabin(vec2 p,vec2 slope,float pixel,float high){
	vec2 back=p-slope*2.41;
	vec3 lamp=mix(vec3(.663,.886,.982),vec3(1.,.714,.456),high);
	float ceiling=smoothstep(2.21,2.49+pixel,back.y);
	float seat=1.-smoothstep(1.,1.173+pixel,back.y);
	float mullion=1.-smoothstep(.017,.041+pixel,abs(fract(back.x*.81)-.5));
	vec3 wall=mix(vec3(.032,.077,.101),vec3(.116,.152,.161),mullion);
	wall=mix(wall,mix(vec3(.039,.076,.098),vec3(.318,.114,.052),high),seat);
	wall=mix(wall,lamp*.39,ceiling);
	return wall*(.94+.107*fract(carriage*13.37));
}

// Interior lighting is fixed to the car. The two long luminaires are
// reflected as broad bands in the fittings, even on unlit elevated runs.
vec3 interior_light(vec3 p,vec3 n,vec3 colour,float alloy,float high,float gain,float edge){
	vec3 lamp=mix(vec3(.81,.937,1.),vec3(1.,.772,.563),high);
	vec3 view=normalize(eye);
	vec3 out_light=vec3(.0);
	if(family==18){
		return colour*gain*(.84+.16*smoothstep(.0,.015,edge));
	}
	float falloff=.42+.58*smoothstep(.09,.975,p.y);
	float fill=.176+.127*n.y;
	for(int i=0;i<2;i++){
		vec3 light=vec3(0.,2.41-p.y,(i==0?.926:-.926)-p.z);
		vec3 l=normalize(light);
		float f=1./(.78+.32*dot(light,light));
		fill+=max(0.,dot(n,l))*.39*f;
		vec3 ray=reflect(-view,n);
		float highlight=dot(normalize(ray.yz+vec2(.0001)),l.yz);
		out_light+=lamp*pow(max(.0,highlight),32.)*alloy*.84*f;
	}
	float strip=abs(fract(p.x/1.242+.5)-.5);
	fill*=1.-.1*smoothstep(.391,.5,strip);
	if(family==17){
		float texel=length(fwidth(p));
		vec2 weave=vec2(p.x,p.y+p.z)*387.;
		float yarn=sin(weave.x+sin(weave.y))*.062*(1.-smoothstep(.001,.008,texel));
		float leather=texture(upholstery,vec2(p.x,p.y+p.z)*1.37).r;
		float piping=1.-smoothstep(.003,.009+texel,abs(edge-.036));
		float crease=1.-smoothstep(.01,.11,abs(p.y-.58));
		colour*=(.61+.76*leather+yarn-.237*piping)*(1.-.48*crease);
		out_light+=lamp*pow(max(dot(n,view),0.),.52)*.038*falloff;
	}
	if(family==19){
		float pool=exp(-abs(abs(p.z)-.79)*7.);
		out_light+=lamp*.065*pool;
	}
	return (out_light+lamp*colour*fill)*falloff*(.91+.132*fract(carriage*7.91));
}

void fragment(){
	float px=min(1.,length(fwidth(local)));
	float fine=1.-smoothstep(.022,.169,px);
	float high=step(2.,carriage);
	vec2 chart=local_chart(local,axis)*.53+fract(carriage);
	float variation=texture(patina,chart).r-.62;
	float metal=finish.g;
	float rough=finish.r;
	float gain=finish.b*12.;
	bool cabin=family==6;
	bool window=family==15;
	bool glass=cabin||window;
	bool transfer=family==3||family==13;
	vec3 base=paint;
	vec3 glow=paint*gain;
	vec3 spec=vec3(.0);
	float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float bead=1.-smoothstep(.0,.024+px*.35,edge);
	float wear=texture(grit,chart*vec2(2.04,.29)).r;
	float tracks=smoothstep(.048,.379,wear);
	bool inside=family>=16 && family<=19;
	if(!inside && (glass||metal>.2||family==14)){
		float weight=(glass?.023:.181)*fine;
		NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(brushing,chart).xy,weight);
		rough+=weight*variation;
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		vec3 city=night_reflection(ray,world,rough)*.43;
		// The facade atlas follows world position, not the train. Keep
		// the horizontal period a factor of the 192 m floating origin.
		// A spherical map has a pole in a swept-back windshield. Project
		// onto the two distant window banks instead, fading into overcast.
		vec2 uv=vec2((world.x+world.z)/48.+(ray.z+ray.x)*.646,
			.394-world.y/71.-ray.y*.662);
		vec2 grid=fract(uv)*vec2(4.,8.);
		vec3 address=vec3(fract(grid),floor(grid.x)+4.*floor(grid.y));
		float street=1.-smoothstep(.24,.91,ray.y);
		city+=textureLod(frontage,address,clamp(rough*9.+px*38.,.5,7.)).rgb*(.213+street*1.18);
		spec=city*(.127+.559*fresnel)*(glass?1.0:metal*.57);
		if(window){
			vec2 slope=clamp(eye.xy/max(.085,abs(eye.z)),vec2(-4.1),vec2(4.1));
			glow=distant_cabin(local.xy,slope,px,high);
			glow*=max(.025,1.-.888*fresnel-.627*bead)*(1.-.20*tracks);
			spec*=1.25;
			base=vec3(.007,.018,.021);
		}
		if(cabin){
			// Frit mask, heating bus and dirt below the wiper park line.
			float rim=min(.743-abs(UV.x)/2.47,min(local.y-.841,2.462-local.y));
			float seal=1.-smoothstep(.0,.056+px,rim);
			float bus=1.-smoothstep(.004,.008+px,abs(rim-.079));
			base=mix(vec3(.014,.034,.038),vec3(.006,.007,.009),seal);
			spec*=mix(.918,.164,seal);
			float console=1.-smoothstep(.906,1.271,local.y);
			float blind=smoothstep(2.157,2.329,local.y);
			vec2 deck=vec2(local.z,local.y)+eye.zy*.336/max(.7,abs(eye.x));
			float displays=1.-smoothstep(.05,.143,abs(deck.y-1.112));
			float pod=1.-smoothstep(.26,.293,abs(abs(deck.x)-.392));
			vec2 dial=vec2((abs(deck.x)-.392)*1.76+.5,(deck.y-1.112)*3.7+.5);
			vec2 monitor=(clamp(dial,vec2(.02),vec2(.98))+vec2(1.+step(.0,deck.x),2.))*.25;
			vec3 data=texture(instruments,monitor).rgb;
			glow+=(data*vec3(.54,.63,.71)+vec3(.006,.011,.014))*(1.-seal)*pod*displays;
			spec*=1.-.45*blind-.317*console;
			glow+=vec3(.076,.054,.028)*bus*fine;
			rough+=seal*.212+(1.-smoothstep(.96,1.18,local.y))*tracks*.147;
		}
	}
	if(inside){
		glow=interior_light(local,normalize(axis),paint*(.975+.16*variation),metal,high,gain,edge);
		base*=.174;
	}else if(transfer){
		float mask=texture(placards,UV).a;
		// Backed placards keep the entire moving mesh in the early-Z path.
		vec3 paper=UV.y>.8?vec3(.391,.418,.414):vec3(.006,.011,.016);
		base=mix(paper,base,mask);
		glow*=mask;
		if(family==3){
			vec2 dotgrid=abs(fract(UV*vec2(141.,210.))-.5);
			float mesh=1.-smoothstep(.252,.51,length(dotgrid));
			glow*=mix(.747,.207+mesh,1.-smoothstep(.001,.009,px));
		}
	}else if(!glass&&gain>.001){
		if(family!=14)glow*=local.y>2.39?.219:.472;
		glow=led_lens(glow,UV,UV2,px*.46,dot(NORMAL,VIEW),carriage);
		base*=.198;
	}else if(!glass){
		float lower=1.-smoothstep(-.4,.821,local.y);
		float run=exp(-abs(local.y-.683)*8.)+.43*lower;
		float dirt=(.091+.32*lower+.198*run)*tracks;
		base*=1.+variation*.51-dirt;
		base+=vec3(.073,.031,.016)*dirt*run;
		rough+=dirt*.38;
	}
	ALBEDO=base;
	ROUGHNESS=filtered_roughness(clamp(rough,.05,.97),NORMAL);
	METALLIC=metal;
	CLEARCOAT=glass?.48:.296*metal;
	CLEARCOAT_ROUGHNESS=.113;
	EMISSION=glow+spec+base*.036;
}
