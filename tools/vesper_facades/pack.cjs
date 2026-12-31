// node tools/vesper_facades/pack.cjs [ffmpeg]
// Offline material compiler. The source images are kept unchanged. Each
// 256 px GPU layer spans one structural bay by one four-metre storey.
'use strict';
const path=require('node:path'), fs=require('node:fs');
const {spawnSync}=require('node:child_process');
const assets=path.join(__dirname,'../../game/assets/vesper/facades');
const bundled=path.join(__dirname,'../../qa/sound/tools/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v9.0.2.exe');
const ff=process.argv.slice(2).find(a=>!a.startsWith('--')) || (fs.existsSync(bundled)?bundled:'ffmpeg');
const n=256,w=n*16,h=n*6;
const colour=Buffer.alloc(w*h*4), relief=Buffer.alloc(w*h*4);
function run(args,input){
 const r=spawnSync(ff,['-loglevel','error',...args],{input,maxBuffer:32*1024*1024});
 if(r.error)throw r.error;
 if(r.status!==0)throw Error(r.stderr.toString());
 return r.stdout;
}
// Surveyed pier and slab centrelines, then left/right and head/sill
// limits of the recessed glazing. Coordinates in the 1254 px originals.
// Wrap through one edge where a matching pier is split between edges.
const elevations=[
 ['exchange',[16,322,630,935,1236],[1,313,630,944,1253],
  [41,348,653,958],[299,606,909,1217],[45,356,672,986],[269,585,899,1213]],
 ['kiln',[9,324,626,944,1243],[22,335,645,955,1276],
  [37,349,654,974],[296,601,910,1219],[53,370,680,989],[306,616,928,1230]],
 ['zenith',[12,318,626,938,1243],[5,322,632,946,1258],
  [33,340,647,954],[302,609,919,1220],[47,365,675,990],[279,588,899,1212]],
 ['lucid',[26,339,653,967,1280],[12,326,641,954,1266],
  [68,381,697,1009],[296,610,921,1235],[52,366,681,994],[245,560,871,1184]],
 ['iris',[3,315,628,943,1251],[15,328,637,946,1269],
  [23,341,653,969],[292,604,918,1232],[70,377,684,993],[274,582,890,1192]],
 ['brass',[10,316,628,940,1264],[3,317,630,943,1257],
  [39,348,665,973],[284,597,908,1219],[75,390,701,1014],[280,594,906,1218]]
];
const sat=x=>Math.min(1,Math.max(0,x)), byte=x=>Math.round(255*sat(x));
const ramp=(a,b,x)=>{let t=sat((x-a)/(b-a));return t*t*(3-2*t)};
const band=(d,r)=>1-ramp(r-.9,r+.9,Math.abs(d));
function bake(type){
 const [file,X,Y,left,right,head,sill]=elevations[type];
 const rgb=run(['-i',path.join(__dirname,file+'.png'),'-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','pipe:1']);
 if(rgb.length!==1254*1254*3)throw Error('Check survey '+file);
 for(let id=0;id<16;id++){
  const a=id%4,b=id>>2, sx=X[a+1]-X[a],sy=Y[b+1]-Y[b];
  let l=left[a],r=right[a],top=head[b],floor=sill[b];
  // Inset air returns on the curtain wall, and front-mounted extractor fans.
  if(type===2 && (a===1||a===3))r-=36;
  const fan=type===1 && a===2 && (b===1||b===3);
  const depth=new Float32Array(n*n),lum=new Float32Array(n*n);
  const offset=(type*w+id)*n;
  for(let y=0;y<n;y++)for(let x=0;x<n;x++){
   const u=X[a]+(x+.5)*sx/n,v=Y[b]+(y+.5)*sy/n;
   const j=y*n+x,k=4*(offset+y*w+x);
   // A box footprint for the slight change of texel density.
   let R=0,G=0,B=0;
   for(const dv of [-.32,.32])for(const du of [-.32,.32]){
    const i=(Math.floor(v+dv)%1254*1254+Math.floor(u+du)%1254)*3;
    R+=rgb[i]/1020;G+=rgb[i+1]/1020;B+=rgb[i+2]/1020;
   }
   const light=lum[j]=.213*R+.715*G+.072*B;
   const dx=(u-l)/(r-l),dy=(v-top)/(floor-top);
   const arch=type===5?42*Math.pow(Math.abs(dx*2-1),2.35):0;
   const jamb=Math.min(u-l,r-u);
   const reveal=Math.min(jamb,v-top-arch,floor-v);
   let glass=ramp(-1.4,1.4,reveal);
   let d=.105+.055*ramp(1,7,Math.min(u-X[a],X[a+1]-u));
   // Sloped masonry returns. The trim and the actual window occupy
   // different depths even where the interior happens to be black.
   d+=(.45-d)*ramp(-12,-4,reveal)+.5*ramp(-3,3,reveal);
   d*=1-.95*band(floor+6-v,4)*ramp(-12,0,jamb);
   if(glass>0){
    let bar=0,fixture=0;
    if(type===0){
     bar=Math.max(band(dy*(floor-top)-55,3.8),dy<.25?band((dx-.5)*(r-l),3):0);
     if((a===0||a===2||a===3&&b===2) && dy<.23 && (a===3?dx>.5:dx<.5))fixture=1;
    }else if(type===1){
     bar=Math.max(band((dx*6-Math.round(dx*6))*(r-l)/6,2.5),band((dx-.5)*(r-l),5));
     for(const t of [.27,.53,.8])bar=Math.max(bar,band((dy-t)*(floor-top),2.4));
     if(fan&&dx>.72&&dy<.27)fixture=1;
    }else if(type===3){
     bar=band((dx-.5)*(r-l),10);
    }else if(type===4){
     bar=band((dx-.5)*(r-l),3.6);
     if(dy>.69){
      fixture=Math.max(band((dy-.719)*(floor-top),3.4),band((dx*14-Math.round(dx*14))*(r-l)/14,1.7));
      if((a===0&&b===0&&dx<.41)||(a===2&&b===1&&dx>.58)||(a===3&&b===3&&dx>.61))fixture=1;
     }
    }else if(type===5){
     bar=Math.max(band((dx-.5)*(r-l),5),band((dy-.29)*(floor-top),3.7),band((dy-.63)*(floor-top),2.4));
     if(b===1&&a===3||b===2&&a===2)fixture=Math.max(band((dy-.67)*(floor-top),3.6),dy>.67?band((dx*13-Math.round(dx*13))*(r-l)/13,2):0);
    }
    d-=glass*(bar*.22+fixture*.59);
    glass*=1-Math.max(bar,fixture);
   }
   const lamp=ramp(.31,.9,Math.max(R,G))*(.27+.73*ramp(.0,.19,R-B));
   // sRGB base colour and a linear practical-light mask. One code of
   // padding avoids alpha-zero optimizations in texture compressors.
   colour[k]=byte(R);colour[k+1]=byte(G);colour[k+2]=byte(B);
   colour[k+3]=Math.max(1,byte(glass*lamp));
   depth[j]=sat(d);
   relief[k+2]=byte(depth[j]);relief[k+3]=Math.max(1,byte(glass));
  }
  // Inward depth has positive screen-right and negative screen-down
  // tangent slopes. Microrelief is confined to opaque construction.
  for(let y=0;y<n;y++)for(let x=0;x<n;x++){
   const i=y*n+x,k=4*(offset+y*w+x);
   const L=i-(x>0),R=i+(x<n-1),T=i-n*(y>0),B=i+n*(y<n-1);
   const micro=(1-relief[k+3]/255)*.73;
   const sx=3.8*(depth[R]-depth[L])-micro*(lum[R]-lum[L]);
   const sy=3.8*(depth[T]-depth[B])-micro*(lum[T]-lum[B]);
   const f=.5/Math.sqrt(1+sx*sx+sy*sy);
   relief[k]=byte(.5+sx*f);relief[k+1]=byte(.5+sy*f);
  }
 }
}
if (!process.argv.includes('--panorama')) elevations.forEach((_,i)=>bake(i));
fs.mkdirSync(assets,{recursive:true});
if(!process.argv.includes('--panorama'))for(const [name,data] of [['bays',colour],['relief',relief]]){
 const out=path.join(assets,name+'.png');
 run(['-y','-f','rawvideo','-pixel_format','rgba','-video_size',w+'x'+h,'-i','pipe:0','-frames:v','1','-compression_level','8',out],data);
 console.log(out,fs.statSync(out).size);
}

