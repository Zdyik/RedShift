shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "skyline_filter.gdshaderinc"

uniform sampler2D scale_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
uniform sampler2D grisaille : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec2 panel_uv;
varying flat vec3 pane_right;
varying flat vec3 pane_up;
vec2 brume_pane(vec2 cell){
	return vec2(hash12(cell),hash12(cell*.179));
}

// The lead grid is already area-filtered. Give both sides of a lead
// strip their share of the same pixel when interpolating glass colour.
// As each axis is at most one cell wide, only four panes can contribute.
vec2 brume_lottery(vec2 phase, vec2 cells, float resolved){
	if(resolved<=.0)return vec2(.5);
	vec2 id=floor(phase);
	vec2 f=fract(phase);
	vec2 other=id+step(vec2(.5),f)*2.-1.;
	vec2 weight=max(vec2(.0),.5-min(f,1.-f)/max(cells,vec2(.0001)));
	vec2 top=brume_pane(id);
	if(weight.x>0.)top=mix(top,brume_pane(vec2(other.x,id.y)),weight.x);
	if(weight.y>0.){
		vec2 low=brume_pane(vec2(id.x,other.y));
		if(weight.x>0.)low=mix(low,brume_pane(other),weight.x);
		top=mix(top,low,weight.y);
	}
	return mix(vec2(.5),top,resolved);
}
void vertex(){
	panel_uv=vec2(.5+VERTEX.x,.5-VERTEX.y);
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	// The floating origin shifts in multiples of 512 metres.
	pos.xz = mod(MODEL_MATRIX[3].xz+256.,512.)-256.+pos.xz-MODEL_MATRIX[3].xz;
	vec3 n = MODEL_NORMAL_MATRIX * NORMAL;
	bool along_z=abs(n.x)>abs(n.z);
	p = vec2(along_z ? pos.z : pos.x,pos.y);
	pane_right=along_z ? VIEW_MATRIX[2].xyz : VIEW_MATRIX[0].xyz;
	pane_up=VIEW_MATRIX[1].xyz;
}

void fragment(){
	// Irregular amber lights behind pressed, leaded panes.
	vec2 lite = p*vec2(3.,2.);
	vec2 f = fract(lite);
	vec2 edges = min(f,1.-f);
	vec2 cells = fwidth(lite);
	float px = max(cells.x,cells.y);
	float resolved = 1.-smoothstep(.135,.825,px);
	vec2 coverage = bay_coverage(lite-.031,vec2(.938),cells);
	float lead = coverage.x*coverage.y;
	vec2 glass=brume_lottery(lite,cells,resolved);
	float light = .50+.71*vnoise2(p*vec2(1.,.76))+.38*(glass.x-.5);
	float warm = smoothstep(.0,.23,COLOR.r-COLOR.b);
	float dirt = texture(scale_map,p*vec2(.231,.067)).r;
	float scale = smoothstep(.18,.47,dirt+.12*mix(.5,vnoise2(p*vec2(6.3,.18)),resolved));
	float pane = glass.y;
	float blind = mix(.5,smoothstep(.44,.57,vnoise2(p*vec2(1.8,.21))),1.-smoothstep(.37,1.81,px));
	vec3 c = COLOR.rgb*light*(.92-.36*scale+.14*pane);
	c *= 1.-.34*blind;
	float mullion = mix(.36,1.,lead);
	ALBEDO = c*.59*mullion;
	float veil=smoothstep(.29,.69,vnoise2(p*vec2(.22,.12)+31.));
	float edge=1.-smoothstep(.02,.16+px,min(edges.x,edges.y));
	float soot=clamp(.26*scale+.29*edge*resolved+.25*blind,.0,.81);
	EMISSION = c*vec3(1.,.91,.73)*mullion*(.062+(.36+.61*veil)*warm)*(1.-soot);
	ALBEDO*=1.-.29*soot;
	ROUGHNESS = .125+min(.33,px*.42)+scale*.24;
	METALLIC = .34;
	vec3 original=NORMAL;
	vec2 roll=(edges-.21)*.14*resolved;
	if(COLOR.a<.99){
		// Inset each print within its own strip. As the lead web drops
		// below one pixel, its integrated transmission replaces its relief.
		vec2 uv=vec2((floor(COLOR.a*4.)+.017+.966*panel_uv.x)*.25,.012+.976*panel_uv.y);
		vec3 sheet=texture(grisaille,uv).rgb;
		float luma=dot(sheet,vec3(.29,.61,.10));
		float fired=1.-smoothstep(.004,.028,luma);
		vec2 inset=min(panel_uv,1.-panel_uv);
		float cut=smoothstep(.0,.14,min(inset.x,inset.y));
		float heat=1.-smoothstep(.08,.65,length((panel_uv-vec2(.54,.55))*vec2(.84,1.14)));
		vec3 back=mix(vec3(.62,.75,.74),vec3(1.6,1.17,.72),.47*warm+.43*heat);
		vec2 lap=vec2(dFdx(luma),dFdy(luma));
		float can_read=1.-smoothstep(.17,.59,px);
		ALBEDO=mix(vec3(.014,.026,.025)+.21*sheet,vec3(.018,.016,.014),fired);
		EMISSION=sheet*back*(.42+.53*heat)*(.54+.46*cut)*(1.-.34*soot);
		METALLIC=.15+.43*fired;
		ROUGHNESS=.234+.24*scale+.245*fired;
		roll+=clamp(lap,vec2(-.12),vec2(.12))*can_read;
	}
	vec3 slope=pane_right*roll.x+pane_up*roll.y;
	NORMAL = normalize(original+slope-original*dot(slope,original));
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,3.,NORMAL,ROUGHNESS);
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
}
