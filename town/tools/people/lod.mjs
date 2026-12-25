import {MeshoptSimplifier as S} from './web/vendor/meshoptimizer-0.22.0/meshopt_simplifier.module.js';import fs from 'fs';
await S.ready;S.useExperimentalFeatures=true;
const j=JSON.parse(fs.readFileSync('/tmp/lod/in.json'));const out={};
for(const [k,q] of Object.entries(j)){const p=new Float32Array(fs.readFileSync(`/tmp/lod/${k}.p`).buffer.slice(0));const b=fs.readFileSync(`/tmp/lod/${k}.i`);const ix=new Uint32Array(b.buffer.slice(b.byteOffset,b.byteOffset+b.length));const pb=fs.readFileSync(`/tmp/lod/${k}.p`);const P=new Float32Array(pb.buffer.slice(pb.byteOffset,pb.byteOffset+pb.length));const ub=fs.readFileSync(`/tmp/lod/${k}.u`);const U=new Float32Array(ub.buffer.slice(ub.byteOffset,ub.byteOffset+ub.length));
out[k]=q.t.map((t,n)=>{let r=S.simplifyWithAttributes(ix,P,3,U,2,[.3,.3],null,t*3,.08+.1*n,[])[0];if(r.length>t*4.5){const z=S.simplifySloppy?S.simplifySloppy(ix,P,3,null,t*3,.2)[0]:r;if(z&&z.length>t*1.5)r=z}fs.writeFileSync(`/tmp/lod/${k}.${n+1}`,Buffer.from(r.buffer,r.byteOffset,r.byteLength));return r.length/3})}
console.log(JSON.stringify(out));
