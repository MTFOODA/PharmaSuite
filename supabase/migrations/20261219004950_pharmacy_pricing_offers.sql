begin;

-- مراجعة مستقلة عن السعر الذي يدخله الموظف؛ لا يستطيع العميل منح نفسه موافقة تنظيمية.
create table greencare.product_pricing_reviews (
 pharmacy_id uuid not null,
 product_id uuid not null,
 rule text not null check(rule in ('unreviewed','unregulated','fixed_price')),
 official_price numeric(12,2) check(official_price >= 0),
 currency text not null default 'EGP' check(currency='EGP'),
 package_description text not null check(length(btrim(package_description))>0),
 evidence_url text,
 reviewed_at timestamptz,
 primary key(pharmacy_id,product_id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 check(rule='unreviewed' or (evidence_url is not null and reviewed_at is not null)),
 check(rule<>'fixed_price' or official_price is not null)
);
create table greencare.product_offers (
 id uuid primary key default gen_random_uuid(),
 pharmacy_id uuid not null,
 product_id uuid not null,
 regular_price numeric(12,2) not null check(regular_price>0),
 promotional_price numeric(12,2) not null check(promotional_price>=0 and promotional_price<regular_price),
 currency text not null default 'EGP' check(currency='EGP'),
 starts_at timestamptz not null default now(),
 ends_at timestamptz,
 enabled boolean not null default true,
 created_by uuid not null references auth.users(id),
 updated_by uuid not null references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 check(ends_at is null or ends_at>starts_at)
);
create index offers_product_window on greencare.product_offers(pharmacy_id,product_id,starts_at,ends_at) where enabled;
create table greencare.price_change_audit (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null,
 product_id uuid not null, actor_id uuid not null references auth.users(id),
 action text not null, before_value jsonb, after_value jsonb not null,
 request_id uuid not null, created_at timestamptz not null default now(),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index price_audit_tenant on greencare.price_change_audit(pharmacy_id,created_at desc);
create table greencare.pricing_requests (
 pharmacy_id uuid not null references greencare.pharmacies(id),
 request_id uuid not null, actor_id uuid not null references auth.users(id),
 payload jsonb not null, response jsonb not null, created_at timestamptz not null default now(),
 primary key(pharmacy_id,request_id)
);

alter table greencare.product_pricing_reviews enable row level security;
alter table greencare.product_offers enable row level security;
alter table greencare.price_change_audit enable row level security;
alter table greencare.pricing_requests enable row level security;
revoke all on greencare.product_pricing_reviews,greencare.product_offers,greencare.price_change_audit,greencare.pricing_requests from public,anon,authenticated;
grant select on greencare.product_pricing_reviews,greencare.product_offers,greencare.price_change_audit to authenticated;
create policy pricing_review_member on greencare.product_pricing_reviews for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
create policy offers_member on greencare.product_offers for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
create policy price_audit_member on greencare.price_change_audit for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));

-- لا نشر لدواء بسعر غير مثبت؛ إدخال مسودة لا يعد موافقة على البيع.
create function greencare_private.guard_regulated_publication() returns trigger
language plpgsql security definer set search_path='' as $f$
begin
 if new.product_kind='medicine' and new.listing_status='published' and not exists(
  select 1 from greencare.product_pricing_reviews r
  where r.pharmacy_id=new.pharmacy_id and r.product_id=new.id and r.rule='fixed_price'
   and r.official_price=new.selling_price and r.reviewed_at is not null
 ) then raise exception using errcode='23514',message='Verified regulated package price required'; end if;
 return new;
end;
$f$;
revoke all on function greencare_private.guard_regulated_publication() from public,anon,authenticated;
create trigger guard_regulated_publication before insert or update on greencare.products
for each row execute function greencare_private.guard_regulated_publication();

create function greencare_private.pricing_audit_immutable() returns trigger
language plpgsql set search_path='' as $f$
begin raise exception using errcode='55000',message='Price history is append-only'; end;
$f$;
revoke all on function greencare_private.pricing_audit_immutable() from public,anon,authenticated;
create trigger pricing_audit_immutable before update or delete on greencare.price_change_audit
for each row execute function greencare_private.pricing_audit_immutable();

