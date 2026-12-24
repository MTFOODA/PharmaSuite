-- سجلات خيالية معزولة داخل معاملة تتراجع كاملة؛ لا مستخدمي Auth جدد ولا نشر دائم.
begin;
create temporary table favorite_test_context as select gen_random_uuid() tenant,gen_random_uuid() foreign_tenant,
 (select user_id from greencare.accounts where username='hussam' and active and not password_change_required) actor,
 (select user_id from greencare.accounts where username='fooda' and active and not password_change_required) other_actor;
grant select on favorite_test_context to authenticated;
do $$ begin if exists(select 1 from favorite_test_context where actor is null or other_actor is null) then raise exception 'Approved test actors unavailable';end if;end $$;
insert into greencare.pharmacies(id,name) select tenant,'PS-FAVORITES-ROLLBACK' from favorite_test_context
 union all select foreign_tenant,'PS-FAVORITES-FOREIGN-ROLLBACK' from favorite_test_context;
insert into greencare.products(pharmacy_id,name_en,name_ar,product_kind,selling_price,verification_status,listing_status)
 select tenant,'PS Favorite '||lpad(i::text,3,'0'),'منتج اختبار '||i,'other',150,'verified','published'
 from favorite_test_context cross join generate_series(1,45) i;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from favorite_test_context;
set local role authenticated;
do $$ declare c record; rows jsonb; product jsonb; item uuid;
begin
 select * into c from favorite_test_context;
 rows:=greencare.browse_customer_products(c.tenant,'',100,0,false);
 if jsonb_array_length(rows)<>45 then raise exception 'Safe listing incomplete';end if;
 for product in select value from jsonb_array_elements(rows) loop
  item:=(product->>'id')::uuid;
  perform greencare.set_customer_favorite(c.tenant,item,true);
  perform greencare.set_customer_favorite(c.tenant,item,true);
 end loop;
 if jsonb_array_length(greencare.browse_customer_products(c.tenant,'',40,0,true))<>40
  or jsonb_array_length(greencare.browse_customer_products(c.tenant,'',40,40,true))<>5
 then raise exception 'Favorites filtered after pagination';end if;
 rows:=greencare.browse_customer_products(c.tenant,'منتج اختبار 42',40,0,true);
 if jsonb_array_length(rows)<>1 or rows->0->>'is_favorite'<>'true' or rows->0->>'effective_price'<>'150.00'
  or rows->0 ? 'purchase_cost' then raise exception 'Search/price/safe projection failed';end if;
 begin perform greencare.set_customer_favorite(c.foreign_tenant,(rows->0->>'id')::uuid,true);
  raise exception 'Wrong pharmacy product accepted';exception when invalid_parameter_value then null;end;
 begin perform greencare.browse_customer_products(c.tenant,'',null,0,true);
  raise exception 'Null pagination accepted';exception when invalid_parameter_value then null;end;
 begin perform greencare.set_customer_favorite(c.tenant,(rows->0->>'id')::uuid,null);
  raise exception 'Null saved state accepted';exception when invalid_parameter_value then null;end;
end $$;
reset role;
do $$ begin
 if (select count(*) from greencare.favorites where pharmacy_id=(select tenant from favorite_test_context))<>45
 then raise exception 'Repeated save created duplicates';end if;
end $$;
-- المفضلة لا تحتفظ بنسخة سعر قديمة: التعديل التالي يبقى داخل المعاملة الخيالية فقط.
update greencare.products set selling_price=123.45 where pharmacy_id=(select tenant from favorite_test_context) and name_en='PS Favorite 042';
set local role authenticated;
do $$ declare c record; rows jsonb; begin
 select * into c from favorite_test_context;
 rows:=greencare.browse_customer_products(c.tenant,'منتج اختبار 42',40,0,true);
 if rows->0->>'effective_price'<>'123.45' then raise exception 'Stale favorite price';end if;
end $$;
reset role;
select set_config('request.jwt.claims',jsonb_build_object('sub',other_actor,'role','authenticated')::text,true) from favorite_test_context;
set local role authenticated;
do $$ declare c record; rows jsonb; begin
 select * into c from favorite_test_context;
 if greencare.browse_customer_products(c.tenant,'',40,0,true)<>'[]'::jsonb then raise exception 'Other account favorites leaked';end if;
 rows:=greencare.browse_customer_products(c.tenant,'منتج اختبار 42',40,0,false);
 perform greencare.set_customer_favorite(c.tenant,(rows->0->>'id')::uuid,false);
end $$;
reset role;
do $$ begin
 if (select count(*) from greencare.favorites where pharmacy_id=(select tenant from favorite_test_context))<>45
 then raise exception 'Other account deleted a favorite';end if;
end $$;
update greencare.products set listing_status='draft' where pharmacy_id=(select tenant from favorite_test_context) and name_en='PS Favorite 042';
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from favorite_test_context;
set local role authenticated;
do $$ declare c record; begin
 select * into c from favorite_test_context;
 if greencare.browse_customer_products(c.tenant,'منتج اختبار 42',40,0,true)<>'[]'::jsonb then raise exception 'Unpublished favorite exposed';end if;
end $$;
reset role;
select set_config('request.jwt.claims','{}',true);
set local role authenticated;
do $$ declare c record; begin
 select * into c from favorite_test_context;
 begin perform greencare.browse_customer_products(c.tenant,'',40,0,true);raise exception 'Missing identity accepted';exception when insufficient_privilege then null;end;
 begin perform greencare.set_customer_favorite(c.tenant,gen_random_uuid(),false);raise exception 'Missing actor mutation';exception when insufficient_privilege then null;end;
end $$;
reset role;
select 'Favorites persistence/idempotency, account isolation, pharmacy product identity, bilingual search, safe current prices, pagination and unpublished hiding passed; all fixtures rolled back' as result;
rollback;
