shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "skyline_filter.gdshaderinc"
#include "condensation.gdshaderinc"

uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool fanlight = false;
varying vec2 chart;
varying float elevation;
varying flat vec2 pane;
varying flat float row;
varying flat vec3 across;
varying flat vec3 uphill;

void vertex(){
	// The platform carts share this stock but have the thin axis along Y.
	// Use the uphill edge on either pitch and stay in local metres when
	// the streaming origin changes.
	bool cart=length(MODEL_MATRIX[1].xyz)<.1;
	vec3 run=cart ? MODEL_MATRIX[2].xyz : MODEL_MATRIX[1].xyz;
	vec2 span=vec2(length(MODEL_MATRIX[0].xyz),length(run));
	chart=span*(vec2(VERTEX.x,sign(run.y)*(cart ? VERTEX.z : VERTEX.y))+.5);
	elevation=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
	pane=vec2(span.x/max(1.,round(span.x/(cart ? .49 : .7))),span.y);
	across=normalize(MODELVIEW_MATRIX[0].xyz);
	uphill=mat3(VIEW_MATRIX)*normalize(run)*sign(run.y);
	row=INSTANCE_CUSTOM.z;
	if(fanlight){
		// Keep the two faces registered from inside and outside. The
		// rolled iron frame has its own thickness and casts real shadows.
		chart=VERTEX.xy-vec2(0.,9.272);
		pane=vec2(.42,.636);
	}
}

void fragment(){
	vec2 phase=chart/pane;
	if(fanlight) phase=vec2(phase.x+phase.y,phase.x-phase.y);
	vec2 pixel=fwidth(chart);
	vec2 cell=fwidth(phase);
	float px=max(pixel.x,pixel.y);
	float resolve=1.-smoothstep(.11,.64,max(cell.x,cell.y));
	vec2 margin=vec2(.014,.019)/pane;
	vec2 opening=bay_coverage(phase-margin,1.-2.*margin,cell);
	float lead=1.-opening.x*opening.y;
	float batch=mix(.5,hash12(vec2(floor(phase.x),row*251.)),resolve);
	if(fanlight) batch=mix(.5,hash12(floor(phase)+row*72.),resolve);

	// The same rain path spans adjacent courses. Dirt collects against
	// the downhill putty, while runoff washes thin tracks through it.
	vec2 q=chart+vec2(.0,17.*row);
	float trail=texture(shop_floor,vec2(chart.x*.689,elevation*.056)).r;
	float crust=texture(deposits,q*vec2(.69,.51)).r;
	float silt=smoothstep(.066,.328,trail+.135*crust);
	vec2 edge=min(fract(phase),1.-fract(phase))*pane;
	float foot=1.-smoothstep(.012,.117+.18*crust,chart.y);
	float seal=1.-smoothstep(.018,.094,min(edge.x,edge.y));
	float dirt=clamp(.24*crust+.22*silt+resolve*(.42*foot+.32*seal)*(.48+silt),0.,1.);
	vec4 bead=vec4(0.);
	if(px<.013){
		bead=pinned_water(q,.034,px,.35+.39*crust,.73);
	}
	vec2 bow=(fract(phase)-.5)*vec2(.039,.026)*resolve;
	bow.x+=resolve*(.021*(trail-.22)+.008*(batch-.5));
	bow+=bead.xy*.23;
	NORMAL=normalize(NORMAL+(across*bow.x+uphill*bow.y)*(1.-lead));
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	vec3 sheet=(vec3(.054,.083,.088)+COLOR.rgb*.24)*(.79+.42*batch);
	if(fanlight){
		// Old quarry glass. Amber quarries in the heads only, with a
		// smoked band close to the horizontal louvres.
		float segment=floor((abs(chart.x)-2.046)/2.37);
		float head=chart.y-4.28+segment*1.23;
		float amber=smoothstep(-.14,.32,head);
		sheet=mix(vec3(.041,.082,.089),vec3(.267,.136,.062),amber)*(.67+.62*batch);
		sheet*=.41+.59*smoothstep(0.,1.18,chart.y);
	}
	sheet=mix(sheet,vec3(.049,.045,.037),dirt);
	ALBEDO=mix(sheet,vec3(.026,.034,.033),lead);
	ROUGHNESS=filtered_roughness(mix(.135+.33*dirt+.064*batch,.54,lead),NORMAL);
	METALLIC=.55*lead;
	SPECULAR=.42;
	ALPHA=mix(.406+.114*batch+.242*dirt+.172*grazing,.967,lead);
	if(fanlight) ALPHA=mix(.58+.12*batch+.194*dirt+.057*grazing,.99,lead);
}
