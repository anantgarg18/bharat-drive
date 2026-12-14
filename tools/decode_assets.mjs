// Convert compressed mobile assets to Godot 4.4-compatible glTF.
// Original source licenses remain unchanged.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { dequantize, weld, simplify } from '@gltf-transform/functions';
import { MeshoptDecoder, MeshoptSimplifier } from 'meshoptimizer';
import { existsSync, renameSync, unlinkSync } from 'node:fs';
import { resolve } from 'node:path';
await MeshoptDecoder.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
for (const file of ['tree','lamp','shopfront','foodcart','facade_balcony','facade_cage','facade_services']) {
 const path=resolve('assets/realism',file+'.glb');
 if(!existsSync(path))continue;
 const temp=path+'.decoded.glb';
 try {
  const doc=await io.read(path);
  for(const ext of doc.getRoot().listExtensionsUsed()) {
    if(ext.extensionName==='EXT_meshopt_compression') ext.dispose();
  }
  await doc.transform(dequantize());
  await io.write(temp,doc);
  const again=await io.read(temp);
  const ext=again.getRoot().listExtensionsRequired().map(x=>x.extensionName);
  if(ext.some(x=>['EXT_meshopt_compression','KHR_mesh_quantization','KHR_draco_mesh_compression'].includes(x)))throw Error('Unsupported extensions remain');
  renameSync(temp,path);
  console.log('DECODED ASSET',file,ext);
 } catch(e) {
  console.log('MODEL CONVERSION FAILED',file,e.message);
  if(existsSync(temp))unlinkSync(temp);
  // Do not ship an invalid asset as a successful import.
  unlinkSync(path);
 }
}

// Preserve the source textures and materials while reducing distant tree geometry.
const tree=resolve('assets/realism/tree.glb');
const low=resolve('assets/realism/tree_low.glb');
if(existsSync(tree)){
 try{
  await MeshoptSimplifier.ready;
  const doc=await io.read(tree);
  const count=d=>d.getRoot().listMeshes().reduce((sum,m)=>sum+m.listPrimitives().reduce((s,p)=>s+(p.getIndices()?.getCount()||p.getAttribute('POSITION')?.getCount()||0)/3,0),0);
  const before=count(doc);
  await doc.transform(weld(),simplify({simplifier:MeshoptSimplifier,ratio:0.30,error:0.06}));
  const after=count(doc);
  if(after<=0||after>=before*0.85)throw Error('insufficient triangle reduction');
  await io.write(low,doc);
  console.log('TREE LOD TRIANGLES',before,'->',after);
 }catch(e){
  if(existsSync(low))unlinkSync(low);
  console.log('TREE LOD FALLBACK',e.message);
 }
}
