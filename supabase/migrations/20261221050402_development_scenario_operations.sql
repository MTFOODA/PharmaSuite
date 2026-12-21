begin;
-- وسم تجريبي صريح؛ لا تتحول البيانات المصطنعة إلى تحقق سوقي أو سعر رسمي.
alter table greencare.pharmacies add column name_ar text;
alter table greencare.products add column sku text, add column demo_scenario text;
create unique index products_sku_unique on greencare.products(pharmacy_id,sku) where sku is not null;
alter table greencare.orders add column is_demo boolean not null default false;
create index products_demo_idx on greencare.products(pharmacy_id,demo_scenario) where demo_scenario is not null;

create function greencare_private.transfer_stock(p_pharmacy_id uuid,p_request_id uuid,p_balance_id uuid,
 p_destination_location uuid,p_destination_unit uuid,p_quantity integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare source greencare.stock_balances; destination uuid; payload jsonb; result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 if p_quantity is null or p_quantity<=0 then raise invalid_parameter_value; end if;
 payload:=jsonb_build_object('balance',p_balance_id,'location',p_destination_location,'unit',p_destination_unit,'quantity',p_quantity);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'transfer',payload);
 if result is not null then return result; end if;
 -- ترتيب موحد لكل حركات الصيدلية؛ الأرصدة نفسها مقفلة قبل الخصم.
 perform pg_advisory_xact_lock(hashtextextended(p_pharmacy_id::text||':stock',0));
 select * into source from greencare.stock_balances where pharmacy_id=p_pharmacy_id and id=p_balance_id for update;
 if not found or source.quantity_on_hand-source.quantity_reserved<p_quantity then
  raise invalid_parameter_value using message='insufficient_stock'; end if;
 if source.location_id=p_destination_location and source.storage_unit_id is not distinct from p_destination_unit then
  raise invalid_parameter_value using message='Same stock position'; end if;
 if not exists(select 1 from greencare.stock_locations where pharmacy_id=p_pharmacy_id and id=p_destination_location and active)
 or (p_destination_unit is not null and not exists(select 1 from greencare.storage_units where pharmacy_id=p_pharmacy_id
  and location_id=p_destination_location and id=p_destination_unit and kind='drawer')) then raise invalid_parameter_value; end if;
 update greencare.stock_balances set quantity_on_hand=quantity_on_hand-p_quantity where id=source.id;
 insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,storage_unit_id,quantity_on_hand)
 values(p_pharmacy_id,source.batch_id,p_destination_location,p_destination_unit,p_quantity)
 on conflict(pharmacy_id,batch_id,location_id,storage_unit_id) do update
 set quantity_on_hand=greencare.stock_balances.quantity_on_hand+excluded.quantity_on_hand returning id into destination;
 insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
 values(p_pharmacy_id,source.id,-p_quantity,'transfer',p_request_id,auth.uid()),
 (p_pharmacy_id,destination,p_quantity,'transfer',p_request_id,auth.uid());
 result:=jsonb_build_object('source',source.id,'destination',destination,'quantity',p_quantity);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'transfer',payload,result);
 return result;
end $$;

create function greencare_private.pos_products(p_pharmacy_id uuid,p_query text default '',p_demo boolean default false,
 p_offset integer default 0) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_offset<0 or length(coalesce(p_query,''))>200 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) into result from (
 select p.id,p.name_en,p.name_ar,p.sku,p.image_url,p.product_kind,p.demo_scenario,
  price.regular_price::text,price.effective_price::text,price.offer_id,
  coalesce((select sum(s.quantity_on_hand-s.quantity_reserved) from greencare.stock_balances s
   join greencare.stock_batches b on b.pharmacy_id=s.pharmacy_id and b.id=s.batch_id
   join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where b.product_id=p.id and b.pharmacy_id=p.pharmacy_id and l.location_type='store' and l.active
   and b.status='available' and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)),0) available_quantity
 from greencare.products p join greencare.effective_product_prices price on price.pharmacy_id=p.pharmacy_id and price.product_id=p.id
 where p.pharmacy_id=p_pharmacy_id and ((p_demo and p.demo_scenario is not null) or
  (not p_demo and p.demo_scenario is null and p.listing_status='published' and p.verification_status='verified' and p.product_kind<>'medicine'))
 and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or p.sku ilike '%'||p_query||'%')
 order by lower(p.name_en),p.id limit 40 offset p_offset) x;
 return result;
