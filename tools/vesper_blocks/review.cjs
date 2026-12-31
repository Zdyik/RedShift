// node tools/vesper_blocks/review.cjs [ffmpeg]
'use strict';
const fs=require('node:fs'), path=require('node:path'), {spawnSync}=require('node:child_process');
const dir=path.resolve(__dirname,'../../qa/evidence/vesper_blocks');
const bundled=path.resolve(__dirname,'../../qa/sound/tools/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v9.0.2.exe');
const ff=process.argv[2] || (fs.existsSync(bundled)?bundled:'ffmpeg');
function run(args){
 const result=spawnSync(ff,['-hide_banner','-loglevel','error','-y',...args],{cwd:dir,stdio:'inherit'});
 if(result.error)throw result.error;
 if(result.status!==0)throw Error('ffmpeg exit '+result.status);
}
function check(file){
 const b=Buffer.alloc(24),fd=fs.openSync(path.join(dir,file),'r');
 try{
  fs.readSync(fd,b,0,24,0);
  if(b.readUInt32BE(16)!==1600||b.readUInt32BE(20)!==900)throw Error('Unexpected image size '+file);
 }finally{fs.closeSync(fd)}
}
for(const key of ['arch','jamb'])for(let i=0;i<90;i++)check('frames_after/'+key+'_'+String(i).padStart(3,'0')+'.png');
const page=fs.readFileSync(path.join(__dirname,'index.html'),'utf8');
const photos=Array.from(page.matchAll(/\["([a-z0-9]+)","[^"]+"\]/g),m=>m[1]);
if(photos.length!==32||new Set(photos).size!==32)throw Error('Check gallery index');
for(const key of photos){
 const prefix=['arch','jamb','ledge','soffit','mullion'].includes(key)?'frames_':'';
 for(const pass of ['before','after'])check(prefix+pass+'/'+key+'.png');
}
for(const ticket of ['before','after','frames_before','frames_after']){
 const log=fs.readFileSync(path.join(dir,ticket+'.log'),'utf8');
 if(!log.includes('VESPER BLOCKS OK')||/ERROR|SCRIPT ERROR|FAILED/.test(log))throw Error(ticket+' log');
}
run(['-framerate','25','-i','frames_after/arch_%03d.png','-framerate','25','-i','frames_after/jamb_%03d.png',
 '-filter_complex','[0:v]trim=end_frame=90,setpts=PTS-STARTPTS[a];[1:v]trim=end_frame=90,setpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=1:a=0,setsar=1[clip]',
 '-map','[clip]','-an','-r','25','-c:v','libx264','-threads','4','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','windows.mp4']);
run(['-xerror','-i','windows.mp4','-f','null','-']);
fs.copyFileSync(path.join(__dirname,'index.html'),path.join(dir,'index.html'));
console.log('Verified '+photos.length+' pairs and 180 frames. Video decoded.');
