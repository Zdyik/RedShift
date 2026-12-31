// Offline, deterministic gravity-capillary ripple band. No runtime FFT.
// g++ -O3 -std=c++17 tools/ripple_spectrum.cpp -o qa/liquids7/spectrum.exe
// qa/liquids7/spectrum.exe qa/liquids7/spectrum.rgba qa/liquids7/focus.rg
#include <algorithm>
#include <cmath>
#include <complex>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <vector>

using Complex = std::complex<double>;
constexpr int N=128, frames=128;
constexpr double tau=6.283185307179586, metres=.96, period=frames/60.;
constexpr double gravity=9.81, tension=.07274, density=998.2, rms=.082;

// Independent travelling Fourier modes. Real parts give the water height
// and its two spatial derivatives. Frequencies are snapped to whole cycles
// of the loop, with the error split across adjacent frequency bins.
struct Mode {
    double kx,kz,weight,phase,cycles;
};
struct Texel {
    double dx,dz,m2,h;
    void add(const Texel& p) {
        dx+=p.dx*.25; dz+=p.dz*.25; m2+=p.m2*.25; h+=p.h*.25;
    }
};
static uint32_t state=0x77daa114;
double uniform01(){
    state^=state<<13; state^=state>>17; state^=state<<5;
    return (double(state)+.5)/4294967296.;
}
void transform(Complex *a,int stride){
    for(int i=1,j=0;i<N;i++){
        int bit=N/2;
        while(j&bit){j^=bit; bit>>=1;}
        j^=bit;
        if(i<j)std::swap(a[i*stride],a[j*stride]);
    }
    for(int width=2;width<=N;width*=2){
        Complex step=std::polar(1.,tau/width);
        for(int block=0;block<N;block+=width){
            Complex w=1.;
            for(int j=0;j<width/2;j++){
                int i=(block+j)*stride, k=i+stride*(width/2);
                Complex x=a[i], y=w*a[k];
                a[i]=x+y; a[k]=x-y; w*=step;
            }
        }
    }
}
void spatial(std::vector<Complex>& plane){
    for(int i=0;i<N;i++)transform(plane.data()+i*N,1);
    for(int i=0;i<N;i++)transform(plane.data()+i,N);
}
unsigned char byte(double a){
    return static_cast<unsigned char>(std::clamp(std::lround(a*255.),0L,255L));
}

