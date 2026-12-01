// node wbuild.js <preset> <outdir> '<json overrides>' [pitchprefix]
const fs=require('fs');const S=__dirname+'/..';
eval(fs.readFileSync(S+'/build/core.filled.js','utf8'));eval(fs.readFileSync(S+'/src/presets.js','utf8')+';globalThis.PRESETS=PRESETS;');
const C=globalThis.TehkanCore;const files={};for(const f of fs.readdirSync(S+'/rom'))files[f]=new Uint8Array(fs.readFileSync(S+'/rom/'+f));
const cfg=JSON.parse(JSON.stringify(PRESETS[process.argv[2]]));cfg.passes=true;cfg.spin=128;cfg.tackle=true;
Object.assign(cfg,JSON.parse(process.argv[4]||'{}'));
const out=C.build(files,cfg);const od=process.argv[3];fs.mkdirSync(od,{recursive:true});
for(const k in out)fs.writeFileSync(od+'/'+k,out[k]);
if(process.argv[5]){for(let r=0;r<8;r++){const im=C.renderPitch(out,r,2);const b=Buffer.alloc(im.w*im.h*3);for(let i=0;i<im.w*im.h;i++)for(let k=0;k<3;k++)b[i*3+k]=im.px[i*4+k];fs.writeFileSync(process.argv[5]+'_'+r+'.ppm',Buffer.concat([Buffer.from(`P6 ${im.w} ${im.h} 255\n`),b]));}}
console.log('ok');
