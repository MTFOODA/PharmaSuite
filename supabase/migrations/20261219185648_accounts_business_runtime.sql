begin;

-- الهوية وكلمة المرور ملك Supabase Auth؛ لا نخزن نسخة أخرى من كلمة المرور أو هاشها.
create table greencare.accounts (
 user_id uuid primary key references auth.users(id) on delete restrict,
 username text not null unique check(username=lower(username) and username ~ '^[a-z0-9][a-z0-9_.-]{2,31}$'),
 email text not null unique check(email=lower(email) and length(email) between 3 and 254),
 active boolean not null default true,
 password_change_required boolean not null default true,
 password_changed_at timestamptz,
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create index accounts_created_by_idx on greencare.accounts(created_by);
create table greencare.platform_admins (
 user_id uuid primary key references greencare.accounts(user_id) on delete restrict,
 active boolean not null default true,
 created_at timestamptz not null default now()
);
create table greencare.account_provisioning_requests (
 request_id uuid primary key,
 actor_id uuid not null references greencare.accounts(user_id),
 username text not null unique,
 email text not null unique,
 pharmacy_id uuid not null,
 pharmacy_name text,
 member_role text not null check(member_role in ('owner','pharmacist','cashier','warehouse')),
 payload jsonb not null,
 user_id uuid references auth.users(id),
 completed_at timestamptz,
 created_at timestamptz not null default now()
);
create index account_provision_actor_idx on greencare.account_provisioning_requests(actor_id);
create index account_provision_user_idx on greencare.account_provisioning_requests(user_id);
create table greencare.account_audit (
 id bigint generated always as identity primary key,
 actor_id uuid not null references auth.users(id),
 subject_id uuid references auth.users(id),
 pharmacy_id uuid references greencare.pharmacies(id),
 action text not null,
 created_at timestamptz not null default now()
);
create index account_audit_actor_idx on greencare.account_audit(actor_id,created_at desc);
create index account_audit_subject_idx on greencare.account_audit(subject_id);
create index account_audit_tenant_idx on greencare.account_audit(pharmacy_id,created_at desc);
create table greencare.login_throttles (
 bucket text primary key,
 window_start timestamptz not null default now(),
 attempts integer not null default 0 check(attempts>=0)
);

create function greencare_private.actor_is_platform_admin(p_actor uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.platform_admins a join greencare.accounts u on u.user_id=a.user_id
 where a.user_id=p_actor and a.active and u.active and not u.password_change_required)
$$;
revoke all on function greencare_private.actor_is_platform_admin(uuid) from public,anon,authenticated;
grant execute on function greencare_private.actor_is_platform_admin(uuid) to service_role;

create function greencare_private.is_platform_admin() returns boolean
language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and greencare_private.actor_is_platform_admin(auth.uid())
$$;
revoke all on function greencare_private.is_platform_admin() from public,anon;
grant execute on function greencare_private.is_platform_admin() to authenticated;

-- إيقاف الحساب وفرض تغيير كلمة البداية يعملان في الخادم، وليس بإخفاء الأزرار فقط.
create or replace function greencare_private.has_pharmacy_role(p_pharmacy_id uuid,p_roles text[]) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.pharmacy_id=p_pharmacy_id and m.user_id=auth.uid() and m.status='active'
 and m.role=any(p_roles) and a.active and not a.password_change_required)
$$;
create or replace function greencare_private.has_any_pharmacy_role(p_roles text[]) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.user_id=auth.uid() and m.status='active' and m.role=any(p_roles)
 and a.active and not a.password_change_required)
$$;

create function greencare_private.account_context() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null then raise insufficient_privilege using message='Authentication required'; end if;
 select jsonb_build_object('user_id',a.user_id,'username',a.username,'active',a.active,
  'password_change_required',a.password_change_required,'is_platform_admin',greencare_private.is_platform_admin(),
  'memberships',coalesce((select jsonb_agg(jsonb_build_object('pharmacy_id',m.pharmacy_id,'name',p.name,'role',m.role))
  from greencare.pharmacy_memberships m join greencare.pharmacies p on p.id=m.pharmacy_id
  where m.user_id=a.user_id and m.status='active'),'[]'::jsonb)) into result
 from greencare.accounts a where a.user_id=auth.uid();
 if result is null then raise insufficient_privilege using message='Account has not been provisioned'; end if;
 return result;
end $$;
create function greencare.account_context() returns jsonb language sql security invoker set search_path=''
as $$ select greencare_private.account_context() $$;
revoke all on function greencare_private.account_context(),greencare.account_context() from public,anon;
grant execute on function greencare_private.account_context(),greencare.account_context() to authenticated;

