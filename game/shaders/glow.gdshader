// Additive energy: engine plumes, laser bolts, muzzle flashes, holograms, shield shimmer, beacons.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"

uniform vec3 col : source_color = vec3(0.4, 0.7, 1.0);
uniform float energy = 3.0;
uniform int kind = 0; // 0 plume, 1 bolt, 2 globe, 3 cone, 4 hologram, 5 ion gas, 6/7 muzzle, 8 throat
uniform sampler2D flare : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float speed = 1.0;
uniform float fade = 1.0;
instance uniform float nozzle_radius = 1.;
varying vec3 local_pos;
void vertex(){ local_pos=VERTEX; }

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	if (kind == 0) {
		float along = uv.y;
		float n = fbm2(vec2(uv.x * 6.0, along * 4.0 - TIME * 8.0 * speed), 3);
		a = (1.0 - along) * (0.6 + 0.6 * n);
		float core = 1.-smoothstep(.0,.5,abs(uv.x-.5));
		a *= core;
	} else if (kind == 1) {
		float r = abs(uv.x-.5);
		a = (exp(-247.*r*r)+.17*exp(-23.*r*r))*smoothstep(.0,.12,uv.y)*(1.-smoothstep(.81,1.,uv.y));
	} else if (kind == 2) {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		float mu = clamp(dot(n,v),0.,1.);
		float r2 = 1.-mu*mu;
		a = mu*(.94*exp(-6.*r2)+.28*exp(-1.9*r2));
	} else if (kind==6 || kind==7) {
		vec2 p = uv*2.-1.;
		float turbulence = vnoise2(p*6.+floor(TIME*49.));
		float jet = texture(flare,uv).a;
		if(kind==7) {
			p.x += .12*(turbulence-.5);
			p.y -= .21;
		}
		float rr = dot(p,p);
		float rim = 1.-smoothstep(.59,.986,length(uv*2.-1.));
		a = rim*(.72*jet+.79*exp(-15.*rr)+.26*exp(-3.8*rr))*(.63+.57*turbulence);
	} else if (kind==8) {
		// Cylinder cap UV is packed. Use the nozzle's local XY chart instead.
		float r=length(local_pos.xz)/max(nozzle_radius,.001);
		float lip=1.-smoothstep(.74,1.,r);
		float hot=exp(-72.*(r-.61)*(r-.61));
		float flare_noise=vnoise2(local_pos.xz*9.+TIME*1.7);
		a=max(.0,dot(NORMAL,VIEW))*lip*(.24+.58*hot+.35*flare_noise);
	} else if (kind == 3) {
		float lines = .5+.5*cos((uv.y*20.-TIME*2.*speed)*6.28318);
		lines = mix(.5,lines,1.-smoothstep(.009,.032,fwidth(uv.y)));
		a = (.13+.29*lines)*(1.-uv.y)*abs(dot(NORMAL,VIEW));
	} else if (kind == 5) {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		float n2 = fbm2(vec2(UV.x * 8.0, UV.y * 3.0 - TIME * 6.0 * speed), 3);
		a = pow(1.0 - UV.y, 1.6) * pow(abs(dot(n, v)), 1.5) * (0.7 + 0.5 * n2);
	} else {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		float f = pow(1.0 - abs(dot(n, v)), 2.0);
		float sc = 0.7 + 0.3 * sin(UV.y * 200.0 + TIME * 4.0);
		a = (f * 0.8 + 0.15) * sc * (0.85 + 0.15 * sin(TIME * 23.0));
	}
	float temp = (kind==4 || kind==3) ? 0. : .3*smoothstep(.36,1.14,a);
	ALBEDO = mix(col,vec3(max(col.r,max(col.g,col.b))),temp)*energy*a*fade;
}
