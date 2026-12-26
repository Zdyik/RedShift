// Sculpted relief for anything built out of plain solids. The shapes stay as they are: this gives a flat face
// what it would have been made with. A panel has a joint, fasteners and perhaps something pressed into it;
// its edges are rolled; and the grain of its material lies over the top. No dirt: this is a place people look after.
// native/tools/relief_baker.cpp sculpts the twenty tiles.
//
// Charts are metres with y up the face. A slope is rise per metre along the chart, so a tilt is the true one
// whatever the size of the object. Joints and fasteners keep their real size too: people judge scale by them.
// Plain trilinear on purpose. A deck fills half the screen at a grazing angle, where sixteen-fold anisotropy costs
// more than everything else in the frame, and TAA puts back most of what it would have shown.
uniform sampler2DArray relief_n : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray relief_m : repeat_enable, filter_linear_mipmap;
global uniform float relief_detail;      // 0 off, 1 normals only, 2 with depth. Set from the graphics preset
global uniform vec4 relief_floors;       // world heights of the floors round the player, set by the chapter

const int PLATE=0;
const int RECESS=1;
const int LOUVRE=2;
const int HATCH=3;
const int RIBS=4;
const int GRILLE=5;
const int CONDUIT=6;
const int ARMOUR=7;
const int BRUSHED=8;
const int BLASTED=9;
const int PEEL=10;
const int GRAIN=11;
const int WEAVE=12;
const int TREAD=13;
const int WORN=14;
const int WOOD=15;
const int BOLTS=16;
const int SMEARS=17;
const int RUBBER=18;
const int FELT=19;
const float RELIEF_DEEP=.05;             // metres of relief per metre of tile
// Root mean square slope of each tile, from the baker. What the mip chain flattens comes back as roughness.
const float RELIEF_SLOPE[20]=float[20](.01,.16,.85,.60,.25,.95,.50,.34,.08,.23,.08,.42,.49,.61,.16,.17,.70,0.,.19,.50);

struct Relief {
	vec2 slope;
	float ao;
	float rough;                         // offset
	float edge;                          // where paint wears through first
	float lost;                          // slope variance hidden below a pixel
	float part;                          // number of the panel, for the small differences between neighbours
};
Relief relief_flat(){
	Relief r;
	r.slope=vec2(0.);
	r.ao=1.;
	r.rough=0.;
	r.edge=0.;
	r.lost=0.;
	r.part=.5;
	return r;
}
float relief_hash(vec2 r_p){ vec3 r_q=fract(vec3(r_p.xyx)*.1031); r_q+=dot(r_q,r_q.yzx+33.33); return fract((r_q.x+r_q.y)*r_q.z); }

// View-space gradients of a chart: tilt = slope.x*t + slope.y*b.
void relief_frame(vec3 position, vec3 r_n, vec2 cx, vec2 cy, out vec3 r_t, out vec3 r_b){
	vec3 dx=dFdx(position);
	vec3 dy=dFdy(position);
	vec3 r1=cross(dy,r_n);
	vec3 r2=cross(r_n,dx);
	float det=dot(dx,r1);
	float r_k=abs(det)>1e-14?1./det:0.;
	r_t=(r1*cx.x+r2*cy.x)*r_k;
	r_b=(r1*cx.y+r2*cy.y)*r_k;
	// Collapsed charts and slivers must not send the normal sideways.
	float worst=max(dot(r_t,r_t),dot(r_b,r_b));
	if(worst>9.){ float r_s=3./sqrt(worst); r_t*=r_s; r_b*=r_s; }
}
vec3 relief_tilt(vec3 r_n, vec3 r_t, vec3 r_b, vec2 slope){
	return normalize(r_n-(r_t*slope.x+r_b*slope.y));
}

// Between the footprint's long side and its short one, so that floors stay sharp for longer.
float relief_lean(vec2 gx, vec2 gy){
	float r_a=dot(gx,gx);
	float r_b=dot(gy,gy);
	return clamp(sqrt(sqrt(min(r_a,r_b)/max(max(r_a,r_b),1e-20))),.42,1.);
}
Relief relief_tap2(int layer, vec2 uv, vec2 gx, vec2 gy, bool all_){
	vec3 r_at=vec3(uv,float(layer));
	float lean=relief_lean(gx,gy);
	gx*=lean;
	gy*=lean;
	vec2 r_n=textureGrad(relief_n,r_at,gx,gy).rg*2.-1.;
	vec4 r_m=vec4(.5,1.,.5,0.);
	if(all_) r_m=textureGrad(relief_m,r_at,gx,gy);
	Relief r;
	r.slope=vec2(-r_n.x,-r_n.y)*inversesqrt(max(.04,1.-dot(r_n,r_n)));     // the picture's +Y is up, like the chart's
	r.ao=r_m.g;
	r.rough=r_m.b-.5;
	r.edge=r_m.a;
	float level=log2(max(length(gx),length(gy))*1024.+.0001);
	float hidden=RELIEF_SLOPE[layer]*smoothstep(.5,6.,level);
	r.lost=hidden*hidden;
	r.part=.5;
	return r;
}
Relief relief_tap(int layer, vec2 uv, vec2 gx, vec2 gy){ return relief_tap2(layer,uv,gx,gy,true); }

