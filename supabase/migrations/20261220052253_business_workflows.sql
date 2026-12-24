begin;

-- فحص الهوية والدور يسبق كل كتابة؛ لا يمكن استخدام RPC بمستخدم عابر للصيدليات.
create function greencare_private.require_pharmacy_role(p_pharmacy_id uuid,p_roles text[]) returns void
language plpgsql stable security definer set search_path='' as $$ begin
 if auth.uid() is null or not greencare_private.has_pharmacy_role(p_pharmacy_id,p_roles) then
  raise insufficient_privilege using message='Pharmacy role required'; end if;
end $$;
revoke all on function greencare_private.require_pharmacy_role(uuid,text[]) from public,anon,authenticated;

create function greencare_private.begin_business_request(p_pharmacy_id uuid,p_request_id uuid,p_operation text,p_payload jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare existing greencare.business_requests;
begin
 if auth.uid() is null or p_request_id is null then raise insufficient_privilege; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_pharmacy_id::text||p_request_id::text,0));
 select * into existing from greencare.business_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if existing.actor_id<>auth.uid() or existing.operation<>p_operation or existing.payload<>p_payload then
   raise invalid_parameter_value using message='Request key conflict'; end if;
  return existing.response;
 end if;
 return null;
end $$;
revoke all on function greencare_private.begin_business_request(uuid,uuid,text,jsonb) from public,anon,authenticated;

create function greencare_private.save_stock_location(p_pharmacy_id uuid,p_name text,p_type text,p_id uuid default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result_id uuid;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if p_id is null then
  insert into greencare.stock_locations(pharmacy_id,name,location_type) values(p_pharmacy_id,btrim(p_name),p_type) returning id into result_id;
 else
  update greencare.stock_locations set name=btrim(p_name) where pharmacy_id=p_pharmacy_id and id=p_id returning id into result_id;
  if not found then raise invalid_parameter_value using message='Unknown location'; end if;
 end if;
 return jsonb_build_object('id',result_id);
end $$;

create function greencare_private.save_storage_unit(p_pharmacy_id uuid,p_location_id uuid,p_name_en text,p_code text,p_kind text,
 p_parent_id uuid default null,p_name_ar text default null,p_classification text default '',p_id uuid default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result_id uuid; parent_kind text;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 if p_kind<>'cabinet' then
  select kind into parent_kind from greencare.storage_units where pharmacy_id=p_pharmacy_id and location_id=p_location_id and id=p_parent_id for share;
  if parent_kind is null or (p_kind='shelf' and parent_kind<>'cabinet') or (p_kind='drawer' and parent_kind<>'shelf') then
   raise invalid_parameter_value using message='Invalid storage hierarchy'; end if;
 elsif p_parent_id is not null then raise invalid_parameter_value using message='Cabinet cannot have a parent'; end if;
 if p_id is null then
  insert into greencare.storage_units(pharmacy_id,location_id,parent_id,name_en,name_ar,code,kind,classification)
  values(p_pharmacy_id,p_location_id,p_parent_id,btrim(p_name_en),p_name_ar,btrim(p_code),p_kind,p_classification) returning id into result_id;
 else
  update greencare.storage_units set name_en=btrim(p_name_en),name_ar=p_name_ar,classification=p_classification
  where pharmacy_id=p_pharmacy_id and location_id=p_location_id and id=p_id and code=p_code and kind=p_kind
   and parent_id is not distinct from p_parent_id returning id into result_id;
  if not found then raise invalid_parameter_value using message='Storage identity is immutable'; end if;
 end if;
 return jsonb_build_object('id',result_id);
end $$;

create function greencare_private.save_supplier(p_pharmacy_id uuid,p_name text,p_phone text default null,p_email text default null,p_contact text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare row greencare.suppliers;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']);
 insert into greencare.suppliers(pharmacy_id,name,phone,email,notes) values(p_pharmacy_id,btrim(p_name),p_phone,p_email,p_contact) returning * into row;
 return jsonb_build_object('id',row.id,'company_name',row.name,'phone',row.phone,'email',row.email,'contact_name',row.notes,'is_active',row.active);
end $$;

create function greencare_private.receive_purchase(p_pharmacy_id uuid,p_request_id uuid,p_supplier_id uuid,p_location_id uuid,p_reference text,p_lines jsonb,p_purchase_date date default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; line jsonb; total numeric(14,2):=0; quantity integer; cost numeric; purchase_id uuid;
 product_id uuid; batch_id uuid; balance_id uuid; expires date; kind text;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']);
 if p_lines is null or jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines) not between 1 and 100 then raise invalid_parameter_value; end if;
 if not exists(select 1 from greencare.suppliers where pharmacy_id=p_pharmacy_id and id=p_supplier_id and active)
  or not exists(select 1 from greencare.stock_locations where pharmacy_id=p_pharmacy_id and id=p_location_id and active) then
  raise invalid_parameter_value using message='Invalid supplier or location'; end if;
 p_purchase_date:=coalesce(p_purchase_date,(now() at time zone 'Africa/Cairo')::date);
 if p_purchase_date>(now() at time zone 'Africa/Cairo')::date then raise invalid_parameter_value using message='Future purchase date'; end if;
 payload:=jsonb_build_object('supplier',p_supplier_id,'location',p_location_id,'reference',p_reference,'lines',p_lines,'purchase_date',p_purchase_date);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'purchase',payload);
 if result is not null then return result; end if;
 for line in select value from jsonb_array_elements(p_lines) loop
  quantity:=(line->>'quantity')::integer; cost:=(line->>'unit_cost')::numeric;
  if quantity is null or quantity<=0 or cost is null or cost<0 or cost<>round(cost,2) then raise invalid_parameter_value using message='Invalid quantity or cost'; end if;
  total:=total+quantity*cost;
 end loop;
 insert into greencare.purchases(pharmacy_id,supplier_id,reference,purchase_date,total,posted_by) values(p_pharmacy_id,p_supplier_id,p_reference,p_purchase_date,total,auth.uid()) returning id into purchase_id;
 for line in select value from jsonb_array_elements(p_lines) loop
  product_id:=(line->>'product_id')::uuid; quantity:=(line->>'quantity')::integer; cost:=(line->>'unit_cost')::numeric; expires:=(line->>'expires_on')::date;
  select product_kind into kind from greencare.products where pharmacy_id=p_pharmacy_id and id=product_id for share;
  if not found or (kind='medicine' and expires is null) or (expires is not null and expires<=(now() at time zone 'Africa/Cairo')::date) then raise invalid_parameter_value using message='Invalid product or expiry'; end if;
  insert into greencare.stock_batches(pharmacy_id,product_id,lot_number,expires_on,unit_cost)
   values(p_pharmacy_id,product_id,line->>'lot_number',expires,cost) returning id into batch_id;
  insert into greencare.purchase_lines(pharmacy_id,purchase_id,product_id,batch_id,quantity,unit_cost)
   values(p_pharmacy_id,purchase_id,product_id,batch_id,quantity,cost);
  insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,quantity_on_hand)
   values(p_pharmacy_id,batch_id,p_location_id,quantity) returning id into balance_id;
  insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
   values(p_pharmacy_id,balance_id,quantity,'purchase',purchase_id,auth.uid());
 end loop;
 result:=jsonb_build_object('id',purchase_id,'supplier_invoice_number',coalesce(p_reference,purchase_id::text),'purchase_date',p_purchase_date,'subtotal',total::text);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
  values(p_pharmacy_id,p_request_id,auth.uid(),'purchase',payload,result);
 return result;
end $$;

create function greencare_private.inventory_page(p_pharmacy_id uuid,p_location_id uuid default null,p_query text default '',p_limit integer default 100,p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id product_id,p.name_en,p.name_ar,p.product_kind,p.verification_status,p.listing_status,p.selling_price::text,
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
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or b.lot_number ilike '%'||p_query||'%'
    or u.code ilike '%'||p_query||'%' or exists(select 1 from greencare.product_barcodes codes where codes.pharmacy_id=p.pharmacy_id and codes.product_id=p.id and codes.gtin=p_query))
  order by p.name_en,b.expires_on nulls last,s.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

-- جدول المنتجات يحتوي تكلفة الشراء؛ قراءة المتجر تمر على إسقاط آمن بدلاً من كشف كل أعمدته.
drop policy products_read_member_or_storefront on greencare.products;
create policy products_read_member_or_storefront on greencare.products for select to authenticated
 using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist','cashier','warehouse']));
create function greencare_private.browse_storefront_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id,p.name_en,p.name_ar,p.product_kind,p.image_url,p.package_size,p.category_id,
   prices.regular_price::text,prices.effective_price::text,prices.currency,prices.ends_at,
   (select coalesce(sum(s.quantity_on_hand-s.quantity_reserved),0) from greencare.stock_balances s
    join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
    where b.pharmacy_id=p.pharmacy_id and b.product_id=p.id and b.status='available' and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)) as available_quantity
  from greencare.products p join greencare.effective_product_prices prices on prices.pharmacy_id=p.pharmacy_id and prices.product_id=p.id
  where p.pharmacy_id=p_pharmacy_id and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved')
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%')
  order by p.name_en,p.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

