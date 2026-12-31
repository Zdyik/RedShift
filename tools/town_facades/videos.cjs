// Generate looping, silent comparison shots from the Godot frame captures.
'use strict';
const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process');
const dir=path.resolve(__dirname,'../../qa/evidence/town_facades');
const ff=process.argv[2] || path.resolve(__dirname,'../../qa/sound/tools/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v9.0.2.exe');
function run(args){
 const p=spawnSync(fs.existsSync(ff)?ff:'ffmpeg',['-hide_banner','-loglevel','error','-y',...args],{cwd:dir,stdio:'inherit'});
 if(p.error)throw p.error;
 if(p.status!==0)throw Error('ffmpeg exited '+p.status);
}
function loop(name,files,frames,fps){
 const inputs=[];
 for(const file of files){
  for(let i=0;i<frames;++i){
   const src=path.join(dir,file.replace('%03d',String(i).padStart(3,'0')));
   if(!fs.existsSync(src))throw Error('Missing '+src);
  }
  inputs.push('-framerate',String(fps),'-i',file);
 }
 const layer=files.length===2?'[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack=inputs=2,':'[0:v]';
 const filters=layer+'trim=end_frame='+frames+',split[f][r];[r]reverse[rr];[f][rr]concat=n=2:v=1:a=0,setpts=N/('+fps+'*TB),setsar=1[out]';
 run([...inputs,'-filter_complex',filters,'-map','[out]','-an','-c:v','libx264','-threads','4','-crf','16','-pix_fmt','yuv420p','-r',String(fps),'-movflags','+faststart',name+'.mp4']);
 run(['-xerror','-i',name+'.mp4','-f','null','-']);
 console.log(name,frames*2,'frames',fps,'fps');
}
loop('depth',['vesper_before/ocean_%03d.png','vesper_after/ocean_%03d.png'],45,18);
for(const name of ['jing','brumere'])loop(name,['slide/'+name+'_%03d.png'],80,24);
fs.copyFileSync(path.join(__dirname,'index.html'),path.join(dir,'index.html'));
