// UV0 is in quarter cycles per metre. All relief follows the fitted mesh,
// including moving doors, nav instruments and the rotating armillary.
shader_type spatial;

uniform vec3 tint : source_color = vec3(1.);
uniform int finish = 0;
uniform int weave = 0;
uniform float luminance = 1.0;
uniform sampler2D detail_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D print_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;
varying vec3 face;

// Match PlanetCabin.SURFACES.
const int WOOD=0, METAL=1, SILK=2, SHELL=3, GLAZE=4, GLOW=5, SHADE=6;
const int PLANK=7, PARQUET=8, STONE=9, LOTUS=10, HIDE=11, TUFT=12;
const int CLOTH=13, FELT=14, VELOUR=15, TABLE=16, PORCELAIN=17, PLANET=18, QUILT=19;

float seed(vec2 q) {
    vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float field(vec2 p) {
    vec2 q=floor(p),w=fract(p);
    w=w*w*(3.-2.*w);
    return mix(mix(seed(q),seed(q+vec2(1,0)),w.x),
               mix(seed(q+vec2(0,1)),seed(q+vec2(1,1)),w.x),w.y);
}

void vertex(){
    at=VERTEX;
    face=NORMAL;
}

float line_mask(float d,float w,float aa){
    return (1.-smoothstep(w-aa,w+aa,abs(d)))*min(1.,w/aa);
}

// Soft contact at the bottoms of stationary saucers, lamps and jars. These
// small gaps are below the shadow atlas resolution at the cabin's far door.
float foot(vec2 d,float radius){
    return 1.-smoothstep(radius*.8,radius+.034,length(d));
}
float tray_ao(vec2 q){
    vec2 side=abs(q-vec2(0.,.171))-vec2(.228,.322);
    float a=1.-smoothstep(-.02,.034,max(side.x,side.y));
    a=max(a,foot(q+vec2(0.,1.22),.071));
    a=max(a,foot(q+vec2(.127,-1.41),.059));
    a=max(a,foot(q-vec2(.077,1.41),.059));
    return 1.-.61*a;
}
float cups_ao(vec2 q){
    float a=max(foot(q+vec2(.343,.076),.074),foot(q-vec2(.35,.002),.074));
    a=max(a,foot(q-vec2(.341,.825),.074));
    a=max(a,foot(q-vec2(-.33,.866),.074));
    return (1.-.66*a)*(.73+.27*smoothstep(.234,.26,abs(q.x)));
}

// Dappled reflected light between the layers of the polished shell.
// Mirror at the plate boundaries, retaining the original texture gradients.
vec3 abalone(vec2 p){
    vec2 uv=p*vec2(.633,.806);
    vec2 tile=1.-abs(fract(.5*uv)*2.-1.);
    return textureGrad(print_map,tile,dFdx(uv),dFdy(uv)).rgb;
}

void fragment(){
    vec2 p=4.*UV-vec2(0.,4.);
    vec2 q=at.xz+vec2(3.4,6.);
    float aa=max(.00032,.55*length(fwidth(p)));
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
    vec3 c=tint;
    float shine=.021;
    float r=.31;
    float metal=.0;
    float height=0.;
    float contact=1.;
    float scale=0.;
    vec2 uv=p;
    vec2 grad_x=dFdx(p),grad_y=dFdy(p);
    vec2 slant=vec2(0.);
    if(finish==WOOD || finish==PLANK || finish==TABLE){
        // Keep the long cut of the veneer along the table. Stagger deck
        // planks and select a separate stretch of the same timber for each.
        vec2 board=vec2(p.x/.197,p.y/2.145);
        board.y+=.377*floor(board.x);
        vec2 joint=abs(fract(board)-.5)*vec2(.197,2.145);
        float seam=line_mask(min(.0985-joint.x,1.0725-joint.y),.00155,aa);
        vec2 cut=vec2(.946,.524);
        uv=p*cut;
        if(finish==PLANK){
            vec2 offset=floor(board);
            uv+=fract(offset*vec2(.63,.382));
            c*=.77+.39*seed(offset);
        }else{
            seam=0.;
        }
        grad_x*=cut;
        grad_y*=cut;
        vec3 sample_c=textureGrad(detail_d,uv,grad_x,grad_y).rgb;
        float pores=textureGrad(detail_r,uv,grad_x,grad_y).r-.234;
        float grain=clamp(dot(sample_c,vec3(12.,31.,15.)),.18,2.35);
        c*=(.36+.61*grain);
        c=mix(c,c*vec3(.73,.46,.33),.82*seam);
        scale=.48;
        contact=1.-.46*seam;
        height=.000163*(grain-1.)-.0014*seam;
        r=.33+.81*pores+.15*seam;
        if(finish==TABLE){
            contact*=cups_ao(q);
            r-=.037;
        }
        CLEARCOAT=finish==PLANK?.14:.32;
        CLEARCOAT_ROUGHNESS=.286;
    }else if(finish==METAL){
        uv=p*.67;
        float oxide=texture(detail_r,uv).r;
        float scuff=texture(detail_d,uv).r;
        float patina=smoothstep(.17,.84,oxide-.21*scuff);
        c*=.79+.17*edge+.33*scuff-.19*patina;
        scale=.31;
        metal=.78;
        r=.183+.19*oxide-.045*edge;
        shine=.087+.19*edge;
    }else if(finish==PARQUET || finish==STONE){
        uv=p*(finish==STONE?.29:.448);
        float lightness=dot(texture(detail_d,uv).rgb,vec3(.23,.62,.15));
        float gloss=texture(detail_r,uv).r;
        scale=finish==STONE?.6:.81;
        float density=finish==STONE?1.93:5.4;
        c*=clamp(.23+lightness*density,.39,1.86);
        r=.182+.33*gloss;
        if(finish==STONE){
            vec3 shell=abalone(p*.46);
            c*=.476+.846*shell;
            r=.25+.14*gloss;
            metal=.13;
        }
        CLEARCOAT=.26;
        CLEARCOAT_ROUGHNESS=.28;
    }else if(finish==HIDE || finish==TUFT){
        // Match the diagonal tension lines and the actual brass buttons.
        uv=p/.656+vec2(.27,.09);
        float tone=texture(detail_d,uv).r;
        c*=.57+1.58*tone;
        scale=1.14;
        r=.188+.43*texture(detail_r,uv).r;
        if(finish==TUFT){
            vec2 cell=vec2((at.z+7.968)/.164,(at.y-4.433)/.126);
            vec2 crease=abs(sin(1.5707963*vec2(cell.x-cell.y,cell.x+cell.y)));
            float d=min(crease.x,crease.y);
            float fold=exp(-19.*d*d);
            float pull=exp(-3.1*dot(crease,crease));
            float thread=line_mask(d-.075,.009,aa*14.);
            thread*=smoothstep(-.21,.17,cos((cell.x+cell.y*.33)*94.25));
            thread*=1.-smoothstep(.0007,.0035,aa);
            contact=(1.-.57*fold)*(1.-.69*pull);
            c=mix(c,vec3(.51,.19,.061),.39*thread);
            height=-.0021*fold+.00072*thread;
            r+=.11*fold;
        }
        CLEARCOAT=.19;
        CLEARCOAT_ROUGHNESS=.33;
    }else if(finish==SHELL){
        vec3 layer=abalone(p);
        float film=dot(layer,vec3(.72,.49,.41));
        vec3 prism=.5+.5*cos(6.7*film+6.1*edge+vec3(.45,2.5,5.6));
        c*=mix(vec3(.18)+1.03*layer,prism,.19);
        c+=.058*edge*prism;
        shine=.054+.14*edge;
        height=.00058*film;
        r=.286-.071*layer.g;
        metal=.19;
        CLEARCOAT=.51;
        CLEARCOAT_ROUGHNESS=.21;
    }else if(finish==GLAZE || finish==PORCELAIN){
        if(finish==PORCELAIN){
            // Two wraps of cobalt transfer under clear glaze. Repeat the
            // river scene around the turned foot instead of planar projection.
            bool vase=q.y<-.7;
            vec2 v=q-vec2(0.,vase?-1.22:.171);
            float angle=atan(v.y,v.x)/3.14159265;
            float h=vase?(at.y-4.853)/.227:(at.y-4.9)/.092;
            vec2 paper=vec2(angle+.33,1.-clamp(h,.001,.999));
            vec3 ink=texture(print_map,paper).rgb;
            float paint=(1.-smoothstep(.035,.545,ink.g))*smoothstep(0.,.14,h)*(1.-smoothstep(.83,1.,h));
            c=mix(c,vec3(.01,.063,.198),paint*.968);
        }
        r=.213;
        CLEARCOAT=.61;
        CLEARCOAT_ROUGHNESS=.16;
    }else if(finish==PLANET){
        vec3 n=normalize(face);
        vec2 lat=vec2(n.x+n.z*.46,n.y);
        float swirl=field(lat*5.3)+.38*field(lat*14.7)+.163*field(lat*32.);
        float band=sin(49.*(n.y+.127*swirl)+3.8*swirl);
        if(tint.r>.9){
            c=mix(vec3(.97,.31,.026),vec3(1.,.911,.494),smoothstep(.15,1.39,swirl));
            shine=1.784;
        }else if(tint.r>.42){
            c=mix(vec3(.46,.142,.038),vec3(.99,.89,.642),.443+.31*band+.19*swirl);
            shine=.195;
        }else{
            c=mix(vec3(.018,.07,.185),vec3(.07,.636,.674),smoothstep(.48,.767,swirl));
            c=mix(c,vec3(.856,.991,1.),smoothstep(.83,1.13,swirl+.23*band));
            shine=.227;
        }
        c+=vec3(.115,.198,.291)*edge;
        r=.35;
    }else if(finish==GLOW){
        shine=2.27*luminance;
        c*=.62;
    }else{
        uv=p*((finish==VELOUR || finish==FELT)?2.41:1.76);
        float weft=texture(detail_r,uv).r;
        scale=.61;
        c*=.76+.36*weft;
        RIM=.2;
        RIM_TINT=.65;
        r=.52+.32*weft;
        if(finish==LOTUS){
            // One repeat across the wide seat pad, and four along the runner.
            vec2 bolt=vec2(q.x,.5-q.y)/.985+vec2(.5,.5);
            if(at.y<4.6){
                bolt.x=(q.x-sign(q.x)*1.15)/.7+.5;
                bolt.y=1.-q.y/.988;
            }
            vec3 silk=texture(print_map,bolt).rgb;
            float gold=smoothstep(.085,.46,silk.r)*smoothstep(.06,.24,silk.g);
            c=silk*vec3(.97,1.17,1.27)+tint*.125;
            r-=.32*gold;
            metal=.34*gold;
            height=.00067*dot(silk,vec3(.63,.61,.32));
            if(at.y>4.7) contact=tray_ao(q);
        }else if(finish==CLOTH || finish==FELT){
            vec2 d=vec2(abs(q.x),q.y-sign(q.y)*1.015);
            if(finish==CLOTH){
                float dist=min(.64-d.x,.929-abs(d.y));
                float inset=line_mask(dist-.037,.0025,aa)+line_mask(dist-.046,.001,aa);
                float weave_light=field(p*356.);
                float roll=field(p*vec2(21.,5.3));
                c*=.731+.19*weave_light+.184*roll;
                float hem=line_mask(dist-.069,.0018,aa);
                hem*=.51+.49*sin(220.*(q.y+q.x));
                c=mix(c,vec3(.142,.073,.031),.65*inset+.55*hem);
                height=.00034*weave_light+.0021*roll-.00052*inset;
                scale=.94;
                float a=max(foot(d-vec2(.269,.342),.072),foot(d-vec2(.391,0.),.117));
                float knife=length(max(abs(d-vec2(.391,sign(d.y)*.207))-vec2(.127,.009),vec2(0.)));
                contact=1.-.53*max(a,1.-smoothstep(0.,.014,knife));
            }else{
                float lace=line_mask(abs(sin(45.*q.y))-.69,.08,aa*45.)*line_mask(d.x-.098,.006,aa);
                c+=vec3(.235,.147,.049)*lace;
                height=.00063*lace;
                contact=1.-.65*foot(d,.109);
                scale=.78;
            }
        }else if(finish==QUILT){
            // Crew props are combined in the ship frame with mixed UV scales.
            // Wrap the ticking continuously over the foot of the berth.
            vec2 cloth=at.xz+vec2(-.617,.37)*at.y;
            uv=cloth*2.15;
            float width=max(.0005,.56*length(fwidth(cloth)));
            vec2 cell=vec2(cloth.x+cloth.y,cloth.x-cloth.y);
            if(weave==0){
                vec3 flowers=texture(print_map,cloth*.936).rgb;
                c=mix(c,flowers,.54);
            }else if(weave==1){
                // Worsted plaid under the diagonal quilting.
                vec2 w=abs(fract(cloth*3.1)-.5);
                c*=.74+.28*step(.23,w.x)+.22*step(.23,w.y);
                c=mix(c,vec3(.38,.216,.116),.49*line_mask(min(w.x,w.y),.011,width*3.1));
            }else{
                cell=cloth+vec2(.043*sin(cloth.y*16.),.027*sin(cloth.x*18.));
                c*=1.+.13*cos(cell.y*49.);
            }
            vec2 lace=abs(fract(cell*4.82)-.5);
            float hem=line_mask(min(lace.x,lace.y),.021,width*5.);
            c*=1.-.41*hem;
            height=.0064*sqrt(lace.x*lace.y)-.00067*hem;
            r=.82;
        }else if(finish==VELOUR){
            scale=.82;
            c*=.8+.4*field(p*44.);
            RIM=.54;
            RIM_TINT=.74;
        }else if(finish==SHADE){
            float rib=.955+.045*sin(193.*at.y);
            float pulp=field(p*61.)+.4*field(p*178.);
            c*=.79+.262*pulp;
            if(tint.g>tint.r && tint.g>tint.b){
                c*=vec3(.54,.73,.66)*(.76+.34*field(p*23.));
            }
            c*=rib;
            shine=(1.12-.42*edge)*luminance;
            r=.51;
        }else{
            // Tone-on-tone weave on wall silk, carpets and drapery.
            vec2 g=vec2(p.x+p.y,p.x-p.y)*3.82;
            vec2 a=abs(fract(g)-.5);
            float stitch=line_mask(max(a.x,a.y)-.366,.016,aa*5.);
            c*=1.+stitch*.134;
            height=.00024*stitch;
        }
    }
    // Combine the scan's tangent normals with the actual height of the
    // stitching, gold thread and joints. Heights are in ship metres.
    if(scale>0.){
        if(finish!=PLANK && finish!=WOOD && finish!=TABLE){
            grad_x=dFdx(uv);
            grad_y=dFdy(uv);
        }
        slant=(textureGrad(detail_n,uv,grad_x,grad_y).rg*2.-1.)*scale;
    }
    vec3 a=cross(dFdy(VERTEX),NORMAL),b=cross(NORMAL,dFdx(VERTEX));
    float det=dot(dFdx(VERTEX),a);
    vec3 slope=(a*dFdx(height)+b*dFdy(height))*sign(det)/max(abs(det),1e-10);
    NORMAL=normalize(NORMAL+TANGENT*slant.x+BINORMAL*slant.y-clamp(slope,vec3(-.52),vec3(.52)));
    ALBEDO=c*contact;
    ROUGHNESS=clamp(r,.135,.94);
    METALLIC=metal;
    EMISSION=c*shine*contact;
    AO=contact;
}
