// node tools/town_facades/pack.cjs [path to ffmpeg]
// Retain a whole 4x4 elevation in each mip chain. Never downsample one
// window to a swatch and then pick a new swatch per distant fragment.
'use strict';
const fs=require('node:fs'), path=require('node:path'), {spawnSync}=require('node:child_process');
const bundled=path.resolve(__dirname,'../../qa/sound/tools/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v9.0.2.exe');
const ff=process.argv[2] || (fs.existsSync(bundled)?bundled:'ffmpeg');
function run(args,input){
 const result=spawnSync(ff,['-hide_banner','-loglevel','error',...args],{input,maxBuffer:40*1024*1024});
 if(result.error)throw result.error;
 if(result.status!==0)throw Error(result.stderr.toString());
 return result.stdout;
}
// Measured on 550px proofs. Piers, floor lines, left, right, head, sill.
// Register each opening to its physical sill and beam before making mips.
const fronts={
 jing:[
 ['cedar',[2,139,275,413,549],[0,129,265,401,550],[21,158,294,431],[121,258,395,533],[36,157,293,430],[92,215,350,487]],
 ['cinnabar',[8,146,278,411,543],[0,138,273,409,550],[24,160,294,428],[130,264,398,530],[51,187,323,458],[104,241,376,508]],
 ['ink',[2,138,276,414,549],[0,130,268,406,550],[17,155,293,432],[120,258,396,534],[24,161,299,436],[94,231,368,506]],
 ['jade',[1,140,277,412,549],[0,135,270,406,550],[23,160,295,430],[124,258,394,529],[42,177,313,448],[101,235,369,505]]
 ],
 brume:[
 ['clay',[0,137,275,412,550],[0,137,275,412,550],[35,174,311,449],[102,239,377,514],[21,158,295,434],[118,256,391,528]],
 ['linen',[0,137,275,412,550],[0,137,275,412,550],[35,173,310,448],[103,241,378,515],[31,168,305,443],[122,260,397,535]],
 ['mill',[0,138,276,412,550],[0,137,275,412,550],[27,165,302,438],[115,253,389,526],[27,164,302,438],[115,252,389,526]],
 ['gothic',[16,153,291,428,566],[0,137,275,412,550],[53,190,328,466],[117,255,392,529],[17,154,291,429],[113,251,388,526]]
 ]};
const n=1024,side=n*2, src=1254;
const clamp=x=>Math.max(0,Math.min(1,x)),byte=x=>Math.round(clamp(x)*255);
const ramp=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
const linear=Array.from({length:256},(_,v)=>v<11?v/3294.6:((v/255+.055)/1.055)**2.4);
const srgb=v=>byte(v<=.0031308?12.92*v:1.055*v**(1/2.4)-.055);
const remap=(t,a,b,x,l,r,y)=> t<a ? x+(l-x)*t/a : t>b ? r+(y-r)*(t-b)/(1-b) : l+(r-l)*(t-a)/(b-a);
function build(key,layer,colour,relief){
 const [name,X,Y,L,R,T,B]=fronts[key][layer];
 const rgb=run(['-i',path.join(__dirname,key+'_'+name+'.png'),'-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','pipe:1']);
 if(rgb.length!==src*src*3)throw Error('Unexpected size '+name);
 const jing=key==='jing',o=(layer%2)*n+(layer>>1)*n*side;
 const radius=jing?.355:(layer===2?.325:.249), top=jing?.22:(layer===3?.082:.157),bottom=jing?.69:.8025;
 const z=new Float32Array(n*n);
 for(let y=0;y<n;y++){
  const row=y>>8,v=(y%256+.5)/256;
  const yy=remap(v,top,bottom,Y[row],T[row],B[row],Y[row+1])*src/550-.5;
  const j=Math.floor(yy),fy=yy-j;
  for(let x=0;x<n;x++){
   const col=x>>8,u=(x%256+.5)/256;
   const xx=remap(u,.5-radius,.5+radius,X[col],L[col],R[col],X[col+1])*src/550-.5;
   const i=Math.floor(xx),fx=xx-i;
   const k=4*(o+y*side+x),a=((j+src)%src)*src,b=((j+1)%src)*src,c=(i+src)%src,d=(i+1)%src;
   for(let h=0;h<3;h++){
    const upper=(1-fx)*linear[rgb[3*(a+c)+h]]+fx*linear[rgb[3*(a+d)+h]];
    const lower=(1-fx)*linear[rgb[3*(b+c)+h]]+fx*linear[rgb[3*(b+d)+h]];
    colour[k+h]=srgb(upper+(lower-upper)*fy);
   }
   const r=colour[k]/255,g=colour[k+1]/255,blue=colour[k+2]/255,luma=.28*r+.62*g+.1*blue;
   const q=Math.abs(u-.5)/radius;
   const arch=jing?0:layer===3?.218*(1-Math.sqrt(Math.max(0,1-q**1.43))):.045*q*q;
   const dist=Math.max((q-1)*radius,top+arch-v,v-bottom);
   const hole=1-ramp(-.014,.002,dist),frame=(1-ramp(.018,.034,dist))*(1-hole);
   const pier=1-ramp(.035,.057,Math.min(u,1-u));
   const hot=ramp(.055,.32,r-blue)*ramp(.5,.89,r);
   // Coverage is linear, independent of sRGB. Preserve fine bars and
   // silhouettes in the light channel, including little individual lamps.
   const shade=jing?ramp(.27,.79,luma):ramp(.094,.68,luma);
   colour[k+3]=byte(hole*(.028+.69*shade+.46*hot));
   const depth=.165-.068*pier-.135*frame+hole*(.667+.12*(1-luma));
   relief[k+2]=byte(depth);
   relief[k+3]=byte(hole);
   z[y*n+x]=-depth*.24+(luma-.39)*(hole>.5?.007:.027);
  }
 }
 for(let y=0;y<n;y++)for(let x=0;x<n;x++){
  const k=4*(o+y*side+x);
  const sx=(z[y*n+((x-1)&1023)]-z[y*n+((x+1)&1023)])*30;
  const sy=(z[((y+1)&1023)*n+x]-z[((y-1)&1023)*n+x])*30;
  const gain=.5/Math.hypot(1,sx,sy);
  relief[k]=byte(.5+sx*gain);relief[k+1]=byte(.5+sy*gain);
 }
}
for(const key of Object.keys(fronts)){
 const out=path.resolve(__dirname,'../../game/assets/town_facades');
 fs.mkdirSync(out,{recursive:true});
 const colour=Buffer.alloc(side*side*4),relief=Buffer.alloc(colour.length);
 for(let i=0;i<4;i++)build(key,i,colour,relief);
 for(const [kind,buf] of [['fronts',colour],['relief',relief]]){
  const file=path.join(out,key+'_'+kind+'.png');
  run(['-y','-f','rawvideo','-pix_fmt','rgba','-s',side+'x'+side,'-i','pipe:0','-frames:v','1',file],buf);
  if(!fs.existsSync(file+'.import'))fs.writeFileSync(file+'.import','[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=2\nslices/vertical=2\n');
  console.log(file);
 }
}

