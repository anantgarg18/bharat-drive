// Convert compressed mobile assets to Godot 4.4-compatible glTF.
// Original source licenses remain unchanged.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { dequantize } from '@gltf-transform/functions';
import { MeshoptDecoder } from 'meshoptimizer';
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
