import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';

// هويات اختبار حقيقية من Auth Admin؛ بيانات التطبيق محصورة في BEGIN/ROLLBACK.
const ref = 'ughstqmynlougwlwsbgm';
const cliPath = process.env.SUPABASE_CLI_PATH;
if (!cliPath) throw new Error('SUPABASE_CLI_PATH is required');
function cli(args) {
  try { return JSON.parse(execFileSync(process.execPath,[cliPath,...args,'--output','json'],
    {encoding:'utf8',stdio:['ignore','pipe','pipe']})); }
  catch { throw new Error('Database check failed; credential-bearing command output suppressed.'); }
}
const keys=cli(['projects','api-keys',`--remote=${ref}`,'--reveal']);
const rows=Array.isArray(keys)?keys:keys.keys??keys.api_keys??keys.rows;
const service=rows.find((key)=>key.name==='service_role');
const secret=service?.api_key??service?.key;
if(!secret)throw new Error('Service credential unavailable');
const headers={apikey:secret,Authorization:`Bearer ${secret}`,'Content-Type':'application/json'};
const run=crypto.randomUUID();
const request=crypto.randomUUID();
const users=[];
async function identity(label) {
  const email=`ps-${run.slice(0,8)}-${label}@example.invalid`;
  const result=await fetch(`https://${ref}.supabase.co/auth/v1/admin/users`,{method:'POST',headers,
    body:JSON.stringify({email,password:crypto.randomUUID()+'Aa1!',email_confirm:true,
      app_metadata:{pharmasuite_test_run:run,greencare_provisioning_request:request}})});
  assert.equal(result.ok,true,'Isolated Auth identity creation failed');
  const user=await result.json(); users.push(user.id);
  return {id:user.id,email};
}
let failure;
try {
  const owner=await identity('owner'); const cashier=await identity('cashier'); const staff=await identity('newstaff');
  const tenant=crypto.randomUUID(),other=crypto.randomUUID(),otherProduct=crypto.randomUUID();
  const otherLocation=crypto.randomUUID(),otherBatch=crypto.randomUUID();
  const sql=`begin;
insert into greencare.accounts(user_id,username,email,password_change_required) values
('${owner.id}','t${run.slice(0,8)}owner','${owner.email}',false),('${cashier.id}','t${run.slice(0,8)}cash','${cashier.email}',false);
insert into greencare.pharmacies(id,name) values('${tenant}','PS-test-${run}-A'),('${other}','PS-test-${run}-B');
insert into greencare.pharmacy_memberships(pharmacy_id,user_id,role) values
('${tenant}','${owner.id}','owner'),('${tenant}','${cashier.id}','cashier');
insert into greencare.products(id,pharmacy_id,name_en,product_kind) values('${otherProduct}','${other}','Isolated foreign item','other');
insert into greencare.stock_locations(id,pharmacy_id,name,location_type) values('${otherLocation}','${other}','Isolated foreign location','store');
insert into greencare.stock_batches(id,pharmacy_id,product_id,lot_number,unit_cost) values('${otherBatch}','${other}','${otherProduct}','FOREIGN-TEST',1);
insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,quantity_on_hand) values('${other}','${otherBatch}','${otherLocation}',5);
select set_config('request.jwt.claims','{"sub":"${owner.id}","role":"authenticated","user_metadata":{"role":"admin"}}',true);
set local role authenticated;
do $$ declare loc uuid; cabinet uuid; shelf uuid; drawer uuid; supplier uuid; item uuid; response jsonb; repeated jsonb;
 lines jsonb; req uuid:=gen_random_uuid(); inventory jsonb; units integer;
begin
 if greencare_private.is_platform_admin() then raise exception 'User metadata escalated role'; end if;
 loc:=(greencare.save_stock_location('${tenant}','Isolated pharmacy','store')->>'id')::uuid;
 cabinet:=(greencare.save_storage_unit('${tenant}',loc,'Cabinet','A','cabinet')->>'id')::uuid;
 shelf:=(greencare.save_storage_unit('${tenant}',loc,'Shelf','A-S','shelf',cabinet)->>'id')::uuid;
 drawer:=(greencare.save_storage_unit('${tenant}',loc,'Drawer','A1','drawer',shelf)->>'id')::uuid;
 begin perform greencare.save_storage_unit('${tenant}',loc,'Wrong','WRONG','drawer',cabinet);
  raise exception 'Invalid parent accepted'; exception when invalid_parameter_value then null; end;
 supplier:=(greencare.save_supplier('${tenant}','Isolated supplier')->>'id')::uuid;
 select p.id into item from greencare.create_custom_product('${tenant}','Isolated item',null,null,null,'other',null,150,2) p;
 lines:=jsonb_build_array(jsonb_build_object('product_id',item,'lot_number','TEST-LOT','quantity',8,'unit_cost','10.25'));
 response:=greencare.receive_purchase('${tenant}',req,supplier,loc,'TEST-INVOICE',lines);
 repeated:=greencare.receive_purchase('${tenant}',req,supplier,loc,'TEST-INVOICE',lines);
 if response<>repeated then raise exception 'Idempotent result changed'; end if;
 if (select count(*) from greencare.purchases where pharmacy_id='${tenant}')<>1 then raise exception 'Duplicate purchase'; end if;
 if (response->>'subtotal')::numeric<>82 then raise exception 'Incorrect exact EGP total'; end if;
 select sum(quantity_on_hand) into units from greencare.stock_balances where pharmacy_id='${tenant}';
 if units<>8 then raise exception 'Duplicate or missing stock'; end if;
 begin perform greencare.receive_purchase('${tenant}',req,supplier,loc,'OTHER-INVOICE',lines);
  raise exception 'Conflicting request reuse accepted'; exception when invalid_parameter_value then null; end;
 inventory:=greencare.inventory_page('${tenant}');
 if jsonb_array_length(inventory)<>1 or (inventory->0->>'available_quantity')::integer<>8 then raise exception 'Inventory projection incorrect'; end if;
 if exists(select 1 from greencare.stock_balances where pharmacy_id='${other}') then raise exception 'Cross-tenant balance leak'; end if;
 begin perform greencare.save_supplier('${other}','Should fail'); raise exception 'Cross-tenant mutation accepted';
  exception when insufficient_privilege then null; end;
 begin insert into greencare.platform_admins(user_id) values('${owner.id}'); raise exception 'Direct admin grant accepted';
  exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims','{"sub":"${cashier.id}","role":"authenticated"}',true);
do $$ declare inventory jsonb; begin
 inventory:=greencare.inventory_page('${tenant}');
 if jsonb_array_length(inventory)<>1 or inventory->0->>'unit_cost' is not null then raise exception 'Cashier cost leak'; end if;
 begin perform greencare.save_supplier('${tenant}','Cashier should fail'); raise exception 'Cashier financial mutation accepted';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare result jsonb; repeated jsonb; begin
 begin perform greencare_private.reserve_account_provision('${owner.id}',gen_random_uuid(),'foreign-test','foreign@example.invalid','cashier','${other}',null);
  raise exception 'Owner provisioned foreign tenant'; exception when insufficient_privilege then null; end;
 begin perform greencare_private.reserve_account_provision('${owner.id}',gen_random_uuid(),'owner-test','owner@example.invalid','owner','${tenant}',null);
  raise exception 'Owner escalated role'; exception when insufficient_privilege then null; end;
 perform greencare_private.reserve_account_provision('${owner.id}','${request}','t${run.slice(0,8)}new','${staff.email}','cashier','${tenant}',null);
 result:=greencare_private.finish_account_provision('${owner.id}','${request}','${staff.id}');
 repeated:=greencare_private.finish_account_provision('${owner.id}','${request}','${staff.id}');
 if result<>repeated then raise exception 'Account provisioning not idempotent'; end if;
 if not (select password_change_required from greencare.accounts where user_id='${staff.id}') then raise exception 'Initial password gate missing'; end if;
 if not exists(select 1 from greencare.pharmacy_memberships where pharmacy_id='${tenant}' and user_id='${staff.id}' and role='cashier') then raise exception 'Membership missing'; end if;
end $$;
select 'isolated hierarchy, purchasing, idempotency, role, tenant and provisioning checks passed' as result;
rollback;`;
  const path=resolve('supabase/.temp/verify-database-workflows.sql'); writeFileSync(path,sql,'utf8');
  const result=cli(['db','query',`--remote=${ref}`,'--file',path,'--yes']);
  assert.match(result.rows?.[0]?.result??'',/checks passed/);
  writeFileSync(path,`select count(*)::integer as remaining from greencare.pharmacies where id in ('${tenant}','${other}');`,'utf8');
  const cleanup=cli(['db','query',`--remote=${ref}`,'--read-only','--file',path]);
  assert.equal(cleanup.rows?.[0]?.remaining,0,'Rolled-back tenant fixtures remain');
} catch(error) { failure=error; }
finally {
  for(const id of users) {
    const check=await fetch(`https://${ref}.supabase.co/auth/v1/admin/users/${id}`,{headers});
    const user=await check.json();
    if(user.app_metadata?.pharmasuite_test_run!==run) { failure??=new Error('Test ownership check failed; cleanup stopped'); continue; }
    const removed=await fetch(`https://${ref}.supabase.co/auth/v1/admin/users/${id}`,{method:'DELETE',headers});
    if(!removed.ok)failure??=new Error('Isolated identity cleanup failed');
  }
}
if(failure)throw failure;
console.log('Hosted SQL workflow checks passed and rolled back. All three isolated Auth identities removed.');