-- وظائف الخدمة التالية لا تقبل هوية الفاعل من Flutter؛ تستخرجها Edge Function من JWT موثَّق.
create function greencare_private.reserve_account_provision(
 p_actor uuid,p_request_id uuid,p_username text,p_email text,p_role text,
 p_pharmacy_id uuid default null,p_pharmacy_name text default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare request greencare.account_provisioning_requests; data jsonb; tenant uuid;
begin
 p_username:=lower(btrim(p_username)); p_email:=lower(btrim(p_email));
 if p_username is null or p_username !~ '^[a-z0-9][a-z0-9_.-]{2,31}$'
 or p_email is null or length(p_email)>254 or p_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
 or p_request_id is null then raise invalid_parameter_value using message='Invalid account details'; end if;
 if p_role is null or p_role not in ('owner','pharmacist','cashier','warehouse') then raise invalid_parameter_value using message='Invalid role'; end if;
 if p_pharmacy_id is null then
  if not greencare_private.actor_is_platform_admin(p_actor) or p_role<>'owner'
    or p_pharmacy_name is null or length(btrim(p_pharmacy_name)) not between 1 and 200 then
   raise insufficient_privilege using message='Only a platform administrator can provision a pharmacy owner'; end if;
 elsif not greencare_private.actor_is_platform_admin(p_actor) and not exists(
  select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
  where m.pharmacy_id=p_pharmacy_id and m.user_id=p_actor and m.role='owner' and m.status='active'
  and a.active and not a.password_change_required and p_role in ('pharmacist','cashier','warehouse')) then
  raise insufficient_privilege using message='Only this pharmacy owner can provision its staff';
 end if;
 if p_pharmacy_id is not null and not exists(select 1 from greencare.pharmacies where id=p_pharmacy_id) then
  raise invalid_parameter_value using message='Unknown pharmacy'; end if;
 data:=jsonb_build_object('username',p_username,'email',p_email,'role',p_role,'pharmacy_id',p_pharmacy_id,'pharmacy_name',p_pharmacy_name);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_request_id::text,0));
 select * into request from greencare.account_provisioning_requests where request_id=p_request_id for update;
 if found then
  if request.actor_id<>p_actor or request.payload<>data then raise invalid_parameter_value using message='Request key conflict'; end if;
 else
  if exists(select 1 from greencare.accounts where username=p_username or email=p_email) then
   raise unique_violation using message='Username or email already exists'; end if;
  tenant:=coalesce(p_pharmacy_id,gen_random_uuid());
  insert into greencare.account_provisioning_requests(request_id,actor_id,username,email,member_role,pharmacy_id,pharmacy_name,payload)
  values(p_request_id,p_actor,p_username,p_email,p_role,tenant,case when p_pharmacy_id is null then btrim(p_pharmacy_name) end,data) returning * into request;
 end if;
 return jsonb_build_object('request_id',request.request_id,'user_id',request.user_id,'pharmacy_id',request.pharmacy_id,'completed',request.completed_at is not null);
end $$;

create function greencare_private.find_provisioned_identity(p_request_id uuid) returns uuid
language sql stable security definer set search_path='' as $$
 select u.id from auth.users u join greencare.account_provisioning_requests r on lower(u.email)=r.email
 where r.request_id=p_request_id and u.raw_app_meta_data->>'greencare_provisioning_request'=p_request_id::text
$$;

