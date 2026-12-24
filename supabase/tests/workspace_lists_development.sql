begin;
create temporary table list_test_context as select gen_random_uuid() request,(select user_id from greencare.accounts where username='hussam') owner_id,
 '45174c75-9140-4eab-ada8-cd67fbf95f7a'::uuid tenant,'887e0c3b-7d8e-4ee2-8e1b-02fff60b6507'::uuid other;
grant select on list_test_context to authenticated;
insert into greencare.products(id,pharmacy_id,name_en,name_ar,product_kind,demo_scenario,sku)
 select md5(c.request::text||':p:'||n)::uuid,c.tenant,'LISTS-ROLLBACK '||n,'اختبار القوائم '||n,'other','lists-rollback-only','LISTS-ROLLBACK-'||n
 from list_test_context c cross join generate_series(1,65) n;
insert into greencare.orders(id,pharmacy_id,created_by,channel,status,payment_status,subtotal,total,is_demo)
 select md5(c.request::text||':o:'||n)::uuid,c.tenant,c.owner_id,'pos',case when mod(n,2)=0 then 'cancelled' else 'completed' end,'unpaid',1,1,true
 from list_test_context c cross join generate_series(1,65) n;
insert into greencare.order_lines(pharmacy_id,order_id,product_id,product_name_snapshot,quantity,regular_unit_price,discount_unit_amount,final_unit_price)
 select c.tenant,md5(c.request::text||':o:'||n)::uuid,md5(c.request::text||':p:'||n)::uuid,'LISTS-ROLLBACK '||n,1,1,0,1
 from list_test_context c cross join generate_series(1,65) n;
select set_config('request.jwt.claims',jsonb_build_object('sub',owner_id,'role','authenticated')::text,true) from list_test_context;
set local role authenticated;
do $$ declare c record; a jsonb; b jsonb; ids integer; begin
 select * into c from list_test_context;
 a:=greencare.workspace_records(c.tenant,'orders','LISTS-ROLLBACK','all',30,0);
 b:=greencare.workspace_records(c.tenant,'orders','LISTS-ROLLBACK','all',30,30);
 if (a->>'total')::integer<>65 or jsonb_array_length(a->'items')<>30 or jsonb_array_length(b->'items')<>30 then raise exception 'Orders truncated or incorrect total'; end if;
 select count(distinct value->>'id') into ids from jsonb_array_elements((a->'items')||(b->'items'));
 if ids<>60 then raise exception 'Duplicate rows across pages'; end if;
 if jsonb_array_length(greencare.workspace_records(c.tenant,'orders','LISTS-ROLLBACK','all',30,60)->'items')<>5 then raise exception 'Missing last page'; end if;
 if (greencare.workspace_records(c.tenant,'orders','اختبار القوائم','cancelled')->>'total')::integer<>32 then raise exception 'Arabic/status search failed'; end if;
 if (greencare.workspace_records(c.tenant,'orders','LISTS-ROLLBACK','commercial')->>'total')::integer<>0 then raise exception 'Demo filter leaked'; end if;
 a:=greencare.workspace_records(c.tenant,'alerts','LISTS-ROLLBACK','out',30,0);
 if (a->>'total')::integer<>65 then raise exception 'Alert search or total failed'; end if;
 if (greencare.workspace_records(c.tenant,'alerts','اختبار القوائم','all',30,60)->>'total')::integer<>65
 or jsonb_array_length(greencare.workspace_records(c.tenant,'alerts','اختبار القوائم','all',30,60)->'items')<>5 then raise exception 'Alert paging failed'; end if;
 begin perform greencare.workspace_records(c.other,'orders');raise exception 'Cross-tenant list leak';exception when insufficient_privilege then null;end;
 begin perform greencare.workspace_records(c.tenant,'orders','','all',101,0);raise exception 'Invalid bound accepted';exception when invalid_parameter_value then null;end;
 begin perform greencare.workspace_records(c.tenant,'alerts','','unrecognized',30,0);raise exception 'Invalid filter accepted';exception when invalid_parameter_value then null;end;
end $$;
reset role;
select '65-order and 65-alert pagination, final page, bilingual product/SKU search, status/demo filters, invalid bounds, and cross-tenant RPC denial passed; all fixture records rolled back' result;
rollback;
