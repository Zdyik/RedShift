// The mouth of a port. Light runs over the shell toward the opening on the inbound side and away from it on
// the outbound side, so the lanes are told apart by movement as well as colour.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/common.gdshaderinc"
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
	NORMAL=bump_dd(VERTEX,NORMAL,-seam*.095-panel_edge*.04-hatch*.035,.86);
	CLEARCOAT=.3*(1.-dark);
	CLEARCOAT_ROUGHNESS=.34;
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
	EMISSION=tint*split*(lip*(.9+1.7*drive)+finger*(.35+3.2*wave*(.35+drive))+edge*(.4+drive))
		+vec3(.02,.03,.05)*(.3+rim);
}
