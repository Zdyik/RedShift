// Offline hearth plume cache. From repo root:
// g++ -O3 -ffast-math -std=c++17 -fopenmp tools/fire/bake.cpp -o qa/fire_bake.exe
// qa/fire_bake.exe   then run res://tests/bake_fire.gd in Godot.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
#include <omp.h>
using std::sin; using std::cos;
constexpr int W=64,H=80,S=W*H,N=S*W, frames=64, steps=3, seam=12;
struct Cell {
    float u,v,w,q;
    Cell operator+(Cell b)const{return {u+b.u,v+b.v,w+b.w,q+b.q};}
    Cell operator*(float a)const{return {a*u,a*v,a*w,a*q};}
};
Cell a[N],b[N];
float p[N],p2[N],divg[N];
unsigned char atlas[N*frames];
Cell mix(Cell x, Cell y, float t){return x*(1-t)+y*t;}
Cell sample(float x,float y,float z) {
    x=std::clamp(x,0.f,W-1.01f); y=std::clamp(y,0.f,H-1.01f); z=std::clamp(z,0.f,W-1.01f);
    int i=int(x)+W*int(y)+S*int(z);
    x-=int(x); y-=int(y); z-=int(z);
    auto row=[&](int n){return mix(a[n],a[n+1],x);};
    return mix(mix(row(i),row(i+W),y),mix(row(i+S),row(i+S+W),y),z);
}
#define GRID for(int z=1;z<W-1;z++)for(int y=1;y<H-1;y++)for(int x=1;x<W-1;x++)
void advance(float t){
    // Backtrace velocity and remaining luminous fuel, buoyancy and inlet air.
    #pragma omp parallel for
    GRID{
        int i=x+W*y+S*z;
        Cell vel=a[i], c=sample(x-vel.u,y-vel.v,z-vel.w);
        float heat=std::min(1.f,c.q*3.f);
        c.u=c.u*.985f+(31.5f-x)*.00031f;
        c.w=c.w*.985f+(31.5f-z)*.00031f;
        c.v=c.v*.982f+.048f*heat+.003f;
        if(heat>0){
            float k=.058f*heat;
            c.u+=k*(sin(z*.46f+t*4)+cos(y*.37f-7*t+x*.1f));
            c.w+=k*(cos(x*.39f-6*t)+sin(y*.42f-10*t-z*.13f));
            c.v+=k*(sin(x*.51f+z*.61f-8*t)+cos(x*.23f-z*.37f+7*t));
            c.q=std::max(0.f,c.q-.0128f-.0025f*sin(z*.51f+y*.28f-t*6));
        }
        b[i]=c;
    }
    for(int j=0;j<11;j++){
        float r=j<8?19.6f+1.5f*cos(7.6f*j):8.f;
        float x0=31.5f+r*cos(j*6.2831853f/(j<8?8.f:3.f))+1.9f*sin(4*t+j);
        float z0=31.5f+r*sin(j*6.2831853f/(j<8?8.f:3.f))+1.6f*cos(3*t-j);
        float drive=.61f+.23f*cos(t*(3+j%3)+j*1.91f)+.16f*sin(9*t+2.5f*j);
        float width=2.51f+drive*3.25f;
        for(int z=int(z0)-7;z<=int(z0)+7;z++)for(int x=int(x0)-7;x<=int(x0)+7;x++)for(int y=1;y<=6;y++){
            float d=((x-x0)*(x-x0)+(z-z0)*(z-z0)+.54f*y*y)/(width*width);
            if(d>1)continue;
            Cell& c=b[x+W*y+S*z];
            c.q=std::max(c.q,(.68f+.36f*drive)*(1-d*d));
            c.v=std::max(c.v,(.51f+1.23f*drive)*(1-.7f*d));
            c.u=.16f*sin(5*t+j*2.f)-.05f*(x-x0);
            c.w=.19f*cos(7*t-j*3.f)-.05f*(z-z0);
        }
    }
    // Warm-started pressure projection, zero exterior pressure.
    #pragma omp parallel for
    GRID{
        int i=x+W*y+S*z;
        divg[i]=.5f*(b[i+1].u-b[i-1].u+b[i+W].v-b[i-W].v+b[i+S].w-b[i-S].w);
    }
    for(int it=0;it<12;it++){
        float *src=it%2?p2:p,*dst=it%2?p:p2;
        #pragma omp parallel for
        GRID{
            int i=x+W*y+S*z;
            dst[i]=(src[i-1]+src[i+1]+src[i-W]+src[i+W]+src[i-S]+src[i+S]-divg[i])*(1.f/6);
        }
    }
    #pragma omp parallel for
    GRID{
        int i=x+W*y+S*z;
        a[i]=b[i]+Cell{p[i-1]-p[i+1],p[i-W]-p[i+W],p[i-S]-p[i+S],0}*.5f;
    }
}
int main(){
    omp_set_num_threads(10);
    for(int k=-120;k<(frames+seam)*steps;k++){
        advance(6.2831853f*k/(frames*steps));
        if(k<0 || k%steps)continue;
        int f=k/steps%frames;
        float s=(f+.5f)/seam; s=s*s*(3-2*s);
        for(int z=0;z<W;z++)for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int i=x+W*y+S*z,j=x+W*(f%4)+4*W*(y+H*(f/4%4)+4*H*(z+W*(f/16)));
            float val=std::min(a[i].q,1.f)*255;
            atlas[j]=(unsigned char)(.5f+(k<frames*steps?val:val*(1-s)+atlas[j]*s));
        }
    }
    auto out=std::fopen("qa/fire_heat.bin","wb");
    if(!out) return 1;
    bool ok=std::fwrite(atlas,1,sizeof atlas,out)==sizeof atlas;
    std::fclose(out);
    return ok?0:1;
}
