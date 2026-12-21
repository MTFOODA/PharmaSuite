-- اختبار معزول: كل الصفوف الجديدة محصورة في المعاملة وتُزال بـ ROLLBACK.
begin;
create temporary table operation_test_context as select
 (select user_id from greencare.accounts where username='hussam') owner_id,
 '45174c75-9140-4eab-ada8-cd67fbf95f7a'::uuid tenant,
 gen_random_uuid() foreign_tenant,gen_random_uuid() item,gen_random_uuid() foreign_item,
 gen_random_uuid() store,gen_random_uuid() warehouse,gen_random_uuid() early,gen_random_uuid() late,
 gen_random_uuid() expired,gen_random_uuid() quarantine,gen_random_uuid() request_id;
grant select on operation_test_context to authenticated;
insert into greencare.pharmacies(id,name) select foreign_tenant,'PS-ROLLBACK-ONLY' from operation_test_context;
insert into greencare.products(id,pharmacy_id,name_en,product_kind,selling_price,demo_scenario)
 select item,tenant,'PS-ROLLBACK-DEMO','medicine',25.50,'ps-rollback-test' from operation_test_context
 union all select foreign_item,foreign_tenant,'Foreign test item','other',50,null from operation_test_context;
insert into greencare.stock_locations(id,pharmacy_id,name,location_type)
 select store,tenant,'Rollback test sales floor','store' from operation_test_context
 union all select warehouse,tenant,'Rollback test warehouse','warehouse' from operation_test_context;
insert into greencare.stock_batches(id,pharmacy_id,product_id,lot_number,expires_on,unit_cost,status)
 select early,tenant,item,'TEST-EARLY',current_date+30,10,'available' from operation_test_context
 union all select late,tenant,item,'TEST-LATE',current_date+360,10,'available' from operation_test_context
 union all select expired,tenant,item,'TEST-EXPIRED',current_date-1,10,'available' from operation_test_context
 union all select quarantine,tenant,item,'TEST-QUARANTINE',current_date+90,10,'quarantined' from operation_test_context;
insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,quantity_on_hand,quantity_reserved)
 select tenant,early,store,5,2 from operation_test_context
 union all select tenant,late,store,20,0 from operation_test_context
 union all select tenant,expired,store,30,0 from operation_test_context
 union all select tenant,quarantine,store,40,0 from operation_test_context
 union all select tenant,late,warehouse,40,0 from operation_test_context;
