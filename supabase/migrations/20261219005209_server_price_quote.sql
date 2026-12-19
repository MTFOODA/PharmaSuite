begin;
-- لا يقرأ العميل جدول العروض الداخلي؛ تعاد أسعار فعالة موحدة من ساعة الخادم.
revoke select on greencare.effective_product_prices from authenticated;
create function greencare.quote_pharmacy_prices(p_pharmacy_id uuid,p_product_ids uuid[])
returns table(product_id uuid,regular_price numeric,effective_price numeric,currency text,offer_id uuid,ends_at timestamptz)
language plpgsql stable security definer set search_path='' as $f$
begin
 if auth.uid() is null then raise exception using errcode='42501',message='Authenticated identity required'; end if;
 if p_product_ids is null or cardinality(p_product_ids)>100 then
  raise exception using errcode='22023',message='Invalid quote bounds'; end if;
 return query select prices.product_id,prices.regular_price,prices.effective_price,prices.currency,prices.offer_id,prices.ends_at
 from greencare.effective_product_prices prices
 join greencare.products p on p.id=prices.product_id and p.pharmacy_id=prices.pharmacy_id
 where p.pharmacy_id=p_pharmacy_id and p.id=any(p_product_ids) and (
  greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse'])
  or (p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved'))
 );
end;
$f$;
revoke all on function greencare.quote_pharmacy_prices(uuid,uuid[]) from public,anon;
grant execute on function greencare.quote_pharmacy_prices(uuid,uuid[]) to authenticated;
commit;
