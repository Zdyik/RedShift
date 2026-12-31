// Street facades, baked in ring space: offices, homes and shopfronts. Frames and floor bands are in front,
// then glass, then a traced room. Storeys follow the flat deck segments, so they line up with the geometry.
shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/relay_precast.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"
#include "res://shaders/window_coverage.gdshaderinc"
#include "res://shaders/relay_pod.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
uniform float floor_r = 3570.;
uniform bool housing = true;
uniform bool shop = false;
uniform vec3 display_tint : source_color = vec3(1.,.79,.5);
varying vec3 p;
varying vec3 n;
varying vec3 eye;
void vertex(){p=VERTEX;n=NORMAL;eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;}
void fragment(){
	const float step_rad=.0261799388;
	vec2 offset=vec2(p.x,3760.-p.y);
	float angle=atan(offset.x,offset.y);
	float k=round(angle/step_rad);
	float turn=k*step_rad;
	vec3 up=vec3(-sin(turn),cos(turn),0.);
	vec3 along=vec3(cos(turn),sin(turn),0.);
	float height=floor_r-length(offset)*cos(angle-turn);
	float local=length(offset)*sin(angle-turn);
	bool axial=abs(n.z)>.6;
	float front=1.-step(.65,abs(dot(n,up)));
	vec3 e=p-eye;
	vec3 ray=vec3(dot(e,axial?along:vec3(0.,0.,1.)),dot(e,up),-dot(e,n));
	ray=normalize(vec3(ray.xy,max(ray.z,1e-3)));
	vec3 env=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	vec3 sheen=skylight(env,2.4)*(.13+.36*arch_fresnel(dot(VIEW,NORMAL)));
	float solid;
	if(shop){
		float unit=floor((local+50.47)/12.618);
		float wide=10.42;
		float x=local+50.47-unit*12.618-1.1;
		float base=height<29.?0.:(height<61.?30.:(height<95.?62.:(height<129.?96.:130.)));
		float tall=base<1.?7.5:4.8;
		vec2 at=vec2(clamp(x,0.,wide),clamp(height-base-.2,0.,tall));
		float seed=hash12(vec2(unit+k*8.,base*.31+step(p.z,430.)*5.))*83.;
		vec2 w=max(vec2(fwidth(local),fwidth(height)),vec2(1e-4));
		// One pane with deep round corners, a lit rim, and a showroom behind it. A few upper units sleep.
		vec2 half_=vec2(wide,tall)*.5;
		vec2 q=abs(at-half_)-half_+1.7;
		float sd=length(max(q,0.))+min(max(q.x,q.y),0.)-1.55;
		float wm=max(w.x,w.y);
		float open=1.-smoothstep(-wm*.6,wm*.6,sd);
		float far=smoothstep(.095,.55,wm);
		vec3 brand=mix(display_tint,vec3(dot(display_tint,vec3(.33))),.08);
		float asleep=step(10.,height)*step(hash11(seed+19.),.3);
		vec3 room=vec3(.1);
		if(axial && far<1. && open>.0) room=pod_view(at,vec3(wide,tall,8.),ray,seed,brand,1)*1.25;
		room=mix(room,mix(vec3(.30,.27,.24),brand,.35)*(.35+.35*hash11(seed+14.))*(.6+.8*smoothstep(0.,tall,at.y)),far)*mix(1.,.05,asleep);
		// Frame the showroom with an anodised reveal and two slim joints.
		float lip=exp(-abs(sd-.02)/(.038+.36*wm))*.038/(.038+.36*wm);
		float rim=lip+exp(-abs(sd)*2.6)*.07;
		float rib=1.-smoothstep(.012,.026+w.x*.57,abs(abs(at.x-wide*.5)-wide/6.));
		rib*=min(1.,.045/w.x)*(1.-far);
		float recess=mix(.56,1.,smoothstep(.0,.24,-sd));
		room*=mix(recess,1.,far);
		solid=1.-open*(1.-rib);
		ALBEDO=mix(vec3(.105,.115,.135),vec3(.008),open*(1.-rib));
		METALLIC=mix(.4,0.,open);
		ROUGHNESS=mix(.35,.132+.15*far,open*(1.-rib));
		SPECULAR=.4;
		EMISSION=((room*.79+sheen)*open*(1.-.88*rib)+brand*rim*(1.-.9*asleep)*.75*(1.-.5*far))*front;
		float thick=air_thick(distance(p,eye));
		EMISSION=mix(EMISSION,air_tint(height,local+k*99.75),thick);
		ALBEDO*=1.-thick;
	} else {
		vec2 size=housing?vec2(4.6,3.65):vec2(9.2,3.65);
		float u=axial?local+k*99.75:p.z;
		vec2 g=vec2(u,height)/size;
		vec2 cell=floor(g);
		vec2 at=fract(g)*size;
		vec2 w=max(vec2(fwidth(axial?local:p.z),fwidth(height)),vec2(1e-4));
		float side=housing?.145:.07;
		float sill=housing?.174:.146;
		vec2 px=w/size;
		vec2 gap=window_coverage(g+vec2(0.,(.34-sill)*.5/size.y),
				vec2(side,(sill+.34)*.5)/size,px);
		float post=1.-window_coverage(g+.5,vec2(.04/size.x,0.),px).x;
		if(!housing)post+=1.-window_coverage(g*2.+.5,vec2(.09/size.x,0.),px*2.).x;
		float open=max(0.,gap.x-post)*gap.y*front;
		float far=smoothstep(.18,.65,max(w.x/2.3,px.y));
		float pane=open;
		float seed=hash12(cell+13.)*97.;
		// Tenancies run along a floor: vacant, half empty, at work, and a few on a late shift.
		float let_h=hash12(vec2(floor(cell.x/(housing?3.:4.)),cell.y)+41.);
		float crowd=housing?.42:(let_h<.34?.05:(let_h<.72?.3:(let_h<.93?.62:.96)));
		float use=step(hash12(cell*1.7+3.1),crowd);
		vec3 lamp=lamp_white(hash12(vec2(floor(cell.x/4.),cell.y)+9.));
		vec3 wall=mix(vec3(.6,.56,.48),vec3(.5,.52,.54),hash11(seed+5.));
		vec3 room=room_view(at,vec3(size,5.6),ray,seed,lamp,wall)*(.75+.5*hash11(seed+3.));
		// Blinds hang from the head of the pane and glow with the room.
		float blind=(housing?.85:.6)*hash11(seed+7.)*step(.5,hash11(seed+8.));
		float drop=step(size.y-.34-blind*(size.y-.34-sill),at.y);
		room=mix(room,lamp*vec3(.3,.265,.21)*(.9+.1*step(.25,fract(at.y*9.))),drop);
		vec3 seen=mix(vec3(.007,.009,.012),room*.5,use);
		float block=hash12(floor(cell/vec2(5.,4.)));
		// Mid distance: the same rooms without their contents. Further out: points of light.
		float rows=gap.y*mix(1.,.55,step(.5,hash11(seed+8.)));
		float crowded=smoothstep(.14,.52,max(px.x,px.y));
		vec3 even=mix(lamp*use*rows*(.07+.13*hash11(seed+3.)),vec3(1.,.82,.6)*far_lights(g,w/size,13.)*.3,crowded);
		vec3 paint=housing?mix(vec3(.32,.275,.213),vec3(.61,.56,.46),block):vec3(.075,.085,.1)*(.7+.7*block);
		float ledge=1.-.5*smoothstep(.2,.0,at.y)*(1.-far);
		solid=1.-pane;
		ALBEDO=mix(paint*ledge,vec3(.014,.018,.022),pane);
		METALLIC=mix(housing?.05:.35,0.,pane);
		ROUGHNESS=mix(.52,.2+.23*far,pane);
		SPECULAR=mix(.5,.3,pane)*(1.-.3*far);
		EMISSION=mix((seen+sheen)*open,even,far)*front;
	}
	precast(vec2(axial?local:p.z,height),solid,VERTEX,ALBEDO,NORMAL,ROUGHNESS);
	horizon_surface(VERTEX,p,0.,NORMAL,ROUGHNESS);
}
