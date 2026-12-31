// Run with node tools/skyline_metrics.cjs after the four skyline_audit passes.
// Coordinates are full-frame, in pixels. Avoid traffic, signals, people and falls.
const fs = require('node:fs');
const path = require('node:path');
const horizon = process.argv.includes('--horizon');
const dir = path.join(__dirname,'..','qa','evidence',horizon?'horizon':'skyline');
const regions = {
  station: {avenue:[498,251,645,485],canyon:[853,254,1144,498],distant:[871,239,1120,540],
    tower4:[689,257,1001,543],tower5:[700,259,1000,531],tower6:[690,285,1000,562]},
  vesper: {avenue:[968,260,1149,449],district:[977,252,1157,532],zenith:[488,260,726,630]},
  brumere: {avenue:[429,258,730,453],terrace:[430,313,680,481],roofs:[430,425,740,570]},
  jing: {pagodas:[927,275,980,387],tower:[427,391,553,501],district:[759,449,870,503]}
};
const W=768, H=432, stride=W*H*3, N=19;
if(horizon) {
  for(const world of Object.keys(regions)) regions[world].optic=[574,303,1026,597];
  regions.brumere.spire=[568,280,1040,588];
  regions.jing.bridge=[461,382,875,582];
}
const luma=(r,g,b)=>r*.2126+g*.7152+b*.0722;
const rnd=(x)=>Math.round(x*10000)/10000;
function measure(file,focus,[left,top,right,bottom]){
  const pixels=fs.readFileSync(file);
  if(pixels.length!==stride*N) throw Error(file+' unexpected byte count');
  let pairs=0,residual=0,outliers=0,errorY=0,mean=0,squared=0,area=0,grad=0;
  // A 3-frame interval moves the principal ray by one output pixel.
  // Reproject without needing depth, bilinearly sampling the rotated frame.
  const angle=1/focus, c=Math.cos(angle), s=Math.sin(angle);
  for(let x=left;x<right;x++){
    const u=(x+.5-800)/focus, z=c+s*u;
    const px=383.5+focus*(u*c-s)/z, ix=Math.floor(px), tx=px-ix;
    for(let y=top;y<bottom;y++){
      const py=215.5+(y+.5-450)/z, iy=Math.floor(py), ty=py-iy;
      if(ix<0||ix>=W-1||iy<0||iy>=H-1)continue;
      let p=((y-234)*W+x-416)*3, q=(iy*W+ix)*3+3*stride;
      let Y=luma(pixels[p],pixels[p+1],pixels[p+2]);
      mean+=Y;squared+=Y*Y;area++;
      grad+=Math.abs(Y-luma(pixels[p+3],pixels[p+4],pixels[p+5]));
      for(let j=0;j<N-3;j++,p+=stride,q+=stride){
        let dr=0,dg=0,db=0;
        for(let k=0;k<3;k++){
          const i=q+k;
          const a=pixels[i]*(1-tx)+pixels[i+3]*tx;
          const b=pixels[i+W*3]*(1-tx)+pixels[i+W*3+3]*tx;
          const diff=pixels[p+k]-(a*(1-ty)+b*ty);
          if(k===0)dr=diff;else if(k===1)dg=diff;else db=diff;
        }
        const dc=Math.max(dr,dg,db)-Math.min(dr,dg,db);
        residual+=dc;outliers+=dc>10;errorY+=Math.abs(luma(dr,dg,db));pairs++;
      }
    }
  }
  return {dc:rnd(residual/pairs),pct:rnd(100*outliers/pairs),dy:rnd(errorY/pairs),contrast:rnd(Math.sqrt(squared/area-(mean/area)**2)),luma:rnd(mean/area),gradient:rnd(grad/area)};
}
// Separate output for Vesper's glass tower pass. Same lenses, ROI and
// threshold as the earlier city regression, with its own raw recordings.
const facades=process.argv.includes('--vesper-facades');
const blocks=process.argv.includes('--vesper-blocks');
const town=process.argv.includes('--town-facades');
const outDir=blocks?path.join(dir,'..','vesper_blocks'):town?path.join(dir,'..','town_facades'):facades?path.join(dir,'..','vesper_facades'):dir;
const townRegions={
  jing:{...regions.jing,gallery:[431,399,621,587],quarter:[775,310,1115,565]},
  brumere:{...regions.brumere,arcade:[974,254,1179,427],court:[504,284,837,553],docks:[460,359,1071,589]}
};
const records=[];
// Extra diagnostics stay separate from the original 21 regions. Use the
// same full-frame rectangles before and after, with no motion-based rejection.
const zones = process.argv.includes('--zones');
const revised = process.argv.includes('--refine');
const selected = process.argv.find(k=>k.startsWith('--map='))?.slice(6);
if(revised && (!horizon || town || facades || blocks)) throw Error('Use --horizon --refine');
if (selected && (!revised || !(selected in regions))) throw Error('Use --refine --map=<map>');
if (zones && (!horizon || town || facades || blocks)) throw Error('Use --horizon --zones');
const detailZones={
  station:{optic:{
    // First three strips partition the measured 452 x 294 area exactly.
    'lane-and-trees':[574,303,754,597],
    'posts-and-shade':[754,303,830,597],
    'building-side':[830,303,1026,597],
    'near-windows':[1070,256,1158,630],
    'far-frontage':[909,250,1024,480],
    'traffic':[485,320,532,645],
    'road-centre':[544,325,587,580],
    'trees':[638,361,724,590]
  }},
  jing:{
    pagodas:{'left-tower':[600,294,678,456],'right-tower':[997,346,1080,487],'kite-path':[926,280,995,335]},
    district:{'rock-face':[756,383,835,436],'roofs':[887,584,993,649],'bridge-rail':[700,322,781,354]}
  }
};
for(const [map,shots] of Object.entries(blocks?{blocks:regions.vesper}:town?townRegions:facades?{facades:regions.vesper}:regions)){
  if (selected && map!==selected) continue;
  const areas=Object.entries(shots).flatMap(([key,original])=>{
    const parts=zones ? Object.entries(detailZones[map]?.[key]??{}) : [['',original]];
    return parts.map(([name,rect])=>({key,name,rect}));
  });
  for(const {key,name,rect} of areas){
    const row={map,key,rect};
    if(name)row.zone=name;
    for(const pass of ['before','after']){
      const version=revised?(pass==='before'?'after':'revised'):pass;
      const folder=path.join(dir,(town?'town_':'')+map+'_'+version);
      const log=horizon?path.join(dir,'..','..','horizon_'+(map==='station'?'ch01':map)+'_'+version+'.log'):blocks?path.join(outDir,pass+'.log'):town?path.join(outDir,map+'_'+pass+'.log'):facades?path.join(outDir,'distance_'+pass+'.log'):folder+'.log';
      const csv=fs.readFileSync(log,'utf8').split(/\r?\n/).find(l=>l.startsWith('SKY '+key+' '));
      if(!csv)throw Error(folder+' missing '+key);
      if(horizon) {
        const fsr2=version!=='before'||map!=='station';
        const settings=fs.readFileSync(log,'utf8').split(/\r?\n/).find(l=>l.startsWith((version!=='before'?'READY ':'HORIZON ')+key+' '));
        if(!settings?.includes('mode '+(fsr2?'2':'0')+' scale 1.0')||!csv.includes('(1600, 900) TAA '+(!fsr2)))throw Error(csv+' unexpected sampling');
      }else if(!csv.includes('(1600, 900) TAA true')) throw Error(csv+' unexpected resolution or TAA');
      const focus=Number(csv.split(' ')[4]);
      if(!(focus>0) || (row.focus && Math.abs(row.focus-focus)>.001)) throw Error(csv+' focal length mismatch');
      row.focus=focus;
      row[pass]=measure(path.join(folder,key+'.rgb'),focus,rect);
    }
    records.push(row);
    console.log(map,name?key+'/'+name:key,...['dc','pct','dy','contrast','luma','gradient'].map(k=>row.before[k]+'->'+row.after[k]));
  }
}
if(!selected)fs.writeFileSync(path.join(outDir,(revised?'revised_':'')+(zones?'zone_metrics.json':'metrics.json')),JSON.stringify(records,null,2)+'\n');
