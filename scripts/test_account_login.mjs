import test from 'node:test';
import assert from 'node:assert/strict';

// بدائل شبكة اختبارية فقط؛ لا حسابات حقيقية ولا Docker ولا اتصال بخدمة Auth.
const actorId='00000000-0000-4000-8000-000000000001';
const targetId='00000000-0000-4000-8000-000000000002';
const tenant='00000000-0000-4000-8000-000000000003';
let handler, scenario, calls;
globalThis.Deno={env:{get:name=>({SUPABASE_URL:'https://test.supabase.co',SUPABASE_SERVICE_ROLE_KEY:'fixture-service',SUPABASE_ANON_KEY:'fixture-public'})[name]},serve:fn=>{handler=fn;}};
await import('../supabase/functions/account-login/index.ts');
const realFetch=globalThis.fetch;
test.after(()=>{globalThis.fetch=realFetch; delete globalThis.Deno;});
const json=(data,status=200)=>new Response(JSON.stringify(data),{status,headers:{'Content-Type':'application/json'}});
function setup(options={}){
 scenario=options; calls=[];
 globalThis.fetch=async(url,options={})=>{
  const path=new URL(url).pathname, body=options.body?JSON.parse(options.body):null;
  calls.push({path,body});
  if(path==='/auth/v1/user') return options.headers.Authorization==='Bearer fixture-actor' ? json({id:actorId,email:'fixture@example.invalid'}) : json({},401);
  if(path.endsWith('/authorize_staff_switch')){
   assert.equal(options.headers.Authorization,'Bearer fixture-service');
   assert.equal(body.p_actor,actorId);
   if(scenario.deny || (body.p_record && scenario.suspendedAfterAuth)) return json({code:'42501'},403);
   return json('fixture_staff');
  }
  if(path.endsWith('/resolve_account_login')) return json('fixture@example.invalid');
  if(path==='/auth/v1/token'){
   if(body.password!=='fixture-password') return json({error:'invalid_credentials'},400);
   return json({access_token:'fixture-new-access',refresh_token:'fixture-new-refresh',user:{id:scenario.wrongTarget?actorId:targetId}});
  }
  throw new Error('Unexpected test request');
 };
}
function request(extra={},authenticated=true){
 return new Request('https://test.supabase.co/functions/v1/account-login',{
  method:'POST',headers:{'Content-Type':'application/json',Origin:'https://pharmasuite.mtfooda.workers.dev',...(authenticated?{Authorization:'Bearer fixture-actor'}:{})},
  body:JSON.stringify({username:'fixture_staff',password:'fixture-password',pharmacy_id:tenant,target_user_id:targetId,...extra}),
 });
}
test('staff switch rejects anonymous and cross-tenant actor before password exchange',async()=>{
 setup(); assert.equal((await handler(request({},false))).status,401); assert.equal(calls.length,0);
 setup({deny:true}); assert.equal((await handler(request())).status,403);
 assert.equal(calls.some(c=>c.path==='/auth/v1/token'),false);
});
test('staff switch validates UUID and username against the protected directory',async()=>{
 setup(); assert.equal((await handler(request({pharmacy_id:'invalid'}))).status,400);
 setup(); assert.equal((await handler(request({username:'different_user'}))).status,403);
 assert.equal(calls.some(c=>c.path==='/auth/v1/token'),false);
});
test('incorrect staff password returns no session and creates no switch audit',async()=>{
 setup(); const response=await handler(request({password:'wrong'}));
 assert.equal(response.status,401); const data=await response.json();
 assert.equal(data.refresh_token,undefined); assert.equal(calls.some(c=>c.body?.p_record),false);
});
test('successful switch verifies target identity and records the real prior actor',async()=>{
 setup(); const response=await handler(request()); const data=await response.json();
 assert.equal(response.status,200); assert.equal(data.user_id,targetId);
 assert.equal(data.refresh_token,'fixture-new-refresh');
 const audit=calls.find(c=>c.body?.p_record); assert.equal(audit.body.p_actor,actorId);
 assert.equal(audit.body.p_target,targetId); assert.equal(audit.body.p_pharmacy_id,tenant);
 assert.equal(response.headers.get('cache-control'),'no-store');
});
test('target mismatch or membership suspension after Auth cannot return tokens',async()=>{
 for(const options of [{wrongTarget:true},{suspendedAfterAuth:true}]){
  setup(options); const response=await handler(request());
  assert.equal(response.status,403); assert.equal((await response.json()).refresh_token,undefined);
 }
});
test('regular username login remains compatible and does not authorize staff switching',async()=>{
 setup(); const response=await handler(request({pharmacy_id:undefined,target_user_id:undefined},false));
 assert.equal(response.status,200);
 assert.equal(calls.some(c=>c.path.endsWith('/authorize_staff_switch')),false);
});
