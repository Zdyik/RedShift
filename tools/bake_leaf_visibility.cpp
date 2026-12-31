// Offline light transfer for Brumere's per-species mesh library.
// g++ -std=c++17 -O3 -fopenmp tools/bake_leaf_visibility.cpp -o qa/bake_leaf_visibility.exe
// After bake_leaf_light.gd -- export, run from project root, then -- pack.
// Rasterise two distinct, alpha-tested sheets per view. Do not bake a sun
// direction: direct shadows follow the deformed vertices at runtime.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <string>
#include <fstream>
#include <vector>
using namespace std;

struct V { float x,y,z; };
struct UV { float x,y; };
static float dot(V a,V b){ return a.x*b.x+a.y*b.y+a.z*b.z; }
template<typename T> void read_vec(ifstream& f,vector<T>& a,size_t n){
    a.resize(n); f.read(reinterpret_cast<char*>(a.data()),n*sizeof(T));
}
struct Mask {
    int w,h;
    vector<uint8_t> pix;
    void read(ifstream& f){
        f.read((char*)&w,4); f.read((char*)&h,4);
        if(w<1 || h<1 || w>16384 || h>16384) throw runtime_error("bad mask");
        read_vec(f,pix,w*h);
    }
    bool opaque(float u,float v)const{
        return pix[clamp(int(v*h),0,h-1)*w+clamp(int(u*w),0,w-1)]>=118;
    }
};
static Mask masks[5];
const Mask* cut(float t){
    if((t>11.5f && t<14.75f) || (t>10.1f && t<10.5f))return masks;
    if(t>7.5f && t<=10.1f)return masks+1;
    if(t>6.5f && t<7.5f)return masks+2;
    if(t>3.5f && t<4.5f)return masks+3;
    if(t>.5f && t<2.5f)return masks+4;
    return nullptr;
}
struct Pair {
    float first=-1e5f,second=-1e5f;
    void put(float z){
        if(z>first){
            if(z-first>.009f)second=first;
            first=z;
        }else if(z>second && first-z>.009f)second=z;
    }
};
struct VertexLight { float sky=0, bounce=0, near=0, layers=0; };
void bake(string path,int views){
    ifstream f(path+".mesh",ios::binary);
    f.exceptions(ios::badbit|ios::failbit);
    int n,k;
    f.read((char*)&n,4); f.read((char*)&k,4);
    if(n<1 || k<3 || n>10000000 || k>100000000 || k%3) throw runtime_error("bad mesh");
    vector<V> p,proj(n);
    vector<UV> uv,mode;
    vector<int> ids;
    read_vec(f,p,n);read_vec(f,uv,n);read_vec(f,mode,n);read_vec(f,ids,k);
    for(auto i:ids)if(i<0 || i>=n)throw runtime_error("bad index");
    vector<VertexLight> sum(n);
    vector<Pair> depth;
    float up=0,down=0;
    for(int j=0;j<views;j++){
        float y=2.f*(j+.5f)/views-1.f,r=sqrtf(1-y*y);
        float c=cosf(j*2.39996323f),s=sinf(j*2.39996323f);
        V light{c*r,y,s*r},right{-s,0,c},axis{-c*y,r,-s*y};
        float x0=1e5f,x1=-x0,y0=x0,y1=x1;
        for(int i=0;i<n;i++){
            auto q=proj[i]=V{dot(p[i],right),dot(p[i],axis),dot(p[i],light)};
            x0=min(x0,q.x);x1=max(x1,q.x);y0=min(y0,q.y);y1=max(y1,q.y);
        }
        float pitch=max(.005f,max(x1-x0,y1-y0)/1890.f);
        int w=5+int((x1-x0)/pitch),h=5+int((y1-y0)/pitch);
        depth.assign(w*h,Pair{});
        for(auto& q:proj){ q.x=2+(q.x-x0)/pitch; q.y=2+(q.y-y0)/pitch; }
        for(int i=0;i<k;i+=3){
            int a=ids[i],b=ids[i+1],d=ids[i+2];
            V A=proj[a],B=proj[b],C=proj[d];
            float bx=B.x-A.x,by=B.y-A.y,cx=C.x-A.x,cy=C.y-A.y;
            float det=bx*cy-by*cx;
            if(fabsf(det)<.02f)continue;
            float inv=1.f/det;
            int l=int(ceilf(min({A.x,B.x,C.x}))),rgt=int(max({A.x,B.x,C.x}));
            int low=int(ceilf(min({A.y,B.y,C.y}))),hi=int(max({A.y,B.y,C.y}));
            auto mask=cut(mode[a].x);
            for(int v=low;v<=hi;v++)for(int u=l;u<=rgt;u++){
                float t=((u-A.x)*cy-(v-A.y)*cx)*inv;
                float z=((v-A.y)*bx-(u-A.x)*by)*inv;
                float m=1-t-z;
                if(t<0 || z<0 || m<0)continue;
                if(mask && !mask->opaque(uv[a].x*m+uv[b].x*t+uv[d].x*z,
                                         uv[a].y*m+uv[b].y*t+uv[d].y*z))continue;
                depth[v*w+u].put(A.z*m+B.z*t+C.z*z);
            }
        }
        float weight=.6f+fabsf(y);
        if(y>0)up+=weight; else down+=weight;
        float bias=max(.012f,1.6f*pitch);
        for(int i=0;i<n;i++){
            V q=proj[i];
            Pair z=depth[int(q.y+.5f)*w+int(q.x+.5f)];
            float a=z.first-q.z,b=z.second-q.z;
            // A single sheet passes some diffuse light, stacked leaves less.
            float visibility=a<bias ? 1.f : (b<bias ? .26f : .065f);
            if(y>0)sum[i].sky+=weight*visibility;
            else sum[i].bounce+=weight*visibility;
            float closest=b>bias?b:a;
            if(closest>bias)sum[i].near+=max(0.f,1-closest/.42f);
            if(b>bias)sum[i].layers+=1;
        }
    }
    ofstream out(path+".vis",ios::binary);
    out.exceptions(ios::failbit|ios::badbit);
    for(auto q:sum){
        auto encode=[](float v){return uint8_t(clamp(int(v*255.f+.5f),0,255));};
        out.put(encode(q.sky/up)); out.put(encode(q.bounce/down));
        out.put(encode(q.near/views));
        // Reserve 0 and 1 so unbaked/default mesh channels are identifiable.
        out.put(encode(.25f+.5f*q.layers/views));
    }
    printf("%s %d vertices\n",path.c_str(),n);
}
int main(int argc,char**argv){
    string dir=argc>1?argv[1]:"qa/leaf_bake";
    int views=argc>2?stoi(argv[2]):64;
    if(views<4 || views>2048 || views%2)return 1;
    ifstream f(dir+"/masks.bin",ios::binary);
    f.exceptions(ios::badbit|ios::failbit);
    for(auto& mask:masks)mask.read(f);
    vector<string> work;
    ifstream names(dir+"/trees.txt");
    for(string key; names>>key;)work.push_back(dir+"/"+key);
    if(work.empty())return 1;
    #pragma omp parallel for schedule(dynamic) num_threads(5)
    for(int i=0;i<(int)work.size();i++)bake(work[i],views);
}