// Fit a fitting to a module of any proportion. The rim keeps its true size; the middle takes up the slack.
vec2 relief_fit(vec2 r_q, vec2 r_size, float r_s){
	vec2 uv=min(min(r_q,r_size-r_q)/r_s,vec2(.5));
	return mix(uv,1.-uv,step(r_size*.5,r_q));
}
// Follow the eye down into a fitting and return where it lands.
vec2 relief_sink(int layer, vec2 r_q, vec2 r_size, float r_s, vec2 run, float level, float dither){
	const int STEPS=7;
	float deep=RELIEF_DEEP*r_s;
	run*=min(1.,2.4/max(length(run),.001));
	float was=0.;
	float over=0.;
	for(int r_i=1;r_i<=STEPS;r_i++){
		float r_d=(float(r_i)-dither*.5)/float(STEPS);
		vec2 r_p=clamp(r_q-run*r_d*deep,vec2(0.),r_size);
		float under=(1.-textureLod(relief_m,vec3(relief_fit(r_p,r_size,r_s),float(layer)),level).r)-r_d;
		if(under<=0.){
			float r_k=over/max(over-under,1e-4);
			return clamp(r_q-run*mix(was,r_d,r_k)*deep,vec2(0.),r_size);
		}
		was=r_d;
		over=under;
	}
	return clamp(r_q-run*deep,vec2(0.),r_size);
}

// Which fitting. 'calm' is the share that is plain sheet, flat or with a pressed field to stiffen it.
int relief_choice(float r_h, float calm){
	if(r_h<calm) return PLATE;                      // depth that can be walked up to is modelled, not pressed into a sheet
	r_h=(r_h-calm)/max(1.-calm,.001);
	return r_h<.34?RIBS:(r_h<.66?LOUVRE:(r_h<.84?HATCH:GRILLE));
}
// How a panel of this size is put together, in metres.
struct Build { float gap; float roll; float head; float inset; float pitch; };
Build relief_build(vec2 r_size){
	float wide=min(r_size.x,r_size.y);
	Build r_b;
	r_b.gap=clamp(wide*.0020,.0006,.0055);          // half the joint
	r_b.roll=clamp(wide*.0040,.0014,.0100);         // the turned edge beside it
	r_b.head=clamp(.0032+wide*.0042,.0036,.0160);   // radius of a fastener: 9 mm across on a cover, 32 on a deck plate
	r_b.inset=r_b.gap+r_b.head*2.5;
	r_b.pitch=clamp(wide*.34,.11,.62);
	return r_b;
}
// The joint round a panel. q runs right and down.
void relief_seam(inout Relief r, vec2 r_q, vec2 r_size, Build r_b, float r_px){
	vec2 r_d=min(r_q,r_size-r_q);
	float r_e=max(min(r_d.x,r_d.y),0.);
	float reach=r_b.gap+r_b.roll;
	if(r_e>reach+r_px*1.5) return;
	float aa=max(r_px*.6,.0001);
	float hole=(1.-smoothstep(r_b.gap-aa,r_b.gap+aa,r_e))*min(1.,r_b.gap*2.4/r_px);
	float lip=(1.-smoothstep(r_b.gap+r_b.roll*.25,reach+aa,r_e))*min(1.,r_b.roll*1.3/r_px)*(1.-hole);
	vec2 way=r_d.x<r_d.y?vec2(r_q.x<r_size.x*.5?1.:-1.,0.):vec2(0.,r_q.y<r_size.y*.5?1.:-1.);
	r.slope+=way*lip*1.05;
	r.ao*=1.-.78*hole;
	r.rough+=.12*hole;
	r.edge=max(r.edge,lip*(1.-lip)*3.);
}
// One fastener head at r_p, in head radii from its middle.
void relief_bolt(inout Relief r, vec2 r_p, float r_head, int make, float turn, vec2 cx, vec2 cy){
	vec2 r_t=vec2(cos(turn*6.2832),sin(turn*6.2832));
	mat2 r_r=mat2(vec2(r_t.x,r_t.y),vec2(-r_t.y,r_t.x));
	float r_s=1./(6.*r_head);
	vec2 cell=vec2(float(make&1),float(make>>1))*.5+.25;
	Relief r_b=relief_tap(BOLTS,cell+r_r*r_p/6.,r_r*cx*r_s,r_r*cy*r_s);
	r_b.slope.y=-r_b.slope.y;
	r.slope+=r_b.slope*r_r;                       // a vector times the matrix turns it back
	r.ao*=r_b.ao;
	r.rough+=r_b.rough;
	r.edge=max(r.edge,r_b.edge*.6);
	r.lost+=r_b.lost;
}
// The row of fasteners just inside the joint. Only the nearest can touch this pixel.
void relief_bolts(inout Relief r, vec2 r_q, vec2 r_size, Build r_b, float r_id, vec2 cx, vec2 cy, float r_px){
	if(r_px>r_b.head*.8) return;
	vec2 r_run=r_size-2.*r_b.inset;
	if(min(r_run.x,r_run.y)<r_b.head*4.) return;
	vec2 r_n=max(vec2(1.),round(r_run/r_b.pitch));
	vec2 r_s=r_run/r_n;
	vec2 r_k=clamp(round((r_q-r_b.inset)/r_s),vec2(0.),r_n);
	vec2 r_d=min(r_q,r_size-r_q);
	if(r_d.x<r_d.y) r_k.x=r_q.x<r_size.x*.5?0.:r_n.x; else r_k.y=r_q.y<r_size.y*.5?0.:r_n.y;
	vec2 r_p=(r_q-r_b.inset-r_k*r_s)/r_b.head;
	if(max(abs(r_p.x),abs(r_p.y))>=1.45) return;
	float wide=min(r_size.x,r_size.y);
	int make=wide>1.6?(r_id<.6?0:2):(r_id<.45?1:(r_id<.72?3:0));
	relief_bolt(r,r_p,r_b.head,make,make==2?0.:relief_hash(r_k+floor(r_id*91.)),cx,cy);
}

