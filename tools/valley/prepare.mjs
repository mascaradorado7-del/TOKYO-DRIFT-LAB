// Optional offline rebuild from the two unmodified owner-supplied GLBs.
// Run from a scratch folder with meshoptimizer 1.3.0 installed next to this file.
import fs from 'node:fs'
import {createHash} from 'node:crypto'
import {MeshoptDecoder,MeshoptSimplifier} from 'meshoptimizer'
await Promise.all([MeshoptDecoder.ready,MeshoptSimplifier.ready])
const sources=[
 ['tree','cherry blossom 3d model.glb','4f244306ca290528723685e7127200b9175811ba9553e503f4f5a472adabfb5b'],
 ['car','white sports car 3d model.glb','659bb33a6272280e2c49ffe173b92e747d314ca66b6dfddc7a535223f3003464']
]
for(const [name,file,hash] of sources){
 const b=fs.readFileSync(file)
 if(createHash('sha256').update(b).digest('hex')!==hash)throw Error('Unexpected GLB layout: '+file)
 const len=b.readUInt32LE(12),j=JSON.parse(b.slice(20,20+len)),data=b.slice(28+len)
 for(const [i,v] of j.bufferViews.entries()){
  const e=v.extensions?.EXT_meshopt_compression
  let out
  if(e){
   out=new Uint8Array(v.byteLength)
   MeshoptDecoder.decodeGltfBuffer(out,e.count,e.byteStride,data.slice(e.byteOffset,e.byteOffset+e.byteLength),e.mode,e.filter)
  }else out=data.slice(v.byteOffset||0,(v.byteOffset||0)+v.byteLength)
  fs.writeFileSync(name+i,out)
 }
}
const read=(i,Type=Float32Array)=>{
 const b=fs.readFileSync('car'+i)
 return new Type(b.buffer,b.byteOffset,b.byteLength/4)
}
const p=read(3),uv=read(5),idx=read(6,Uint32Array)
for(const [k,count] of [138000,64000,34000,14500,5100].entries()){
 const [indices,error]=MeshoptSimplifier.simplifyWithAttributes(idx,p,3,uv,2,[.12,.12],null,count*3,.015,['Prune'])
 console.log(k,indices.length/3,error)
 fs.writeFileSync('clean'+k,indices)
}
