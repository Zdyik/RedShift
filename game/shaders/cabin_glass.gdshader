// Decorative paintings, glazing and a recessed dial. The panel is opaque and backlit, so the
// mural never cuts a hole into a neighbouring room. No additional viewport.
shader_type spatial;
uniform int motif = 0;
uniform sampler2D print_map : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float luminance = 1.;
varying vec3 local_pos;
varying vec3 normal_in;
void vertex(){
    local_pos=VERTEX;
    normal_in=NORMAL;
}
float hash2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
    vec2 i=floor(p),f=fract(p);
    vec2 u=f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),u.x),u.y);
}
float cloud(vec2 p){
    return noise2(p)*.57+noise2(p*2.18)*.29+noise2(p*4.53)*.14;
}
float ridge(float x,float o){
    return .57*noise2(vec2(x,o))+.232*noise2(vec2(x*3.15,o))
        +.122*noise2(vec2(x*10.5,o))+.058*noise2(vec2(x*26.5,o))+.028*hash2(floor(vec2(x*145.,o)));
}

vec3 mountains(vec2 p){
    float dry=hash2(floor(732.*p));
    float steam=cloud(p*vec2(2.3,17.));
    float y=p.y+.031*steam;
    float u=fract((p.x+.252)*.455)-.5;
    if(abs(local_pos.x)<1.28){u=fract((p.x+4.02)*.116)-.5;}
    vec3 rice=mix(vec3(.96,.695,.346),vec3(.69,.64,.44),smoothstep(.0,.79,y));
    vec3 c=rice*(.87+.12*steam);
    float sun=length(vec2(u/.455,y-.325));
    c=mix(c,vec3(.99,.147,.034),1.-smoothstep(.127,.133,sun));
    float lake=1.-smoothstep(-.376,-.368,y);
    c=mix(c,vec3(.61,.602,.41)+.19*steam,lake);
    c+=vec3(.57,.22,.012)*lake*(1.-smoothstep(.015,.116,abs(u)*(.9+.72*steam)))*step(.5,noise2(p*vec2(7.4,179.)));
    for(int i=0;i<4;i++){
        float n=float(i);
        float f=ridge(p.x*1.85+n,39.7+n*1.852);
        float floor_y=-.098-.118*n+.04*steam;
        float h=floor_y+max(.0,f-.235)*(.99-.068*n);
        float ink=smoothstep(floor_y-.025,floor_y+.113+.038*steam,y)*(1.-smoothstep(h,h+.008,y));
        vec3 rock=mix(vec3(.22,.341,.272),vec3(.01,.061,.073),n*.267);
        rock*=.64+.64*steam+.28*dry;
        c=mix(c,rock,ink*(.49+n*.164));
    }
    // Near ink banks and fine streaks of gold leaf.
    float bank=-.844+.333*ridge(p.x*2.6,6.2);
    c=mix(c,vec3(.016,.058,.049),1.-smoothstep(bank,bank+.012,y));
    c+=vec3(.19,.112,.017)*step(.944,dry)*step(.61,steam);
    // Narrow sailboats are deliberately offset from the solar reflection.
    float boat=fract((p.x-.047)*.384)-.5;
    vec2 sail=vec2(boat*2.6,y+.538);
    float keel=step(abs(sail.y+.008),.011)*step(abs(sail.x),.093+.39*sail.y);
    float canvas=step(abs(sail.y-.069),.067)*step(abs(sail.x+.017),.044-.193*sail.y);
    c=mix(c,vec3(.043,.049,.038),max(keel,canvas)*lake);
    if (luminance < .5){
        float moon=1.-smoothstep(.112,.12,sun);
        vec3 nocturne=c*vec3(.14,.44,.95);
        nocturne+=vec3(.2,.44,.66)*exp(-4.*sun);
        nocturne+=vec3(.35,.69,.92)*lake*(1.-smoothstep(.005,.08,abs(u)))*steam;
        c=mix(nocturne,vec3(1.31,1.75,1.83),moon);
    }
    return c*(.92+.14*dry);
}

