// Works out how much light reaches each corner of a building from its own signs, lamps and lit rooms, with two
// bounces, so that the game only has to look it up. Called from mason.py through ctypes. No dependencies.
#include <cmath>
#include <cstdint>
#include <cstring>
#include <vector>
#include <thread>
#include <atomic>
#include <algorithm>
struct V{float x,y,z;}; static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};} static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};} static V operator*(V a,float s){return{a.x*s,a.y*s,a.z*s};} static V operator*(V a,V b){return{a.x*b.x,a.y*b.y,a.z*b.z};}
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};} static V norm(V a){float l=sqrtf(dot(a,a));return l>1e-12f?a*(1/l):V{0,1,0};}
static V vmin(V a,V b){return{std::min(a.x,b.x),std::min(a.y,b.y),std::min(a.z,b.z)};} static V vmax(V a,V b){return{std::max(a.x,b.x),std::max(a.y,b.y),std::max(a.z,b.z)};}
struct Tri{V a,e1,e2,n;}; struct Node{V lo;int left;V hi;int count;};
struct Scene{std::vector<Tri> t;std::vector<int> id;std::vector<Node> nodes;const float*alb;const float*emi;std::vector<int> lit;std::vector<float> cdf;float power=0;};
struct Rng{uint64_t s;float f(){s^=s<<13;s^=s>>7;s^=s<<17;return (float)((s>>40)*(1.0/16777216.0));}};
static void build(Scene&S,int n){
	std::vector<V> lo(n),hi(n),c(n); for(int i=0;i<n;i++){Tri&t=S.t[i];V b=t.a+t.e1,d=t.a+t.e2;lo[i]=vmin(t.a,vmin(b,d));hi[i]=vmax(t.a,vmax(b,d));c[i]=(lo[i]+hi[i])*.5f;}
	S.id.resize(n);for(int i=0;i<n;i++)S.id[i]=i;S.nodes.reserve(n*2);S.nodes.push_back({{0,0,0},0,{0,0,0},n});
	struct J{int node,b,e;};std::vector<J> st{{0,0,n}};
	while(!st.empty()){J j=st.back();st.pop_back();V L{1e9,1e9,1e9},H{-1e9,-1e9,-1e9},cl=L,ch=H;for(int i=j.b;i<j.e;i++){int k=S.id[i];L=vmin(L,lo[k]);H=vmax(H,hi[k]);cl=vmin(cl,c[k]);ch=vmax(ch,c[k]);}
		S.nodes[j.node].lo=L;S.nodes[j.node].hi=H;int cnt=j.e-j.b;if(cnt<=3){S.nodes[j.node].left=j.b;S.nodes[j.node].count=cnt;continue;}
		const int B=12;float best=1e30f;int ax=-1,sp=0;for(int a=0;a<3;a++){float l=(&cl.x)[a],w=(&ch.x)[a]-l;if(w<1e-6f)continue;V bl[B],bh[B];int bn[B]={0};for(int i=0;i<B;i++){bl[i]={1e9,1e9,1e9};bh[i]={-1e9,-1e9,-1e9};}
			for(int i=j.b;i<j.e;i++){int k=S.id[i];int q=std::min(B-1,(int)(((&c[k].x)[a]-l)/w*B));bn[q]++;bl[q]=vmin(bl[q],lo[k]);bh[q]=vmax(bh[q],hi[k]);}
			float ra[B];int rn[B];V x{1e9,1e9,1e9},y{-1e9,-1e9,-1e9};int m=0;for(int i=B-1;i>0;i--){x=vmin(x,bl[i]);y=vmax(y,bh[i]);m+=bn[i];V d=y-x;ra[i]=m?d.x*d.y+d.y*d.z+d.z*d.x:0;rn[i]=m;}
			x={1e9,1e9,1e9};y={-1e9,-1e9,-1e9};m=0;for(int i=0;i<B-1;i++){x=vmin(x,bl[i]);y=vmax(y,bh[i]);m+=bn[i];if(!m||!rn[i+1])continue;V d=y-x;float cst=(d.x*d.y+d.y*d.z+d.z*d.x)*m+ra[i+1]*rn[i+1];if(cst<best){best=cst;ax=a;sp=i;}}}
		int mid;if(ax<0)mid=(j.b+j.e)/2;else{float l=(&cl.x)[ax],w=(&ch.x)[ax]-l;mid=std::partition(S.id.begin()+j.b,S.id.begin()+j.e,[&](int k){return std::min(B-1,(int)(((&c[k].x)[ax]-l)/w*B))<=sp;})-S.id.begin();if(mid==j.b||mid==j.e)mid=(j.b+j.e)/2;}
		int l=S.nodes.size();S.nodes.push_back({});S.nodes.push_back({});S.nodes[j.node].left=l;S.nodes[j.node].count=0;st.push_back({l,j.b,mid});st.push_back({l+1,mid,j.e});}
	std::vector<Tri> q(n);for(int i=0;i<n;i++)q[i]=S.t[S.id[i]];S.t.swap(q);
}
static bool slab(const Node&n,V o,V inv,float tm,float&near){float a=(n.lo.x-o.x)*inv.x,b=(n.hi.x-o.x)*inv.x,t0=std::min(a,b),t1=std::max(a,b);a=(n.lo.y-o.y)*inv.y;b=(n.hi.y-o.y)*inv.y;t0=std::max(t0,std::min(a,b));t1=std::min(t1,std::max(a,b));a=(n.lo.z-o.z)*inv.z;b=(n.hi.z-o.z)*inv.z;t0=std::max(t0,std::min(a,b));t1=std::min(t1,std::max(a,b));near=t0;return t1>=std::max(t0,0.f)&&t0<tm;}
static int hit(const Scene&S,V o,V d,float&tm,bool any){V inv{1/(fabsf(d.x)<1e-9f?1e-9f:d.x),1/(fabsf(d.y)<1e-9f?1e-9f:d.y),1/(fabsf(d.z)<1e-9f?1e-9f:d.z)};int st[64],sp=0,got=-1;st[sp++]=0;float q;
	while(sp){const Node&n=S.nodes[st[--sp]];if(!slab(n,o,inv,tm,q))continue;
		if(n.count){for(int i=n.left;i<n.left+n.count;i++){const Tri&t=S.t[i];V p=cross(d,t.e2);float det=dot(t.e1,p);if(fabsf(det)<1e-12f)continue;float iv=1/det;V s=o-t.a;float u=dot(s,p)*iv;if(u<0||u>1)continue;V r=cross(s,t.e1);float v=dot(d,r)*iv;if(v<0||u+v>1)continue;float h=dot(t.e2,r)*iv;if(h>1e-4f&&h<tm){tm=h;got=i;if(any)return i;}}}
		else{float a,b;bool x=slab(S.nodes[n.left],o,inv,tm,a),y=slab(S.nodes[n.left+1],o,inv,tm,b);if(x&&y){if(a<b){st[sp++]=n.left+1;st[sp++]=n.left;}else{st[sp++]=n.left;st[sp++]=n.left+1;}}else if(x)st[sp++]=n.left;else if(y)st[sp++]=n.left+1;}}
	return got;}