create function greencare_private.pharmacy_overview(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$ begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 return jsonb_build_object('products',(select count(*) from greencare.products where pharmacy_id=p_pharmacy_id),
  'locations',(select count(*) from greencare.stock_locations where pharmacy_id=p_pharmacy_id),
  'staff',(select count(*) from greencare.pharmacy_memberships where pharmacy_id=p_pharmacy_id and status='active'),
  'available_units',(select coalesce(sum(quantity_on_hand-quantity_reserved),0) from greencare.stock_balances where pharmacy_id=p_pharmacy_id),
  'orders',(select count(*) from greencare.orders where pharmacy_id=p_pharmacy_id));
end $$;

-- إنشاء أغلفة API محدودة التنفيذ، مع بقاء جسم SECURITY DEFINER داخل المخطط الخاص.
do $$ declare item record; parameters text; begin
 for item in select p.proname,p.pronargs,p.proargnames,pg_get_function_arguments(p.oid) declaration,
  pg_get_function_identity_arguments(p.oid) identity,pg_get_function_result(p.oid) result_type
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='greencare_private' and p.proname in
  ('save_stock_location','save_storage_unit','save_supplier','receive_purchase','inventory_page','pharmacy_overview','browse_storefront_products') loop
  select string_agg(format('%I',item.proargnames[i]),',' order by i) into parameters from generate_series(1,item.pronargs) i;
  execute format('create function greencare.%I(%s) returns %s language sql security invoker set search_path=%L as %L',
    item.proname,item.declaration,item.result_type,'',format('select greencare_private.%I(%s)',item.proname,parameters));
  execute format('revoke all on function greencare.%I(%s) from public,anon',item.proname,item.identity);
  execute format('revoke all on function greencare_private.%I(%s) from public,anon',item.proname,item.identity);
  execute format('grant execute on function greencare.%I(%s) to authenticated',item.proname,item.identity);
  execute format('grant execute on function greencare_private.%I(%s) to authenticated',item.proname,item.identity);
 end loop;
end $$;
commit;