// Orthographic light bundle through the same periodic height field. Splat
// into two receiver planes. Refraction into water is evaluated per ray,
// not from a noise mask. The runtime tilts the projection with the sun.
struct Energy { double at[2]={}; };
double focus(std::ofstream& out,const std::vector<Texel>& field){
    constexpr int samples=4;
    constexpr double eta=1./1.333;
    std::vector<Energy> flux(N*N);
    for(int j=0;j<N*samples;j++)for(int i=0;i<N*samples;i++){
        double x=double(i)/samples,z=double(j)/samples;
        int u=i/samples,v=j/samples;
        Texel s={};
        for(int b=0;b<2;b++)for(int a=0;a<2;a++){
            double w=(a?x-u:1.-(x-u))*(b?z-v:1.-(z-v));
            auto& p=field[((v+b)%N)*N+(u+a)%N];
            s.dx+=p.dx*w; s.dz+=p.dz*w; s.h+=p.h*w;
        }
        double cosine=1./std::sqrt(1.+s.dx*s.dx+s.dz*s.dz);
        double normal=(std::sqrt(1.-eta*eta*(1.-cosine*cosine))-eta*cosine)*cosine;
        for(int d=0;d<2;d++){
            double distance=((d?.62:.24)+s.h)*N/metres;
            double scale=normal*distance/(eta+normal);
            double px=x+scale*s.dx, pz=z+scale*s.dz;
            int x0=int(std::floor(px)),z0=int(std::floor(pz));
            for(int b=0;b<2;b++)for(int a=0;a<2;a++){
                double w=(a?px-x0:1.-(px-x0))*(b?pz-z0:1.-(pz-z0));
                flux[((z0+b+N)%N)*N+(x0+a+N)%N].at[d]+=w/(samples*samples);
            }
        }
    }
    double total[2]={};
    for(auto& photon:flux)for(int d=0;d<2;d++)total[d]+=photon.at[d];
    for(int size=N;size;size/=2){
        for(int i=0;i<size*size;i++)for(double v:flux[i].at)out.put(char(byte(v/5.)));
        for(int z=0;z<size/2;z++)for(int x=0;x<size/2;x++){
            Energy p={};
            for(int j=0;j<2;j++)for(int i=0;i<2;i++)for(int d=0;d<2;d++)
                p.at[d]+=.25*flux[(2*z+j)*size+x*2+i].at[d];
            flux[z*size/2+x]=p;
        }
    }
    return std::max(std::abs(total[0]/(N*N)-1.),std::abs(total[1]/(N*N)-1.));
}
int main(int argc,char** argv){
    if(argc!=3)return 1;
    std::ofstream out(argv[1],std::ios::binary);
    std::ofstream caustic(argv[2],std::ios::binary);
    if(!out||!caustic)return 2;
    std::vector<Mode> spectrum(N*N);
    double power=0.,height2=0.,freq_error=0.;
    int active=0;
    for(int z=-N/2;z<N/2;z++)for(int x=-N/2;x<N/2;x++){
        double r=std::hypot(x,z);
        if(r<2.5||r>54.)continue;
        double k=tau*r/metres;
        // A directional wind lobe plus a weaker opposing population.
        // A log-band envelope keeps this layer out of the long-wave mesh.
        double facing=(.96*x+.28*z)/r;
        double lobes=.15+.85*std::pow(std::max(0.,facing),4.)+.10*std::max(0.,-facing);
        double u=std::log(k/68.)/.91;
        double band=std::exp(-.5*u*u)*std::pow(1.-std::pow(r/55.,4.),2.);
        double w=std::sqrt(-2.*std::log(uniform01())*lobes*band)/(k*k);
        double exact=std::sqrt(gravity*k+tension/density*k*k*k)*period/tau;
        double cycles=std::floor(exact+uniform01());
        power+=w*w*k*k*.5;
        height2+=w*w*.5;
        freq_error+=w*w*k*k*.5*std::abs(cycles-exact)/period;
        spectrum[((z+N)%N)*N+(x+N)%N]={tau*x/metres,tau*z/metres,w,uniform01()*tau,cycles};
        ++active;
    }
    double gain=rms/std::sqrt(power);
    std::printf("%d travelling modes, %.4f m pixels, %.3f s loop, rms height %.4f mm, mean |df| %.4f Hz\n",
                active,metres/N,period,1000.*gain*std::sqrt(height2),freq_error/power);
    std::vector<Complex> h(N*N),sx(N*N),sz(N*N);
    std::vector<Texel> field(N*N);
    double sum2=0.,sumh=0.,max_s=0.;
    int clipped=0;
    double budget=0.;
    for(int f=0;f<frames;f++){
        for(int i=0;i<N*N;i++){
            const auto& m=spectrum[i];
            h[i]=std::polar(m.weight*gain,m.phase-tau*m.cycles*f/frames);
            sx[i]=h[i]*Complex(0.,m.kx);
            sz[i]=h[i]*Complex(0.,m.kz);
        }
        spatial(h); spatial(sx); spatial(sz);
        for(int i=0;i<N*N;i++){
            double dx=sx[i].real(),dz=sz[i].real();
            field[i]={dx,dz,dx*dx+dz*dz,h[i].real()};
            sum2+=field[i].m2; sumh+=field[i].h;
            max_s=std::max(max_s,std::sqrt(field[i].m2));
            if(std::abs(dx)>.256||std::abs(dz)>.256||field[i].m2>.08)++clipped;
        }
        budget=std::max(budget,focus(caustic,field));
        for(int size=N;size;size/=2){
            // Mip in linear slope space. Preserve E[|s|^2] independently
            // of |E[s]|^2, including for the final one-texel level.
            for(int i=0;i<size*size;i++){
                const auto& v=field[i];
                unsigned char pixel[]={byte(.5+v.dx/.512),byte(.5+v.dz/.512),byte(v.m2/.08),byte(.5+v.h/.010)};
                out.write(reinterpret_cast<char*>(pixel),4);
            }
            for(int z=0;z<size/2;z++)for(int x=0;x<size/2;x++){
                Texel a={};
                for(int j=0;j<2;j++)for(int i=0;i<2;i++)a.add(field[(z*2+j)*size+x*2+i]);
                field[z*(size/2)+x]=a;
            }
        }
    }
    double count=double(N*N)*frames;
    double actual=std::sqrt(sum2/count);
    std::printf("slope RMS %.7f, max %.5f, mean height %.3g m, saturated %.5f%%, bytes %lld\n",
                actual,max_s,sumh/count,100.*clipped/count,(long long)out.tellp());
    std::printf("Two caustic planes, 16 rays per texel. Maximum relative flux error before quantization %.3g\n",budget);
    return out && caustic && budget<1e-10 && std::abs(actual-rms)<.003 && clipped/count<.001 ? 0:3;
}
