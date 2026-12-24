import {mkdirSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
// أصول CC0 منتقاة من المصدر الرسمي؛ لا طلبات شبكة عند تشغيل التطبيق.
const revision='8884d59e68a7bae0e0e2163af5b6c2ad992c01c8';
const names=['bag','chart','lab','cube','file-text','setting','boy','sheild','lock','heart','zoom','wallet','map-pin','notebook','calender','clock','pencil','trash-can','moon','sun','computer','wifi','tool','key','explorer','copy','plus','locker','notify-heart','travel','money'];
const root='frontend/greencare/assets/icons3d';mkdirSync(root,{recursive:true});
const licenseResponse=await fetch(`https://raw.githubusercontent.com/realvjy/3dicons/${revision}/LICENSE`);
if(!licenseResponse.ok)throw Error('Official license unavailable');
writeFileSync(`${root}/LICENSE`,await licenseResponse.text());
const files=[];
for(let offset=0;offset<names.length;offset+=4){
 const results=await Promise.all(names.slice(offset,offset+4).map(async name=>{
  const response=await fetch(`https://raw.githubusercontent.com/realvjy/3dicons/${revision}/content/3dicons-meta/${name}.md`);
  if(!response.ok)throw Error(`Missing metadata: ${name}`);
  const metadata=await response.text(),url=metadata.match(/^color: (https:\/\/[^\s]+)$/m)?.[1];
  if(!url?.startsWith('https://3dicons.sgp1.cdn.digitaloceanspaces.com/v1/dynamic/color/'))throw Error('Unexpected source');
  const image=await fetch(url);if(!image.ok)throw Error(`Unavailable icon: ${name}`);
  const bytes=Buffer.from(await image.arrayBuffer());if(bytes.subarray(0,8).toString('hex')!=='89504e470d0a1a0a')throw Error('Not PNG');
  writeFileSync(`${root}/${name}.png`,bytes);
  return {name,url,bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex')};
 }));files.push(...results);console.log(`Vendored ${files.length}/${names.length}`);
}
writeFileSync(`${root}/provenance.json`,JSON.stringify({library:'3dicons v1',author:'Vijay Verma / realvjy',license:'CC0-1.0',revision,files},null,2));
console.log(`Total bytes: ${files.reduce((sum,f)=>sum+f.bytes,0)}`);
