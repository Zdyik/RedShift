// Glazing. Metal mullions and floor slabs in front, glass, and a traced room behind every pair of panes.
// The multi-mesh transform supplies each facade's size, so storeys are true metres.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"
#include "res://shaders/window_coverage.gdshaderinc"
uniform vec3 panes : source_color = vec3(1.,.9,.78);   // tint of the lamps behind
uniform float pitch = 4.5;       // storey height, metres
uniform float power = 1.0;
uniform float lit = .46;         // share of rooms in use
uniform bool post = true;         // mullion between the two panes of a room
uniform vec3 frame : source_color = vec3(.17,.19,.215);
varying vec2 q;
varying vec2 span;
varying vec3 ray;
varying flat float id;
varying flat vec3 right_v;             // the wall's own axes, for the reveals
varying flat vec3 up_v;
uniform float recess = .20;           // how far the glass stands back from the face, metres
void vertex(){
	vec3 m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	mat3 r=mat3(MODEL_MATRIX[0].xyz/m.x,MODEL_MATRIX[1].xyz/m.y,MODEL_MATRIX[2].xyz/m.z);
	vec3 p=VERTEX*m;
	vec3 e=p-(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)*r;
	vec3 n=NORMAL;
	vec3 a=vec3(1.,0.,0.),b=vec3(0.,1.,0.);
	if(abs(n.z)>.5){q=p.xy;span=m.xy;ray=vec3(e.xy,-e.z*n.z);}
	else if(abs(n.x)>.5){q=p.zy;span=m.zy;ray=vec3(e.zy,-e.x*n.x);a=vec3(0.,0.,1.);}
	else{q=p.xz;span=m.xz;ray=vec3(e.xz,-e.y*n.y);b=vec3(0.,0.,1.);}
	right_v=mat3(VIEW_MATRIX)*(r*a);
	up_v=mat3(VIEW_MATRIX)*(r*b);
	id=float(INSTANCE_ID%251);
}
void fragment(){
	vec2 count=max(vec2(1.),round(span/vec2(pitch*1.5,pitch)));
	vec2 size=span/count;
	vec2 g=(q/span+.5)*count;
	vec2 cell=floor(g);
	vec2 at=fract(g)*size;
	vec2 w=max(fwidth(q),vec2(1e-4));
	float slab=pitch*.115;
	float bar=pitch*.03;
	// Slab edge, side posts and one centre mullion.
	float gy=min(at.y,size.y-at.y);
	vec2 px=w/size;
	vec2 uncovered=window_coverage(g,vec2(bar,slab)/size,px);
	if(post)uncovered.x-=1.-window_coverage(g+.5,vec2(.65*bar/size.x,0.),px).x;
	float far=smoothstep(.084,.42,max(px.x,px.y));
	float open=max(0.,uncovered.x)*uncovered.y;
	// The glass stands back from the face, so from the side you see the cut edge of the frame and not the pane.
	vec3 r=normalize(vec3(ray.xy,max(ray.z,1e-3)));
	float near=1.-smoothstep(.02,.10,max(w.x,w.y));
	vec2 on=at+clamp(r.xy/max(r.z,.12),vec2(-4.),vec2(4.))*recess*near;
	float hx=min(on.x,size.x-on.x);
	if(post) hx=min(hx,(at.x-size.x*.5)*(on.x-size.x*.5)<0.?-1.:abs(on.x-size.x*.5)+bar*.35);
	float hy=min(on.y,size.y-on.y);
	float clear_x=smoothstep(bar-w.x*.7,bar+w.x*.7,hx);
	float clear_y=smoothstep(slab-w.y*.7,slab+w.y*.7,hy);
	float reveal=open*(1.-clear_x*clear_y)*near;
	float side=step(clear_x,clear_y);      // 1: a jamb, 0: the sill or the head
	at=clamp(on,vec2(.01),size-.01);
	open*=mix(1.,clear_x*clear_y,near);
	float glass=open;
	float seed=hash12(cell+id*3.7)*91.;
	// Neighbouring rooms on a floor tend to be in use together.
	float share=hash12(vec2(floor(cell.x/4.)+id,cell.y*1.7+id));
	float use=step(hash12(cell*1.3+id*1.9),lit*(.35+1.3*share));
	vec3 lamp=lamp_white(hash11(seed+.4))*panes;
	vec3 wall=mix(vec3(.62,.58,.5),vec3(.52,.55,.57),hash11(seed+5.));
	vec3 room=room_view(at,vec3(size,size.y*1.55),r,seed,lamp,wall);
	// Curtains hang just inside the glass and glow with the room.
	float cloth=step(.66,hash11(seed+8.));
	float drawn=smoothstep(-.01,.01,(.12+.38*hash11(seed+11.))-abs(at.x/size.x-step(.5,at.x/size.x)));
	room=mix(room,lamp*vec3(.34,.29,.22)*(.8+.2*sin(at.x*24./pitch*4.)),cloth*drawn);
	vec3 off=vec3(.006,.008,.011);
	vec3 seen=mix(off,room*.62*(.75+.5*hash11(seed+3.)),use);
	// Mid distance: the same rooms without their contents. Further out: points of light.
	float rows=uncovered.y;
	float crowded=smoothstep(.14,.52,max(px.x,px.y));
	vec3 even=mix(lamp*use*rows*(.09+.15*hash11(seed+3.)),vec3(1.,.84,.65)*panes*far_lights(g,w/size,id)*.62*min(lit,1.),crowded);
	EMISSION=mix(seen*glass,even,far)*power;
	ALBEDO=mix(frame*(.85+.3*hash11(cell.y+id))*mix(1.,.72,reveal),vec3(.012,.016,.02),glass);
	EMISSION+=reveal*frame*room*use*.10*power;       // the room's light on the edge of the frame
	vec3 jamb=mix(up_v*(r.y>0.?-1.:1.),right_v*(r.x>0.?-1.:1.),side);
	NORMAL=normalize(mix(NORMAL,normalize(jamb+NORMAL*.12),reveal));
	METALLIC=mix(.55,0.,glass);
	ROUGHNESS=mix(.46,.02,glass);          // .02 also tells the lamp shadows to leave the rooms alone
	SPECULAR=mix(.5,.3,glass)*(1.-.29*far);
	AO=mix(1.,mix(.55,1.,smoothstep(0.,bar*2.,gy-slab)),.6*(1.-far))*mix(1.,.62,reveal);
}
