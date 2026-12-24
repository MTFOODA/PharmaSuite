import assert from 'node:assert/strict';
import { createHash, randomBytes } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { api, sql, literal as q, serviceHeaders, serviceRpc } from './lib/supabase-cli.mjs';
import { careProducts, categoryNames, scenario } from './scenario-products.mjs';

// قابل لإعادة التشغيل: لا يعيد كلمة مرور أي حساب ولا يعدّل صفوفاً حقيقية موجودة.
const id = value => { const h=createHash('sha256').update(value).digest('hex'); return `${h.slice(0,8)}-${h.slice(8,12)}-4${h.slice(13,16)}-a${h.slice(17,20)}-${h.slice(20,32)}`; };
const inspect=sql(`select p.id,p.name,a.username,a.user_id from greencare.pharmacies p join greencare.pharmacy_memberships m on m.pharmacy_id=p.id
 join greencare.accounts a on a.user_id=m.user_id where a.username in('hussam','elshaab') and m.role='owner' and m.status='active';`,true);
const hussam=inspect.find(r=>r.username==='hussam');
assert.equal(hussam?.id,'45174c75-9140-4eab-ada8-cd67fbf95f7a','Existing Hussam identity must match; no recreation');
const medicines=sql(`select id,name_en,name_ar from (
 select id,name_en,name_ar,ntile(100) over(order by lower(name_en),id) bucket from greencare.global_products
 where product_kind='medicine' and name_ar is not null and name_en ~* '(mg|mcg|[0-9]+%)'
 and name_en ~* '(tab|caps|vial|amp|supp|syr|oral|susp|eye|nasal|inhal|inject)'
 and name_en !~* '(serum|shampoo|facial|toothpaste|baby wash|cosmetic)'
) x where id=(select min(y.id::text)::uuid from (
 select id,ntile(100) over(order by lower(name_en),id) bucket from greencare.global_products
 where product_kind='medicine' and name_ar is not null and name_en ~* '(mg|mcg|[0-9]+%)'
 and name_en ~* '(tab|caps|vial|amp|supp|syr|oral|susp|eye|nasal|inhal|inject)'
 and name_en !~* '(serum|shampoo|facial|toothpaste|baby wash|cosmetic)') y where y.bucket=x.bucket)
 order by lower(name_en);`,true);
