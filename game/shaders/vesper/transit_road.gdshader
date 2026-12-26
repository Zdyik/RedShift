shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
uniform sampler2D base_scan : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D coat_scan : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grit_scan : filter_linear_mipmap, repeat_enable;
uniform int model;
uniform bool distant;
uniform vec3 factory;
varying vec3 p;
varying vec3 axis;
varying vec3 paint;
varying vec3 stock;
varying flat int kind;

void vertex() {
	p = VERTEX;
	axis = NORMAL;
	kind = int(CUSTOM0.w*32.+.5);
	// Rotor vertices alone carry (96,97). Paint and weathering are
	// evaluated before the rotation, so the finish follows the blades.
	if (UV2.y > 96.9 && UV2.y < 97.1 && abs(UV2.x - 96.) < .1) {
		float a = sign(p.x*p.z) * TIME * 26. * INSTANCE_CUSTOM.a;
		mat2 rot = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 pivot = vec2(sign(p.x)*1.025,p.z < 0. ? -1.362 : 1.382);
		VERTEX.xz = pivot + rot*(p.xz-pivot);
		NORMAL.xz = rot*NORMAL.xz;
	}
	bool colour = kind == 8 || (distant && distance(COLOR.rgb,factory)<.015);
	paint = pow(colour ? INSTANCE_CUSTOM.rgb : COLOR.rgb,vec3(2.2));
	stock = CUSTOM0.xyz;
	if (kind == 1 && INSTANCE_CUSTOM.a < .5 && p.z < -1.6) stock.z *= .43;
}

void fragment() {
	vec3 panel = paint;
	float r = stock.x;
	float metal = stock.y;
	float lacquer = kind == 8 ? 1. : 0.;
	float grit = 0.;
	float seam = 0.;
	if (!distant && kind >= 8) {
		vec2 uv = local_chart(p,axis)*.72;
		float width = max(.0001,length(fwidth(p)));
		float focus = 1. - smoothstep(.012,.076,width);
		float metal_grain = clamp((texture(base_scan,uv).g-.067)*5.,-.41,.47);
		float finish = texture(grit_scan,uv).r - .661;
		vec2 etched = texture(coat_scan,uv).xy;
		grit = clamp(.183+1.02*finish-.39*metal_grain,0.,.69) *
				(1.-smoothstep(-.55,.04,p.y))*focus;
		vec3 q = vec3(abs(p.x),p.y,p.z);
		float side = smoothstep(.811,.93,q.x)*(1.-smoothstep(.837,.962,abs(q.z)));
		if (kind==8) {
			float jamb = min(abs(abs(q.z+.021)-(.848+.153*q.y)),abs(q.z-.079-.231*q.y));
			float door = min(jamb,abs(q.y+.301));
			float cowl = (1.-smoothstep(-1.48,-1.07,q.z))*smoothstep(.3,.71,axis.y);
			float fold = abs(q.x-.528-(q.z+2.05)*.328);
			seam = max((1.-smoothstep(.002,.005+width*.43,door))*side,
					(1.-smoothstep(.002,.005+width*.43,fold))*cowl);
			seam *= focus * min(1.,.011/width);
			if(model==1) {
				float line = q.y+.118-.043*q.z;
				float ribbon = side*(1.-smoothstep(.062,.071,abs(line)));
				float tile = step(.5,fract((q.z-.26*q.y)*6.8+step(.0,line)*.5));
				panel = mix(panel,vec3(.008,.013,.017),ribbon*tile);
			} else if(model==6) {
				float stripe = abs(q.x-.139);
				float mask = (1.-smoothstep(.064,.07,stripe))*smoothstep(.14,.41,axis.y);
				panel = mix(panel,vec3(.71,.626,.521),mask*smoothstep(-.12,.0,q.y));
			}
		}
		float pressure = (mix(.31,.044,lacquer)+grit*.48)*focus;
		panel *= (1.+pressure*metal_grain);
		panel = mix(panel,vec3(.082,.064,.041),.29*grit);
		panel = mix(panel,vec3(.002,.003,.005),.96*seam);
		r += finish*pressure + .27*grit + .39*seam;
		metal *= 1.-.86*seam-.28*grit;
		NORMAL = bump_dd(VERTEX,NORMAL,-.0037*seam,1.);
		NORMAL = relief_normal(VERTEX,NORMAL,uv,etched,pressure);
	}
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.4);
	vec3 reflected = vec3(0.);
	if (!distant && (kind==8 || metal>.31)) {
		vec3 world = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		reflected = night_reflection(ray,world,r)*(.042+.116*metal+.63*rim+.049*lacquer)
				*(1.-.88*seam)*(1.-.72*grit);
	}
	ALBEDO = panel;
	METALLIC = metal;
	ROUGHNESS = filtered_roughness(clamp(r,.106,.92),NORMAL);
	CLEARCOAT = (.28*metal+.67*lacquer)*(1.-grit)*(1.-seam);
	CLEARCOAT_ROUGHNESS = .115+.23*grit;
	EMISSION = reflected + panel*(.082+stock.z*11.);
	AO = 1.-.71*seam;
}
