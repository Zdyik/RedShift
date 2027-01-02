// Offline surface nets for the broken undercliffs of Taixu. Units: metres.
// g++ -std=c++17 -O3 tools/taixu_granite.cpp -o qa/keel.exe
// qa/keel.exe qa/keel.bin   -> godot --headless --path game -s res://tests/bake_taixu_granite.gd
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdint>
#include <vector>

namespace {
using namespace std;
struct V {
    float x,y,z;
    V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
    V operator*(float f)const{return {x*f,y*f,z*f};}
    float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
    V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
    float len()const{return sqrtf(dot(*this));}
    V unit()const{return (*this)*(1/max(1.e-8f,len()));}
};
constexpr float step=.495f;
constexpr int X=121,Y=145,Z=X,S=X*Y,N=S*Z;
constexpr V offset={-step*(X/2),-step*(Y-4),-step*(Z/2)};
V pos(int i){return offset+V{float(i%X),float(i/X%Y),float(i/S)}*step;}
float clamp1(float t){return clamp(t,0.f,1.f);}
float smooth(float t){t=clamp1(t);return t*t*(3-2*t);}
float mix(float a,float b,float t){return a+(b-a)*t;}
float sq(float t){return t*t;}
float blend(float a,float b,float k){return min(a,b)-.25f*k*sq(max(0.f,1-fabsf(a-b)/k));}
uint32_t hash32(uint32_t x){
    x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; return x^(x>>16);
}
constexpr uint32_t dy=0x7efefefdu,dz=0x4cf5ad43u;
float hash1(uint32_t x){return float(hash32(x)>>8)*(2.f/16777216.f)-1.f;}
float noise(float x,float y,float z){
    int i=int(floorf(x)),j=int(floorf(y)),k=int(floorf(z));
    float u=smooth(x-i),v=smooth(y-j),w=smooth(z-k);
    uint32_t h=uint32_t(i)+dy*j+dz*k;
    auto row=[u](uint32_t h){return mix(hash1(h),hash1(h+1),u);};
    return mix(mix(row(h),row(h+dy),v),mix(row(h+dz),row(h+dz+dy),v),w);
}
// Intersecting feet break at different bedding planes, not a common apex.
// x / z centre, two half-widths, depth and azimuth.
struct Buttress {
    float x,z,w,r,h,yaw;
};
constexpr Buttress faults[][10]={
 {{-3,-2,9,10,49,.24},{6,-5,7,8,42,.24},{7,6,6,7,36,.35},{-8,8,7,5,30,.36},
  {-14,-3,5,7,25,.42},{-13,-11,6,5,34,.49},{-4,15,5,5,23,-.19},{15,3,5,7,21,.24},
  {1,-16,7,5,26,.25},{-15,10,4,4,30,.43}},
 {{4,0,9,9,35,-.52},{-8,-2,6,9,42,-.62},{-12,6,5,6,27,-.64},{13,-3,6,7,24,-.68},
  {1,12,9,6,30,-.72},{-4,-14,7,5,24,-.47},{-14,-7,5,6,23,-.46},{16,6,4,5,18,-.37},
  {11,-12,6,5,28,-.48},{-9,14,6,5,19,-.36}},
 {{-1,4,8,9,39,.85},{8,-4,7,9,47,.69},{-6,-7,6,8,35,.91},{-13,2,6,9,27,.73},
  {5,14,6,5,24,.74},{15,-1,4,6,34,.81},{-2,-16,6,4,18,.63},{-14,-9,4,6,20,.81},
  {12,10,5,8,19,.71},{-11,13,4,7,30,.66}}};
struct Field {
    int form;
    struct Joint {float c,s;};
    Joint cuts[10];
    Field(int f):form(f){
        for(int i=0;i<10;i++){
            float a=faults[form][i].yaw;
            cuts[i]={cosf(a),sinf(a)};
        }
    }
    float value(V p) const {
        float depth=-p.y*1.63f, radius=p.x*p.x+p.z*p.z;
        if(depth<.8f || radius>sq(28.5f)||depth>61 || (depth>35 && radius>sq(24.f)))return 3.f;
        float seed=form*131.43f;
        float widen=1-.086f*smooth((depth-8)*.073f);
        float x=p.x*widen + depth*(form==0?.067f:-.095f);
        float z=p.z*widen-depth*(form==1?.055f:-.068f);
        float dip=depth+.34f*x-.46f*z;
        float fracture=noise(x*.072f+seed,z*.063f,depth*.061f+7);
        float shelf=noise(x*.088f,z*.101f,dip*.25f+seed);
        float slip=noise(x*.035f,z*.057f+seed,dip*.21f+27);
        float a=x+1.28f*fracture+.43f*shelf+1.07f*slip;
        float b=z+1.12f*noise(x*.14f,z*.12f,depth*.049f+seed)+.68f*shelf-.94f*slip;
        float cap=depth+fracture*2-11.3f;
        float body=max(cap,sqrtf(a*a+b*b)+.24f*depth-24.6f);
        float h=dip+2.92f*fracture+1.29f*shelf;
        for(int i=0;i<10;i++){
            Buttress q=faults[form][i];
            float u=a-q.x,v=b-q.z,c=cuts[i].c,s=cuts[i].s;
            float end=h-q.h;
            // Asymmetric headwall bevels, broad shelves terminating in
            // unequal scallops. The two joints dip through each other.
            float wear=.31f*smooth((end+11)*.10f)+.14f*smooth((depth-8)*.085f);
            float dx=fabsf(c*u+s*v)-q.w*(1-wear);
            float dz=fabsf(c*v-s*u)-q.r*(1-.56f*wear);
            float edge=-blend(-dx,-dz,1.86f);
            float block=-blend(-edge,-end,2.43f);
            body=blend(body,block,.94f);
        }
        // Individual fins share a joint field and a steeper set of faults.
        float steep=noise(a*.176f,b*.208f+seed,h*.039f);
        float cleft=1-smooth(fabsf(steep+.087f)*5.83f);
        float band=1-smooth(fabsf(slip-.24f)*6.91f);
        float scar=noise(a*.61f,h*.24f+seed,b*.56f);
        float chipped=noise(x*1.12f,depth*.87f,z*.96f);
        body+=1.06f*steep+.35f*shelf+.39f*scar+.21f*chipped;
        body+=cleft*(1.04f+.87f*fracture)+band*(1.45f+.67f*steep);
        float limit=21.72f+3.12f*smooth((depth-1.5f)*.23f)+1.62f*smooth((depth-9)*.09f)+1.38f*fracture;
        return max({body,2.71f-depth,sqrtf(radius)-limit});
    }
};

struct Pack {
    vector<float> field;
    vector<int> cell;
    vector<V> points,normals;
    vector<float> masks;
    vector<uint32_t> faces;
    void solid(){
        // Reject disconnected pebbles and fill interior bubbles.
        vector<unsigned char> seen(N);
        vector<int> todo;
        auto flood=[&](int start,int mark){
            todo.clear();
            todo.push_back(start); seen[start]=mark;
            for(size_t j=0;j<todo.size();j++){
                int i=todo[j];
                for(int k:{1,-1,X,-X,S,-S}){
                    int l=i+k;
                    if(l>=0 && l<N && !seen[l] && (field[l]<0)==(mark==1)){
                        todo.push_back(l); seen[l]=mark;
                    }
                }
            }
        };
        flood((Z/2)*S+(Y-20)*X+X/2,1);
        for(int i=0;i<N;i++)if(!seen[i] && field[i]<0)field[i]=.19f;
        flood(0,2);
        for(int i=0;i<N;i++)if(!seen[i])field[i]=-.19f;
    }
    bool cuts(int i,int j){return (field[i]<0)!=(field[j]<0);}
    // A checkerboard face crossed four times would connect the same two
    // net vertices twice. Resolve it in the volume before extracting edges.
    bool repair(){
        bool changed=false;
        for(int i=0;i<N-S-X-1;i++){
            for(auto d:{pair<int,int>{1,X},{X,S},{S,1}}){
                int b=i+d.first,c=i+d.second,e=b+d.second;
                if(cuts(i,e)||cuts(b,c)||!cuts(i,b))continue;
                int j=field[i]>0?(field[i]<field[e]?i:e):(field[b]<field[c]?b:c);
                field[j]=-.08f;
                changed=true;
            }
        }
        return changed;
    }
    int vertex(int i){
        if(cell[i]>=0)return cell[i];
        int n=0; V center={};
        for(int j:{i,i+1,i+X,i+X+1,i+S,i+S+1,i+S+X,i+S+X+1}){
            for(int d:{1,X,S}){
                if((d==1 ? (j-i)%X : d==X ? (j-i)/X%Y : (j-i)/S) || !cuts(j,j+d))continue;
                V q=pos(j);
                float t=field[j]/(field[j]-field[j+d]);
                center=center+q+(pos(j+d)-q)*t;
                n++;
            }
        }
        if(!n)abort();
        cell[i]=int(points.size());
        points.push_back(center*(.93f/n)+(pos(i)+V{.5f,.5f,.5f}*step)*.07f);
        normals.push_back({});
        return cell[i];
    }
    void tri(int a,int b,int c){
        faces.insert(faces.end(),{uint32_t(a),uint32_t(b),uint32_t(c)});
        V n=(points[c]-points[a]).cross(points[b]-points[a]);
        for(int k:{a,b,c})normals[k]=normals[k]+n;
    }
    void quad(int i,int axis,int u,int v){
        if(!cuts(i,i+axis))return;
        if(field[i]<0)swap(u,v);
        int a=vertex(i),b=vertex(i-u),c=vertex(i-u-v),d=vertex(i-v);
        if((points[a]-points[c]).len()<(points[b]-points[d]).len()){
            tri(a,b,c);tri(a,c,d);
        }else{
            tri(a,b,d);tri(b,c,d);
        }
    }
    bool blocked(V p){
        V uv=(p-offset)*(1/step);
        int x=int(uv.x+.5f),y=int(uv.y+.5f),z=int(uv.z+.5f);
        if(x<0||x>=X||y<0||y>=Y||z<0||z>=Z)return false;
        return field[x+X*y+S*z]<0;
    }
    void shade(){
        // Diffuse visibility integrated over the outward hemisphere.
        // Short-range self-occlusion survives the loss of shadow map texels.
        V rays[64];
        for(int r=0;r<64;r++){
            float v=(r+.5f)/32-1,w=sqrtf(1-v*v);
            rays[r]={cosf(2.39996f*r)*w,v,sinf(2.39996f*r)*w};
        }
        for(size_t i=0;i<points.size();i++){
            V n=normals[i].unit(),p=points[i]; normals[i]=n;
            float total=0,open=0;
            for(V r:rays){
                float weight=n.dot(r);
                if(weight<=0)continue;
                total+=weight;
                float exposure=1.f;
                for(float t=.62f;t<19;t*=1.47f){
                    if(blocked(p+n*.21f+r*t)){
                        exposure=.06f+.59f*smooth(t/18);break;
                    }
                }
                open+=weight*exposure;
            }
            masks.push_back(open/max(.001f,total));
            float seep=.47f+.41f*noise(p.x*.21f,p.z*.19f,p.y*.041f)+.20f*noise(p.x*.042f,p.z*.07f,p.y*.043f);
            masks.push_back(clamp1(seep));
        }
    }
    void write(FILE *out){
        uint32_t counts[]={uint32_t(points.size()),uint32_t(faces.size())};
        printf("%u vertices, %u triangles\n",counts[0],counts[1]/3);
        fwrite(counts,4,2,out);
        fwrite(points.data(),sizeof(V),points.size(),out);
        fwrite(normals.data(),sizeof(V),normals.size(),out);
        fwrite(masks.data(),4,masks.size(),out);
        fwrite(faces.data(),4,faces.size(),out);
    }
    void build(int k){
        Field source(k);
        field.resize(N); cell.resize(N,-1);
        for(int i=0;i<N;i++)field[i]=source.value(pos(i));
        solid();
        while(repair())solid();
        for(int i=0;i<N-S;i++){
            quad(i,1,X,S);
            quad(i,X,S,1);
            quad(i,S,1,X);
        }
        shade();
    }
};
}
int main(int argc,char **argv){
    FILE *out=argc==2?fopen(argv[1],"wb"):nullptr;
    if(!out)return 1;
    for(int i=0;i<3;i++){
        Pack mesh; mesh.build(i); mesh.write(out);
    }
    return fclose(out);
}
