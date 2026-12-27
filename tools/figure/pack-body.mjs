// figure.bin + figure.tex + figure.meta.json -> figure-body.bin (raw deflate): "FBB1", UInt32 header length, JSON header,
// then the arrays of export.mjs one after another and the texture (RGBA).
import fs from 'node:fs';import zlib from 'node:zlib';
const m=JSON.parse(fs.readFileSync('figure.meta.json')),h0=Buffer.from(JSON.stringify({vertices:m.n,triangles:m.tri,texture:m.tex,muscles:m.names,tendons:m.names.filter((_,i)=>m.tendon[i])})),h=Buffer.concat([h0,Buffer.alloc((4-(8+h0.length)%4)%4,32)]),l=Buffer.alloc(4);l.writeUInt32LE(h.length);
const mesh=fs.readFileSync('figure.bin'),tex=zlib.inflateRawSync(fs.readFileSync('figure.tex'));if(mesh.length!=m.n*36+m.tri*12||tex.length!=m.tex**2*4)throw Error('sizes '+mesh.length+' '+(m.n*36+m.tri*12)+' '+tex.length);
const o=zlib.deflateRawSync(Buffer.concat([Buffer.from('FBB1'),l,h,mesh,tex]),{level:9});fs.writeFileSync(process.argv[2]??'figure-body.bin',o);console.log(o.length);
