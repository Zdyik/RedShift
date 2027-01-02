shader_type spatial;
#include "res://shaders/vesper/lamp_return.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"
#include "res://shaders/vesper/plinth.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D coat : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baked_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float lot = 0.;
instance uniform float outdoor_wear = 1.;
varying vec3 local;
varying vec3 axis;
varying flat vec3 extent;
varying flat vec3 body;
varying flat vec3 stamp;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
varying float elevation;

void vertex(){
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	span = max(span,vec3(.0001));
	extent = span*.5;
	body = COLOR.rgb;
	// Age and texture origin per component, independent of floating origin.
	stamp = fract(vec3(.618034,.39237,.81917)*(float(INSTANCE_ID)+lot*713.36));
	if(UV.x>1.5){
		vec3 corner = sign(VERTEX);
		float stock = min(span.x,min(span.y,span.z));
		float radius = min(.023,.148*stock)*(.81+.29*stamp.x);
		// Same displacement at all three copies of a corner. A slight taper
		// from one end of a fold to the other, without tearing the joint.
		radius *= 1.+.11*dot(corner,stamp-.5);
		VERTEX = corner*(.5-(1.-abs(NORMAL))*radius/span);
	}
	local = VERTEX*span;
	elevation = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	axis = NORMAL;
	ax = MODELVIEW_MATRIX[0].xyz/span.x;
	ay = MODELVIEW_MATRIX[1].xyz/span.y;
	az = MODELVIEW_MATRIX[2].xyz/span.z;
}

void fragment(){
	vec3 a = abs(axis);
	bool top = a.y>max(a.x,a.z);
	bool end = !top && a.x>a.z;
	vec2 face = top ? local.xz : (end ? local.zy : local.xy);
	vec2 half_span = top ? extent.xz : (end ? extent.zy : extent.xy);
	vec2 coord = face+stamp.yz*3.9;
	// Use metric pixel size even on the little triangular corner faces.
	float px = max(length(fwidth(local)),.0003);
	float reach = 1.-smoothstep(.021,.103,px);
	vec2 border = max(half_span-abs(face),vec2(0.));
	float cut = 1.-max(a.x,max(a.y,a.z));
	float lip = max(smoothstep(.008,.39,cut),1.-smoothstep(0.,.011,min(border.x,border.y)));
	float r = texture(grain,coord*.83).r;
	vec2 relief = texture(coat,coord*.83).xy*2.-1.;
	float splash = 1.-smoothstep(.053,.604,elevation+.068*r);
	float wood = smoothstep(1.99,2.63,body.r/(.012+body.g));
	vec3 base = body*(.67+.56*r)+.005;
	if(wood>.01) base *= mix(vec3(1.),.41+texture(timber,coord*vec2(.24,1.35)).rgb*2.2,.87*wood);
	float solid = smoothstep(.9,2.7,min(half_span.x,half_span.y));
	vec2 joint = abs(fract(face/1.8+.5)-.5)*1.8;
	float seam = (1.-smoothstep(.004,.012+px,min(joint.x,joint.y)))*solid*reach;
	float metal = .49-.4*wood;
	float rough = .26+.31*r;
	float readable = (1.-wood)*(1.-smoothstep(.08,.33,px))*smoothstep(.055,.47,max(half_span.x,half_span.y));
	if(readable>.0){
		vec2 rolled = face*vec2(.47,-.44)+stamp.yz;
		vec3 finish = texture(baked_paint,rolled).rgb;
		float faded = texture(baked_paint,rolled*vec2(-.39,.32)+stamp.x).g;
		vec3 coat_ratio = (finish/vec3(.119,.167,.201))*(.65+2.1*faded);
		base *= mix(vec3(1.),clamp(coat_ratio,.43,1.87),.82*readable);
		rough += readable*(.33*(finish.g-.167)+.58*(faded-.167));
	}
	vec2 slope = relief*.084*reach;
	float hand = (1.-smoothstep(.08,.48,abs(elevation-1.13)))*(.29+.71*max(axis.y,0.));
	if(reach>0.){
		worn_coat(coord,stamp.x,reach,lip,splash,hand,outdoor_wear*(1.-wood),base,slope,rough,metal);
	}
	ALBEDO = base*(1.-.69*seam);
	ROUGHNESS = clamp(rough,.16,.89);
	METALLIC = metal;
	EMISSION = base*.055;
	// Adjacent faces interpolate over the real strip, even on long thin
	// handrails. Transform the normals with rotation only, ignoring scale.
	vec3 normal = normalize(ax*axis.x+ay*axis.y+az*axis.z);
	NORMAL = normalize(normal+(end ? az : ax)*slope.x+(top ? az : ay)*slope.y);
	if(!top && half_span.x>8. && half_span.y>3.5 && outdoor_wear>.34){
		street_plinth(vec2(face.x+half_span.x,elevation-.12),stamp.x,px,end ? az : ax,ay,
				ALBEDO,ROUGHNESS,METALLIC,NORMAL);
	}
	// Exposed folded sheet, bollards and the upper face of outdoor
	// handrails only. Keep sheltered joinery and the underside dry.
	if(px<.016 && outdoor_wear>.49 && axis.y>-.18 && wood<.91){
		vec2 xz=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
		vec2 cell=abs(mod(xz+96.,192.)-96.);
		float open_sky=1.-smoothstep(10.68,12.21,min(cell.x,cell.y));
		float amount=smoothstep(.49,.91,outdoor_wear)*open_sky*(1.-wood)*(1.-.54*hand);
		rain_contact(coord,xz,end?az:ax,top?az:ay,VIEW,mat3(INV_VIEW_MATRIX),px*.57,TIME,amount,.36,max(.0,axis.y),ALBEDO,NORMAL,ROUGHNESS,EMISSION);
	}
	EMISSION+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,ALBEDO,ROUGHNESS,METALLIC);
}
