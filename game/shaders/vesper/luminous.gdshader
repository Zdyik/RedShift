shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
uniform sampler2D diffuser : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D abrasion : filter_linear_mipmap, repeat_enable;
uniform sampler2D deposits : filter_linear_mipmap, repeat_enable;
varying vec2 m;
varying flat vec2 size;
varying flat float driver;
varying flat float depth;
varying flat vec3 along_axis;
varying flat vec3 cross_axis;
varying flat float wrap;
varying flat float street_optic;

void vertex() {
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 face=abs(NORMAL.y)>.5 ? VERTEX.xz : (abs(NORMAL.x)>.5 ? VERTEX.zy : VERTEX.xy);
	size=abs(NORMAL.y)>.5 ? span.xz : (abs(NORMAL.x)>.5 ? span.zy : span.xy);
	m=face*size;
	depth=dot(abs(NORMAL),span);
	vec3 u = abs(NORMAL.x)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz;
	vec3 v = abs(NORMAL.y)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[1].xyz;
	along_axis=normalize(size.y>size.x?v:u);
	cross_axis=normalize(size.y>size.x?u:v);
	wrap=span.x<.65 && abs(span.x-span.z)<.15 && span.y<min(span.x,span.z)*.57 && abs(NORMAL.y)<.5 ? 1.:0.;
	street_optic=abs(span.x-.38)<.003 && abs(span.z-1.64)<.003 && abs(span.y-.056)<.003 ? 1.:0.;
	driver=fract(dot(MODEL_MATRIX[3].xyz,vec3(.25,.34375,.0625)));
}
void fragment() {
	float near = 1.-smoothstep(12.,96.,length(VERTEX));
	vec2 face = size.y>size.x ? m.yx : m;
	float px = max(.0001,length(fwidth(m))*.71);
	float width = min(size.x,size.y);
	float visible = 1.-smoothstep(.2,1.,px/max(.002,width));
	float end = smoothstep(1.24,2.2,depth/max(size.x,size.y));
	float side = smoothstep(1.1,3.8,depth/max(.001,width));
	float front = (1.-.96*end)*(1.-.87*side);
	if(wrap>.5) front=.66;
	vec3 flux = COLOR.rgb * (1.12 + near*.88);
	vec3 light = led_lens(flux,m,.5*size,px,dot(NORMAL,VIEW),driver);
	float wear = 0.;
	float gasket = 0.;
	float reflection = 0.;
	float rib = 0.;
	if(near*visible>.001) {
		vec2 st = face*vec2(.72,1.9)+driver;
		float lod = max(0.,log2(1024.*px));
		vec3 frost = textureLod(diffuser,st,lod).rgb;
		float lines = textureLod(abrasion,face*1.9+driver,lod+1.).r;
		float dirt = textureLod(deposits,face*.76-driver,lod).r;
		wear = clamp(.57*lines+.42*dirt,.0,.47)*near*visible;
		light *= mix(vec3(1.),clamp(frost/vec3(.69,.62,.50),.5,1.23),near*visible);
		vec2 slope=vec2(dot(VIEW,along_axis),dot(VIEW,cross_axis));
		// Refract through the covered face to a recessed reflector. The
		// gasket remains on the outside, independent of viewing direction.
		slope*=inversesqrt(2.25-dot(slope,slope));
		float span=max(size.x,size.y);
		vec2 h=.5*vec2(span,width);
		float inset=min(width*.109,.011);
		vec2 margin=h-abs(face);
		float edge=min(margin.x,margin.y);
		gasket=(1.-smoothstep(.38*inset-px,inset+px,edge))*visible;
		vec2 well=face-slope*min(width*.29,.024);
		float inner=min(h.x-abs(well.x),h.y-abs(well.y));
		float reveal=smoothstep(.32*inset-px,1.9*inset+px,inner);
		float behind=1.-reveal;
		float clarity=1.-smoothstep(.002,.011,px);
		float flutes=cos(1466.*face.y+frost.r*1.8);
		rib=flutes*(1.-smoothstep(.0008,.0021,px));
		light*=1.-(.76*behind+.11*(1.-clarity))*visible;
		reflection=.09*behind*visible;
		if(street_optic>.5 && width>.3) {
			// Four sealed cassettes, each holding twelve elliptical optics.
			vec2 pitch=vec2(1.64/16.,.38/3.);
			vec2 cell=mod(well,pitch)-.5*pitch;
			cell.y=mod(well.y+.5*pitch.y,pitch.y)-.5*pitch.y;
			vec2 q=cell/(pitch*.48);
			float rho=length(q);
			float bowl=1.-smoothstep(.74,.98+px*17.,rho);
			float lens=exp(-9.6*rho*rho);
			float caustic=exp(-204.*pow(abs(length(q+.26*slope)-.68),2.));
			float seal=abs(mod(face.x+.205,.41)-.205);
			float clamp_bar=1.-smoothstep(.004-px,.008+px,seal);
			float age=.88+.08*sin(floor(well.x*9.756)*13.7+floor(well.y*7.89+.5)*6.72+driver);
			vec3 optical=flux*(.018+.14*bowl+2.23*lens+.49*caustic)*age;
			light=mix(light,optical*reveal,.93*visible)*(1.-.95*clamp_bar);
			reflection+=.093*caustic;
		} else if(wrap>.5) {
			float count=max(3.,round(span/.038));
			float local=fract((well.x/span+.5)*count)-.5;
			float core=exp(-12.*local*local-3.6*pow(abs(well.y/h.y),2.));
			float lip=abs(well.y/h.y);
			float rolled=exp(-192.*pow(abs(lip-.63),2.));
			float facet=cos(face.x*832.)*(1.-smoothstep(.0014,.0041,px));
			float driver_gain=.84+.093*cos(5.9*floor((well.x/span+.5)*count)+driver);
			light=mix(light,flux*(.17+1.25*core+.32*rolled+.041*facet)*driver_gain*reveal,.79*clarity);
			reflection+=.16*rolled*clarity;
			rib+=facet*.73;
		} else if(span>1.1) {
			float segment=span/max(2.,round(span/1.44));
			float stop=abs(mod(face.x+h.x+.5*segment,segment)-segment*.5);
			float clamp_bar=(1.-smoothstep(.008-px,.016+px,stop))*visible;
			gasket=max(gasket,.92*clamp_bar);
		}
	}
	ALBEDO = mix(vec3(.028,.033,.039),.053*COLOR.rgb+vec3(.017),front)*(1.-.66*gasket);
	ROUGHNESS = .178+.46*wear+.14*end+.16*gasket;
	METALLIC = max(.64*end,.38*gasket);
	NORMAL=normalize(NORMAL+cross_axis*(.043*rib));
	CLEARCOAT=.68*front*(1.-gasket);
	CLEARCOAT_ROUGHNESS=.12+.46*wear;
	EMISSION = (light+reflection*flux)*front*(1.-wear)*(1.-.96*gasket);
}
