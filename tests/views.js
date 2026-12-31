await ev("muted=true;elapsed=3")
for(let k=0;k<3;k++){
 await ev(`model=${k};paint=[0,1,3][model];garage();frame(0)`)
 await shot('side'+k)
 for(let [id,angle] of [['nose',2.47],['tail',.48]]){
 await ev(`(()=>{const o=hero.root.position;let a=p.a+${angle};camera.clearViewOffset();camera.fov=38;camera.updateProjectionMatrix();camera.position.set(o.x-5.85*sin(a),o.y+1.36,o.z+5.85*cos(a));camera.lookAt(o.x,o.y+.78,o.z);streamGeometry();renderer.render(world,camera)})()`)
 await shot(id+k)
 }
}
console.log(await ev("Array.from(cacheCar).map(([k,g])=>[k,g.index.count/3])"))