select set_config('request.jwt.claims',jsonb_build_object('sub',owner_id,'role','authenticated')::text,true) from operation_test_context;
set local role authenticated;
do $$ declare c record; result jsonb; repeated jsonb; lines jsonb; count_before integer; stock_before integer; source uuid; moved jsonb;
begin
 select * into c from operation_test_context;
 if exists(select 1 from greencare.products where id=c.foreign_item) then raise exception 'Tenant product leak'; end if;
 begin perform greencare.pharmacy_workspace(c.foreign_tenant); raise exception 'Tenant workspace leak'; exception when insufficient_privilege then null; end;
 if jsonb_array_length(greencare.pos_products(c.tenant,'PS-ROLLBACK-DEMO',false))<>0 then raise exception 'Unverified demo entered live POS'; end if;
 if (greencare.pos_products(c.tenant,'PS-ROLLBACK-DEMO',true)->0->>'available_quantity')::integer<>23 then raise exception 'Ineligible floor stock counted'; end if;
 if exists(select 1 from jsonb_array_elements(greencare.inventory_page(c.tenant,null,'PS-ROLLBACK-DEMO')) x
   where x->>'lot_number' in('TEST-EXPIRED','TEST-QUARANTINE') and (x->>'available_quantity')::integer<>0) then raise exception 'Invalid inventory availability'; end if;
 lines:=jsonb_build_array(jsonb_build_object('product_id',c.item,'quantity',5,'expected_price','25.50'));
 result:=greencare.confirm_pos_sale(c.tenant,c.request_id,lines,true);
 repeated:=greencare.confirm_pos_sale(c.tenant,c.request_id,lines,true);
 if result<>repeated or result->>'total'<>'127.50' or result->>'is_demo'<>'true' then raise exception 'Exact/idempotent result failed'; end if;
 if (select quantity_on_hand from greencare.stock_balances where pharmacy_id=c.tenant and batch_id=c.early and location_id=c.store)<>2
  or (select quantity_on_hand from greencare.stock_balances where pharmacy_id=c.tenant and batch_id=c.late and location_id=c.store)<>18
  then raise exception 'FEFO or reserved stock failed'; end if;
 if (select quantity_on_hand from greencare.stock_balances where pharmacy_id=c.tenant and batch_id=c.late and location_id=c.warehouse)<>40
  then raise exception 'Warehouse stock consumed by POS'; end if;
 begin perform greencare.confirm_pos_sale(c.tenant,c.request_id,'[]',true); raise exception 'Conflicting key accepted'; exception when invalid_parameter_value then null; end;
 begin perform greencare.confirm_pos_sale(c.tenant,gen_random_uuid(),jsonb_build_array(jsonb_build_object('product_id',c.item,'quantity',1,'expected_price','25.49')),true);
  raise exception 'Stale quote accepted'; exception when invalid_parameter_value then null; end;
 select count(*) into count_before from greencare.orders where pharmacy_id=c.tenant;
 begin perform greencare.confirm_pos_sale(c.tenant,gen_random_uuid(),jsonb_build_array(jsonb_build_object('product_id',c.item,'quantity',999,'expected_price','25.50')),true);
  raise exception 'Oversell accepted'; exception when invalid_parameter_value then null; end;
 if (select count(*) from greencare.orders where pharmacy_id=c.tenant)<>count_before then raise exception 'Failed sale left order'; end if;
 select sum(quantity_on_hand) into stock_before from greencare.stock_balances where pharmacy_id=c.tenant and batch_id in(c.early,c.late,c.expired,c.quarantine);
 select id into source from greencare.stock_balances where pharmacy_id=c.tenant and batch_id=c.late and location_id=c.warehouse;
 moved:=greencare.transfer_stock(c.tenant,gen_random_uuid(),source,c.store,null,7);
 if (select sum(quantity_on_hand) from greencare.stock_balances where pharmacy_id=c.tenant and batch_id in(c.early,c.late,c.expired,c.quarantine))<>stock_before
 then raise exception 'Transfer double-counted stock'; end if;
 if (select sum(quantity) from greencare.order_allocations where pharmacy_id=c.tenant and order_line_id in
  (select id from greencare.order_lines where order_id=(result->>'order_id')::uuid))<>5 then raise exception 'Order allocation missing'; end if;
 perform set_config('ps.test_order',result->>'order_id',true);
end $$;
reset role;
do $$ begin
 begin update greencare.products set product_kind='other',verification_status='verified',compliance_status='not_required',listing_status='published'
 where id=(select item from operation_test_context);
 raise exception 'Synthetic inventory entered commercial storefront'; exception when check_violation then null; end;
end $$;
update greencare.products set selling_price=99 where id=(select item from operation_test_context);
do $$ begin
 if (select snapshot->>'total' from greencare.receipts where order_id=current_setting('ps.test_order')::uuid)<>'127.50' then raise exception 'Historical receipt repriced'; end if;
 if (select final_unit_price from greencare.order_lines where order_id=current_setting('ps.test_order')::uuid)<>25.50 then raise exception 'Historical order repriced'; end if;
 begin update greencare.receipts set snapshot='{}' where order_id=current_setting('ps.test_order')::uuid;
  raise exception 'Receipt modification accepted'; exception when object_not_in_prerequisite_state then null; end;
end $$;
select 'FEFO, reservations, expiry/quarantine, floor/warehouse separation, exact totals, idempotency, price-change rejection, oversell rollback, transfer conservation, tenant isolation and immutable snapshots passed' as result;
rollback;
