const assert=require('node:assert/strict')
const sizes=await ev(`(()=>{
 const history=[]
 for(const [n,ms] of [[12,900],[12,900],[12,900],[800,16]]){
   for(let i=0;i<n;i++)sampleFrame(ms)
   history.push(quality)
 }
 return history
})()`)
console.log(sizes)
assert.deepEqual(sizes,[.68,.48,.48,1])
