shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/surface_rain.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://worlds/jing/workshop.gdshaderinc"
#include "res://worlds/jing/quarry.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"

varying flat int finish;
uniform bool photo = false;
uniform float lamplight = 0.;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D blocks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D block_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lantern_sheet : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying flat float wedge_half;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;

#include "res://shaders/horizon_surface.gdshaderinc"
void vertex() {
	finish = int(COLOR.a*255. + .5);
	paint = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
	axis = NORMAL;
	wedge_half = abs(UV.x);
}

float band(float d, float span, float pixel) {
	return 1. - smoothstep(span,span + pixel,d);
}

void fragment() {
	vec3 deck_normal = NORMAL;
	vec3 c = paint;
	float relief = 0.;
	float rough = .76;
	float metal = 0.;
	vec3 glow = vec3(0.);
	vec2 p = abs(axis.y)>.73 ? local.xz : (abs(axis.x)>.61 ? local.zy : local.xy);
	float pixel = clamp(length(fwidth(p)),.001,.11);
	float fine = 1.-smoothstep(.018,.082,pixel);
	float grain = vnoise2(p*32.);
	float cloud = fbm2(p*1.73,3);
	float joint_depth = 0.;
	if (finish <= 4) {
		c *= .69 + .34*cloud + .25*grain;
		relief = .006*grain + .013*cloud;
		float wash = smoothstep(-.69,1.48,-local.y-1.97 + cloud*.85);
		c *= mix(vec3(1.),vec3(.38,.49,.43),wash);
		if (finish <= 1) {
			vec2 size = finish==0 ? vec2(1.2,.67) : vec2(1.5,.52);
			vec2 cell = p/size;
			cell.x += mod(floor(cell.y),2.)*.5;
			vec2 edge = (.5-abs(fract(cell)-.5))*size;
			float seam = band(min(edge.x,edge.y),.004+.006*grain,pixel*.57)*fine;
			float shade = hash12(floor(cell));
			c *= .82 + .32*shade - .45*seam;
			relief -= seam*.014;
			if (photo) {
				// Warm foot-worn paving above. The lime deposits, ferric
				// staining and moss belong to the courses above the river.
				float bed = (finish==0 ? 0. : 3.)+floor(shade*3.);
				vec2 cut = fract(cell)*size*.93+vec2(shade,hash12(floor(cell)+5.6))*2.9;
				quarry_cut(bed,cut,pixel*.93,.82*fine,c,rough,relief);
			}
			if (finish == 0) {
				joint_depth = seam;
				// Twin stone borders with a repeating incised thunder pattern.
				float x = abs(local.x);
				float lane = abs(x-4.64);
				vec2 m = abs(vec2(lane,mod(local.z+.23,.46)-.23));
				float trim = max(band(abs(lane-.26),.023,pixel),band(abs(lane-.35),.015,pixel));
				float curl = band(abs(max(m.x,m.y)-.16),.018,pixel);
				float motif = max(trim,max(curl,band(m.x+m.y,.077,pixel)))*fine;
				c = mix(c,vec3(.144,.156,.141),motif*.76);
				relief -= motif*.018;
				c *= 1.-.32*smoothstep(5.45,6.06,x);
			}
		} else if (finish==3) {
			c *= .89 + .14*smoothstep(.32,.53,cloud);
		}
	} else if (finish==5) {
		c *= .93+.15*grain;
		rough = .39;
	} else if (finish==6 || finish==7) {
		c *= .72+.46*cloud;
		metal = .72;
		rough = .32;
	} else if (finish==8) {
		float rib = 1.-.37*pow(.5+.5*cos(local.y*114.),5.)*fine;
		glow = (c+vec3(.15,.059,.005))*2.18*rib;
		rough = .54;
	} else {
		c *= .78+.29*grain;
	}
	float cavity = 0.;
	vec3 chisel = vec3(0.);
	if (photo) {
		if (finish <= 4) {
			vec2 chart = p*.223;
			vec3 aggregate = texture(stone,chart).rgb;
			float patina = smoothstep(.27,.82,cloud*.57+vnoise2(p*.155)*.43);
			float streak = fbm2(vec2(local.z*3.7,local.y*.42)+cloud*.38,3);
			float height = local.y+4.+.45*(cloud-.5)+.17*(grain-.5);
			float damp = 1.-smoothstep(.07,.94,height-.72*(streak-.34));
			float bloom = 1.-smoothstep(.04,.36,abs(height-.57-.42*(streak-.5)));
			c *= (.28+2.33*aggregate)*(.51+.62*patina);
			c *= 1.-.35*damp-.18*smoothstep(.55,.84,streak);
			c = mix(c,vec3(.032,.048,.019),damp*(.31+.43*streak));
			c += vec3(.026,.022,.019)*bloom;
			rough = mix(rough,.34,damp);
			vec2 pores = texture(stone_normal,chart).rg*2.-1.;
			float near = 1.-smoothstep(26.,106.,-VERTEX.z);
			if (finish>=2) {
				// Voussoirs, pale turned marble and coping each have a
				// different quarry. The chart continues across the stone.
				float bed = finish==2 ? 8. : (finish==3 ? 6. : 7.);
				vec2 cut = vec2(p.x+.138*p.y,p.y-.179*p.x)*.91;
				quarry_cut(bed,cut,pixel*.95,.87*near,c,rough,relief);
			}
			float pier = min(abs(abs(local.z)-13.5),abs(abs(local.z)-35.5));
			float dx = abs(local.x)-6.5;
			float ledge = -2.79-.17*max(0.,dx)/2.34;
			float root = band(abs(local.y-ledge),.012,.21)*band(pier,1.25,.32);
			float scour = band(abs(height),.038,.21)*(.46+.54*streak);
			if (finish==1 && near>0.) {
				// The old courses are discontinuous where the cutwater
				// enters the spandrel. Follow the actual masonry footprint.
				float heel = max(pier-.58,max(-2.68-local.y,local.y+.55));
				float lip = max(pier-.76,abs(local.y+.63)-.14);
				float socket = band(min(heel,lip),.008,.158)*band(abs(dx),.008,.045);
				float seam = max(socket,root);
				cavity = max(cavity,seam*.49*near);
				float lime = band(abs(height-.39-.3*(streak-.49)),.007,.1)*grain;
				vec2 uv_b = vec2(p.x,-p.y)*vec2(.215,.23);
				vec3 b = texture(blocks,uv_b).rgb;
				vec2 cut = texture(block_n,uv_b).xy*2.-1.;
				float bank = near*max(root,smoothstep(.0,1.3,-local.y-1.3));
				float coarse = dot(b,vec3(.24,.69,.07));
				c *= 1.+bank*clamp((coarse-.17)*1.8,-.34,.42);
				c = mix(c,vec3(.052,.077,.028)*(.29+coarse*2.6),
					near*clamp(root*.5+scour*.38,0.,.67)*smoothstep(.21,.63,cloud));
				c += vec3(.11,.088,.063)*lime*near;
				pores += vec2(cut.x,-cut.y)*bank*.59;
				float leach = smoothstep(.49,.74,streak+.15*grain)*smoothstep(.31,.78,patina);
				c *= mix(vec3(1.),vec3(.53,.57,.46),near*leach*(.42+.52*root));
				rough = mix(rough,.47,near*leach);
				relief += .0041*coarse*bank-.006*seam*near;
			}
			if (wedge_half>.001) {
				float joint = min(wedge_half-abs(UV.x),min(UV.y,.55-UV.y));
				float recess = max(.002,joint+.019*(grain-.59)+.009*(cloud-.56));
				float grout = band(recess,.006,.006+pixel*.59)*fine;
				float edge = band(recess,.014,.038+pixel)*near;
				float run = edge*(.29+.69*streak);
				// The facing stones have an actual chamfer and return now.
				// Keep intermittent mortar stains, not a second carved outline.
				relief -= .0018*grout+.0011*edge*edge;
				c = mix(c,vec3(.087,.074,.056)*(.65+cloud),grout*.28);
				c *= 1.-.19*run+.046*edge*(1.-grout);
				cavity = max(cavity,.21*edge);
				rough = mix(rough,.86,run);
			}
			if (finish==4 || finish==3) {
				float foot = band(abs(local.y+2.58),.01,.19);
				float cap = band(abs(local.y+.77),.002,.16);
				float fillet = band(abs(pier-.42),.011,.074);
				float shaft = band(pier,.53,.052)*band(abs(local.y+1.645),.93,.068);
				cavity = max(cavity,max(max(cap,foot),fillet)*shaft*near*.39);
				c *= 1.-.19*fillet*shaft*near;
			}
			rough = mix(rough,.19,scour*.77);
			// Follow the stone chart in view space. The former XY addition
			// locked pore highlights to the camera.
			vec3 qx = cross(dFdy(VERTEX),NORMAL), qy = cross(NORMAL,dFdx(VERTEX));
			vec3 u = qx*dFdx(chart.x)+qy*dFdy(chart.x);
			vec3 v = qx*dFdx(chart.y)+qy*dFdy(chart.y);
			chisel = (u*pores.x-v*pores.y)*inversesqrt(max(max(dot(u,u),dot(v,v)),1.e-18));
		} else if (finish==5) {
			vec2 fibre = abs(local.x)>6.02 && abs(local.x)<6.38 ? p.yx : p;
			fir_cut(fibre,.91,c,rough,relief);
		} else if (finish==6 || finish==7) {
			float polish = .16+.37*smoothstep(.39,.98,axis.y);
			bronze_skin(p*1.37,polish,.97,c,rough,metal,relief);
		} else if (finish==8) {
			// Each painted paper wraps once. The two banks use different
			// arrangements and the collars shade both ends of the lantern.
			float design = mod(floor(local.z/24.)+step(0.,local.x),3.);
			vec2 uv = vec2(.004+UV.x*.992,(design+.009+(1.-UV.y)*.982)/3.);
			vec3 paper = texture(lantern_sheet,uv).rgb;
			float cuff = smoothstep(.0,.11,min(UV.y,1.-UV.y));
			float wick = fract(.256*design+.083+.38*sin(round(local.z/12.)*3.21));
			vec4 frame = jing_paper(UV,wick,17.,12.);
			float hoop = frame.x;
			float ribs = frame.y;
			float skin = (1.-.24*hoop*fine-.17*ribs*fine-.16*frame.z+.35*frame.w)*(.46+.54*cuff);
			c = paper*skin;
			glow = jing_shade(UV,paper,dot(NORMAL,VIEW),1.,wick,frame);
			SPECULAR = .145;
			rough = .72+.13*hoop;
			relief = .00121*hoop+.00162*ribs+.00061*frame.w+.00049*frame.z;
			cavity = .43*(1.-cuff);
		}
		glow *= lamplight;
	}
	if (abs(local.y+4.)<.71 && length(VERTEX)<54.) {
		vec2 tilt = vec2(0.), air;
		float surge = pier_shape(local.xz,tilt,air);
		vec3 world = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float gap = world.y-level_at(world.xz,surge);
		float pores = .28*grain+.69*cloud+.27*cavity;
		vec3 water = dampness(gap,pores,1.49);
		// Retain the old high-water growth above the narrower glossy band.
		c *= 1.-.31*water.x-.23*water.y-.12*water.z;
		rough = mix(rough,.17+.12*grain,water.y+.41*(water.x-water.y));
		chisel *= 1.-.54*water.y;
	}
	NORMAL = normalize(bump_dd(VERTEX,NORMAL,relief,fine)+chisel*.55);
	if(photo && finish_detail && finish<=7) {
		float hand=1.-smoothstep(14.,37.,length(VERTEX));
		if(hand>0.){
			float road=.10+2.35*max(0.,1.-local.z*local.z/4096.);
			float rail=1.-smoothstep(.026,.146,abs(local.y-road-1.17));
			float rub=smoothstep(.34,.89,axis.y)*rail*(.56+.44*cloud);
			if(finish==0)rub=.62*(1.-smoothstep(.53,1.66,abs(abs(local.x)-1.86)));
			float wet=1.-smoothstep(-3.87,-2.96,local.y+.24*cloud);
			bool dressed=finish==2||finish==3;
			float layer=finish>5 ? 3. : (finish==5 ? 2. : (dressed ? .0 : 1.));
			vec2 uv_cut=mat2(vec2(.86,.51),vec2(-.51,.86))*p;
			vec2 st=(finish==5 ? p.yx*vec2(.91,3.3) : uv_cut*(dressed?2.63:1.39));
			tooling(VERTEX,st,layer,hand,rub,wet,NORMAL,rough);
			rough=filtered_roughness(rough,NORMAL);
		}
	}
	if (finish<=4 && axis.y>.04 && local.y>-3.91) {
		float exposure = smoothstep(.04,.83,axis.y);
		float soaked = planet_weather.y*exposure;
		// The bridge drains down both sides of its arch. Narrow joints
		// and worn footways retain water after the crown clears.
		float worn = 1.-smoothstep(.29,1.61,abs(abs(local.x)-1.86));
		float score = .88*cloud+.09*(grain-.5)+.18*joint_depth+.079*worn-.078*abs(local.z)/64.;
		float pool = finish==0 ? paving_water(score,pixel)*exposure : 0.;
		c *= 1.-.3*soaked-.125*pool;
		rough *= 1.-.41*soaked;
		rough = mix(rough,.092+rain_blur(pixel),pool);
		float dust = smoothstep(.15,.82,planet_wind.z)*exposure*smoothstep(.22,.72,cloud)*(1.-pool);
		c = mix(c,vec3(.53,.59,.63)*(.59+.48*grain),dust);
		rough = mix(rough,.84,dust);
		vec2 pos = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz+mod(river_grid.xy,vec2(192.));
		vec2 fall = normalize(MODEL_MATRIX[2].xz)*sign(local.z);
		vec2 wave = rain_slope(pos,pixel,pool,runoff_velocity(fall,worn,pool));
		wave += runoff_slope(vec2(abs(local.z),local.x),fall,cloud,worn,pixel,pool);
		NORMAL = normalize(mix(NORMAL,deck_normal,pool*.937)+mat3(VIEW_MATRIX)*vec3(wave.x,0.,wave.y));
	}
	AO = 1.-cavity;
	AO_LIGHT_AFFECT = .34;
	ALBEDO = c;
	METALLIC = metal;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,finish>5?3.:(finish==5?2.:(finish==2||finish==3?0.:1.)),NORMAL,rough);
	ROUGHNESS = rough;
	EMISSION = glow;
}
