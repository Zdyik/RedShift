// Run from the REDSHIFT root after gltfpack (see materials/SOURCES.md).
const fs=require("fs"),src="qa/jing_sources/valley/",dst="game/worlds/jing/materials/scans/";
for(let id of ['cliff','face','tree','fern']){
 let d=JSON.parse(fs.readFileSync(src+'jl_'+id+'.gltf'));
 for(let i of d.images){
  let f=i.uri, local="../forest/"+f.split("/").pop();
  if(fs.existsSync(dst+local) && fs.readFileSync(dst+local).equals(fs.readFileSync(src+f)))i.uri=local;
  else fs.copyFileSync(src+f,dst+f);
 }
 let bin=d.buffers[0].uri,b=fs.readFileSync(src+bin)
 if(id=='cliff')wrapCliff(d,b)
 if(id=='tree'){
  let attr=d.meshes[0].primitives[0].attributes;
  attr.TEXCOORD_0=attr.TEXCOORD_1;delete attr.TEXCOORD_1;
  let a=d.accessors[attr.TEXCOORD_0],v=d.bufferViews[a.bufferView],mat=d.materials[0];
  let {scale,offset}=mat.normalTexture.extensions.KHR_texture_transform;
  for(let j=0;j<a.count;j++)for(let k=0;k<2;k++){
   let pos=(a.byteOffset||0)+(v.byteOffset||0)+j*(v.byteStride||8)+k*4
   b.writeFloatLE(b.readFloatLE(pos)*scale[k]+offset[k],pos)
  }
  for(let m of [mat.normalTexture,mat.pbrMetallicRoughness.baseColorTexture,mat.pbrMetallicRoughness.metallicRoughnessTexture]){delete m.texCoord;delete m.extensions;}
  delete d.extensionsUsed;
 }
 fs.writeFileSync(dst+bin,b);
 fs.writeFileSync(dst+'jl_'+id+'.gltf',JSON.stringify(d,null,2)+'\n');
}
// Bend the horizontal section around a rock pillar, tucking the four
// open sides into the existing core. Transform normals by inverse transpose.
function wrapCliff(d, b) {
 const attrs=d.meshes[0].primitives[0].attributes
 const pa=d.accessors[attrs.POSITION],na=d.accessors[attrs.NORMAL]
 function channel(a){
  const v=d.bufferViews[a.bufferView],base=(v.byteOffset||0)+(a.byteOffset||0)
  return (i,val)=>[0,1,2].map(k=>{
   const off=base+i*(v.byteStride||12)+k*4
   if(val) b.writeFloatLE(val[k],off)
   return b.readFloatLE(off)
  })
 }
 const pt=channel(pa),normal=channel(na), R=15.2
 function fall(v){let u=Math.max(0,Math.min(1,v));return u*u*(3-2*u)}
 function profile(x,y){
  return 6.6*(fall((y-7.4)/1.98)+fall((2.17-y)/2.05))+4*fall((Math.abs(x)-40)/4.7)
 }
 pa.min=[Infinity,Infinity,Infinity];pa.max=[-Infinity,-Infinity,-Infinity]
 for(let i=0;i<pa.count;i++){
  const [x,y,z]=pt(i),[nx,ny,nz]=normal(i),a=x/R,c=Math.cos(a),s=Math.sin(a)
  const r=Math.max(3,R+z-profile(x,y))
  const xx=(nx+nz*(profile(x+.01,y)-profile(x-.01,y))*50)*R/r
  const yy=ny+nz*(profile(x,y+.01)-profile(x,y-.01))*50
  const l=Math.hypot(xx,yy,nz)||1
  normal(i,[(c*xx+s*nz)/l,yy/l,(c*nz-s*xx)/l])
  pt(i,[s*r,y-4.5,c*r]).forEach((v,k)=>{
   pa.min[k]=Math.min(pa.min[k],v)
   pa.max[k]=Math.max(pa.max[k],v)
  })
 }
}