// What is pressed into one module or cut out of it. q runs right and down from its top left corner, in metres.
Relief relief_module(int layer, vec2 r_q, vec2 r_size, vec2 cx, vec2 cy, vec2 run, float r_px, float dither){
	bool turn=r_size.y>r_size.x;
	if(turn){ r_q=r_q.yx; r_size=r_size.yx; cx=cx.yx; cy=cy.yx; run=run.yx; }
	float r_s=r_size.y;
	if(layer==PLATE){                    // plain sheet: a slight oil-can between its fasteners, which needs no picture
		Relief r_c=relief_flat();
		vec2 r_w=r_q/r_size;
		r_c.slope=(.5-r_w)*(r_w*(1.-r_w)).yx*vec2(.11,.11);
		if(turn) r_c.slope=r_c.slope.yx;
		return r_c;
	}
	if(relief_detail>1.5 && r_px<RELIEF_DEEP*r_s*.14) r_q=relief_sink(layer,r_q,r_size,r_s,run,max(0.,log2(r_px/r_s*1024.)-.5),dither);
	Relief r=relief_tap(layer,relief_fit(r_q,r_size,r_s),cx/r_s,cy/r_s);
	r.slope.y=-r.slope.y;                // to right and down, the way q runs
	if(turn) r.slope=r.slope.yx;
	return r;
}

