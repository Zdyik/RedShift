// The same signs in the wet street. The mesh is the sign turned over below the deck, drawn without a depth
// test and kept only on the deck itself. Water breaks it up; it is strongest at a glancing view.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_floor_test.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 cells = vec2(1.);
uniform float energy = 1.;
uniform float axis_y = 3760.;
uniform bool plain = false;              // no art: a band of light in this colour
uniform vec3 tint : source_color = vec3(1.);
varying mat4 inv_model;
varying vec3 at;
varying vec3 eye;
void vertex(){ inv_model=inverse(MODEL_MATRIX); at=VERTEX; eye=(inv_model*vec4(CAMERA_POSITION_WORLD,1.)).xyz; }
#include "res://shaders/relay_pools.gdshaderinc"
void fragment(){
	vec4 d=deck_at(SCREEN_UV,textureLod(depth_tex,SCREEN_UV,0.).r,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,inv_model,axis_y);
	if(d.w<.5) discard;
	vec2 q=vec2(atan(d.x,axis_y-d.y)*3810.,d.z);
	float water=street_water(q);
	vec2 wave=vec2(vnoise2(q*2.3+vec2(TIME*.6,0.)),vnoise2(q*1.7-vec2(0.,TIME*.5)))-.5;
	float drop=abs(at.y-d.y);                                     // how far the image hangs below the deck
	float graze=pow(1.-clamp(normalize(eye-d.xyz).y,0.,1.),4.);
	float keep=mix(.05,.52,graze)*mix(.16,1.,water)*exp(-drop*.020);
	vec3 c;
	float along=UV2.y;
	if(plain){
		float e=(along-.5)*2.+wave.x*.35;
		c=tint*exp(-e*e*7.);
	} else {
		vec2 g=UV*cells;
		vec2 id=min(floor(UV*cells-1e-4),cells-1.);
		vec2 f=g-id;
		if(!FRONT_FACING) f.x=1.-f.x;
		float v=f.y;
		f.x=clamp(f.x+wave.x*.22,.02,.98);
		// The street draws each colour out into a streak. A little of the drawing survives in the flat water.
		vec3 smear=vec3(0.);
		for(int i=0;i<6;i++) smear+=textureLod(art,(id+vec2(f.x,.10+.16*float(i)))/cells,4.6).rgb;
		float inner=clamp((v-.5)*2.3+.5+wave.y*.10,.01,.99);
		vec3 image=textureLod(art,(id+vec2(f.x,inner))/cells,2.8).rgb*step(abs(v-.5),.215);
		float env=pow(max(0.,1.-pow(abs(v*2.-1.),1.6)),1.3)*(.75+.5*wave.y);
		c=smear/6.*env*1.5+image*water*.45;
	}
	ALBEDO=c*keep*energy;
}
