// The mouth of a port. Light runs over the shell toward the opening on the inbound side and away from it on
// the outbound side, so the lanes are told apart by movement as well as colour.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/orbital_surface.gdshaderinc"
uniform sampler2D supports : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D yard_alloy : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool lanes = true;
uniform float drive = .6;
uniform vec3 inbound : source_color = vec3(.05,1.,.42);
uniform vec3 outbound : source_color = vec3(1.,.16,.07);
uniform vec3 idle : source_color = vec3(.62,.86,1.);
varying vec3 p;
void vertex(){ p=VERTEX; }
float line(float d, float w){
	float a=max(fwidth(d),1e-5);
	return (1.-smoothstep(w-a*.5,w+a*.5,abs(d)))*min(1.,w*2./a+.2);
}
void fragment(){
	float v=UV2.y;           // 0 at the opening, 1 at the outer edge
	float u=UV.x;
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float scale=u*40.;
	float ringno=floor(v*6.);
	float seam=max(line(fract(scale+ringno*.5+.5)-.5,.012),line(fract(v*6.+.5)-.5,.018));
	float tone=hash12(vec2(floor(scale+ringno*.5),ringno));
	vec3 pearl=mix(vec3(.33,.385,.47),vec3(.28,.46,.84),rim)*(.88+.18*tone);
	float throat=1.-smoothstep(.1,.13,v);
	float collar=smoothstep(.40,.405,v)*(1.-smoothstep(.52,.525,v));
	float dark=max(throat,collar);
	float trim=max(max(line(v-.40,.004),line(v-.525,.004)),line(v-.125,.005));
	// Service hatches, recessed fins and paint seams on each pressure segment.
	vec2 bay=vec2(scale*2.+ringno*.5,v*12.);
	vec2 panel=fract(bay)-.5;
	float hash=hash12(floor(bay));
	float detail=1.-smoothstep(.07,.41,length(fwidth(bay)));
	float border=max(abs(panel.x),abs(panel.y));
	float hatch=(1.-smoothstep(.32,.36,border))*step(.61,hash);
	float grate=(1.-smoothstep(.15,.2,abs(panel.x)))*(1.-smoothstep(.23,.27,abs(panel.y)))*step(.72,hash);
	float slat=.5+.5*cos(82.*panel.y);
	float panel_edge=line(border-.491,.008)*detail;
	float layer=1.-.38*seam-.26*panel_edge-.63*grate*mix(.5,.91,slat*detail);
	pearl*=mix(.77,1.04,hash*.39+.61*tone)*layer;
	pearl=mix(pearl,vec3(.065,.083,.113),.37*hatch);
	pearl=mix(pearl,vec3(.73,.352,.062),step(.957,hash)*step(0.,panel.x)*.63);
	ALBEDO=mix(mix(pearl,vec3(.018,.03,.05),dark),vec3(.5,.47,.42),trim)*(1.-.65*seam);
	METALLIC=mix(.16,.8,max(trim,dark*.6));
	ROUGHNESS=.365+.1*seam+.12*hatch+.1*(tone-.5);
	vec3 base_normal=NORMAL;
	NORMAL=bump_dd(VERTEX,NORMAL,-seam*.095-panel_edge*.04-hatch*.035,.86);
	CLEARCOAT=.3*(1.-dark);
	CLEARCOAT_ROUGHNESS=.34;
	// One service cartridge per pressure plate, staggered across course joints.
	// The loft provides arc length in X and actual running metres in Y.
	float lamp_cover=1.;
	if(orbital_finish){
		vec2 metres=vec2(u*(lanes?800.:350.),UV.y);
		vec2 chart=vec2(u*40.,v*12.);
		vec2 cell=floor(chart+vec2(ringno*.5,0.));
		vec2 half_cell=abs(chart+vec2(ringno*.5,0.)-cell-.5);
		float gaps=.5-max(half_cell.x,half_cell.y);
		float px=max(fwidth(chart.x),fwidth(chart.y));
		float resolved=1.-smoothstep(.26,.82,px);
		float id=hash12(cell+32.);
		float lip_wear=1.-smoothstep(.012,.054+px*.32,gaps);
		float seal=(1.-smoothstep(.001,.016+.46*px,gaps))*resolved;
		float service=max(step(.713,id),step(.948,tone));
		float mask=service*(1.-lip_wear)*resolved;
		float oxide=clamp(.29+.65*exp(-gaps*14.)+.61*dark+.42*exp(-abs(v-.128)*16.),0.,1.);
		vec4 surface=yard_coating(metres,chart,vec2(ringno*.5,0.),lip_wear,mask,dark*.92,oxide);
		// A partly exposed equipment tray and a vented cover have different
		// cross sections. Avoid repeating a complete equipment bay in a row.
		vec3 louvres=yard_sheet(yard_alloy,chart,cell-vec2(ringno*.5,0.),27.);
		float grille=step(.53,hash12(cell+5.1))*mask*(1.-dark);
		surface.rgb=mix(surface.rgb,louvres*.84,grille);
		surface.a+=grille*(louvres.r-.28)*.14;
		vec3 metal=surface.rgb*mix(.42,.94,.46*tone+.54*id)*vec3(.95,.98,1.);
		float lubricant=exp(-gaps*10.)*(.37+.63*vnoise2(metres*.47))*resolved;
		float residue=exp(-46.*min(abs(v-.4),abs(v-.525)))*(.36+.64*vnoise2(metres*vec2(.35,.05)));
		metal*=1.-.49*lubricant;
		metal*=mix(vec3(1.),vec3(.38,.29,.20),residue);
		// Small sections of insulating ochre tape, worn through at the lips.
		float tape=step(.932,id)*smoothstep(.24,.33,half_cell.x)*(1.-lip_wear)*(1.-mask);
		tape+=step(.85,tone)*smoothstep(.34,.42,half_cell.y)*(1.-lip_wear);
		metal=mix(metal,metal*vec3(1.7,.65,.13),clamp(tape,0.,1.)*(1.-dark)*resolved);
		vec3 edge_coat=mix(vec3(.16,.143,.117),vec3(.33,.33,.35),id);
		metal=mix(metal,edge_coat,trim*.8);
		vec3 absorber=mix(vec3(.009,.015,.026),surface.rgb*vec3(.55,.64,.81),.81);
		ALBEDO=mix(metal,absorber,dark)*(1.-.63*seal);
		float skirt=0.;
		if(lanes){
			vec4 bracket=textureLod(supports,vec2(u,v),0.);
			vec2 reach=(vec2(u,v)-bracket.xy)*abs(bracket.zw);
			vec2 gap=abs(reach)-vec2(bracket.z<0.?1.24:3.18,4.8);
			float radius=length(max(gap,vec2(0.)));
			skirt=step(1.,bracket.w)*exp(-radius*1.42);
			skirt=max(skirt,.83*exp(-min(abs(v-.409),abs(v-.515))*191.));
			ALBEDO*=1.-skirt*vec3(.52,.56,.61);
		}
		float wear=clamp(1.-yard_luma(surface.rgb)*1.62,0.,1.);
		ROUGHNESS=.33+.22*wear+.13*lubricant+.09*residue+.06*id;
		METALLIC=mix(.20,.73,max(max(trim,dark),mask*.87))*(1.-lubricant*.47);
		float raised=surface.a-.21*seal-.13*residue-.19*mask+trim*.14;
		NORMAL=bump_dd(VERTEX,base_normal,raised*resolved,1.);
		ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
		AO=clamp(1.-.54*seal-.25*lubricant-.18*residue-.51*skirt,.15,1.);
		CLEARCOAT=.13*(1.-wear);
		float bulb=hash11(floor(u*88.+.5)+48.);
		lamp_cover=mix(.52,1.,bulb)*(1.-.69*seal)*(1.-.58*mask);
	}
	float side=smoothstep(-6.,6.,p.x);
	vec3 tint=lanes?mix(outbound,inbound,side):idle;
	float way=lanes?mix(-1.,1.,step(0.,p.x)):1.;
	// Fingers of light in the dark collar, and waves travelling through them.
	float fu=fract(u*88.+.5)-.5;
	float finger=(line(fu,.045)+exp(-abs(fu)*9.)*.16)*collar*smoothstep(.40,.44,v)*smoothstep(.525,.49,v);
	float wave=pow(fract(v*2.4+way*TIME*.55),4.);
	float lip=line(v-.085,.006)+exp(-abs(v-.085)*46.)*.22;
	float edge=line(v-.60,.0025);
	float split=lanes?smoothstep(2.,9.,abs(p.x)):1.;
	EMISSION=tint*split*(lip*(.9+1.7*drive)+lamp_cover*finger*(.35+3.2*wave*(.35+drive))+edge*lamp_cover*(.4+drive))
		+vec3(.02,.03,.05)*(.3+rim);
}
