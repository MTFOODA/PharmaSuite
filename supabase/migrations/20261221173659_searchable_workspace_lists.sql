begin;
-- قوائم كاملة بصفحات محدودة؛ البحث والتصفية داخل الصيدلية المصرّح بها فقط.
create function greencare_private.workspace_records(p_pharmacy_id uuid,p_kind text,p_query text default '',
 p_filter text default 'all',p_limit integer default 30,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; today date:=(now() at time zone 'Africa/Cairo')::date;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_kind is null or p_kind not in('orders','alerts') or p_limit is null or p_limit not between 1 and 100
  or p_offset is null or p_offset<0 or length(coalesce(p_query,''))>200 or p_filter is null then raise invalid_parameter_value; end if;
 if p_kind='orders' then
  if p_filter not in('all','demo','commercial','confirmed','processing','dispatched','completed','cancelled') then raise invalid_parameter_value; end if;
  with matched as (
   select o.id,o.status,o.is_demo,o.created_at,o.total::text,r.number receipt_number,r.snapshot receipt
   from greencare.orders o left join greencare.receipts r on r.pharmacy_id=o.pharmacy_id and r.order_id=o.id
   where o.pharmacy_id=p_pharmacy_id
    and (p_filter='all' or (p_filter='demo' and o.is_demo) or (p_filter='commercial' and not o.is_demo) or o.status=p_filter)
    and (coalesce(p_query,'')='' or o.id::text ilike '%'||p_query||'%' or r.number::text ilike '%'||p_query||'%'
      or exists(select 1 from greencare.order_lines line where line.pharmacy_id=o.pharmacy_id and line.order_id=o.id
       and (line.product_name_snapshot ilike '%'||p_query||'%' or exists(select 1 from greencare.products p
         where p.pharmacy_id=line.pharmacy_id and p.id=line.product_id and p.name_ar ilike '%'||p_query||'%'))))
  ), page as (select * from matched order by created_at desc,id desc limit p_limit offset p_offset)
  select jsonb_build_object('items',coalesce((select jsonb_agg(to_jsonb(page) order by created_at desc,id desc) from page),'[]'::jsonb),
   'total',(select count(*) from matched)) into result;
 else
  if p_filter not in('all','out','low','expiry','demo','commercial') then raise invalid_parameter_value; end if;
  with balances as (
   select p.id,p.name_en,p.name_ar,p.sku,p.minimum_stock,p.demo_scenario,
    coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available' and l.active
     and (b.expires_on is null or b.expires_on>today)),0) available,
    min(b.expires_on) filter(where s.quantity_on_hand>0 and l.active and b.status='available') expires_on
   from greencare.products p left join greencare.stock_batches b on b.pharmacy_id=p.pharmacy_id and b.product_id=p.id
   left join greencare.stock_balances s on s.pharmacy_id=b.pharmacy_id and s.batch_id=b.id
   left join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where p.pharmacy_id=p_pharmacy_id group by p.id
  ), matched as (select * from balances b where (available<=minimum_stock or expires_on<=today+90)
   and (coalesce(p_query,'')='' or name_en ilike '%'||p_query||'%' or name_ar ilike '%'||p_query||'%' or sku ilike '%'||p_query||'%')
   and (p_filter='all' or (p_filter='out' and available=0) or (p_filter='low' and available>0 and available<=minimum_stock)
    or (p_filter='expiry' and expires_on<=today+90) or (p_filter='demo' and demo_scenario is not null)
    or (p_filter='commercial' and demo_scenario is null))
  ), page as (select * from matched order by lower(name_en),id limit p_limit offset p_offset)
  select jsonb_build_object('items',coalesce((select jsonb_agg(to_jsonb(page) order by lower(name_en),id) from page),'[]'::jsonb),
   'total',(select count(*) from matched)) into result;
 end if;
 return result;
end $$;
create function greencare.workspace_records(p_pharmacy_id uuid,p_kind text,p_query text default '',p_filter text default 'all',
 p_limit integer default 30,p_offset integer default 0) returns jsonb language sql security invoker set search_path=''
as $$select greencare_private.workspace_records(p_pharmacy_id,p_kind,p_query,p_filter,p_limit,p_offset)$$;
revoke all on function greencare.workspace_records(uuid,text,text,text,integer,integer),
 greencare_private.workspace_records(uuid,text,text,text,integer,integer) from public,anon;
grant execute on function greencare.workspace_records(uuid,text,text,text,integer,integer),
 greencare_private.workspace_records(uuid,text,text,text,integer,integer) to authenticated;
commit;
