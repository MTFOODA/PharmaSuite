import assert from 'node:assert/strict';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {writeFileSync,unlinkSync} from 'node:fs';
import {resolve} from 'node:path';
import {sql,literal as q,project} from './lib/supabase-cli.mjs';
import {scenario} from './scenario-products.mjs';
const tenants=sql(`select p.id,a.user_id,a.username,a.password_change_required from greencare.pharmacies p
 join greencare.pharmacy_memberships m on m.pharmacy_id=p.id join greencare.accounts a on a.user_id=m.user_id
 where a.username in('hussam','elshaab') and m.role='owner';`,true);
assert.equal(tenants.length,2,'Both requested independent owners must exist');
const h=tenants.find(t=>t.username==='hussam'),s=tenants.find(t=>t.username==='elshaab');
const counts=sql(`select p.name,count(distinct x.id) products,count(distinct b.id) batches,count(distinct z.id) balances,
 sum(z.quantity_on_hand) units from greencare.pharmacies p join greencare.products x on x.pharmacy_id=p.id and x.demo_scenario=${q(scenario)}
 join greencare.stock_batches b on b.pharmacy_id=p.id and b.product_id=x.id join greencare.stock_balances z on z.pharmacy_id=p.id and z.batch_id=b.id group by p.id order by p.name;`,true);