assert.equal(medicines.length,100,'Need 100 distinct bilingual pharmaceutical candidates');
const validate=process.argv.includes('--validate');
if(!process.argv.includes('--apply')&&!validate) {
 console.log(JSON.stringify({mode:'read-only',hussam_found:true,elshaab_found:inspect.some(r=>r.username==='elshaab'),
  pharmaceutical_candidates:medicines.length,synthetic_care_products:careProducts.length,scenario})); process.exit(0);
}
let elshaab=inspect.find(r=>r.username==='elshaab');
if(!elshaab&&!validate) {
 const admin=sql(`select a.user_id from greencare.accounts a join greencare.platform_admins p on p.user_id=a.user_id
 where a.username='fooda' and a.active and p.active;`,true)[0]; assert.ok(admin,'Existing platform administrator required');
 const headers=serviceHeaders(), request=id(`${scenario}:elshaab-owner`);
 const email=process.env.PHARMASUITE_ELSHAAB_EMAIL?.trim().toLowerCase();
 assert.ok(email&&/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email),'Explicitly approved owner email required');
 const pending=await serviceRpc(headers,'reserve_account_provision',{p_actor:admin.user_id,p_request_id:request,
  p_username:'elshaab',p_email:email,p_role:'owner',p_pharmacy_name:'El-Shaab Pharmacy'});
 let userId=pending.user_id??await serviceRpc(headers,'find_provisioned_identity',{p_request_id:request});
 if(!userId) {
  const password=randomBytes(24).toString('base64url')+'aA1!';
  // DPAPI محلي لحساب Windows الحالي؛ لا توجد كلمة مرور صريحة في ملف أو سجل أو Git.
  const secretFile=resolve('supabase/.temp/elshaab-initial-password.dpapi');
  execFileSync('powershell.exe',['-NoProfile','-Command',
   'ConvertTo-SecureString $env:PHARMASUITE_SEED_PASSWORD -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -LiteralPath $env:PHARMASUITE_SEED_SECRET_FILE -Encoding UTF8'],
   {env:{...process.env,PHARMASUITE_SEED_PASSWORD:password,PHARMASUITE_SEED_SECRET_FILE:secretFile},stdio:'pipe'});
  const response=await fetch(`${api}/auth/v1/admin/users`,{method:'POST',headers,body:JSON.stringify({email,password,email_confirm:true,
   app_metadata:{greencare_provisioning_request:request,pharmasuite_demo_account:scenario}})});
  assert.equal(response.ok,true,`Auth Admin create failed (${response.status}); no existing account was reset`);
  userId=(await response.json()).id;
 }
 const finished=await serviceRpc(headers,'finish_account_provision',{p_actor:admin.user_id,p_request_id:request,p_user_id:userId});
 elshaab={id:finished.pharmacy_id,user_id:userId,username:'elshaab'};
}
const tenants=[{...hussam,tag:'H',ar:'حسام الدين',variant:1},...(!validate?[{...elshaab,tag:'S',ar:'صيدلية الشعب',variant:2}]:[])];
const medicationIds=medicines.map(m=>q(m.id)).join(',');
const careValues=careProducts.map(([kind,en,ar],i)=>`(${i+101},${q(kind)},${q(en)},${q(ar)})`).join(',\n');
const categories=Object.entries(categoryNames).map(([kind,[en,ar]])=>`(${q(kind)},${q(en)},${q(ar)})`).join(',');
const statements=[];
for(const tenant of tenants) {
 const prefix=`${scenario}:${tenant.id}:`, uuid=key=>q(id(prefix+key));
 statements.push(`do $seed$ declare tenant uuid:=${q(tenant.id)}; owner_id uuid:=${q(tenant.user_id)};
 loc uuid; cabinet uuid; shelf uuid; drawer uuid; supplier uuid; entry record; loc_type text; bucket text; cat uuid;
 batch_no integer; lines jsonb; req uuid; count_existing integer; step integer; maintenance_actor uuid; purchase_line jsonb; new_batch uuid; new_balance uuid;
 begin
 perform pg_advisory_xact_lock(hashtextextended(tenant::text||':demo-seed',0));
 select count(*) into count_existing from greencare.products where pharmacy_id=tenant and demo_scenario=${q(scenario)};
 if count_existing=130 then return; end if;
 if count_existing<>0 then raise exception 'Partial scenario requires inspection; no overwrite'; end if;
 if not exists(select 1 from greencare.pharmacy_memberships where pharmacy_id=tenant and user_id=owner_id and role='owner' and status='active')
 then raise exception 'Owner mismatch'; end if;
 select a.user_id into maintenance_actor from greencare.accounts a join greencare.platform_admins p on p.user_id=a.user_id
  where a.username='fooda' and a.active and p.active;
 if maintenance_actor is null then raise exception 'Authorized maintenance actor missing'; end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',owner_id,'role','authenticated')::text,true);
 update greencare.pharmacies set name_ar=${q(tenant.ar)} where id=tenant and name_ar is null;
 insert into greencare.categories(id,pharmacy_id,slug,name_en,name_ar) values
 (md5(tenant::text||':demo-root')::uuid,tenant,'ps-demo-training','Demonstration inventory','مخزون تدريبي مصطنع');
 insert into greencare.categories(id,pharmacy_id,parent_id,slug,name_en,name_ar)
 select md5(tenant::text||':demo-category:'||kind)::uuid,tenant,md5(tenant::text||':demo-root')::uuid,'ps-demo-'||kind,en,ar
 from (values ${categories}) c(kind,en,ar);
 create temporary table seed_items on commit drop as
 select row_number() over(order by lower(g.name_en),g.id)::integer idx,g.id global_id,g.name_en,g.name_ar,'medicine'::text kind
 from greencare.global_products g where g.id in(${medicationIds});
 insert into seed_items select idx,null::uuid,en,ar,kind from (values ${careValues}) c(idx,kind,en,ar);
 insert into greencare.products(id,pharmacy_id,category_id,global_product_id,name_en,name_ar,product_kind,sku,demo_scenario,
  description_en,description_ar,selling_price,purchase_cost,minimum_stock,verification_status,compliance_status,listing_status,
  source_provider_id,source_product_id,manufacturer,strength,dosage_form,package_size)
 select md5(tenant::text||':demo-product:'||i.idx)::uuid,tenant,md5(tenant::text||':demo-category:'||i.kind)::uuid,
  i.global_id,i.name_en,i.name_ar,i.kind,${q('PS-DEMO-'+tenant.tag+'-')}||lpad(i.idx::text,3,'0'),${q(scenario)},
  'TRAINING ONLY: synthetic inventory, prices, batches and placeholder image. Community identity is unverified; not an authorized medicine price.',
  'للتدريب فقط: مخزون وأسعار ودفعات وصورة توضيحية مصطنعة. الاسم المجتمعي غير موثق وليس سعراً دوائياً معتمداً.',
  (1000+(i.idx*137+${tenant.variant}*211)%12000)::numeric/100,
  ((1000+(i.idx*137+${tenant.variant}*211)%12000)*60/100)::integer::numeric/100,
  case when mod(i.idx,17)=0 then 180 else 12 end,'unverified',case when i.kind='medicine' then 'pending' else 'not_required' end,'draft',
  g.provider_id,g.provider_product_id,g.manufacturer,g.strength,g.dosage_form,coalesce(g.package_size,'Synthetic training package / عبوة تدريبية')
 from seed_items i left join greencare.global_products g on g.id=i.global_id;
 for step in 1..3 loop
  insert into greencare.suppliers(id,pharmacy_id,name,notes) values(md5(tenant::text||':demo-supplier:'||step)::uuid,tenant,
   'DEMO Supplier '||step||' / مورد تدريبي '||step,'Synthetic training supplier; not a licensed distributor claim');
 end loop;
 foreach loc_type in array array['store','warehouse'] loop
  loc:=md5(tenant::text||':demo-location:'||loc_type)::uuid;
  insert into greencare.stock_locations(id,pharmacy_id,name,location_type) values(loc,tenant,
   case when loc_type='store' then 'DEMO Sales floor / منطقة البيع التدريبية' else 'DEMO Warehouse / المخزن التدريبي' end,loc_type);
  for entry in select * from seed_items order by lower(name_en),idx loop
   cabinet:=md5(loc::text||case when entry.kind='medicine' then ':medicine' else ':care' end)::uuid;
   insert into greencare.storage_units(id,pharmacy_id,location_id,code,name_en,name_ar,kind,classification)
   values(cabinet,tenant,loc,case when entry.kind='medicine' then 'MED' else 'CARE' end,
    case when entry.kind='medicine' then 'Medicines · trade name' else 'Care and supplies' end,
    case when entry.kind='medicine' then 'الأدوية · الاسم التجاري' else 'العناية والمستلزمات' end,'cabinet','DEMO · Alphabetical trade names') on conflict(id) do nothing;
   bucket:=case when entry.kind<>'medicine' then entry.kind
    when entry.name_en ~ '^[ء-ي]' then case when left(entry.name_en,1) in('ا','أ','إ','آ','ب','ت','ث','ج') then 'أ-ج'
     when left(entry.name_en,1) in('ح','خ','د','ذ','ر') then 'ح-ر' when left(entry.name_en,1) in('ز','س','ش','ص','ض') then 'ز-ض'
     when left(entry.name_en,1) in('ط','ظ','ع','غ','ف','ق') then 'ط-ق' else 'ك-ي' end
    when lower(left(entry.name_en,1)) between 'a' and 'c' then 'A-C' when lower(left(entry.name_en,1)) between 'd' and 'f' then 'D-F'
    when lower(left(entry.name_en,1)) between 'g' and 'i' then 'G-I' when lower(left(entry.name_en,1)) between 'j' and 'l' then 'J-L'
    when lower(left(entry.name_en,1)) between 'm' and 'o' then 'M-O' when lower(left(entry.name_en,1)) between 'p' and 'r' then 'P-R'
    when lower(left(entry.name_en,1)) between 's' and 'u' then 'S-U' when lower(left(entry.name_en,1)) between 'v' and 'z' then 'V-Z' else '0-9' end;
   shelf:=md5(cabinet::text||':'||bucket)::uuid;
   insert into greencare.storage_units(id,pharmacy_id,location_id,parent_id,code,name_en,name_ar,kind,classification)
   values(shelf,tenant,loc,cabinet,case when entry.kind='medicine' then 'MED-' else 'CARE-' end||bucket,bucket,
    coalesce((select ar from (values ${categories}) c(kind,en,ar) where kind=entry.kind),bucket),'shelf','DEMO · Category then trade name') on conflict(id) do nothing;
   drawer:=md5(loc::text||':position:'||entry.idx)::uuid;
   insert into greencare.storage_units(id,pharmacy_id,location_id,parent_id,code,name_en,name_ar,kind,classification)
   values(drawer,tenant,loc,shelf,case when loc_type='store' then 'S-' else 'W-' end||bucket||'-'||lpad(entry.idx::text,3,'0'),
    entry.name_en,entry.name_ar,'drawer','DEMO · Physical position · FEFO batches');
  end loop;
  for batch_no in 1..2 loop
   for step in 1..3 loop
    supplier:=md5(tenant::text||':demo-supplier:'||step)::uuid;
    select jsonb_agg(jsonb_build_object('product_id',p.id,'lot_number','DEMO-${tenant.tag}-'||i.idx||'-'||loc_type||'-B'||batch_no,
     'quantity',case when loc_type='store' then 7+mod(i.idx+${tenant.variant}+batch_no,18) else 18+mod(i.idx*2+${tenant.variant}+batch_no,45) end,
     'unit_cost',p.purchase_cost::text,'expires_on',((current_date+case when batch_no=1 then 45+mod(i.idx*7,280) else 450+mod(i.idx*3,300) end)::date)::text)
     order by i.idx) into lines from seed_items i join greencare.products p on p.pharmacy_id=tenant and p.sku=${q('PS-DEMO-'+tenant.tag+'-')}||lpad(i.idx::text,3,'0')
     where case when i.kind='medicine' then 1 when i.kind in('medical_device','medical_dressing','first_aid','orthopedic_support') then 3 else 2 end=step;
    if lines is not null then
     req:=md5(tenant::text||':demo-purchase:'||loc_type||':'||batch_no||':'||step)::uuid;
     -- استيراد تطويري مُصرّح به، مؤرخ باسم أدمن الصيانة؛ لا يفعّل حساب المالك الجديد ولا يتجاوز بوابة دخوله.
     insert into greencare.purchases(id,pharmacy_id,supplier_id,reference,purchase_date,total,posted_by)
     values(req,tenant,supplier,'DEMO-${tenant.tag}-'||loc_type||'-B'||batch_no||'-SUP'||step,current_date,
      (select sum((value->>'quantity')::integer*(value->>'unit_cost')::numeric) from jsonb_array_elements(lines)),maintenance_actor);
     for purchase_line in select value from jsonb_array_elements(lines) loop
      new_batch:=md5(req::text||':'||(purchase_line->>'product_id'))::uuid;
      new_balance:=md5(new_batch::text||':balance')::uuid;
      insert into greencare.stock_batches(id,pharmacy_id,product_id,lot_number,expires_on,unit_cost)
      values(new_batch,tenant,(purchase_line->>'product_id')::uuid,purchase_line->>'lot_number',(purchase_line->>'expires_on')::date,(purchase_line->>'unit_cost')::numeric);
      insert into greencare.purchase_lines(pharmacy_id,purchase_id,product_id,batch_id,quantity,unit_cost)
      values(tenant,req,(purchase_line->>'product_id')::uuid,new_batch,(purchase_line->>'quantity')::integer,(purchase_line->>'unit_cost')::numeric);
      insert into greencare.stock_balances(id,pharmacy_id,batch_id,location_id,quantity_on_hand)
      values(new_balance,tenant,new_batch,loc,(purchase_line->>'quantity')::integer);
      insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
      values(tenant,new_balance,(purchase_line->>'quantity')::integer,'purchase',req,maintenance_actor);
     end loop;
    end if;
   end loop;
  end loop;
  update greencare.stock_balances s set storage_unit_id=md5(loc::text||':position:'||i.idx)::uuid
   from greencare.stock_batches b join greencare.products p on p.pharmacy_id=b.pharmacy_id and p.id=b.product_id
   join seed_items i on p.id=md5(tenant::text||':demo-product:'||i.idx)::uuid
   where s.pharmacy_id=tenant and s.location_id=loc and b.id=s.batch_id and s.storage_unit_id is null;
 end loop;
 -- عمليات تدريبية حقيقية في قاعدة التطوير، لكنها مستبعدة من الإيراد التجاري.
 if greencare_private.has_pharmacy_role(tenant,array['owner']) then
 for step in 1..5 loop
  select jsonb_build_array(jsonb_build_object('product_id',p.id,'quantity',1+mod(step+${tenant.variant},2),'expected_price',p.selling_price::text))
  into lines from greencare.products p where p.pharmacy_id=tenant and p.sku=${q('PS-DEMO-'+tenant.tag+'-')}||lpad((100+step)::text,3,'0');
  perform greencare.confirm_pos_sale(tenant,md5(tenant::text||':demo-sale:'||step)::uuid,lines,true,null);
 end loop;
 end if;
 drop table seed_items;
 end $seed$;`);
}
const countQuery=`select p.id,p.name,p.name_ar,count(distinct x.id) products,count(distinct x.id) filter(where x.product_kind='medicine') medicines,
 count(distinct b.id) batches,count(distinct s.id) balances,count(distinct u.id) positions,
 (select count(*) from greencare.orders o where o.pharmacy_id=p.id and o.is_demo) demo_orders
 from greencare.pharmacies p join greencare.products x on x.pharmacy_id=p.id and x.demo_scenario=${q(scenario)}
 left join greencare.stock_batches b on b.pharmacy_id=p.id and b.product_id=x.id left join greencare.stock_balances s on s.pharmacy_id=p.id and s.batch_id=b.id
 left join greencare.storage_units u on u.id=s.storage_unit_id and u.pharmacy_id=p.id group by p.id order by p.name;`;
let counts;
if(validate){
 // اختبار المعاملة القائمة لصيدلية حسام فقط؛ لا Auth ولا إنشاء صيدلية/عضوية، ولا COMMIT.
 const before=sql(`select count(*) from greencare.products where demo_scenario=${q(scenario)};`,true)[0].count;
 counts=sql('begin;\n'+statements.join('\n')+'\n'+statements.join('\n')+'\n'+countQuery+'\nrollback;');
 const after=sql(`select count(*) from greencare.products where demo_scenario=${q(scenario)};`,true)[0].count;
 assert.equal(after,before,'Rollback must preserve pre-existing records');
}else{
 sql('begin;\n'+statements.join('\n')+'\ncommit;');counts=sql(countQuery,true);
}
writeFileSync(`supabase/.temp/scenario-${validate?'validation':'seed'}-result.json`,JSON.stringify({scenario,mode:validate?'rolled-back':'persisted',counts},null,2));
console.log(JSON.stringify({scenario,mode:validate?'rolled-back':'persisted',counts,
 credentials:validate?'No Auth operation. All validation writes rolled back.':'New password stored locally with Windows DPAPI; not printed. Existing passwords untouched.'}));
