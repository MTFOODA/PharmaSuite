begin;

-- أسماء وأدوار الفريق فقط، دون البريد أو أسرار Auth، ولأعضاء الصيدلية النشطين فقط.
create function greencare_private.staff_switch_directory(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 select coalesce(jsonb_agg(jsonb_build_object('user_id',a.user_id,'username',a.username,'role',m.role)
  order by (m.role='owner') desc,a.username),'[]'::jsonb) into result
 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.pharmacy_id=p_pharmacy_id and m.status='active' and a.active;
 return result;
end $$;
create function greencare.staff_switch_directory(p_pharmacy_id uuid) returns jsonb
language sql security invoker set search_path=''
as $$ select greencare_private.staff_switch_directory(p_pharmacy_id) $$;
revoke all on function greencare_private.staff_switch_directory(uuid),greencare.staff_switch_directory(uuid) from public,anon;
grant execute on function greencare_private.staff_switch_directory(uuid),greencare.staff_switch_directory(uuid) to authenticated;

-- actor يُشتق في Edge من Auth /user؛ لا يحق للعميل اختيار هوية من ينفذ التبديل.
create function greencare_private.authorize_staff_switch(p_actor uuid,p_pharmacy_id uuid,p_target uuid,p_record boolean default false)
returns text language plpgsql security definer set search_path='' as $$
declare target_name text;
begin
 if p_actor is null or p_target is null or p_pharmacy_id is null or p_record is null then raise insufficient_privilege; end if;
 if not exists(select 1 from greencare.accounts a join greencare.pharmacy_memberships m on m.user_id=a.user_id
  where a.user_id=p_actor and a.active and not a.password_change_required
   and m.pharmacy_id=p_pharmacy_id and m.status='active') then raise insufficient_privilege; end if;
 select a.username into target_name from greencare.accounts a
 join greencare.pharmacy_memberships m on m.user_id=a.user_id
 where a.user_id=p_target and a.active and m.pharmacy_id=p_pharmacy_id and m.status='active';
 if target_name is null then raise insufficient_privilege; end if;
 if p_record then
  insert into greencare.account_audit(actor_id,subject_id,pharmacy_id,action)
   values(p_actor,p_target,p_pharmacy_id,'staff_switch_authenticated');
 end if;
 return target_name;
end $$;
create function greencare.authorize_staff_switch(p_actor uuid,p_pharmacy_id uuid,p_target uuid,p_record boolean default false)
returns text language sql security invoker set search_path=''
as $$ select greencare_private.authorize_staff_switch(p_actor,p_pharmacy_id,p_target,p_record) $$;
revoke all on function greencare_private.authorize_staff_switch(uuid,uuid,uuid,boolean),
 greencare.authorize_staff_switch(uuid,uuid,uuid,boolean) from public,anon,authenticated;
grant execute on function greencare_private.authorize_staff_switch(uuid,uuid,uuid,boolean),
 greencare.authorize_staff_switch(uuid,uuid,uuid,boolean) to service_role;
commit;
