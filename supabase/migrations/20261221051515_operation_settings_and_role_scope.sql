begin;
-- تقارير الطلبات تتبع نفس نطاق RLS: صاحب الصيدلية والصيدلي والكاشير فقط.
do $$ declare definition text; begin
 select pg_get_functiondef('greencare_private.pharmacy_workspace(uuid,integer)'::regprocedure) into definition;
 if position('array[''owner'',''pharmacist'',''cashier'',''warehouse'']' in definition)=0 then raise exception 'Unexpected workspace definition'; end if;
 execute replace(definition,'array[''owner'',''pharmacist'',''cashier'',''warehouse'']','array[''owner'',''pharmacist'',''cashier'']');
end $$;

-- الرصيد الفيزيائي محفوظ؛ المتاح للبيع يساوي صفراً للدفعات المنتهية أو المحجورة.
do $$ declare definition text; begin
 select pg_get_functiondef('greencare_private.inventory_page(uuid,uuid,text,integer,integer)'::regprocedure) into definition;
 execute replace(definition,'s.quantity_on_hand-s.quantity_reserved available_quantity',
 'case when b.status=''available'' and (b.expires_on is null or b.expires_on>(now() at time zone ''Africa/Cairo'')::date) then s.quantity_on_hand-s.quantity_reserved else 0 end available_quantity');
end $$;

create function greencare_private.pharmacy_settings_view(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 return coalesce((select to_jsonb(s) from greencare.pharmacy_settings s where pharmacy_id=p_pharmacy_id),
  jsonb_build_object('pharmacy_id',p_pharmacy_id,'address','','phone','','timezone','Africa/Cairo','currency','EGP','delivery_enabled',false,'delivery_fee','0.00'));
end $$;
create function greencare_private.save_pharmacy_settings(p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,
 p_delivery_enabled boolean,p_delivery_fee numeric) returns jsonb language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if length(coalesce(p_address,''))>1000 or length(coalesce(p_phone,''))>50 or p_delivery_enabled is null
  or p_delivery_fee is null or p_delivery_fee<0 or p_delivery_fee<>round(p_delivery_fee,2) then raise invalid_parameter_value; end if;
 payload:=jsonb_build_object('address',coalesce(p_address,''),'phone',coalesce(p_phone,''),'delivery_enabled',p_delivery_enabled,'delivery_fee',p_delivery_fee);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'settings',payload);
 if result is not null then return result; end if;
 insert into greencare.pharmacy_settings(pharmacy_id,address,phone,delivery_enabled,delivery_fee)
 values(p_pharmacy_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee)
 on conflict(pharmacy_id) do update set address=excluded.address,phone=excluded.phone,delivery_enabled=excluded.delivery_enabled,
 delivery_fee=excluded.delivery_fee,updated_at=now();
 result:=greencare_private.pharmacy_settings_view(p_pharmacy_id);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'settings',payload,result);
 return result;
end $$;
create function greencare.pharmacy_settings_view(p_pharmacy_id uuid) returns jsonb language sql security invoker set search_path=''
 as $$select greencare_private.pharmacy_settings_view(p_pharmacy_id)$$;
create function greencare.save_pharmacy_settings(p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,p_delivery_enabled boolean,p_delivery_fee numeric)
returns jsonb language sql security invoker set search_path=''
as $$select greencare_private.save_pharmacy_settings(p_pharmacy_id,p_request_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee)$$;
revoke all on function greencare.pharmacy_settings_view(uuid),greencare_private.pharmacy_settings_view(uuid),
 greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric),greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric) from public,anon;
grant execute on function greencare.pharmacy_settings_view(uuid),greencare_private.pharmacy_settings_view(uuid),
 greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric),greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric) to authenticated;
commit;