static V emi(const Scene&S,int i){const float*e=S.emi+S.id[i]*3;return{e[0],e[1],e[2]};} static V alb(const Scene&S,int i){const float*e=S.alb+S.id[i]*3;return{e[0],e[1],e[2]};}
static float lum(V c){return c.x*.3f+c.y*.6f+c.z*.1f;}
// One lamp picked from eight by how much it would give if nothing stood in the way, then tested for that.
static V direct(const Scene&S,V o,V n,Rng&r){if(S.lit.empty())return{0,0,0};float sum=0,keep=0;V kd{0,0,0},kc{0,0,0};float kr=0;const int M=8;
	for(int m=0;m<M;m++){float u=r.f()*S.power;int k=std::lower_bound(S.cdf.begin(),S.cdf.end(),u)-S.cdf.begin();if(k>=(int)S.lit.size())k=S.lit.size()-1;int i=S.lit[k];const Tri&t=S.t[i];float a=sqrtf(r.f()),b=r.f();V p=t.a+t.e1*(a*(1-b))+t.e2*(a*b);V d=p-o;float d2=dot(d,d),l=sqrtf(d2);d=d*(1/l);float c=dot(n,d),g=-dot(t.n,d);if(c<=0||g<=0)continue;V e=emi(S,i);
		float pw=(S.cdf[k]-(k?S.cdf[k-1]:0))/S.power;V ar=cross(t.e1,t.e2);float area=.5f*sqrtf(dot(ar,ar));float geo=c*g/std::max(d2,.0025f);V f=e*geo;float w=lum(f)*area/std::max(pw,1e-12f);if(w<=0)continue;sum+=w;if(r.f()*sum<w){kd=d;kc=f;kr=l;keep=lum(f);}}
	if(sum<=0||keep<=0)return{0,0,0};float tm=kr-.004f;if(tm>0&&hit(S,o,kd,tm,true)>=0)return{0,0,0};return kc*(sum/M/keep*.31830989f);}
