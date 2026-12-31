shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D residue : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scratches : filter_linear_mipmap_anisotropic, repeat_enable;
const vec2 GRID = vec2(6.,4.);
varying flat float front;
varying flat float page;
varying flat float driver;
varying flat vec2 span;
varying flat vec3 across;
varying flat vec3 up;

void vertex(){
	UV = vec2(VERTEX.x+.5,.5-VERTEX.y);
	front = NORMAL.z;
	page = floor(COLOR.a*32.);
	span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	across = normalize(MODELVIEW_MATRIX[0].xyz);
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	// Use the socket in the block, not the draw index or camera position.
	vec2 socket = mod(floor(MODEL_MATRIX[3].xz*4.+.5),vec2(768.));
	driver = hash12(socket+page*7.31);
}

// The 24 photographs have no baked atlas gutters. Keep a complete filter
// footprint inside this picture even at oblique angles and in coarse mips.
vec3 display_print(vec2 uv,vec2 dx,vec2 dy){
	vec2 limit = vec2(.042,.021);
	vec2 px = GRID/vec2(textureSize(atlas,0));
	vec2 margin = min(limit*1.75,px*1.5+1.42*(abs(dx)+abs(dy)));
	vec2 origin = vec2(mod(page,GRID.x),floor(page/GRID.x));
	vec2 sample_at = (origin+clamp(uv,margin,1.-margin))/GRID;
	return textureGrad(atlas,sample_at,clamp(dx,-limit,limit)/GRID,clamp(dy,-limit,limit)/GRID).rgb;
}

void fragment(){
	// The housing and its returns are painted metal. Only the forward
	// glass carries a luminous image. Never wrap a bright edge around it.
	ALBEDO = vec3(.026,.036,.048);
	ROUGHNESS = .48;
	METALLIC = .54;
	SPECULAR = .34;
	EMISSION = vec3(0.);
	AO = 1.;
	AO_LIGHT_AFFECT = .23;
	if(front>.5){
		vec2 dx = dFdx(UV), dy = dFdy(UV);
		vec2 px = max(vec2(.0005),(abs(dx)+abs(dy))*span);
		float footprint = max(px.x,px.y);
		float near = 1.-smoothstep(.038,.24,footprint);
		vec2 m = UV*span;
		vec2 border = min(m,span-m);
		float inset = min(border.x,border.y);
		float frame = 1.-smoothstep(.014,.074+footprint*.53,inset);
		float gasket = frame*min(1.,.064/footprint);
		float shade = 1.-smoothstep(.0,.34+footprint,inset);
		vec3 ink = display_print(UV,dx,dy);

		// Service bays are far larger than individual emitters. Filter the
		// joint, driver variation and diode pitch on independent scales.
		vec2 count = max(vec2(1.),round(span/vec2(1.18,.93)));
		vec2 cell = UV*count;
		vec2 st = fract(cell)-.5;
		vec2 gap = (.5-abs(st))*span/count;
		vec2 coverage = (1.-smoothstep(vec2(.0),vec2(.007)+.55*px,gap))*min(vec2(1.),.011/px);
		float joint = max(coverage.x,coverage.y);
		float supply = hash12(floor(cell)+driver*49.);
		float cabinets = 1.-smoothstep(.18,.52,footprint);
		float voltage = 1.+(.043*(supply-.5)-.042*step(.962,supply))*cabinets;
		float resolved = 1.-smoothstep(.004,.013,footprint);
		vec2 diode = cos(m*(6.283185/.024));
		vec2 led=fract(m/.024)-.5;
		float aperture=exp(-13.2*dot(led,led));
		float output_gain=voltage*mix(1.,.76+aperture+.05*diode.y,resolved);
		float fade = 1.-smoothstep(48.,218.,length(VERTEX));
		float angle = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);

		// Rain follows the seams. Dust is retained under the sill and
		// around clips, with cleaner streaks down the middle of the glass.
		vec2 sample_uv = m*vec2(.71,.078)+vec2(driver,.43*page);
		float streak = texture(residue,sample_uv).r;
		float deposit = texture(residue,m*.47+driver).r;
		float score = texture(scratches,m*.69+driver).r;
		float basin = 1.-smoothstep(.0,.77,span.y-m.y);
		float run = smoothstep(.07,.52,1.-streak)*smoothstep(.0,1.6,m.y);
		float grit = smoothstep(.18,.67,1.-deposit+.09*run);
		float dirt = near*clamp(grit*(.066+.27*basin+.16*shade)+run*.052+score*.17,.0,.49);
		float contact = clamp(.62*gasket+.22*shade+.44*joint,0.,.82);
		// The diffuser sits behind the rain cover. The water film spreads
		// a fraction of bright strokes into neighbouring pixels. Sample
		// the same guarded tile to keep adjacent campaigns out of the text.
		if(near>.01){
			float scatter=near*clamp(.23*run+.39*dirt+.09*angle,0.,.34);
			float radius=.09/max(.006,footprint)+1.;
			vec3 wash=display_print(UV,dx*radius,dy*radius);
			ink=mix(ink,wash,scatter);
		}
		vec2 ripple = st*.026*cabinets+vec2(streak-.62,deposit-.62)*.075*near;
		NORMAL = normalize(NORMAL+across*ripple.x-up*ripple.y);
		AO = 1.-contact;
		ALBEDO = mix(vec3(.009,.017,.024)+ink*.052,vec3(.095,.071,.047),dirt)*(1.-contact);
		ROUGHNESS = clamp(.271+.16*joint+.29*gasket+.57*dirt-.052*run*near,.18,.78);
		METALLIC = .025;
		SPECULAR = .33*(1.-.76*contact);
		float brightness=dot(ink,vec3(.213,.715,.072));
		float light=(.98+1.59*fade)*output_gain*(1.-.42*angle);
		vec3 image=max(vec3(.0),mix(vec3(brightness),ink,1.18));
		vec3 diffuser=COLOR.rgb*(.015+.16*smoothstep(.016,.25,brightness))*(1.-shade);
		EMISSION=(image*light+diffuser)*(1.-dirt)*(1.-contact)/(1.+.62*max(.0,brightness-.56));
	}
}