// A piece of a surface that is dressed as one thing.
struct Module {
	vec2 q;                              // metres right and down from its corner
	vec2 size;
	float id;                            // its own number, 0..1
};
// A whole rectangular face, split into modules that suit its proportions. uv is metres from the middle.
Module relief_split(vec2 uv, vec2 r_half, float r_seed, float widest){
	vec2 r_size=r_half*2.;
	float narrow=min(r_size.x,r_size.y);
	float rows=max(1.,round(narrow/widest));
	float wide=narrow/rows;
	float cols=max(1.,round(max(r_size.x,r_size.y)/(wide*mix(1.05,2.1,fract(r_seed*7.31)))));
	vec2 r_n=r_size.x>=r_size.y?vec2(cols,rows):vec2(rows,cols);
	// The joint round the outside belongs to the edge of the solid, so push it just off the face.
	Build r_b=relief_build(r_size/r_n);
	vec2 rim=vec2(r_b.gap+r_b.roll);
	Module r_m;
	r_m.size=(r_size+2.*rim)/r_n;
	r_m.q=vec2(uv.x,-uv.y)+r_half+rim;
	vec2 id=clamp(floor(r_m.q/r_m.size),vec2(0.),r_n-1.);
	r_m.q-=id*r_m.size;
	r_m.id=relief_hash(id+floor(r_seed*311.));
	return r_m;
}
// Riveted plating that runs on for ever: plates of 'unit' metres, some split in two or four.
Module relief_plating(vec2 chart, float r_unit, float r_seed){
	vec2 r_g=vec2(chart.x,-chart.y)/r_unit+r_seed*13.7;
	vec2 r_i=floor(r_g);
	vec2 r_f=r_g-r_i;
	float r_h=relief_hash(r_i);
	vec2 r_k=vec2(1.);
	if(r_h<.4 || r_h>=.7 && r_h<.82){ float r_s=step(.5,r_f.x); r_f.x=fract(r_f.x*2.); r_k.x=.5; r_i.x+=r_s*.37; }
	if(r_h>=.4 && r_h<.82){ float r_s=step(.5,r_f.y); r_f.y=fract(r_f.y*2.); r_k.y=.5; r_i.y+=r_s*.53; }
	Module r_m;
	r_m.size=r_k*r_unit;
	r_m.q=r_f*r_m.size;
	r_m.id=relief_hash(r_i+7.3);
	return r_m;
}
// Plates taller than a person are made up of sheets somebody could lift.
Module relief_sheets(Module r_m, float widest){
	vec2 r_n=max(vec2(1.),round(r_m.size/widest));
	Module r_s;
	r_s.size=r_m.size/r_n;
	vec2 id=clamp(floor(r_m.q/r_s.size),vec2(0.),r_n-1.);
	r_s.q=r_m.q-id*r_s.size;
	r_s.id=relief_hash(id+floor(r_m.id*733.));
	return r_s;
}
int relief_dress(vec2 r_size, float r_h, float calm){
	float wide=min(r_size.x,r_size.y);
	int layer=relief_choice(r_h,wide<.30?1.:calm);
	if(layer==HATCH && (wide<.42 || wide>1.5)) layer=RECESS;      // nobody can lift a bigger one
	if(layer==GRILLE && wide>1.5) layer=RIBS;                     // a hole that size would be a doorway
	if(layer==RECESS && wide<.22) layer=PLATE;
	return layer;
}
// Module to chart: slopes come back along x and up.
Relief relief_show(Module r_m, int layer, vec2 cx, vec2 cy, vec2 run, float r_px, float dither){
	vec2 gx=vec2(cx.x,-cx.y);
	vec2 gy=vec2(cy.x,-cy.y);
	Relief r=relief_module(layer,r_m.q,r_m.size,gx,gy,vec2(run.x,-run.y),r_px,dither);
	Build r_b=relief_build(r_m.size);
	relief_seam(r,r_m.q,r_m.size,r_b,r_px);
	if(min(r_m.size.x,r_m.size.y)>.16) relief_bolts(r,r_m.q,r_m.size,r_b,r_m.id,gx,gy,r_px);
	// Hung by hand: no two neighbours lie in quite the same plane, and a mirror shows it.
	r.slope+=(vec2(r_m.id,fract(r_m.id*7.7))-.5)*.009;
	r.slope.y=-r.slope.y;
	r.part=r_m.id;
	return r;
}
// Most faces repeat one fitting. The rest mix.
Relief relief_face(vec2 uv, vec2 r_half, float r_seed, float calm, vec2 cx, vec2 cy, vec2 run, float r_px, float dither){
	Module r_m=relief_split(uv,r_half,r_seed,1.35);
	int layer=relief_dress(r_m.size,fract(r_seed*13.7)<.6?fract(r_seed*31.7):r_m.id,calm);
	return relief_show(r_m,layer,cx,cy,run,r_px,dither);
}
float relief_dither(vec2 r_at, float r_t){ return fract(52.983*fract(dot(r_at,vec2(.0671,.00584))+r_t)); }

// Rolled edges. Both faces reach the same 45 degrees where they meet, so the highlight runs round the corner.
vec2 relief_round(vec2 uv, vec2 r_half, float r, float r_px){
	vec2 r_d=r_half-abs(uv);
	vec2 r_k=clamp(1.-r_d/r,0.,1.);
	return -sign(uv)*r_k*(.7854+.2146*r_k*r_k)*clamp(r*1.4/max(r_px,1e-5),0.,1.);
}

