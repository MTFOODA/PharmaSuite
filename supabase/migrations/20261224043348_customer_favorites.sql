begin;
-- المفضلة حسابية لا تعتمد على عضوية إدارة الصيدلية، ولا تكشف السعر الخاص أو المخزون الخام.
create function greencare_private.browse_customer_products(
 p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0,p_saved_only boolean default false)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; actor uuid:=auth.uid();
begin
 if actor is null or not exists(select 1 from greencare.accounts a where a.user_id=actor and a.active and not a.password_change_required)
 then raise insufficient_privilege using message='Active account required'; end if;
 if p_pharmacy_id is null or p_limit is null or p_limit not between 1 and 100 or p_offset is null or p_offset not between 0 and 100000
  or length(coalesce(p_query,''))>200 or p_saved_only is null then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id,p.name_en,p.name_ar,p.product_kind,p.image_url,p.package_size,p.category_id,
   prices.regular_price::text,prices.effective_price::text,prices.currency,prices.ends_at,
   f.product_id is not null as is_favorite,
   (select coalesce(sum(s.quantity_on_hand-s.quantity_reserved),0) from greencare.stock_balances s
    join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
    where b.pharmacy_id=p.pharmacy_id and b.product_id=p.id and b.status='available'
     and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)) as available_quantity
  from greencare.products p
  join greencare.effective_product_prices prices on prices.pharmacy_id=p.pharmacy_id and prices.product_id=p.id
  left join greencare.favorites f on f.user_id=actor and f.pharmacy_id=p.pharmacy_id and f.product_id=p.id
  where p.pharmacy_id=p_pharmacy_id and p.demo_scenario is null
   and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved')
   and (not p_saved_only or f.product_id is not null)
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%')
  order by p.name_en,p.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

-- العميل يرسل الحالة المطلوبة لا toggle؛ إعادة طلب مجهول النتيجة لا تعكس الحالة مرتين.
create function greencare_private.set_customer_favorite(p_pharmacy_id uuid,p_product_id uuid,p_saved boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();
begin
 if actor is null or not exists(select 1 from greencare.accounts a where a.user_id=actor and a.active and not a.password_change_required)
 then raise insufficient_privilege using message='Active account required'; end if;
 if p_pharmacy_id is null or p_product_id is null or p_saved is null then raise invalid_parameter_value; end if;
 perform pg_advisory_xact_lock(hashtextextended(actor::text||':'||p_pharmacy_id::text||':'||p_product_id::text,0));
 if p_saved then
  if not exists(select 1 from greencare.products p where p.pharmacy_id=p_pharmacy_id and p.id=p_product_id
   and p.demo_scenario is null and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved'))
  then raise invalid_parameter_value using message='Product unavailable for favorites'; end if;
  insert into greencare.favorites(user_id,pharmacy_id,product_id) values(actor,p_pharmacy_id,p_product_id)
   on conflict(user_id,pharmacy_id,product_id) do nothing;
 else
  delete from greencare.favorites where user_id=actor and pharmacy_id=p_pharmacy_id and product_id=p_product_id;
 end if;
 return jsonb_build_object('product_id',p_product_id,'saved',p_saved);
end $$;

create function greencare.browse_customer_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0,p_saved_only boolean default false)
returns jsonb language sql stable security invoker set search_path='' as $$
 select greencare_private.browse_customer_products(p_pharmacy_id,p_query,p_limit,p_offset,p_saved_only)
$$;
create function greencare.set_customer_favorite(p_pharmacy_id uuid,p_product_id uuid,p_saved boolean)
returns jsonb language sql security invoker set search_path='' as $$
 select greencare_private.set_customer_favorite(p_pharmacy_id,p_product_id,p_saved)
$$;
-- نحافظ على توقيع المتجر السابق وإسقاط واحد للأسعار والتوفر الحاليين في المسارين.
create or replace function greencare_private.browse_storefront_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0)
returns jsonb language sql stable security definer set search_path='' as $$
 select greencare_private.browse_customer_products(p_pharmacy_id,p_query,p_limit,p_offset,false)
$$;
revoke all on function greencare.browse_customer_products(uuid,text,integer,integer,boolean),greencare_private.browse_customer_products(uuid,text,integer,integer,boolean),
 greencare.set_customer_favorite(uuid,uuid,boolean),greencare_private.set_customer_favorite(uuid,uuid,boolean) from public,anon;
grant execute on function greencare.browse_customer_products(uuid,text,integer,integer,boolean),greencare_private.browse_customer_products(uuid,text,integer,integer,boolean),
 greencare.set_customer_favorite(uuid,uuid,boolean),greencare_private.set_customer_favorite(uuid,uuid,boolean) to authenticated;
commit;