// Entire panorama per layer. No discontinuities inside a suite. The
// clear openings of the pods and engineering decks are measured separately.
function packPanoramas(name,charts,rows){
 const width=1024,height=1024/rows, totalWidth=width*rows;
 const pixels=Buffer.alloc(totalWidth*height*charts.length*4);
 for(let i=0;i<charts.length;i++){
  const [file,cuts]=charts[i];
  const rgb=run(['-i',path.join(__dirname,file+'.png'),'-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','pipe:1']);
  if(rgb.length!==1254*1254*3)throw Error('Check source '+file);
  for(let f=0;f<rows;f++){
   for(let y=0;y<height;y++)for(let x=0;x<width;x++){
    const u=(x+.5)/width,v=(y+.5)/height;
    const px=u*1254,py=cuts[f]+v*(cuts[f+1]-cuts[f]);
    const k=4*((y+height*i)*totalWidth+f*width+x);
    let R=0,G=0,B=0;
    for(const dy of [-.31,.31])for(const dx of [-.31,.31]){
     const k0=3*(Math.floor(py+dy)*1254+Math.floor(px+dx));
     R+=rgb[k0]/1020;G+=rgb[k0+1]/1020;B+=rgb[k0+2]/1020;
    }
    const local=u*2%1;
    let depth=ramp(.009,.038,Math.min(v,1-v))*ramp(.001,.009,Math.min(u,1-u));
    if(file==='capsule'){
     const side=u<.5?0:1;
     const bounds=[[.10,.22,.83,.72],[.135,.19,.96,.74],[.105,.15,.865,.72],[.085,.214,.91,.76]][f*2+side];
     const [l,t,r,b]=bounds;
     const d=Math.min(local-l,r-local,v-t,b-v);
     depth*=.065+.935*ramp(-.019,.015,d);
    }else if(file==='reactor'){
     depth*=ramp(.044,.101,Math.min(local,1-local))*ramp(.031,.072,Math.min(v,1-v));
     if(R>B*1.25&&R>.28)depth*=.36;
    }else if(file==='datavault'){
     const brace=(u<.5)!==Boolean(f)?1-local:local;
     depth*=ramp(.039,.069,Math.abs(brace-v))*ramp(.01,.034,Math.min(local,1-local));
    }else if(rows===2){
     depth*=ramp(.026,.069,Math.min(v,1-v))*ramp(.003,.019,Math.min(local,1-local));
    }
    pixels[k]=byte(R);pixels[k+1]=byte(G);pixels[k+2]=byte(B);pixels[k+3]=Math.max(1,byte(depth));
   }
  }
 }
 const out=path.join(assets,name+'.png');
 run(['-y','-f','rawvideo','-pixel_format','rgba','-video_size',totalWidth+'x'+(height*charts.length),'-i','pipe:0','-frames:v','1','-compression_level','8',out],pixels);
 console.log(out,fs.statSync(out).size);
}
packPanoramas('ribbons',[
 ['ocean',[1,322,626,942,1253]],['orchid',[1,316,626,940,1253]],
 ['glasshouse',[1,315,627,940,1253]],['polar',[1,321,631,941,1253]],
 ['tide',[1,320,629,942,1253]],['crimson',[1,315,626,941,1253]],
 ['reef',[1,314,631,943,1253]],['solar',[1,315,628,942,1253]]
],4);
packPanoramas('halls',[
 ['atrium',[1,629,1253]],['reactor',[1,623,1253]],['arcade',[1,628,1253]],
 ['capsule',[1,627,1253]],['datavault',[1,622,1253]]
],2);