// What a ray meets that leaves the building: other people's shop windows along the street, and above them the night.
static V g_low{0,0,0},g_high{0,0,0};
static V far_(V d){float y=std::max(d.y,0.f);return g_low*expf(-y*3.2f)+g_high*(.4f+.6f*y);}
static V around(V n,Rng&r){float u=r.f(),v=r.f()*6.2831853f,q=sqrtf(u);V t=norm(fabsf(n.x)>.7f?cross(n,{0,1,0}):cross(n,{1,0,0})),b=cross(n,t);return norm(t*(q*cosf(v))+b*(q*sinf(v))+n*sqrtf(1-u));}
extern "C" void lumen(const float*tri,const float*al,const float*em,int n,const float*pts,int m,int spp,float reach,const float*env,float*out){
	g_low={env[0],env[1],env[2]};g_high={env[3],env[4],env[5]};
	Scene S;S.alb=al;S.emi=em;S.t.resize(n);for(int i=0;i<n;i++){const float*q=tri+i*9;V a{q[0],q[1],q[2]},b{q[3],q[4],q[5]},c{q[6],q[7],q[8]};S.t[i]={a,b-a,c-a,norm(cross(b-a,c-a))};}
	build(S,n);for(int i=0;i<n;i++){V e=emi(S,i);if(lum(e)<=0)continue;V ar=cross(S.t[i].e1,S.t[i].e2);S.power+=.5f*sqrtf(dot(ar,ar))*lum(e);S.lit.push_back(i);S.cdf.push_back(S.power);}
	std::atomic<int> next{0};auto work=[&](){for(;;){int b=next.fetch_add(256);if(b>=m)return;for(int i=b;i<std::min(m,b+256);i++){const float*q=pts+i*6;V o{q[0],q[1],q[2]},nn{q[3],q[4],q[5]};Rng r{0x9E3779B97F4A7C15ull*(i+1)|1};r.f();r.f();V s{0,0,0};float open=0;
		for(int k=0;k<spp;k++){s=s+(direct(S,o,nn,r)+direct(S,o,nn,r)+direct(S,o,nn,r))*(1/3.f);V d=around(nn,r);float t=1e9f;int h=hit(S,o,d,t,false);open+=h<0?1.f:std::min(1.f,powf(t/reach,.6f));if(h<0){s=s+far_(d);continue;}
			// The first bounce, then one more.
			V hn=S.t[h].n;if(dot(hn,d)>0)hn=hn*-1;V p=o+d*t+hn*.003f,a=alb(S,h);s=s+a*direct(S,p,hn,r);
			V d2=around(hn,r);float t2=1e9f;int h2=hit(S,p,d2,t2,false);if(h2>=0){V n2=S.t[h2].n;if(dot(n2,d2)>0)n2=n2*-1;s=s+a*alb(S,h2)*direct(S,p+d2*t2+n2*.003f,n2,r);}else s=s+a*far_(d2);}
		out[i*4]=s.x/spp;out[i*4+1]=s.y/spp;out[i*4+2]=s.z/spp;out[i*4+3]=open/spp;}}};
	std::vector<std::thread> th;int nt=std::max(1u,std::thread::hardware_concurrency());for(int i=0;i<nt;i++)th.emplace_back(work);for(auto&t:th)t.join();
}