assert.equal(counts.length,2);
for(const row of counts){assert.equal(row.products,130);assert.equal(row.batches,520);assert.equal(row.balances,520);}
// CLI --read-only يقبل SELECT منفرداً فقط؛ المعاملة التالية تفرض READ ONLY على الخادم نفسه.
const checks=sql(`begin read only;
select set_config('request.jwt.claims',jsonb_build_object('sub',${q(h.user_id)},'role','authenticated')::text,true);
set local role authenticated;
do $$ declare inventory jsonb; arabic text; begin
 if (select count(*) from greencare.products where pharmacy_id=${q(s.id)})<>0 then raise exception 'Foreign product read'; end if;
 if (select count(*) from greencare.stock_balances where pharmacy_id=${q(s.id)})<>0 then raise exception 'Foreign stock read'; end if;
 if (select count(*) from greencare.suppliers where pharmacy_id=${q(s.id)})<>0 then raise exception 'Foreign supplier read'; end if;
 begin perform greencare.pharmacy_workspace(${q(s.id)}); raise exception 'Foreign RPC read'; exception when insufficient_privilege then null; end;
 inventory:=greencare.inventory_page(${q(h.id)},null,'PS-DEMO-H-130');
 if jsonb_array_length(inventory)<>4 then raise exception 'SKU search missed batches/locations'; end if;
 select name_ar into arabic from greencare.products where pharmacy_id=${q(h.id)} and sku='PS-DEMO-H-130';
 if jsonb_array_length(greencare.inventory_page(${q(h.id)},null,arabic))<>4 then raise exception 'Arabic search failed'; end if;
 if jsonb_array_length(greencare.pos_products(${q(h.id)},'PS-DEMO-H-',true))<>40 then raise exception 'POS paging failed'; end if;
 if jsonb_array_length(greencare.pos_products(${q(h.id)},'PS-DEMO-H-',false))<>0 then raise exception 'Demo entered actual POS'; end if;
end $$;
reset role;
select set_config('request.jwt.claims',jsonb_build_object('sub',${q(s.user_id)},'role','authenticated')::text,true);
set local role authenticated;
do $$ begin
 if exists(select 1 from greencare.products where pharmacy_id=${q(h.id)}) then raise exception 'Reverse tenant isolation failed'; end if;
 ${s.password_change_required?`begin perform greencare.pharmacy_workspace(${q(s.id)}); raise exception 'Initial password gate bypassed'; exception when insufficient_privilege then null; end;`:
 `if (greencare.pharmacy_workspace(${q(s.id)})->>'products')::integer<130 then raise exception 'Owner workspace unavailable'; end if;`}
end $$;
reset role;
do $$ begin
 if exists(select 1 from greencare.stock_balances b join greencare.stock_batches lot on lot.pharmacy_id=b.pharmacy_id and lot.id=b.batch_id
  join greencare.products p on p.pharmacy_id=lot.pharmacy_id and p.id=lot.product_id
  where p.demo_scenario=${q(scenario)} and b.quantity_on_hand<>(select coalesce(sum(m.quantity_delta),0) from greencare.stock_movements m where m.pharmacy_id=b.pharmacy_id and m.balance_id=b.id))
 then raise exception 'Movement ledger does not reconcile'; end if;
 if exists(select 1 from greencare.stock_balances b join greencare.stock_batches lot on lot.pharmacy_id=b.pharmacy_id and lot.id=b.batch_id
  join greencare.products p on p.pharmacy_id=lot.pharmacy_id and p.id=lot.product_id
  where p.demo_scenario=${q(scenario)} and b.storage_unit_id is null) then raise exception 'Missing physical position'; end if;
 if exists(select 1 from greencare.products where demo_scenario=${q(scenario)} and listing_status='published') then raise exception 'Demo publication'; end if;
end $$;
select 'tenant isolation both directions, initial password gate, bilingual/SKU search, POS paging, unpublished demo separation, physical assignment and movement-ledger reconciliation passed' result;
rollback;`);
let concurrency='Not requested';
if(process.argv.includes('--concurrency')){
 // طلبان متنافسان على مخزون تدريبي مصرح به فقط؛ نجاح واحد يظل كعملية تدريبية مؤرخة.
 const keys=['a0170000-0000-4000-a000-000000000021','b0170000-0000-4000-a000-000000000021'];
 const existing=sql(`select request_id from greencare.business_requests where pharmacy_id=${q(h.id)} and request_id in(${keys.map(q).join(',')});`,true);
 if(existing.length){assert.equal(existing.length,1);concurrency='Previously recorded: exactly one competing training sale committed';}
 else{
  const item=sql(`select p.id,p.selling_price::text price,sum(b.quantity_on_hand-b.quantity_reserved)::integer quantity
   from greencare.products p join greencare.stock_batches t on t.pharmacy_id=p.pharmacy_id and t.product_id=p.id
   join greencare.stock_balances b on b.pharmacy_id=p.pharmacy_id and b.batch_id=t.id
   join greencare.stock_locations l on l.pharmacy_id=b.pharmacy_id and l.id=b.location_id
   where p.pharmacy_id=${q(h.id)} and p.sku='PS-DEMO-H-106' and p.demo_scenario=${q(scenario)} and l.location_type='store'
   and t.status='available' and t.expires_on>current_date group by p.id;`,true)[0];
  assert.ok(item.quantity>2);
  const quantity=Math.floor(item.quantity/2)+1;
  const run=promisify(execFile),files=[];
  try{
   const results=await Promise.all(keys.map(async(key)=>{
    const file=resolve(`supabase/.temp/concurrent-${key}.sql`);files.push(file);
    writeFileSync(file,`begin;select set_config('request.jwt.claims',jsonb_build_object('sub',${q(h.user_id)},'role','authenticated')::text,true);
     set local role authenticated;select greencare.confirm_pos_sale(${q(h.id)},${q(key)},
     ${q(JSON.stringify([{product_id:item.id,quantity,expected_price:item.price}]))}::jsonb,true);commit;`,'utf8');
    try{await run(process.execPath,[process.env.SUPABASE_CLI_PATH,'db','query',`--remote=${project}`,'--file',file,'--yes','--output','json'],{encoding:'utf8',maxBuffer:1024*1024});return 'committed';}
    catch(e){assert.match(String(e.stderr),/insufficient_stock/,'Expected stock rejection rather than a transport failure');return 'stock_rejected';}
   }));
   assert.equal(results.filter(v=>v==='committed').length,1);assert.equal(results.filter(v=>v==='stock_rejected').length,1);
   const left=sql(`select sum(b.quantity_on_hand-b.quantity_reserved)::integer quantity from greencare.stock_balances b
    join greencare.stock_batches t on t.pharmacy_id=b.pharmacy_id and t.id=b.batch_id join greencare.stock_locations l on l.id=b.location_id and l.pharmacy_id=b.pharmacy_id
    where b.pharmacy_id=${q(h.id)} and t.product_id=${q(item.id)} and l.location_type='store';`,true)[0].quantity;
   assert.equal(left,item.quantity-quantity);concurrency='Two concurrent requests: one committed training sale, one stock rejection, exact remaining balance';
  }finally{for(const file of files)unlinkSync(file);}
 }
}
console.log(JSON.stringify({counts,checks,concurrency,new_owner_initial_password_gate:s.password_change_required}));
