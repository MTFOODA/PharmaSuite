import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import test from 'node:test';
const source=fs.readFileSync('frontend/greencare/web/passkey_bridge.js','utf8');
function fixture(cancel=false) {
 const calls=[]; const bytes=Uint8Array.of(1,2,3).buffer;
 const credential={id:'fixture',rawId:bytes,type:'public-key',response:{clientDataJSON:bytes,attestationObject:bytes,authenticatorData:bytes,signature:bytes,userHandle:bytes,getTransports:()=>['internal']},getClientExtensionResults:()=>({})};
 const context=vm.createContext({Uint8Array,AbortController,DOMException,btoa,atob,isSecureContext:true,PublicKeyCredential:{},navigator:{credentials:{
  create:async request=>{calls.push(request);if(cancel)throw new DOMException('Cancelled','NotAllowedError');return credential;},
  get:async request=>{calls.push(request);if(cancel)throw new DOMException('Cancelled','NotAllowedError');return credential;}
 }}});
 vm.runInContext(source,context);return{bridge:context.PasskeyAuthenticator,calls};
}
test('bridge forwards RP/challenge/required verification to native WebAuthn and serializes its result',async()=>{
 const {bridge,calls}=fixture();
 const data=JSON.parse(await bridge.login(JSON.stringify({publicKey:{challenge:'AQID',rpId:'fixture.test',userVerification:'required',allowCredentials:[]}})));
 assert.equal(calls[0].publicKey.rpId,'fixture.test');assert.equal(calls[0].publicKey.userVerification,'required');
 assert.deepEqual([...calls[0].publicKey.challenge],[1,2,3]);assert.equal(data.response.signature,'AQID');assert.equal(data.type,'public-key');
});
test('cancelled browser ceremony returns a bounded cancellation error',async()=>{
 const {bridge}=fixture(true);
 await assert.rejects(bridge.login(JSON.stringify({publicKey:{challenge:'AQID',rpId:'fixture.test',userVerification:'required'}})),error=>JSON.parse(error).code==='cancelled');
});
