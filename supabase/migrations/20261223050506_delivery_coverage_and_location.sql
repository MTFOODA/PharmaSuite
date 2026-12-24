begin;
-- بيانات موقع الصيدلية ونطاق التوصيل مستقلة لكل مستأجر ولا تغيّر الإحداثيات تلقائياً.
alter table greencare.pharmacy_settings
 add column latitude numeric(9,6),
 add column longitude numeric(10,6),
 add column delivery_coverage_mode text not null default 'none',
 add column delivery_radius_km numeric(5,2),
 add column delivery_areas text[] not null default '{}',
 add constraint pharmacy_coordinate_pair check ((latitude is null) = (longitude is null)),
 add constraint pharmacy_coordinate_bounds check (latitude between -90 and 90 and longitude between -180 and 180),
 add constraint delivery_coverage_mode_check check (delivery_coverage_mode in ('none','radius','areas')),
 add constraint delivery_radius_bounds check (delivery_radius_km between 0.01 and 500),
 add constraint delivery_coverage_shape check (
  (delivery_coverage_mode='none' and delivery_radius_km is null and cardinality(delivery_areas)=0) or
  (delivery_coverage_mode='radius' and latitude is not null and delivery_radius_km is not null and cardinality(delivery_areas)=0) or
  (delivery_coverage_mode='areas' and delivery_radius_km is null and cardinality(delivery_areas) between 1 and 50)
 );
comment on column greencare.pharmacy_settings.delivery_radius_km is 'نصف قطر توصيل معلن بالكيلومتر، لا يمثل حساب مسافة قيادة ولا تفعيل دفع.';

-- توقيع إضافي يحافظ على توافق العملاء السابقين؛ الطلب الجديد يدقق كل الحقول معاً.
create function greencare_private.save_pharmacy_settings(
 p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,
 p_delivery_enabled boolean,p_delivery_fee numeric,p_latitude numeric,p_longitude numeric,
 p_coverage_mode text,p_radius_km numeric,p_areas text[])
returns jsonb language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; areas text[];
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if length(coalesce(p_address,''))>1000 or length(coalesce(p_phone,''))>50 or p_delivery_enabled is null
  or p_delivery_fee is null or p_delivery_fee<0 or p_delivery_fee>9999999999.99 or p_delivery_fee<>round(p_delivery_fee,2)
  or p_coverage_mode is null or p_coverage_mode not in ('none','radius','areas')
  or (p_latitude is null)<>(p_longitude is null)
  or (p_latitude is not null and (p_latitude not between -90 and 90 or p_longitude not between -180 and 180))
  or (p_radius_km is not null and (p_radius_km not between 0.01 and 500 or p_radius_km<>round(p_radius_km,2)))
 then raise invalid_parameter_value using message='Invalid pharmacy location or delivery settings'; end if;
 if p_areas is null or cardinality(p_areas)>50 or array_ndims(p_areas)>1
  or exists(select 1 from unnest(p_areas) a where a is null or length(btrim(a)) not between 1 and 120)
 then raise invalid_parameter_value using message='Invalid delivery areas'; end if;
 select coalesce(array_agg(a order by a),'{}'::text[]) into areas from (select distinct btrim(a) a from unnest(p_areas) a) normalized;
 if (p_coverage_mode='none' and (p_radius_km is not null or cardinality(areas)>0))
  or (p_coverage_mode='radius' and (p_latitude is null or p_radius_km is null or cardinality(areas)>0))
  or (p_coverage_mode='areas' and (p_radius_km is not null or cardinality(areas)=0))
 then raise invalid_parameter_value using message='Coverage configuration is incomplete'; end if;
 payload:=jsonb_build_object('address',coalesce(p_address,''),'phone',coalesce(p_phone,''),
  'delivery_enabled',p_delivery_enabled,'delivery_fee',p_delivery_fee,'latitude',p_latitude,'longitude',p_longitude,
  'delivery_coverage_mode',p_coverage_mode,'delivery_radius_km',p_radius_km,'delivery_areas',areas);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'settings',payload);
 if result is not null then return result; end if;
 insert into greencare.pharmacy_settings(pharmacy_id,address,phone,delivery_enabled,delivery_fee,
  latitude,longitude,delivery_coverage_mode,delivery_radius_km,delivery_areas)
 values(p_pharmacy_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee,p_latitude,p_longitude,p_coverage_mode,p_radius_km,areas)
 on conflict(pharmacy_id) do update set address=excluded.address,phone=excluded.phone,
 delivery_enabled=excluded.delivery_enabled,delivery_fee=excluded.delivery_fee,latitude=excluded.latitude,
 longitude=excluded.longitude,delivery_coverage_mode=excluded.delivery_coverage_mode,
 delivery_radius_km=excluded.delivery_radius_km,delivery_areas=excluded.delivery_areas,updated_at=now();
 result:=greencare_private.pharmacy_settings_view(p_pharmacy_id);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'settings',payload,result);
 return result;
end $$;
create function greencare.save_pharmacy_settings(
 p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,p_delivery_enabled boolean,p_delivery_fee numeric,
 p_latitude numeric,p_longitude numeric,p_coverage_mode text,p_radius_km numeric,p_areas text[])
returns jsonb language sql security invoker set search_path='' as $$
 select greencare_private.save_pharmacy_settings(p_pharmacy_id,p_request_id,p_address,p_phone,
 p_delivery_enabled,p_delivery_fee,p_latitude,p_longitude,p_coverage_mode,p_radius_km,p_areas)
$$;
revoke all on function greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]),
 greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]) from public,anon;
grant execute on function greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]),
 greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]) to authenticated;
commit;
