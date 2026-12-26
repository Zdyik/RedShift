shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/task_lighting.gdshaderinc"
uniform vec2 origin;

uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 model;
varying vec3 edges;
varying vec3 local_normal;
varying vec3 axis_x;
varying vec3 axis_y;
varying vec3 axis_z;
varying vec3 normal;
varying flat float finish;
varying flat float squared;

float hash(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	model = VERTEX*size;
	edges = size*.5;
	local_normal = NORMAL;
	axis_x = normalize(MODELVIEW_MATRIX[0].xyz);
	axis_y = normalize(MODELVIEW_MATRIX[1].xyz);
	axis_z = normalize(MODELVIEW_MATRIX[2].xyz);
	finish = INSTANCE_CUSTOM.x;
	squared = INSTANCE_CUSTOM.y;
}

void fragment() {
	int id = int(finish+.5);
	vec3 n = abs(normal);
	vec3 survey = world + vec3(origin.x,0.,origin.y);
	vec2 p = n.y > max(n.x,n.z) ? survey.xz : vec2(n.x > n.z ? survey.z : survey.x,survey.y);
	float dist = -VERTEX.z;
	float detail = 1.-smoothstep(24.,90.,dist);
	vec3 c = COLOR.rgb;
	float rough = .74;
	float metal = 0.;
	vec3 light = vec3(0.);
	vec3 face = abs(local_normal);
	bool end = face.y>max(face.x,face.z);
	bool side = face.x>face.z;
	vec2 uv = end ? model.xz : (side ? model.zy : model.xy);
	vec3 u = end || !side ? axis_x : axis_z;
	vec3 v = end ? axis_z : axis_y;
	float close = 1.-smoothstep(4.,19.,dist);
	float edge_glint = 0.;
	// Roll the normals only along manufactured edges. Hand-polished corners
	// catch the shop lights without bevel meshes on every plank and buckle.
	if (squared>.5 && close>0. && id!=8 && id!=10) {
		vec3 recess = max(edges-abs(model),vec3(0.));
		float width = min(.0065,.25*min(edges.x,min(edges.y,edges.z)));
		vec3 bevel = sign(model)*(1.-face)*(1.-smoothstep(vec3(0.),vec3(max(.00001,width)),recess));
		vec3 rolled = axis_x*bevel.x+axis_y*bevel.y+axis_z*bevel.z;
		NORMAL = normalize(NORMAL + rolled*.83*close);
		edge_glint = length(bevel)*close;
	}
	if (id >= 9) {
		vec2 tex = uv*2.2 + edges.xy*.37;
		vec2 fibre = vec2(0.);
		float tooth = texture(grit,tex*1.41).g;
		float view_edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		if (id==9) {
			// Tanned hides on cases, seats and straps.
			c *= 1.+clamp((texture(leather_d,tex).r-.214)*4.1,-.53,.65)*close;
			rough = .445+.74*(texture(leather_r,tex).r-.64)-.105*edge_glint;
			fibre = (texture(leather_n,tex).rg-vec2(.442))*.96;
			c += vec3(.068,.043,.024)*edge_glint;
		} else if (id==12 || id==16) {
			vec2 weave = tex*(id==16 ? vec2(2.7,1.7) : vec2(.89));
			float thread = texture(linen_d,weave).g;
			c *= 1.+clamp((thread-.413)*2.74,-.5,.55)*close;
			rough = .77+.69*(texture(linen_r,weave).r-.72);
			fibre = (texture(linen_n,weave).rg-.5)*1.35;
			if (id==16) {
				float lay = sin(uv.y*807.+atan(local_normal.z,local_normal.x+.00001)*3.);
				c *= 1.+.205*lay*close;
				fibre.y += .29*lay;
			}
			light += c*.065*view_edge;
		} else if (id==10) {
			c *= clamp(.79+.99*tooth,.68,1.11);
			fibre = (texture(linen_n,tex*1.6).rg-.5)*.19;
			rough = .87-.22*tooth;
		} else if (id==13) {
			// Dense coloured bottle glass. Use a shallow reflective coat,
			// keeping crowded rows in the opaque pass.
			c *= .74+tooth*.36;
			metal = .18;
			rough = .105+.17*tooth;
			light += c*(.092+.22*view_edge);
			fibre = (texture(bump,tex*.45).rg-.5)*.047;
		} else if (id==15) {
			rough = .36+tooth*.32;
			c *= .78+.76*tooth;
			light = c*.14*view_edge;
			fibre = (texture(bump,tex).rg-.5)*.42;
		} else {
			float firing = texture(grit,tex*3.).g;
			float pits = 1.-smoothstep(.012,.062,firing);
			rough = .151+.17*tooth+.19*pits;
			c *= .92+.32*tooth-.29*pits;
			if (id==14) {
				float chip = edge_glint*smoothstep(.095,.31,firing);
				c = mix(c,vec3(.22,.15,.086),chip*.75);
				metal = .12+.55*chip;
			}
			fibre = (texture(bump,tex).rg-.5)*.069;
		}
		NORMAL = normalize(NORMAL+(u*fibre.x+v*fibre.y)*close);
	} else if (id == 8) {
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		float soot = texture(grit,model.xy*1.2).r;
		light = c * vec3(1.1,.91,.71)*(2.98-rim*2.17) * (.69+.79*soot);
		rough = .29;
	} else if (id == 7) {
		rough = .18;
		metal = .26;
		light = c*.19;
	} else if (id == 1 || id == 2) {
		float copper = float(id == 2);
		// Keep the oxide field in part space so it also sticks to moving rods.
		vec2 rim = (end ? edges.xz : (side ? edges.zy : edges.xy))-abs(uv);
		float lip = 1.-smoothstep(.001,.024,min(rim.x,rim.y));
		vec2 q = uv*.57 + edges.xy*.27;
		float wear = texture(rust,q).r;
		float rustiness = texture(oxide_r,q).r;
		float scuff = texture(grit,uv*vec2(1.8,9.)).r;
		float tarnish = smoothstep(.135,.44,wear+scuff*.36)*(1.-lip*.6);
		vec3 verdigris = mix(vec3(.103,.041,.017),vec3(.036,.112,.093),copper);
		c = mix(c*(.64+.47*wear+scuff*.48),verdigris,tarnish*.56);
		c += vec3(.084,.069,.044)*(lip*.52+edge_glint)*(.28+scuff)*detail;
		metal = mix(.54,.72,copper)-.31*tarnish;
		rough = clamp(.13-.055*copper+rustiness*.36+.28*tarnish-lip*.08,.17,.79);
		light = c * (.013+copper*.025);
		vec2 nm = texture(oxide_n,q).rg*2.-1.;
		NORMAL = normalize(NORMAL+(u*nm.x+v*nm.y)*detail*.46);
	} else {
		vec2 tex = p*.25;
		if (id == 5) {
			tex = (model.xz+model.y*vec2(.35,.26))*.76;
			c *= .46+texture(wood,tex).rgb*2.56;
			rough = .4+texture(grit,tex).r*.42-.12*edge_glint;
		}
		float speck = texture(grit,tex).r;
		c *= .81 + speck*1.15;
		if (id == 3 || id == 4 || id == 6) {
			vec2 tile = p * (id==3 ? vec2(3.4,9.5) : (id==4 ? vec2(1.1,2.4) : vec2(2.9,4.2)));
			float streak = texture(grit,p*vec2(.82,.039)).r;
			c *= .56+streak*.91+speck*.46;
			rough = .54+.39*streak;
			if (n.y>.69) {
				float pool = smoothstep(.18,.4,speck+.6*streak);
				rough = mix(rough,.23,pool);
				c *= 1.-.39*pool;
			}
			tile.x += floor(tile.y)*.5;
			vec2 f = min(fract(tile),1.-fract(tile));
			float joint = 1.-smoothstep(.009,.046,min(f.x,f.y*.55));
			c *= 1.+detail*(hash(floor(tile))-.5)*.39;
			c = mix(c, id==3 ? vec3(.23,.184,.15) : c*.44, detail*joint*.72);
		}
	}
	if (detail > 0. && id < 7 && id!=1 && id!=2) {
		vec2 grain = texture(bump,p*.5).rg*2.-1.;
		if(id==4) grain += (texture(stone_n,p*.28).rg*2.-1.)*.46;
		if(id==5) grain = texture(wood_n,(model.xz+model.y*vec2(.35,.26))*.76).rg*2.-1.;
		vec3 perturb = n.y>max(n.x,n.z) ? vec3(grain.x,0.,grain.y) : (n.x>n.z ? vec3(0.,grain.y,grain.x) : vec3(grain,0.));
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(perturb,0.)).xyz*detail*.36);
	}
	if (beam_count>0 && id!=8 && dist<13.) {
		vec3 wn = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec3 wv = mat3(INV_VIEW_MATRIX)*VIEW;
		light += local_return(world,wn,wv,c,metal,rough,1.).rgb;
	}
	ALBEDO = c;
	EMISSION = light;
	METALLIC = metal;
	ROUGHNESS = clamp(rough,.08,1.);
}
