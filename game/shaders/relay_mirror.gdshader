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
uniform bool bulb = false;               // paired paper lantern colours
uniform vec3 tint : source_color = vec3(1.);
varying mat4 inv_model;
varying vec3 at;
varying vec3 eye;
void vertex(){ inv_model=inverse(MODEL_MATRIX); at=VERTEX; eye=(inv_model*vec4(CAMERA_POSITION_WORLD,1.)).xyz; }
#include "res://shaders/relay_pools.gdshaderinc"
void fragment(){
	vec4 d=deck_at(SCREEN_UV,textureLod(depth_tex,SCREEN_UV,0.).r,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,inv_model,axis_y);
	if(d.w<.5) discard;
	vec2 up=normalize(vec2(-d.x,axis_y-d.y));
	vec2 q=vec2(atan(d.x,axis_y-d.y)*3810.,d.z-430.);
	vec3 ray=eye-d.xyz;
	float facing=clamp(dot(normalize(ray).xy,up),0.,1.);
	// Estimate the footprint from the depth and angle. Derivatives after
	// the depth discard would include unrelated objects along silhouettes.
	float pixel=2.*length(ray)*abs(INV_PROJECTION_MATRIX[1][1])/(VIEWPORT_SIZE.y*max(facing,.08));
	float detail=1.-smoothstep(.027,.26,pixel);
	vec2 wet=street_water(q,pixel);
	vec2 wave=vec2(vnoise2(q*2.3+vec2(TIME*.6,0.)),vnoise2(q*1.7-vec2(0.,TIME*.5)))-.5;
	wave*=detail;
	if(pixel<.052 && wet.y>0.){
		vec2 offset=3.6*pool_waves(q,pixel,wet.y).xy;
		wave+=offset*inversesqrt(1.+dot(offset,offset)/(.53*.53));
	}
	float drop=abs(dot(at.xy-d.xy,up));
	float graze=pow(1.-facing,4.);
	float keep=mix(.05,.52,graze)*(.085+.18*wet.x+.735*wet.y)*exp(-drop*.020);
	vec3 c;
	float along=UV2.y;
	if(bulb){
		float shade=step(.5,UV.x);
		vec2 offset=vec2(UV.x*2.-shade,UV.y)*2.-1.;
		offset+=wave*vec2(.52,.12);
		vec2 sq=offset*offset;
		float streak=exp(-sq.x*7.5-sq.y*2.4)*(1.-smoothstep(.73,1.,abs(UV.y*2.-1.)));
		float core=exp(-sq.x*16.-sq.y*115.)*wet.y;
		c=mix(vec3(1.,.12,.026),vec3(1.,.51,.16),shade)*(streak*(.82+wave.y*.54)+core);
	} else if(plain){
		float e=(along-.5)*2.+wave.x*.35;
		c=tint*exp(-e*e*7.);
	} else {
		vec2 g=UV*cells;
		vec2 id=clamp(floor(g-1e-4),vec2(0.),cells-1.);
		vec2 f=g-id;
		if(!FRONT_FACING) f.x=1.-f.x;
		float v=f.y;
		f.x=clamp(f.x+wave.x*.135,.04,.96);
		// The street draws each colour out into a streak. A little of the drawing survives in the flat water.
		vec3 smear=vec3(0.);
		for(int i=0;i<6;i++) smear+=textureLod(art,(id+vec2(f.x,.10+.16*float(i)))/cells,4.6).rgb;
		float inner=clamp((v-.5)*2.3+.5+wave.y*.10,.035,.965);
		vec3 image=textureLod(art,(id+vec2(f.x,inner))/cells,4.4-1.65*detail).rgb*(1.-smoothstep(.16,.22,abs(v-.5)));
		float env=pow(max(0.,1.-pow(abs(v*2.-1.),1.6)),1.3)*(.75+.5*wave.y);
		c=smear/6.*env*1.4+image*wet.y*.51;
	}
	ALBEDO=c*keep*energy;
}
