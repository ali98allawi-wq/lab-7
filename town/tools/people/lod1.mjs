import {MeshoptSimplifier as S} from './web/vendor/meshoptimizer-0.22.0/meshopt_simplifier.module.js';import fs from 'fs';
await S.ready;const [f,n,e]=process.argv.slice(2);const rd=(x,T)=>{const b=fs.readFileSync(x);return new T(b.buffer.slice(b.byteOffset,b.byteOffset+b.length))};
const r=S.simplify(rd(f+'.i',Uint32Array),rd(f+'.p',Float32Array),3,n*3,+e,[])[0];fs.writeFileSync(f+'.o',Buffer.from(r.buffer,r.byteOffset,r.byteLength));console.log(r.length/3)