vec3 stained(vec2 p){
    vec2 grid=vec2((p.x+.57*p.y)*4.21,(p.x-.57*p.y)*4.21);
    vec2 f=abs(fract(grid)-.5);
    float metal=1.-smoothstep(.464,.5,max(f.x,f.y));
    float h=hash2(floor(grid));
    vec3 dye=mix(vec3(.008,.068,.059),vec3(.016,.252,.149),h);
    dye=mix(dye,vec3(.609,.281,.052),step(.919,h));
    float bloom=length((f-.25)*vec2(.86,1.));
    float details=1.-smoothstep(.011,.033,abs(bloom-.18));
    vec3 c=mix(vec3(.049,.023,.006),dye,metal);
    c+=vec3(.106,.061,.012)*details*metal;
    c*=.62+.62*noise2(p*13.)+.25*noise2(p*98.);
    return c;
}
vec3 galaxy(vec2 p){
    vec2 q=vec2(p.x+.28*p.y,p.y-.29*p.x);
    float f=cloud(q*vec2(1.3,3.)+4.);
    float band=exp(-5.*abs(q.y+1.37*(f-.5)));
    vec3 c=mix(vec3(.013,.033,.106),vec3(.198,.095,.329),f*f);
    c+=band*mix(vec3(.22,.088,.227),vec3(.018,.485,.575),smoothstep(.4,.68,f));
    for(int j=0;j<2;j++){
        vec2 g=p*(19.+float(j)*34.);
        float seed=hash2(floor(g));
        vec2 coord=fract(g)-vec2(.16+.68*seed,.17+.65*fract(seed*7.11));
        float a=length(coord);
        float spark=1.-smoothstep(.019,.104,a);
        c+=step(.808,seed)*spark*mix(vec3(.37,.85,1.),vec3(1.,.79,.44),seed*seed)*1.83;
    }
    return c;
}
// Fold each quadrant into a single sector. The rose, silver fillets, lunar
// phases and fine azimuth graduations share the actual turning axis above.
float stroke(float x,float width,float aa){
    return 1.-smoothstep(width-aa,width+aa,abs(x));
}
vec3 meridian(vec2 p,out float inlay){
    float r=length(p);
    float a=atan(p.y,p.x)/6.28318531;
    float aa=max(.00045,.5*length(fwidth(p)));
    vec3 copper=vec3(.94,.455,.216),silver=vec3(.618,.897,.99);
    float marks=0.;
    for(int i=0;i<3;i++){
        float n=float(i);
        float count=24.*(i==0?1.:(i==1?3.:9.));
        float tick=abs(fract(.5+a*count)-.5)*r*6.28318531/count;
        float az=stroke(tick,.0046-.00158*n,aa);
        marks=max(marks,az*smoothstep(1.012+.043*n,1.016+.043*n,r)*(1.-smoothstep(1.126,1.13,r)));
        float inner=stroke(tick,.0029-.00095*n,aa);
        marks=max(marks,inner*smoothstep(.758,.763,r)*(1.-smoothstep(.81-.015*n,.815-.015*n,r)));
    }
    vec2 u=vec2(fract(a*8.+.5)-.5,r);
    float v=(fract(a*8.)-.5)*.785398*r;
    float facet=abs(u.x)*.785398*r;
    float rib=abs(facet-.169*(.726-r));
    float pointed=1.-smoothstep(-aa,aa,facet-.169*(.726-r));
    float small=1.-smoothstep(-aa,aa,abs(v)-.215*(.562-r));
    float bevel=stroke(rib,.0035,aa)*step(r,.73);
    float line=stroke(facet,.0021,aa)*step(r,.731);
    float rose=max(small,pointed);
    vec3 enamel=mix(vec3(.026,.225,.244),vec3(.208,.483,.489),step(0.,v));
    enamel=mix(enamel,mix(vec3(.347,.128,.046),copper,step(0.,u.x)),pointed);
    vec3 c=galaxy(p*1.376)*vec3(.238,.314,.431);
    c=mix(c,enamel,rose);
    c=mix(c,silver,max(bevel,line));
    float angle=6.28318531*(fract(a*12.+.5)-.5)/12.;
    vec2 moon=r*vec2(cos(angle),sin(angle))-vec2(.916,0.);
    float d=length(moon);
    float rim=stroke(d-.067,.003,aa)+stroke(d-.084,.0015,aa);
    float phase=cos(floor(a*12.+.5)*.52359877);
    float disc=1.-smoothstep(.053-aa,.053+aa,d);
    float shadow=smoothstep(-aa,aa,moon.y+phase*sqrt(max(.0,.00281-moon.x*moon.x)));
    c=mix(c,mix(vec3(.025,.038,.079),silver,shadow),disc);
    float trim=max(stroke(r-.234,.0015,aa),stroke(r-.656,.0015,aa));
    trim=max(trim,max(stroke(r-.843,.002,aa),stroke(r-1.012,.0025,aa)));
    float filigree=stroke(r-.519-.142*sin(a*50.26548),.0016,aa)*(1.-rose);
    float track=max(trim,max(filigree,max(rim,marks)));
    inlay=max(rose*.76,track);
    return mix(c,copper,track);
}

