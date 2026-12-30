// Offline companion to berth_ao.gd. A tile represents one flat receiver in metres.
// Project the triangles onto it from cosine-weighted directions, retaining the
// nearest blocker for each ray. The normals on open decorative meshes can face
// either way. Tessellation and overlapping surfaces must not multiply the shade.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <vector>

struct Point { float x, y, z; };
struct Tile { int x, y, w, h; float left, top, width, depth, radius; int count; };
static_assert(sizeof(Point)==12 && sizeof(Tile)==40);

static void bake(const Tile& t, const std::vector<Point>& mesh, std::vector<uint8_t>& out, int pitch) {
    constexpr int rays=384;
    const float sx=t.w/t.width, sy=t.h/t.depth;
    std::vector<float> sum(t.w*t.h), depth(sum.size());
    for (int s=0;s<rays;++s) {
        float u=(s+.5f)/rays, v=s*2.39996323f;
        float elevation=std::sqrt(1-u), limit=t.radius*elevation;
        float dx=std::sqrt(u)*std::cos(v)/elevation, dz=std::sqrt(u)*std::sin(v)/elevation;
        auto project=[&](Point a) {
            return Point{(a.x-t.left-a.y*dx)*sx-.5f,(a.z-t.top-a.y*dz)*sy-.5f,a.y};
        };
        std::fill(depth.begin(),depth.end(),limit);
        for (int i=0;i<t.count;i+=3) {
            auto a=project(mesh[i]), b=project(mesh[i+1]), c=project(mesh[i+2]);
            if (std::min({a.z,b.z,c.z})>=limit || std::max({a.z,b.z,c.z})<0) continue;
            int l=std::max(0,int(std::ceil(std::min({a.x,b.x,c.x}))));
            int r=std::min(t.w-1,int(std::floor(std::max({a.x,b.x,c.x}))));
            int top=std::max(0,int(std::ceil(std::min({a.y,b.y,c.y}))));
            int end=std::min(t.h-1,int(std::floor(std::max({a.y,b.y,c.y}))));
            if(l>r || top>end) continue;
            float bx=b.x-a.x, by=b.y-a.y, cx=c.x-a.x, cy=c.y-a.y;
            float det=bx*cy-by*cx;
            if (std::abs(det)<1e-7f) continue;
            float inv=1/det;
            for (int y=top;y<=end;++y) {
                for (int x=l;x<=r;++x) {
                    float j=((x-a.x)*cy-(y-a.y)*cx)*inv;
                    float k=((y-a.y)*bx-(x-a.x)*by)*inv;
                    if (j<0 || k<0 || j+k>1) continue;
                    float d=a.z+j*(b.z-a.z)+k*(c.z-a.z);
                    float& h=depth[y*t.w+x];
                    if (d>=0 && d<h) h=d;
                }
            }
        }
        for (size_t i=0;i<sum.size();++i) {
            float d=depth[i]/limit, visibility=1-d*d;
            sum[i]+=visibility*visibility;
        }
    }
    // Leave a gutter in every tile for trilinear filtering.
    for(int y=0;y<t.h;++y) for(int x=0;x<t.w;++x) {
        int edge=std::min({x,y,t.w-1-x,t.h-1-y});
        float weight=std::clamp((edge-3)/12.f,0.f,1.f);
        out[(y+t.y)*pitch+t.x+x]=uint8_t(std::round(sum[y*t.w+x]*(255.f/rays)*weight));
    }
}
int main(int argc,char** argv) {
    if (argc!=3) return 1;
    std::ifstream file(argv[1],std::ios::binary);
    int dim[2];
    if(!file.read(reinterpret_cast<char*>(dim),sizeof(dim))) return 2;
    for(int size:dim) if(size<=0 || size>4096) return 2;
    std::vector<uint8_t> data(dim[0]*dim[1]);
    while(file.peek()!=EOF) {
        Tile t;
        if(!file.read(reinterpret_cast<char*>(&t),sizeof(t)) || t.count<3 || t.count%3 || t.count>10000000 ||
           t.x<0 || t.y<0 || t.w<=0 || t.h<=0 || t.w>dim[0] || t.h>dim[1] ||
           t.x>dim[0]-t.w || t.y>dim[1]-t.h || t.width<=0 || t.depth<=0 || t.radius<=0) return 3;
        std::vector<Point> mesh(t.count);
        if(!file.read(reinterpret_cast<char*>(mesh.data()),sizeof(Point)*mesh.size())) return 4;
        bake(t,mesh,data,dim[0]);
    }
    return std::ofstream(argv[2],std::ios::binary).write(reinterpret_cast<char*>(data.data()),data.size()) ? 0 : 5;
}
