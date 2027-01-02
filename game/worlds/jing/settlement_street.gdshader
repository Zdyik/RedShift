shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://worlds/jing/silk_motion.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
#include "res://worlds/jing/urn_engraving.gdshaderinc"
uniform sampler2D crust_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tea_sheet : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float lamplight : hint_range(0.,1.) = 0.;
varying flat vec4 surface;
varying vec2 plane;
varying vec3 local;
varying flat vec2 half_span;
varying flat vec2 across_road;
varying flat float phase;

float random2(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void vertex() {
	surface = vec4(CUSTOM0.xy, CUSTOM0.z * 12., round(CUSTOM0.w * 32.));
	half_span = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * .5;
	across_road = MODEL_MATRIX[0].xz/max(.001,2.*half_span.x);
	plane = VERTEX.xz * 2. * half_span;
	phase = random2(mod(MODEL_MATRIX[3].xz,512.)) * TAU;
	local = VERTEX;
	if (surface.w == 5.) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				phase,clamp((6.025-VERTEX.y)/4.16,0.,1.),.368,TIME);
	}
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float roughness = surface.x;
	float metal = surface.y;
	if (surface.w == 20.) {
		vessel_surface(UV,UV2,phase*.15915,VERTEX,VIEW,NORMAL,col,roughness);
		SPECULAR=.36;
	} else if (surface.w==25. || surface.w==26. || surface.w==27.) {
		// The incense ding shares its casting with the photo renderer.
		// Keep the shell and its plinth out of the street's paving chart.
		float close=1.-smoothstep(16.,78.,-VERTEX.z);
		vec2 chart=vec2(local.x+.67*local.z,local.y-.43*local.z)+phase;
		float fleck=texture(grain,chart*1.76).g;
		float pool=texture(grain,chart*.53).r;
		if(surface.w==27.){
			col*=.57+1.86*fleck+.67*pool;
			col*=.72+.28*smoothstep(.03,.23,local.y);
		}else{
			float a=atan(local.x,local.z+.000001)/TAU;
			vec2 st=vec2(a*5.,local.y)+phase;
			if(UV2.y==4. || UV2.y==3.)st=chart;
			if(UV2.y==2. && local.y>1.53)st=local.xz+phase;
			float pock=texture(crust_map,st*2.29).g;
			float grain_r=texture(crust_map,st*3.61).r;
			float pixel=length(fwidth(local));
			vec2 cut=urn_engraving(local,UV2.y,UV,a,pixel,fleck,pock);
			float rub=(surface.w==26. ? .22 : .06)+.39*cut.y+.13*grain_r;
			float oxide=smoothstep(.29,.574,.8*pock+.69*fleck+.42*pool+.21*grain_r+.19*cut.x-.32*rub);
			float soot=(1.-smoothstep(.71,.856,length(local.xz)))*smoothstep(1.35,1.49,local.y);
			vec3 bronze=mix(vec3(.084,.052,.033),vec3(.283,.177,.094),rub);
			col=mix(bronze,vec3(.032,.087,.065),oxide)*(.25+.82*fleck+.61*pock+.53*grain_r);
			col*=(1.-.69*soot)*(1.-.54*cut.x);
			roughness=clamp(.48+.16*oxide+.17*pock+.11*cut.x-.15*rub,.3,.92);
			metal=mix(.75,.17,oxide)*(1.-.69*soot);
			float h=.0015*pock+.0009*grain_r-.0022*cut.x+.0011*cut.y;
			NORMAL=bump_dd(VERTEX,NORMAL,h,close);
		}
	} else if (surface.w >= 10.) {
		// Dressed flagstones, coloured borders, and the lozenge inlay of
		// the processional street. Tile size is independent of strip length.
		vec2 p = plane;
		p.y += half_span.y;
		float close = 1. - smoothstep(24., 110., -VERTEX.z);
		vec2 uv = p * vec2(.84, 1.36);
		uv.x += floor(uv.y) * .5;
		vec2 inset = min(fract(uv), 1. - fract(uv));
		float edge = min(inset.x, inset.y * .63);
		float fill = smoothstep(.003, .014, edge);
		float speck = texture(grain, p * .22).r;
		float patina = texture(grain, p * .047).r;
		float row = abs(p.x);
		float margin = half_span.x - row;
		float grout = .44 + fill * .56 + .09 * (1. - smoothstep(.013, .03, edge));
		float tone = .78 + .44 * random2(floor(uv));
		col *= mix(1., grout * tone, close) * (.58 + speck * 2.7 + patina * .79);
		if (surface.w == 10.) {
			float belt = min(abs(row - 4.45), abs(margin - .51));
			float brass = 1. - smoothstep(.017,.032, abs(belt - .29));
			vec2 diamond = abs(vec2(belt, fract(p.y * 1.5) - .5));
			float line = abs(diamond.x + diamond.y * .55 - .21);
			brass = max(brass, 1. - smoothstep(.011,.021,line));
			col *= .43 + .57 * smoothstep(.34,.39,belt);
			col = mix(col, vec3(.46,.304,.125) * (.66 + 2.6 * patina), brass * close);
		}
		if (surface.w == 12.) {
			float r = length(plane);
			float ring = abs(r - min(half_span.x,half_span.y) * .65);
			col *= .69 + .31 * smoothstep(.21, .25, ring);
		}
		col *= .76 + .24 * smoothstep(.03, .34, margin);
		vec2 bump = texture(relief, p * .28).xy * 2. - 1.;
		float pixel = .62*length(fwidth(plane));
		float drain = half_span.x;
		if (surface.w==10.) drain = 5.76;
		if (surface.w==13.) drain = .86;
		float sink = 1.-smoothstep(.107,.67,abs(row-drain));
		float basin = .62*vnoise2(p*.52)+.31*vnoise2(p*1.38)+.16*(1.-fill)+.165*sink;
		float puddle = paving_water(basin,pixel);
		vec2 fall = sign(drain-row)*sign(plane.x)*across_road;
		vec2 wave = runoff_slope(vec2(-abs(row-drain),p.y),fall,patina,sink,pixel,puddle);
		vec2 tilt = bump*(.37-.353*puddle)+wave;
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(tilt.x,0.,tilt.y));
		roughness = .47 + .41 * speck;
		float soaked = pore_wetness(smoothstep(.13,.49,patina+.43*speck))*smoothstep(.06,.32,patina+.43*speck);
		col *= 1.-.27*soaked-.167*puddle;
		roughness = mix(mix(roughness,.26,soaked),.09+.032*planet_weather.x,puddle);
	} else if (surface.w == 8.) {
		// Use the same physical board and hand-painted work as the photo
		// variant. UV2 runs upright and unmirrored on both faces.
		float edition = mod(floor((mod(floor(MODEL_MATRIX[3].x*4.+.5)*.25,512.)
				+mod(floor(MODEL_MATRIX[3].z*4.+.5)*.25,512.))/5.)+step(.0,MODEL_MATRIX[2].x),4.);
		vec2 uv = vec2((edition+UV2.x)*.25,UV2.y);
		vec2 inset = min(vec2(.026),fwidth(uv)*1.5+.001);
		vec2 origin = vec2(edition*.25,0.);
		vec3 paint = textureGrad(tea_sheet,clamp(uv,origin+inset,origin+vec2(.25,1.)-inset),
				dFdx(uv),dFdy(uv)).rgb;
		float leaf = (edition==0. || edition==3.) ? smoothstep(.13,.48,paint.r-paint.b) : 0.;
		float tooth = texture(grain,UV*vec2(1.1,.29)).r;
		float frame = smoothstep(.004,.05,min(.295-abs(UV.x),.785-abs(UV.y)));
		col = paint*(.67+.36*frame+.53*tooth);
		roughness = .61+.16*tooth-.24*leaf;
		metal = leaf*.48;
	} else {
		vec2 face = abs(UV2) - abs(UV);
		float rim = 1. - smoothstep(.001, .019, min(face.x, face.y));
		float fleck = texture(grain, UV * vec2(1.1,.29)).g;
		col *= .76 + 1.63 * fleck + rim * .18;
		col *= .71 + .29 * smoothstep(.0,.51,local.y);
		if (surface.w == 5.) col *= .76 + .31 * sin(6. * local.x + phase);
		if (surface.w == 6.) col *= .81 + .23 * sin(local.y * 67.);
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = metal;
	EMISSION = col * surface.z;
	if (surface.w == 6.) {
		// Preserve the ribs and red edges around an amber paper core.
		float pulse = .96 + .04*sin(TIME*3.4+phase);
		EMISSION += (col + vec3(.185,.12,.019))*lamplight*3.8*pulse;
	}
}