-- قفل المنتج يسلسل التسعير والعروض؛ الطلب المكرر يجب أن يطابق صاحبه ومحتواه.
create function greencare.set_pharmacy_price(p_pharmacy_id uuid,p_product_id uuid,p_price numeric,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare item greencare.products; review greencare.product_pricing_reviews;
 previous greencare.pricing_requests; body jsonb; result jsonb;
begin
 if not greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']) then
  raise exception using errcode='42501',message='Not authorized'; end if;
 if p_request_id is null or p_price is null or p_price<0 or p_price<>round(p_price,2) then
  raise exception using errcode='22023',message='Invalid price or request'; end if;
 select * into item from greencare.products where pharmacy_id=p_pharmacy_id and id=p_product_id for update;
 if not found then raise exception using errcode='P0002',message='Product unavailable'; end if;
 body:=jsonb_build_object('action','price','product',p_product_id,'price',p_price);
 select * into previous from greencare.pricing_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if previous.actor_id<>auth.uid() or previous.payload<>body then
   raise exception using errcode='22023',message='Request key already used'; end if;
  return previous.response;
 end if;
 select * into review from greencare.product_pricing_reviews where pharmacy_id=p_pharmacy_id and product_id=p_product_id for share;
 if not found or review.rule='unreviewed' then raise exception using errcode='42501',message='Pricing requires authorized regulatory review'; end if;
 if (item.product_kind='medicine' and review.rule<>'fixed_price') or
    (review.rule='fixed_price' and p_price<>review.official_price) then
  raise exception using errcode='42501',message='Regulated price cannot be changed'; end if;
 if exists(select 1 from greencare.product_offers where pharmacy_id=p_pharmacy_id and product_id=p_product_id and enabled and (ends_at is null or ends_at>statement_timestamp())) then
  raise exception using errcode='22023',message='Disable existing offers before repricing'; end if;
 update greencare.products set selling_price=p_price,updated_at=now() where pharmacy_id=p_pharmacy_id and id=p_product_id;
 result:=jsonb_build_object('product_id',p_product_id,'regular_price',p_price,'currency','EGP');
 insert into greencare.price_change_audit(pharmacy_id,product_id,actor_id,action,before_value,after_value,request_id)
 values(p_pharmacy_id,p_product_id,auth.uid(),'regular_price',jsonb_build_object('price',item.selling_price),result,p_request_id);
 insert into greencare.pricing_requests values(p_pharmacy_id,p_request_id,auth.uid(),body,result,now());
 return result;
end;
$f$;

create function greencare.save_product_offer(p_pharmacy_id uuid,p_product_id uuid,p_request_id uuid,
 p_promotional_price numeric,p_start_local timestamp default null,p_end_local timestamp default null,
 p_enabled boolean default true,p_offer_id uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare item greencare.products; review greencare.product_pricing_reviews;
 previous greencare.pricing_requests; offer greencare.product_offers; old_offer jsonb;
 body jsonb; result jsonb; start_time timestamptz; end_time timestamptz;
begin
 if not greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']) then
  raise exception using errcode='42501',message='Not authorized'; end if;
 if p_request_id is null or p_enabled is null then raise exception using errcode='22023',message='Invalid request'; end if;
 select * into item from greencare.products where pharmacy_id=p_pharmacy_id and id=p_product_id for update;
 if not found then raise exception using errcode='P0002',message='Product unavailable'; end if;
 body:=jsonb_build_object('action','offer','product',p_product_id,'price',p_promotional_price,
 'start',p_start_local,'end',p_end_local,'enabled',p_enabled,'offer',p_offer_id);
 select * into previous from greencare.pricing_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if previous.actor_id<>auth.uid() or previous.payload<>body then raise exception using errcode='22023',message='Request key already used'; end if;
  return previous.response;
 end if;
 if p_offer_id is not null then
  select * into offer from greencare.product_offers where pharmacy_id=p_pharmacy_id and product_id=p_product_id and id=p_offer_id for update;
  if not found then raise exception using errcode='P0002',message='Offer unavailable'; end if;
  old_offer:=to_jsonb(offer);
 end if;
 -- تعطيل عرض قائم متاح دائماً للمخول حتى عند سحب الموافقة التنظيمية.
 if p_enabled or p_offer_id is null then
  select * into review from greencare.product_pricing_reviews where pharmacy_id=p_pharmacy_id and product_id=p_product_id for share;
  if not found or review.rule<>'unregulated' or item.product_kind='medicine' then
   raise exception using errcode='42501',message='Promotion not approved for this product'; end if;
  if p_promotional_price is null or p_promotional_price<0 or p_promotional_price>=item.selling_price or p_promotional_price<>round(p_promotional_price,2) then
   raise exception using errcode='22023',message='Invalid promotional price'; end if;
  start_time:=coalesce(p_start_local at time zone 'Africa/Cairo',statement_timestamp());
  end_time:=p_end_local at time zone 'Africa/Cairo';
  if end_time is not null and (end_time<=start_time or end_time<=statement_timestamp()) then
   raise exception using errcode='22023',message='Invalid offer dates'; end if;
  if p_enabled and exists(select 1 from greencare.product_offers o where o.pharmacy_id=p_pharmacy_id and o.product_id=p_product_id
   and o.enabled and (p_offer_id is null or o.id<>p_offer_id)
   and tstzrange(o.starts_at,o.ends_at,'[)') && tstzrange(start_time,end_time,'[)')) then
   raise exception using errcode='23505',message='Conflicting offer period'; end if;
 end if;
 if p_offer_id is null then
  insert into greencare.product_offers(pharmacy_id,product_id,regular_price,promotional_price,starts_at,ends_at,enabled,created_by,updated_by)
  values(p_pharmacy_id,p_product_id,item.selling_price,p_promotional_price,start_time,end_time,p_enabled,auth.uid(),auth.uid()) returning * into offer;
 elsif not p_enabled then
  update greencare.product_offers set enabled=false,updated_by=auth.uid(),updated_at=now() where id=p_offer_id returning * into offer;
 else
  update greencare.product_offers set regular_price=item.selling_price,promotional_price=p_promotional_price,starts_at=start_time,ends_at=end_time,
   enabled=true,updated_by=auth.uid(),updated_at=now() where id=p_offer_id returning * into offer;
 end if;
 result:=to_jsonb(offer);
 insert into greencare.price_change_audit(pharmacy_id,product_id,actor_id,action,before_value,after_value,request_id)
 values(p_pharmacy_id,p_product_id,auth.uid(),'offer',old_offer,result,p_request_id);
 insert into greencare.pricing_requests values(p_pharmacy_id,p_request_id,auth.uid(),body,result,now());
 return result;
end;
$f$;

-- السعر الفعلي مشتق من ساعة الخادم؛ انتهاء العرض يعيد السعر العادي دون مهمة مجدولة.
create view greencare.effective_product_prices with(security_invoker=true) as
select p.pharmacy_id,p.id as product_id,p.selling_price as regular_price,
 coalesce(o.promotional_price,p.selling_price) as effective_price,'EGP'::text as currency,
 o.id as offer_id,o.ends_at
from greencare.products p left join lateral(
 select offer.id,offer.promotional_price,offer.ends_at from greencare.product_offers offer
 join greencare.product_pricing_reviews r on r.pharmacy_id=offer.pharmacy_id and r.product_id=offer.product_id
 where offer.pharmacy_id=p.pharmacy_id and offer.product_id=p.id and offer.enabled
 and r.rule='unregulated' and p.product_kind<>'medicine' and offer.regular_price=p.selling_price
 and offer.starts_at<=statement_timestamp() and (offer.ends_at is null or offer.ends_at>statement_timestamp())
 order by offer.starts_at desc limit 1
) o on true;
revoke all on greencare.effective_product_prices from public,anon,authenticated;
grant select on greencare.effective_product_prices to authenticated;
revoke all on function greencare.set_pharmacy_price(uuid,uuid,numeric,uuid) from public,anon;
revoke all on function greencare.save_product_offer(uuid,uuid,uuid,numeric,timestamp,timestamp,boolean,uuid) from public,anon;
grant execute on function greencare.set_pharmacy_price(uuid,uuid,numeric,uuid) to authenticated;
grant execute on function greencare.save_product_offer(uuid,uuid,uuid,numeric,timestamp,timestamp,boolean,uuid) to authenticated;
comment on table greencare.product_pricing_reviews is 'Server-reviewed product/package-specific pricing evidence; no client approval writes.';
comment on table greencare.price_change_audit is 'Append-only actor-derived EGP price and promotion history.';
commit;