end $$;

create function greencare_private.confirm_pos_sale(p_pharmacy_id uuid,p_request_id uuid,p_lines jsonb,
 p_demo boolean default false,p_cash numeric default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; item jsonb; product greencare.products; price record; balance record;
 order_id uuid; line_id uuid; requested integer; remaining integer; take integer; total numeric(14,2):=0;
 receipt_lines jsonb:='[]'; receipt_snapshot jsonb; moment timestamptz:=now();
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_demo is null or p_lines is null or jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines) not between 1 and 100
 then raise invalid_parameter_value; end if;
 if (select count(distinct value->>'product_id') from jsonb_array_elements(p_lines))<>jsonb_array_length(p_lines)
 then raise invalid_parameter_value using message='Duplicate product'; end if;
 payload:=jsonb_build_object('lines',p_lines,'demo',p_demo,'cash',p_cash);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'pos_sale',payload);
 if result is not null then return result; end if;
 perform pg_advisory_xact_lock(hashtextextended(p_pharmacy_id::text||':stock',0));
 -- قفل المنتجات بترتيب ثابت يجعل إعادة التسعير المتزامنة آمنة.
 perform p.id from greencare.products p where p.pharmacy_id=p_pharmacy_id
 and p.id in(select (value->>'product_id')::uuid from jsonb_array_elements(p_lines)) order by p.id for update;
 for item in select value from jsonb_array_elements(p_lines) loop
  requested:=(item->>'quantity')::integer;
  if requested is null or requested not between 1 and 999 then raise invalid_parameter_value; end if;
  select * into product from greencare.products where pharmacy_id=p_pharmacy_id and id=(item->>'product_id')::uuid;
  if not found or (p_demo and product.demo_scenario is null) or (not p_demo and
   (product.demo_scenario is not null or product.listing_status<>'published' or product.verification_status<>'verified' or product.product_kind='medicine'))
   then raise insufficient_privilege using message='Product requires sale eligibility review'; end if;
  select * into price from greencare.effective_product_prices where pharmacy_id=p_pharmacy_id and product_id=product.id;
  if not found or price.effective_price<=0 or (item->>'expected_price') is null or
    (item->>'expected_price')::numeric<>price.effective_price then raise invalid_parameter_value using message='price_changed'; end if;
  total:=total+requested*price.effective_price;
 end loop;
 if p_cash is not null and (p_cash<total or p_cash<>round(p_cash,2)) then raise invalid_parameter_value using message='Invalid cash amount'; end if;
 insert into greencare.orders(pharmacy_id,created_by,channel,status,payment_status,subtotal,total,is_demo)
 values(p_pharmacy_id,auth.uid(),'pos','completed','cash_received',total,total,p_demo) returning id into order_id;
 for item in select value from jsonb_array_elements(p_lines) loop
  select * into product from greencare.products where pharmacy_id=p_pharmacy_id and id=(item->>'product_id')::uuid;
  select * into price from greencare.effective_product_prices where pharmacy_id=p_pharmacy_id and product_id=product.id;
  requested:=(item->>'quantity')::integer; remaining:=requested;
  insert into greencare.order_lines(pharmacy_id,order_id,product_id,product_name_snapshot,quantity,regular_unit_price,discount_unit_amount,final_unit_price,offer_id)
  values(p_pharmacy_id,order_id,product.id,product.name_en,requested,price.regular_price,price.regular_price-price.effective_price,price.effective_price,price.offer_id)
  returning id into line_id;
  -- FEFO: الأقدم صلاحية أولاً، مع استبعاد المخزن والمحجوز والمنتهي والمحجور.
  for balance in select s.id,s.quantity_on_hand-s.quantity_reserved available from greencare.stock_balances s
   join greencare.stock_batches b on b.pharmacy_id=s.pharmacy_id and b.id=s.batch_id
   join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where b.pharmacy_id=p_pharmacy_id and b.product_id=product.id and l.location_type='store' and l.active
   and b.status='available' and (b.expires_on is null or b.expires_on>(moment at time zone 'Africa/Cairo')::date)
   and s.quantity_on_hand>s.quantity_reserved order by b.expires_on nulls last,b.received_at,s.id for update of s
  loop
   take:=least(remaining,balance.available);
   update greencare.stock_balances set quantity_on_hand=quantity_on_hand-take where id=balance.id;
   insert into greencare.order_allocations(pharmacy_id,order_line_id,balance_id,quantity) values(p_pharmacy_id,line_id,balance.id,take);
   insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
   values(p_pharmacy_id,balance.id,-take,'sale',order_id,auth.uid());
   remaining:=remaining-take; exit when remaining=0;
  end loop;
  if remaining<>0 then raise invalid_parameter_value using message='insufficient_stock'; end if;
  receipt_lines:=receipt_lines||jsonb_build_array(jsonb_build_object('product_id',product.id,'name_en',product.name_en,'name_ar',product.name_ar,
   'quantity',requested,'regular_price',price.regular_price::text,'discount', (price.regular_price-price.effective_price)::text,'unit_price',price.effective_price::text));
 end loop;
 receipt_snapshot:=jsonb_build_object('order_id',order_id,'is_demo',p_demo,'created_at',moment,'currency','EGP',
  'total',total::text,'cash',coalesce(p_cash,total)::text,'change',(coalesce(p_cash,total)-total)::text,'lines',receipt_lines);
 insert into greencare.receipts(pharmacy_id,order_id,snapshot) values(p_pharmacy_id,order_id,receipt_snapshot);
 insert into greencare.order_events(pharmacy_id,order_id,actor_id,status) values(p_pharmacy_id,order_id,auth.uid(),'completed');
 result:=receipt_snapshot;
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'pos_sale',payload,result);
 return result;