void fragment(){
    vec3 a=abs(normal_in);
    vec2 p=a.x>a.z?local_pos.zy:local_pos.xy;
    p.y-=5.787;
    if(local_pos.z>19. && a.x>.9){ p.y=local_pos.y-(local_pos.y>3.4?4.687:2.267); }
    if(a.y>max(a.x,a.z)){p=local_pos.zx+vec2(6.,3.4);}
    vec3 c;
    float light=.96;
    float relief=.0;
    float matte=.24;
    float pigment=.31;
    if(motif==0){
        c=mountains(p);
        light=.57;
        matte=.66;
    }else if(motif==1){
        c=stained(p);
        relief=.00083*noise2(p*59.)+.00082*smoothstep(.015,.081,c.g);
    }else if(motif==2){
        c=galaxy(p);
    }else if(motif==3){
        c=texture(print_map,UV).rgb;
        if(luminance<.5) c*=vec3(.31,.81,1.56);
        light=.39;
        pigment=.49;
        matte=.72;
        NORMAL_MAP=texture(detail_n,UV*2.56).rgb;
        NORMAL_MAP_DEPTH=.42;
    }else if(motif==4){
        vec3 enamel=texture(print_map,UV).rgb;
        float glass=smoothstep(.016,.128,max(enamel.r,enamel.g));
        light=.51+.56*glass;
        pigment=.29;
        c=enamel*vec3(1.07,1.31,1.44);
        matte=.209+.22*(1.-glass);
        relief=.0019*glass+.0011*dot(enamel,vec3(.3,.53,.17));
    }else{
        float foil;
        c=meridian(local_pos.xz+vec2(1.062,5.896),foil);
        relief=.0012*foil;
        matte=.189+.088*foil;
        METALLIC=.72*foil;
        pigment=.82;
        light=mix(.661,.342,foil);
        CLEARCOAT=.33;
        CLEARCOAT_ROUGHNESS=.16;
    }
    if(motif==1 || motif==4 || motif==5){
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
        float det=dot(dx,u);
        vec3 bump=sign(det)*(u*dFdx(relief)+v*dFdy(relief))/max(abs(det),1e-10);
        NORMAL=normalize(NORMAL-clamp(bump,vec3(-.34),vec3(.34)));
    }
    ALBEDO=c*pigment;
    EMISSION=c*light*luminance;
    ROUGHNESS=matte;
}