// Extra sheets have one complete subject per layer, no grid correction.
// Preserve the aspect of the stone towers when mapped to 10 x 7.8 m.
const stoneFile=path.resolve(__dirname,'../../game/assets/town_facades/jing_masonry.png');
const panels=['bastion','watch','pan_tiles'].map(name=>run(['-i',path.join(__dirname,name+'.png'),'-vf','scale=1024:1024:flags=lanczos','-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','pipe:1']));
run(['-y','-f','rawvideo','-pix_fmt','rgb24','-s','1024x3072','-i','pipe:0','-frames:v','1',stoneFile],Buffer.concat(panels));
if(!fs.existsSync(stoneFile+'.import'))fs.writeFileSync(stoneFile+'.import','[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=1\nslices/vertical=3\n');

// Interior layers. The lower four squares of the Vesper array are straight
// alpha foreground cutouts, separately registered to the contact line.
const outRooms=path.resolve(__dirname,'../../game/assets/town_facades');
function roomArray(name,img,H,V){
 const file=path.join(outRooms,name+'.png');
 run(['-y','-f','rawvideo','-pix_fmt','rgba','-s','1024x'+(img.length/4096),'-i','pipe:0','-frames:v','1',file],img);
 if(!fs.existsSync(file+'.import'))fs.writeFileSync(file+'.import','[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal='+H+'\nslices/vertical='+V+'\n');
}
function fit(name,filter='scale=1024:1024:flags=lanczos'){
 return run(['-i',path.join(__dirname,name+'.png'),'-vf',filter,'-frames:v','1','-pix_fmt','rgba','-f','rawvideo','pipe:1']);
}
for(const key of ['jing','brume'])roomArray(key+'_rooms',fit(key+'_rooms'),2,2);
roomArray('vesper_ceiling',fit('soffits'),1,4);
const furniture=Buffer.alloc(1024*1024*4);
const cuts=[[3,173,656,422],[660,2,593,613],[0,778,656,346],[660,742,594,350]];
for(const [i,[x,y,w,h]] of cuts.entries()){
 const data=fit('interior_props','crop='+[w,h,x,y].join(':')+',scale=512:512:flags=lanczos');
 for(let j=0;j<512;j++)data.copy(furniture,((j+(i>>1)*512)*1024+(i%2)*512)*4,j*2048,(j+1)*2048);
}
roomArray('vesper_suite',Buffer.concat([fit('partitions'),furniture]),2,4);