create function greencare_private.finish_account_provision(p_actor uuid,p_request_id uuid,p_user_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare request greencare.account_provisioning_requests;
begin
 select * into strict request from greencare.account_provisioning_requests where request_id=p_request_id for update;
 if request.actor_id<>p_actor then raise insufficient_privilege; end if;
 -- يعيد فحص الصلاحية بعد استدعاء Auth حتى لا يكمل موظف سُحبت صلاحيته أثناء الطلب.
 perform greencare_private.reserve_account_provision(p_actor,p_request_id,request.username,request.email,request.member_role,
  case when request.pharmacy_name is null then request.pharmacy_id end,request.pharmacy_name);
 if request.completed_at is not null then return jsonb_build_object('user_id',request.user_id,'pharmacy_id',request.pharmacy_id); end if;
 if not exists(select 1 from auth.users u where u.id=p_user_id and lower(u.email)=request.email
  and u.raw_app_meta_data->>'greencare_provisioning_request'=p_request_id::text) then raise insufficient_privilege using message='Identity does not belong to this request'; end if;
 if request.pharmacy_name is not null then insert into greencare.pharmacies(id,name) values(request.pharmacy_id,request.pharmacy_name); end if;
 insert into greencare.accounts(user_id,username,email,created_by) values(p_user_id,request.username,request.email,p_actor);
 insert into greencare.profiles(id,display_name) values(p_user_id,request.username);
 insert into greencare.pharmacy_memberships(pharmacy_id,user_id,role) values(request.pharmacy_id,p_user_id,request.member_role);
 insert into greencare.account_audit(actor_id,subject_id,pharmacy_id,action) values(p_actor,p_user_id,request.pharmacy_id,'account_provisioned');
 update greencare.account_provisioning_requests set user_id=p_user_id,completed_at=now() where request_id=p_request_id;
 return jsonb_build_object('user_id',p_user_id,'pharmacy_id',request.pharmacy_id);
end $$;

create function greencare_private.resolve_account_login(p_username text,p_bucket text) returns text
language plpgsql security definer set search_path='' as $$
declare count_attempts integer; result text;
begin
 insert into greencare.login_throttles(bucket,attempts) values(p_bucket,1)
 on conflict(bucket) do update set attempts=case when greencare.login_throttles.window_start<now()-interval '15 minutes' then 1 else greencare.login_throttles.attempts+1 end,
 window_start=case when greencare.login_throttles.window_start<now()-interval '15 minutes' then now() else greencare.login_throttles.window_start end
 returning attempts into count_attempts;
 if count_attempts>15 then return null; end if;
 select email into result from greencare.accounts where username=lower(btrim(p_username)) and active;
 return result;
end $$;
create function greencare_private.finish_password_change(p_user_id uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 update greencare.accounts set password_change_required=false,password_changed_at=now() where user_id=p_user_id and active;
 if not found then raise insufficient_privilege; end if;
 insert into greencare.account_audit(actor_id,subject_id,action) values(p_user_id,p_user_id,'password_changed');
end $$;

-- بوابات الخدمة مكشوفة كأغلفة invoker فقط، وتنفيذها ممنوع على المستخدمين العاديين.
create function greencare.reserve_account_provision(p_actor uuid,p_request_id uuid,p_username text,p_email text,p_role text,p_pharmacy_id uuid default null,p_pharmacy_name text default null)
returns jsonb language sql security invoker set search_path='' as $$select greencare_private.reserve_account_provision(p_actor,p_request_id,p_username,p_email,p_role,p_pharmacy_id,p_pharmacy_name)$$;
create function greencare.find_provisioned_identity(p_request_id uuid) returns uuid language sql security invoker set search_path='' as $$select greencare_private.find_provisioned_identity(p_request_id)$$;
create function greencare.finish_account_provision(p_actor uuid,p_request_id uuid,p_user_id uuid) returns jsonb language sql security invoker set search_path='' as $$select greencare_private.finish_account_provision(p_actor,p_request_id,p_user_id)$$;
create function greencare.resolve_account_login(p_username text,p_bucket text) returns text language sql security invoker set search_path='' as $$select greencare_private.resolve_account_login(p_username,p_bucket)$$;
create function greencare.finish_password_change(p_user_id uuid) returns void language sql security invoker set search_path='' as $$select greencare_private.finish_password_change(p_user_id)$$;
do $$ declare item record; begin
 for item in select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid) args from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname in ('greencare','greencare_private') and p.proname in ('reserve_account_provision','find_provisioned_identity','finish_account_provision','resolve_account_login','finish_password_change') loop
 execute format('revoke all on function %I.%I(%s) from public,anon,authenticated',item.nspname,item.proname,item.args);
 execute format('grant execute on function %I.%I(%s) to service_role',item.nspname,item.proname,item.args);
 end loop;
end $$;
grant usage on schema greencare,greencare_private to service_role;

do $$ declare item text; begin
 foreach item in array array['accounts','platform_admins','account_provisioning_requests','account_audit','login_throttles'] loop
 execute format('alter table greencare.%I enable row level security',item);
 execute format('revoke all on greencare.%I from public,anon,authenticated,service_role',item);
 end loop;
end $$;
grant select on greencare.accounts,greencare.platform_admins,greencare.account_audit to authenticated;
create policy accounts_read on greencare.accounts for select to authenticated
 using(user_id=(select auth.uid()) or (select greencare_private.is_platform_admin()) or exists(
 select 1 from greencare.pharmacy_memberships m where m.user_id=accounts.user_id
 and greencare_private.has_pharmacy_role(m.pharmacy_id,array['owner'])));
create policy admins_read_self on greencare.platform_admins for select to authenticated using(user_id=(select auth.uid()));
create policy account_audit_read on greencare.account_audit for select to authenticated using((select greencare_private.is_platform_admin()) or greencare_private.has_pharmacy_role(pharmacy_id,array['owner']));
create policy pharmacies_admin_read on greencare.pharmacies for select to authenticated using((select greencare_private.is_platform_admin()));
create policy memberships_admin_read on greencare.pharmacy_memberships for select to authenticated using((select greencare_private.is_platform_admin()));
create trigger account_audit_immutable before update or delete on greencare.account_audit for each row execute function greencare_private.pricing_audit_immutable();

commit;