end $$;

create function greencare_private.pharmacy_workspace(p_pharmacy_id uuid,p_days integer default 7) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; today date:=(now() at time zone 'Africa/Cairo')::date;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_days not between 1 and 90 then raise invalid_parameter_value; end if;
 select jsonb_build_object('name',p.name,'name_ar',p.name_ar,'products',(select count(*) from greencare.products where pharmacy_id=p.id),
 'demo_products',(select count(*) from greencare.products where pharmacy_id=p.id and demo_scenario is not null),
 'units',(select coalesce(sum(quantity_on_hand-quantity_reserved),0) from greencare.stock_balances where pharmacy_id=p.id),
 'staff',(select count(*) from greencare.pharmacy_memberships where pharmacy_id=p.id and status='active'),
 'orders',(select count(*) from greencare.orders where pharmacy_id=p.id),
 'revenue',(select coalesce(sum(total),0)::text from greencare.orders where pharmacy_id=p.id and not is_demo and status='completed'
  and (created_at at time zone 'Africa/Cairo')::date>=today-p_days+1),
 'demo_revenue',(select coalesce(sum(total),0)::text from greencare.orders where pharmacy_id=p.id and is_demo and status='completed'
  and (created_at at time zone 'Africa/Cairo')::date>=today-p_days+1),
 'series',(select jsonb_agg(jsonb_build_object('date',d::date,'revenue',coalesce((select sum(o.total) from greencare.orders o
  where o.pharmacy_id=p.id and not o.is_demo and o.status='completed' and (o.created_at at time zone 'Africa/Cairo')::date=d::date),0)::text,
  'demo_revenue',coalesce((select sum(o.total) from greencare.orders o where o.pharmacy_id=p.id and o.is_demo and o.status='completed'
  and (o.created_at at time zone 'Africa/Cairo')::date=d::date),0)::text)) from generate_series(today-p_days+1,today,interval '1 day') d),
 'recent_orders',(select coalesce(jsonb_agg(x),'[]'::jsonb) from (select o.id,o.status,o.is_demo,o.created_at,o.total::text,
  r.number receipt_number,r.snapshot receipt from greencare.orders o left join greencare.receipts r on r.pharmacy_id=o.pharmacy_id and r.order_id=o.id
  where o.pharmacy_id=p.id order by o.created_at desc,o.id limit 50) x),
 'alerts',(select coalesce(jsonb_agg(x),'[]'::jsonb) from (select t.id,t.name_en,t.name_ar,t.minimum_stock,t.demo_scenario,
  coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available'
   and (b.expires_on is null or b.expires_on>today)),0) available,
  min(b.expires_on) filter(where s.quantity_on_hand>0) expires_on
  from greencare.products t left join greencare.stock_batches b on b.product_id=t.id and b.pharmacy_id=t.pharmacy_id
  left join greencare.stock_balances s on s.batch_id=b.id and s.pharmacy_id=b.pharmacy_id
  where t.pharmacy_id=p.id group by t.id having coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available'
   and (b.expires_on is null or b.expires_on>today)),0)<=t.minimum_stock
   or min(b.expires_on) filter(where s.quantity_on_hand>0)<=today+90 order by lower(t.name_en) limit 100) x))
 into result from greencare.pharmacies p where p.id=p_pharmacy_id;
 return result;
