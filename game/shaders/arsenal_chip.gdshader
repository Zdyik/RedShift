// Splinters of whatever was hit, tumbling under local gravity.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
uniform float now = 0.;
varying vec3 tint;
varying flat float spall;
void vertex() {
	vec4 info = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	spall = info.z;
	float t = (now - info.x) / info.y;
	float age = clamp(t, 0., 1.) * info.y;
	vec3 vel = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz, up = MODEL_MATRIX[2].xyz;
	float e = exp(-q.z * age);
	vec3 offset = vel * (1. - e) / max(q.z, .01) - up * q.y * age * age * .5;
	if (info.z > 1.5) {
		// Stout, flat chips tumble once, lose their spin and settle on a
		// broad face. Derive the final support height from their thickness.
		float k = info.w;
		float half_height = q.x*(.11+.19*k);
		float flight = 2.*max(dot(vel,up),.0)/max(q.y,.1);
		float travel = min(age,flight*1.34);
		float hit = max(.0, age-flight);
		float hop = hit>0. ? .26*dot(vel,up)*hit-.5*q.y*hit*hit : dot(vel,up)*age-.5*q.y*age*age;
		vec3 dir = normalize(vel-up*dot(vel,up));
		vec3 side = cross(dir,up);
		float turn = (1.-smoothstep(.0,flight*1.34,age))*(2.+k*4.);
		float cs=cos(turn), sn=sin(turn);
		mat3 frame = mat3(dir*cs+up*sn, up*cs-dir*sn, side);
		float visible = step(0.,t)*(1.-smoothstep(info.y-1.5,info.y,age));
		vec3 scale = vec3(q.x,half_height*2.,q.x*(.39+.45*fract(k*29.)));
		// Move shared corners together so the silhouette stays watertight.
		vec2 jitter = hash22(VERTEX.xz*19.+k*67.);
		vec3 vertex = VERTEX;
		float top = VERTEX.y+.5;
		vertex.xz = (vertex.xz + (jitter-.5)*.53)*(1.-top*(.13+.42*k));
		vertex.y = -.5+top*(.47+.96*jitter.x);
		vertex.x += .19*vertex.z + top*(jitter.y-.5)*.34;
		tint *= mix(.32,.82+.39*jitter.y,top);
		offset = (vel-up*dot(vel,up))*(1.-exp(-q.z*travel))/q.z;
		offset += up*(max(0.,hop)+half_height-.012);
		vec3 point = MODEL_MATRIX[3].xyz + offset + frame*(vertex*scale*visible);
		VERTEX = (VIEW_MATRIX * vec4(point,1.)).xyz;
		NORMAL = normalize(mat3(VIEW_MATRIX)*frame*NORMAL);
	} else {
		if (info.z > .5) {
			float speed = max(dot(vel,up), .0);
			float impact = 2. * speed / max(.1,q.y);
			float after = max(.0, age-impact);
			float vertical = after > .0 ? .29*speed*after - .5*q.y*after*after : speed*age - .5*q.y*age*age;
			offset -= up * dot(offset,up);
			offset *= 1. - .53*after/max(.001,age);
			offset += up * max(.0,vertical);
		}
		vec3 p = MODEL_MATRIX[3].xyz + offset;
		vec3 ax = normalize(vec3(sin(info.w * 40.), cos(info.w * 23.), sin(info.w * 71.) + .01));
		float a = age * (9. + 20. * info.w), c = cos(a), s = sin(a);
		float size = q.x * step(0., t) * (1. - smoothstep(.75, 1., t));
		vec3 v = VERTEX * size * vec3(1., .55 + .5 * info.w, .35 + .5 * fract(info.w * 7.));
		v.x += v.z * (.23 + info.w * .65);
		v.y += v.x * .26;
		v = v * c + cross(ax, v) * s + ax * dot(ax, v) * (1. - c);
		vec3 face = vec3(NORMAL.x - .26*NORMAL.y, NORMAL.y, NORMAL.z);
		face.z -= face.x * (.23 + info.w * .65);
		vec3 n = face * c + cross(ax, face) * s + ax * dot(ax, face) * (1. - c);
		VERTEX = (VIEW_MATRIX * vec4(p + v, 1.)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	}
}
void fragment() {
	if (spall > 1.5) {
		vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL = dot(face,VIEW)>0. ? face : -face;
	}
	ALBEDO = tint;
	ROUGHNESS = .89;
	SPECULAR = .18;
}
