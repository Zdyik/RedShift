// Build in qa/evidence/photo with TinyBVH 1.6.8 (MIT), outside the runtime.
// c++ -std=c++17 -O3 -march=native -fopenmp -I. ../../../tools/suite_light.cpp -o suite_light
// See VISUAL_REVIEW.md for the pinned header and Godot export/pack commands.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdint>
#include <fstream>
#include <stdexcept>
#include <vector>
#define TINYBVH_IMPLEMENTATION
#define NO_DOUBLE_PRECISION_SUPPORT
#ifndef __has_builtin
#define __has_builtin(x) 0
#endif
#include <tiny_bvh.h>
using namespace tinybvh;
using V = bvhvec3;
using Q = bvhvec4;
constexpr int W=76, H=40, D=60, N=W*H*D;
constexpr float pitch=.09f;
const V lo(W*.5f*pitch,0.f,D*.5f*pitch);
static_assert(sizeof(V)==12 && sizeof(Q)==16);
float sat(float x){return std::clamp(x,0.f,1.f);}
float dist(V x){return std::sqrt(tinybvh_dot(x,x));}
V xyz(Q q){return V(q.x,q.y,q.z);}
V point(int i){return V(i%W+.5f,(i/W)%H+.5f,i/(W*H)+.5f)*pitch-lo;}
int cell(int x,int y,int z){
    return std::clamp(x,0,W-1)+W*(std::clamp(y,0,H-1)+H*std::clamp(z,0,D-1));
}
int indexOf(V p){
    p=(p+lo)*(1.f/pitch);
    return cell(int(p.x),int(p.y),int(p.z));
}
template<class T> std::vector<T> read(std::ifstream& in,unsigned n){
    if(n>10000000)throw std::runtime_error("Invalid element count");
    std::vector<T> a(n);
    if(n && !in.read((char*)a.data(),n*sizeof(T)))throw std::runtime_error("Short mesh");
    return a;
}
struct Scene {
    std::vector<Q> vertices, pendants;
    std::vector<V> albedo,normals;
    BVH bvh;
    void load(const char* path){
        std::ifstream in(path,std::ios::binary);
        if(!in)throw std::runtime_error(path);
        pendants=read<Q>(in,read<unsigned>(in,1)[0]);
        while(in.peek()!=EOF){
            auto sizes=read<unsigned>(in,3);
            auto v=read<V>(in,sizes[0]);
            auto ids=read<unsigned>(in,sizes[1]);
            auto colors=read<Q>(in,sizes[2]);
            unsigned end=ids.empty()?v.size():ids.size();
            for(unsigned i=0;i+2<end;i+=3){
                unsigned j=ids.empty()?i:ids[i];
                V a=v.at(j), b=v.at(ids.empty()?i+1:ids[i+1]), c=v.at(ids.empty()?i+2:ids[i+2]);
                V axis=tinybvh_cross(b-a,c-a);
                if(tinybvh_dot(axis,axis)<1e-14f)continue;
                vertices.emplace_back(a,0); vertices.emplace_back(b,0); vertices.emplace_back(c,0);
                normals.push_back(tinybvh_normalize(axis));
                // Vertex paint is sRGB. Imported textured upholstery uses a neutral average.
                V col=colors.empty()?V(.59f,.56f,.52f):xyz(colors.at(j));
                albedo.push_back(col*col*.79f+V(.022f));
            }
        }
        if(vertices.empty())throw std::runtime_error("Empty suite");
        bvh.Build(vertices.data(),unsigned(albedo.size()));
    }
    // Finite ceiling diffuser and paper lanterns. Stop before the emissive
    // envelope, otherwise every sample inside the paper would be occluded.
    float visibility(V p) const {
        float visible=0,total=0;
        auto source=[&](V light,float radius,float energy){
            V delta=light-p;
            float r=dist(delta);
            float w=energy/(.48f+r*r);
            total+=w;
            if(r<=radius+.002f || !bvh.IsOccluded(Ray(p,delta,r-radius)))visible+=w;
        };
        for(int j=0;j<9;j++)source(V((j-4)*.656f,3.34f,-.27f),.016f,1.f);
        for(Q lamp:pendants)source(xyz(lamp),lamp.w*1.26f,3.05f);
        return visible/total;
    }
};
void bake(int id){
    char file[100];
    std::snprintf(file,sizeof(file),"suite_%02d.mesh",id);
    Scene scene;
    scene.load(file);
    std::vector<float> light(N);
    std::vector<Q> field(N);
    std::vector<uint8_t> packed(N*4);
    #pragma omp parallel for schedule(dynamic,256) num_threads(6)
    for(int i=0;i<N;i++)light[i]=scene.visibility(point(i));
    // Integrate first-hit reflectance weighted by the cosine and the visibility
    // of the ceiling light on that face. Escape rays see the pale room envelope.
    constexpr int rays=32;
    V directions[rays];
    for(int j=0;j<rays;j++){
        float y=(j+.5f)*2/rays-1, r=std::sqrt(1-y*y), phi=j*2.39996323f;
        directions[j]=V(r*std::sin(phi),y,r*std::cos(phi));
    }
    #pragma omp parallel for schedule(dynamic,128) num_threads(6)
    for(int i=0;i<N;i++){
        V p=point(i), bounce(0.f);
        float openness=0.f;
        unsigned seed=uint32_t(i)*2654435761u;
        float phase=float(seed>>8)*3.74507e-7f, c=std::cos(phase), s=std::sin(phase);
        for(auto d:directions){
            V v(c*d.x-s*d.z,d.y,s*d.x+c*d.z);
            Ray ray(p,v,3.8f);
            scene.bvh.Intersect(ray);
            float t=ray.hit.t;
            openness+=1.f-std::exp(-2.55f*t);
            if(t>=3.8f){
                bounce=bounce+V(.144f,.14f,.135f);
                continue;
            }
            unsigned j=ray.hit.prim;
            V n=scene.normals[j];
            if(tinybvh_dot(n,v)>0)n=-n;
            V q=p+v*t+n*.072f;
            V l=V(0,3.32f,-.27f)-q;
            float cosTheta=std::max(0.f,tinybvh_dot(n,l)/std::max(.01f,dist(l)));
            float reflected=.11f+(.20f+.8f*cosTheta)*light[indexOf(q)];
            bounce=bounce+scene.albedo[j]*reflected;
        }
        field[i]=Q(bounce*(1.f/rays),light[i]*.73f+.27f*openness/rays);
    }
    // Small bilateral filter. Avoid averaging a dark under-shelf probe across
    // a solid board into its bright neighbour above it.
    for(int i=0;i<N;i++){
        Q a=field[i];
        float weight=0;
        V rgb(0.f);
        float visibility=0.f;
        for(int dz=-1;dz<=1;dz++)for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
            Q b=field[cell(i%W+dx,(i/W)%H+dy,i/(W*H)+dz)];
            float diff=b.w-a.w;
            float w=1.f/(1+dx*dx+dy*dy+dz*dz+14.f*diff*diff);
            rgb=rgb+xyz(b)*w; visibility+=b.w*w; weight+=w;
        }
        auto u8=[](float v){return uint8_t(255*sat(v)+.5f);};
        for(int k=0;k<3;k++)packed[4*i+k]=u8(rgb[k]*2.25f/weight);
        packed[4*i+3]=u8(visibility/weight);
    }
    std::snprintf(file,sizeof(file),"suite_%02d.rgba",id);
    if(!std::ofstream(file,std::ios::binary).write((char*)packed.data(),packed.size()))throw std::runtime_error(file);
    std::printf("%s: %zu triangles, %zu pendants\n",file,scene.albedo.size(),scene.pendants.size());
    std::fflush(stdout);
}
int main(int argc,char** argv){
    if(argc==1)for(int i=0;i<13;i++)bake(i);
    else for(int j=1;j<argc;j++)bake(std::atoi(argv[j]));
}