end $$;

-- ترقية الإسقاط القائم دون تغيير توقيعه أو صلاحياته؛ SKU والوسم التجريبي وFEFO.
create or replace function greencare_private.inventory_page(p_pharmacy_id uuid,p_location_id uuid default null,p_query text default '',p_limit integer default 100,p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
 select s.id balance_id,p.id product_id,p.name_en,p.name_ar,p.sku,p.demo_scenario,p.product_kind,p.verification_status,p.listing_status,p.selling_price::text,
 c.name_en category_name_en,c.name_ar category_name_ar,b.id batch_id,b.lot_number,b.expires_on,
 case when greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']) then b.unit_cost::text end unit_cost,
 l.id location_id,l.name location_name,l.location_type,u.id storage_position_id,u.code storage_position_code,
 s.quantity_on_hand,s.quantity_reserved,s.quantity_on_hand-s.quantity_reserved available_quantity,p.minimum_stock
 from greencare.stock_balances s join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
 join greencare.products p on p.id=b.product_id and p.pharmacy_id=b.pharmacy_id
 join greencare.stock_locations l on l.id=s.location_id and l.pharmacy_id=s.pharmacy_id
 left join greencare.categories c on c.id=p.category_id and c.pharmacy_id=p.pharmacy_id
 left join greencare.storage_units u on u.id=s.storage_unit_id and u.pharmacy_id=s.pharmacy_id
 where s.pharmacy_id=p_pharmacy_id and (p_location_id is null or s.location_id=p_location_id)
 and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or p.sku ilike '%'||p_query||'%'
  or b.lot_number ilike '%'||p_query||'%' or u.code ilike '%'||p_query||'%' or exists(select 1 from greencare.product_barcodes codes
   where codes.pharmacy_id=p.pharmacy_id and codes.product_id=p.id and codes.gtin=p_query))
 order by lower(coalesce(nullif(p.name_en,''),p.name_ar)),b.expires_on nulls last,s.id limit p_limit offset p_offset) rows;
 return result;
end $$;

do $$ declare f record; params text; begin
 for f in select p.proname,p.pronargs,p.proargnames,pg_get_function_arguments(p.oid) declaration,
  pg_get_function_identity_arguments(p.oid) identity,pg_get_function_result(p.oid) result
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='greencare_private'
  and p.proname in('transfer_stock','pos_products','confirm_pos_sale','pharmacy_workspace') loop
  select string_agg(format('%I',f.proargnames[i]),',' order by i) into params from generate_series(1,f.pronargs) i;
  execute format('create function greencare.%I(%s) returns %s language sql security invoker set search_path=%L as %L',
   f.proname,f.declaration,f.result,'',format('select greencare_private.%I(%s)',f.proname,params));
  execute format('revoke all on function greencare.%I(%s) from public,anon',f.proname,f.identity);
  execute format('revoke all on function greencare_private.%I(%s) from public,anon',f.proname,f.identity);
  execute format('grant execute on function greencare.%I(%s) to authenticated',f.proname,f.identity);
  execute format('grant execute on function greencare_private.%I(%s) to authenticated',f.proname,f.identity);
 end loop;
end $$;
commit;
