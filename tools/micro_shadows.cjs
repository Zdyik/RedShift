// Run after micro_rack.gd. Compare energy at the actual wire spacing, never
// raw contrast (false low-frequency stripes may have great contrast).
const fs = require("node:fs")
const assert = require("node:assert/strict")
const path = require("node:path")
const directory = path.join(__dirname,"../qa/evidence/micro")
const load = name => JSON.parse(fs.readFileSync(path.join(directory,name,"series.json"),"utf8"))
const widths = [1,2,3,4,6,10]
const average = a => a.reduce((s,x)=>s+x,0)/a.length
const rms = a => Math.sqrt(average(a.map(x=>x*x)))
const samples = ["before","maskoff","after","instant","after_pan"]
const results = {}
for(const name of samples){
 const frames = load(name)
 assert.equal(frames.length,36)
 assert(frames.every(pair=>pair.length===2&&pair.every(row=>row.length===1600)))
 results[name] = widths.map((w,i)=>{
  const n = 2*w*Math.floor(72/w)
  const xs = Array.from({length:n},(_,k)=>k-n/2)
  const windows = frames.map(pair=>pair.map(row=>xs.map(x=>row[800+(i-2.5)*250+x])))
  function tone(pixels){
   let u=0,v=0
   xs.forEach((x,j)=>{
    const theta=(x+.5)*Math.PI/w
    u+=pixels[j]*Math.cos(theta)
    v+=pixels[j]*Math.sin(theta)
   })
   return {a:Math.hypot(u,v)*(w===1?1:2)/n,phase:Math.atan2(v,u)}
  }
  const stat = windows.map(o=>tone(o[0]))
  const motion = windows.map(o=>tone(o[1]))
  const flicker = average(xs.map((_,j)=>{
   const series = windows.map(row=>row[0][j])
   const mean = average(series)
   return rms(series.map(v=>v-mean))
  }))
  return {w,stat:average(stat.map(o=>o.a)),motion:average(motion.map(o=>o.a)),flicker,
   phase:motion.map(o=>o.phase),still:stat.map(o=>o.phase)}
 })
}
function phaseError(observed,expected,w){
 return rms(observed.map((v,i)=>{
  const a=v-expected[i]
  return Math.atan2(Math.sin(a),Math.cos(a))*w/Math.PI
 }))
}
function small(x){return +x.toFixed(3)}
const report = widths.map((mm,i)=>{
 const row = {mm}
 for(const key of ["before","maskoff","after"]){
  const item = results[key][i]
  row[key] = {staticAmplitude:small(item.stat),movingAmplitude:small(item.motion),staticSD:small(item.flicker)}
  if(mm>=2) row[key].motionErrorPx = small(phaseError(item.phase,results.instant[i].phase,mm))
 }
 const pan = results.after_pan[i].still
 if(mm>=2)row.panErrorPx = small(phaseError(pan,pan.map((_,j)=>pan[0]-j*.375*Math.PI/mm),mm))
 return row
})
console.log(JSON.stringify(report))
for(const {mm,after,maskoff,panErrorPx} of report){
 if(mm>=2){
  assert(after.staticAmplitude>30 && after.movingAmplitude>18,"Contrast "+mm)
  assert(after.staticSD<2.5,"Instability "+mm)
  assert(after.motionErrorPx<.65,"Motion phase "+mm)
  if(mm<=4)assert(after.motionErrorPx<maskoff.motionErrorPx,"Reactive response "+mm)
  assert(panErrorPx<1,"Pan "+mm)
 }
}
fs.writeFileSync(path.join(directory,"metrics.json"),JSON.stringify(report,null,2)+"\n")