// The grain of the stuff itself, for any chart in metres. 'turn' runs it up the chart instead of along it.
Relief relief_grain(int layer, vec2 chart, bool turn, float pitch, vec2 cx, vec2 cy){
	if(turn){ chart=chart.yx; cx=cx.yx; cy=cy.yx; }
	// Past a couple of metres the grain only tilts the light. What it does to the colour is for close range.
	bool all_=layer==WOOD || max(dot(cx,cx),dot(cy,cy))<9e-6;
	Relief r=relief_tap2(layer,vec2(chart.x,-chart.y)/pitch,vec2(cx.x,-cx.y)/pitch,vec2(cy.x,-cy.y)/pitch,all_);
	if(turn) r.slope=r.slope.yx;
	return r;
}
void relief_add(inout Relief r_a, Relief r_b, float r_k){
	r_a.slope+=r_b.slope*r_k;
	r_a.ao*=mix(1.,r_b.ao,r_k);
	r_a.rough+=r_b.rough*r_k;
	r_a.edge=max(r_a.edge,r_b.edge*r_k);
	r_a.lost+=r_b.lost*r_k*r_k;
	r_a.part=r_b.part!=.5?r_b.part:r_a.part;
}
// What something is made of, from its paint: linear colour, roughness, metalness and a number of its own.
int relief_stuff(vec3 tone, float roughness_, float metallic_, float r_h){
	if(metallic_>.55) return roughness_<.34?BRUSHED:BLASTED;
	if(metallic_>.12) return PEEL;                        // a coat of paint, sprayed evenly
	vec3 seen=pow(max(tone,vec3(1e-4)),vec3(.4545));
	float rg=seen.r/seen.g;
	float gb=seen.g/seen.b;
	if(rg>1.22 && rg<2. && gb>1.16 && gb<2.4 && seen.r<.64 && roughness_>.36 && roughness_<.78) return WOOD;
	if(roughness_>.62 && max(seen.r,max(seen.g,seen.b))<.26) return RUBBER;
	if(roughness_>.70) return seen.g>.10 && seen.g<max(seen.r,seen.b)*1.06?WEAVE:GRAIN;      // not rubber, not leaves
	return roughness_>.52?GRAIN:PEEL;
}
float relief_stuff_gain(int layer){
	return layer==BRUSHED?.8:(layer==BLASTED?.34:(layer==PEEL?.20:(layer==GRAIN?.30:(layer==WEAVE?.55:(layer==WORN?.80:(layer==RUBBER?1.2:(layer==FELT?.6:1.)))))));
}
float relief_stuff_pitch(int layer){ return layer==WEAVE?.42:(layer==WOOD?.9:(layer==RUBBER?.5:(layer==FELT?.7:.62))); }
// Perceptual roughness once the hidden slopes are put back as a wider lobe.
float relief_rough(float rough, Relief r){
	float r_a=rough*rough;
	return clamp(sqrt(sqrt(r_a*r_a+min(r.lost*.42,.20))),.055,1.);
}

// Charts for shapes that carry no useful UV: metres along the two axes a face lies nearest.
// 'axes' are the view-space directions of the space p is measured in.
void relief_project(vec3 r_p, vec3 r_n, mat3 axes, vec3 nv, vec3 position, out vec2 chart, out vec2 cx, out vec2 cy, out vec3 r_t, out vec3 r_b){
	vec3 r_a=abs(r_n);
	if(r_a.y>max(r_a.x,r_a.z)){ chart=vec2(r_p.x,-r_p.z); r_t=axes[0]; r_b=-axes[2]; }
	else if(r_a.x>r_a.z){ chart=vec2(r_p.z,r_p.y); r_t=axes[2]; r_b=axes[1]; }
	else { chart=vec2(r_p.x,r_p.y); r_t=axes[0]; r_b=axes[1]; }
	r_t-=nv*dot(nv,r_t);
	r_b-=nv*dot(nv,r_b);
	// Take the footprint from view space. World coordinates are too large to difference.
	vec3 dx=dFdx(position);
	vec3 dy=dFdy(position);
	cx=vec2(dot(dx,r_t),dot(dx,r_b));
	cy=vec2(dot(dy,r_t),dot(dy,r_b));
}

// Metres above the nearest floor under a point, or -1 where there is no telling.
float relief_high(float r_y){
	vec4 r_d=r_y-relief_floors;
	r_d=mix(r_d,vec4(1e3),lessThan(r_d,vec4(-.04)));
	float r_h=min(min(r_d.x,r_d.y),min(r_d.z,r_d.w));
	return r_h>7.?-1.:max(r_h,0.);
}
