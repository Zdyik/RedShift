// Offline 2D depth-averaged reference reach for the mountain springs.
// g++ -O3 -std=c++17 tools/spring_flow.cpp -o qa/liquids5/spring_flow.exe
// qa/liquids5/spring_flow.exe qa/liquids5/spring.bin
// Then run res://tests/bake_spring.gd. No native code is loaded by the game.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdlib>
#include <cstdio>
#include <vector>

namespace {
constexpr int W=128, H=240, S=W+2, N=S*(H+2);
constexpr double dx=1./32., length=H*dx, g=9.81, dry=.00008;
// Fresh water at approximately 20 C. Molecular viscosity enters the
// smooth turbulent wall law through Re. A roughness floor accounts for
// gravel that is smaller than the mesh. Neither is a visual blur radius.
constexpr double rho=998.2, mu=.0010016, sigma=.07274;
struct Q {
    double h,x,z;
    Q operator+(Q b) const {return {h+b.h,x+b.x,z+b.z};}
    Q operator-(Q b) const {return {h-b.h,x-b.x,z-b.z};}
    Q operator*(double c) const {return {h*c,x*c,z*c};}
};
struct Rock {float x,s,rx,rz,lift;};
// x, distance from source, horizontal radii and height above the bed (m).
constexpr Rock stones[]={
    {-.42f,1.11f,.24f,.27f,.25f},{.45f,1.76f,.34f,.35f,.31f},
    {-.06f,2.36f,.16f,.22f,.123f},{-.67f,2.97f,.46f,.51f,.39f},
    {.84f,3.55f,.40f,.32f,.30f},{.18f,4.06f,.23f,.39f,.245f},
    {-.45f,4.73f,.19f,.21f,.123f},{.72f,5.37f,.38f,.29f,.36f},
    {-.85f,5.68f,.27f,.40f,.28f},{-.19f,6.21f,.28f,.33f,.25f},
    {.27f,6.94f,.22f,.28f,.104f},{-.89f,7.36f,.21f,.26f,.16f}};
Q q[N],delta[N],vel[N],mean[N];
double through[H+1],integral[H+1];
double bed[N],air[N],source[N],scratch[N],drag[N],labels[N];
double sq(double t){return t*t;}
double unit(double t){return std::clamp(t,0.,1.);}
double width(double s){
    double t=1.-unit(s/length);
    return 1.38-.63*t+.38*std::sin(3.14159265*t)-.315;
}
double topography(double x,double s){
    double r=std::max(0.,(std::abs(x)-width(s))/.245);
    double rise=std::min(.72,r*r*.4);
    for(auto k:stones){
        double d=sq((x-k.x)/k.rx)+sq((s-k.s)/k.rz);
        if(d<1.) rise=std::max(rise,k.lift*std::sqrt(1.-d));
    }
    double gravel=(std::sin(13.*x+3.2*s)*std::cos(11.*s-7.*x)
                  +.53*std::sin(22.*x-19.*s)+.32*std::cos(39.*x+29.*s));
    return .026+.205*(1.-s/length)+rise+.011*gravel*unit(s)*unit(length-s);
}
Q inflow(double floor){
    double h=std::max(0.,.353-floor);
    return {h,0.,h*4.45*std::min(1.,h/.095)};
}
void prepare(){
    for(int j=0;j<=H+1;j++) for(int i=0;i<=W+1;i++){
        int k=j*S+i;
        double s=std::clamp(j-.5,.5,H-.5)*dx;
        bed[k]=topography((i-.5)*dx-2.,s);
        q[k]=inflow(bed[k]+.15*s/length);
    }
}
// Hydrostatic reconstruction at a bed step. HLL transport is shared by
// both neighbours; the unequal hydrostatic thrust is the bed reaction.
// At a constant free surface the two fluxes cancel exactly in each cell.
void face(int a,int b,bool axial,double factor){
    if(q[a].h<dry && q[b].h<dry) return;
    double ledge=std::max(bed[a],bed[b]);
    double l=std::max(0.,bed[a]+q[a].h-ledge);
    double r=std::max(0.,bed[b]+q[b].h-ledge);
    double u=axial?vel[a].z:vel[a].x, v=axial?vel[b].z:vel[b].x;
    double cl=std::sqrt(g*l),cr=std::sqrt(g*r);
    double low=std::min({0.,u-cl,v-cr}),high=std::max({0.,u+cl,v+cr});
    Q axis=axial?Q{0.,0.,1.}:Q{0.,1.,0.};
    Q fl=vel[a]*(u*l)+axis*(.5*g*l*l);
    Q fr=vel[b]*(v*r)+axis*(.5*g*r*r);
    Q jump=vel[b]*r-vel[a]*l;
    Q flux=(fl*high-fr*low+jump*(high*low))*(factor/std::max(1.e-10,high-low));
    if(axial) through[a/S]+=flux.h*dx/factor;
    delta[a]=delta[a]-flux-axis*(factor*.5*g*(sq(q[a].h)-l*l));
    delta[b]=delta[b]+flux+axis*(factor*.5*g*(sq(q[b].h)-r*r));
}
double advance(){
    for(int i=1;i<=W;i++){
        q[i]=inflow(bed[i]);
        q[(H+1)*S+i]=q[H*S+i];
    }
    double speed=1.;
    for(int k=0;k<N;k++){
        if(q[k].h>dry){
            vel[k]=q[k]*(1./q[k].h);
            speed=std::max(speed,std::abs(vel[k].x)+std::abs(vel[k].z)+2.*std::sqrt(g*q[k].h));
        }else vel[k]={1.,0.,0.};
        delta[k]={};
    }
    double dt=.41*dx/speed;
    for(int j=1;j<=H;j++) for(int i=1;i<=W;i++){
        int k=j*S+i;
        if(i<W) face(k,k+1,false,dt/dx);
        if(j==1) face(k-S,k,true,dt/dx);
        face(k,k+S,true,dt/dx);
    }
    for(int j=1;j<=H;j++) for(int i=1;i<=W;i++){
        int k=j*S+i;
        Q a=q[k]+delta[k];
        if(!std::isfinite(a.h) || a.h<-.000001 || a.h>2.) {
            std::fprintf(stderr,"Unstable depth %f at %d\n",a.h,k); std::exit(1);
        }
        if(a.h<dry) { q[k]={std::max(0.,a.h),0.,0.}; continue; }
        double v=std::sqrt(a.x*a.x+a.z*a.z)/a.h;
        double re=rho*v*a.h/mu;
        drag[k]=std::max(.0038,.0791/std::sqrt(std::sqrt(std::max(100.,re))));
        double friction=1.+dt*drag[k]*v/a.h;
        q[k]={a.h,a.x/friction,a.z/friction};
    }
    return dt;
}
double sample(const double* p,double x,double z){
    x=std::clamp(x,1.,double(W));z=std::clamp(z,0.,double(H));
    int i=int(x),j=int(z),k=i+j*S;
    double u=x-i,v=z-j;
    return (1.-v)*((1.-u)*p[k]+u*p[k+1])+v*((1.-u)*p[k+S]+u*p[k+S+1]);
}
void trace_air(){
    for(int j=1;j<=H;j++){
        double sum=0.;
        for(int i=1;i<=W;i++){
            int k=j*S+i;
            labels[k]=sum+.5*q[k].z*dx;
            sum+=q[k].z*dx;
            if(q[k].h<.006) continue;
            auto diff=[&](int d){
                Q a=q[k-d].h>.004?vel[k-d]:vel[k];
                Q b=q[k+d].h>.004?vel[k+d]:vel[k];
                return (b-a)*(.5/dx);
            };
            Q gx=diff(1),gz=diff(S);
            double squeeze=std::max(0.,-gx.x-gz.z);
            double curl=std::abs(gx.z-gz.x);
            double shear=std::sqrt(sq(gx.x-gz.z)+sq(gz.x+gx.z));
            double v2=sq(vel[k].x)+sq(vel[k].z);
            double fr=std::sqrt(v2/(g*q[k].h));
            double we=rho*v2*q[k].h/sigma;
            // Source proxy, not a measured gas-volume fraction. Compression
            // and vorticity inject entrained air, clear fast water does not.
            source[k]=unit((.069*squeeze+.017*curl+.014*shear-.039)
                       *unit(fr*.96)*unit(we/160.)*unit(q[k].h/.038));
        }
        for(int i=1;i<=W;i++) labels[j*S+i]/=std::max(.01,sum);
    }
    constexpr double dt=.006;
    for(int n=0;n<410;n++){
        for(int j=1;j<=H;j++) for(int i=1;i<=W;i++){
            int k=j*S+i;
            double a=sample(air,i-vel[k].x*dt/dx,j-vel[k].z*dt/dx);
            a=a*std::exp(-dt/.39);
            scratch[k]=q[k].h<.005?0.:a+(1.-a)*(1.-std::exp(-dt*source[k]*12.));
        }
        std::copy(scratch,scratch+N,air);
    }
}
}
int main(int argc,char** argv){
    if(argc!=2) return 2;
    prepare();
    double time=0.;
    int steps=0;
    double span=0.;
    double initial=0.,final=0.;
    while(time<54.0 && steps<42000){
        std::fill(through,through+H+1,0.);
        bool collect=time>=34.;
        if(collect && span==0.)for(int j=1;j<=H;j++)for(int i=1;i<=W;i++)initial+=dx*dx*q[j*S+i].h;
        double dt=advance();
        time+=dt;steps++;
        if(collect){
            span+=dt;
            for(int k=0;k<N;k++) mean[k]=mean[k]+q[k]*dt;
            for(int j=0;j<=H;j++) integral[j]+=through[j]*dt;
        }
    }
    if(time<54.0) return 3;
    for(int j=1;j<=H;j++)for(int i=1;i<=W;i++)final+=dx*dx*q[j*S+i].h;
    double residual=std::abs(integral[0]-integral[H]-(final-initial));
    std::printf("In %.6f, out %.6f, stored change %.6f, residual %.8g m3\n",
                integral[0],integral[H],final-initial,residual);
    if(residual>1.e-5) return 7;
    for(int k=0;k<N;k++){
        q[k]=mean[k]*(1./span);
        vel[k]=q[k].h>dry?q[k]*(1./q[k].h):Q{1.,0.,0.};
    }
    trace_air();
    std::printf("grid %d x %d, %.5f m, %d CFL steps, %.4f s\n",W,H,dx,steps,time);
    double lo=100.,hi=-1.,max_speed=0.,min_axial=0.;
    for(int j=1;j<=H;j++){
        // The conservative flux is stored on faces, not at cell centres.
        double discharge=integral[j]/span,speed=0.,foam=0.;
        for(int i=1;i<=W;i++){
            int k=j*S+i;
            if(q[k].h>.018){
                speed=std::max(speed,std::hypot(vel[k].x,vel[k].z));
                min_axial=std::min(min_axial,vel[k].z);
            }
            foam=std::max(foam,air[k]);
        }
        lo=std::min(lo,discharge); hi=std::max(hi,discharge);
        max_speed=std::max(max_speed,speed);
        if(j==1 || j%40==0)std::printf("row %3d Q %.4f m3/s, peak %.2f m/s, air %.3f\n",j,discharge,speed,foam);
    }
    std::printf("Flux spread %.3f%%, fastest %.3f, backflow %.3f m/s\n",100.*(hi-lo)/hi,max_speed,min_axial);
    if(lo<=0. || (hi-lo)/hi>.005 || max_speed>10.) return 4;
    auto f=std::fopen(argv[1],"wb");
    if(!f) return 5;
    for(int layer=0;layer<2;layer++)for(int j=1;j<=H;j++)for(int i=1;i<=W;i++){
        int k=j*S+i;
        float data[2][4]={{float(q[k].h+bed[k]),float(vel[k].x),float(vel[k].z),float(q[k].h)},
                          {float(air[k]),float(source[k]),float(labels[k]),float(bed[k])}};
        if(std::fwrite(data[layer],sizeof(float),4,f)!=4)return 6;
    }
    std::fwrite(stones,sizeof(stones),1,f);
    return std::fclose(f);
}
