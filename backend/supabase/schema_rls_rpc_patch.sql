-- DigiMala Supabase RLS + RPC Completion Patch
-- Run this once in Supabase Dashboard -> SQL Editor on top of backend/supabase/schema.sql.
-- Safe to re-run (idempotent). Never store service_role or DB passwords in the Flutter app.

-- 0. Lossless metadata columns for Flutter sync parity
alter table public.workspace_events
  add column if not exists status text not null default 'UPCOMING',
  add column if not exists settings_json jsonb not null default '{}'::jsonb;

alter table public.campaign_contributions
  add column if not exists metadata jsonb not null default '{}'::jsonb;

-- 1. Helper permission functions (server-side authorization)
create or replace function public.shares_workspace_with(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select target_user_id = auth.uid() or exists (
    select 1
    from public.workspace_members m1
    join public.workspace_members m2 on m1.workspace_id = m2.workspace_id
    where m1.user_id = auth.uid()
      and m2.user_id = target_user_id
      and m1.status = 'ACTIVE'
      and m2.status in ('ACTIVE', 'PENDING')
  );
$$;

create or replace function public.can_moderate_workspace(target_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_super_admin() or exists (
    select 1 from public.workspace_members
    where workspace_id = target_workspace_id
      and user_id = auth.uid()
      and status = 'ACTIVE'
      and role in ('OWNER', 'ADMIN', 'MODERATOR')
  );
$$;

-- 2. Auto-create profile when a user signs up via Supabase Auth
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_full_name text;
  v_lang text;
  v_mobile text;
begin
  v_full_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'fullName'), ''),
    'DigiMala User'
  );
  v_lang := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'preferred_language'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'preferredLanguage'), ''),
    'en'
  );
  v_mobile := coalesce(
    nullif(trim(new.phone), ''),
    nullif(trim(new.raw_user_meta_data ->> 'mobile'), '')
  );

  if v_mobile is not null and exists (
    select 1 from public.profiles p where p.mobile = v_mobile and p.id <> new.id
  ) then
    v_mobile := null;
  end if;

  begin
    insert into public.profiles (
      id, email, mobile, full_name, preferred_language, platform_role, status
    )
    values (
      new.id,
      case
        when lower(coalesce(new.email, '')) like '%@digimala.local' then null
        else lower(nullif(trim(new.email), ''))
      end,
      v_mobile,
      v_full_name,
      v_lang,
      case
        when lower(coalesce(new.email, '')) = 'mr.yakshu.official@gmail.com'
          then 'SUPER_ADMIN'::public.platform_role
        else 'USER'::public.platform_role
      end,
      'ACTIVE'::public.user_status
    )
    on conflict (id) do update set
      email = coalesce(excluded.email, public.profiles.email),
      mobile = coalesce(excluded.mobile, public.profiles.mobile),
      full_name = case
        when public.profiles.full_name = 'DigiMala User' then excluded.full_name
        else public.profiles.full_name
      end,
      updated_at = now();
  exception when unique_violation then
    insert into public.profiles (
      id, email, mobile, full_name, preferred_language, platform_role, status
    )
    values (
      new.id, null, null, v_full_name, v_lang,
      'USER'::public.platform_role, 'ACTIVE'::public.user_status
    )
    on conflict (id) do nothing;
  end;

  return new;
end;
$$;

create or replace function public.auth_email_for_mobile(p_mobile text)
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_clean text := regexp_replace(coalesce(p_mobile, ''), '[^0-9+]', '', 'g');
  v_digits text := regexp_replace(coalesce(p_mobile, ''), '[^0-9]', '', 'g');
  v_email text;
  v_found_mobile text;
begin
  if length(v_digits) < 8 then
    return null;
  end if;

  select p.email, p.mobile into v_email, v_found_mobile
  from public.profiles p
  where p.status = 'ACTIVE'
    and (
      p.mobile = v_clean
      or regexp_replace(coalesce(p.mobile, ''), '[^0-9]', '', 'g') = v_digits
    )
  limit 1;

  if not found then
    return 'm' || v_digits || '@digimala.local';
  end if;

  if v_email is not null and length(trim(v_email)) > 0 then
    return v_email;
  end if;

  return 'm' || regexp_replace(coalesce(v_found_mobile, v_digits), '[^0-9]', '', 'g') || '@digimala.local';
end;
$$;

drop trigger if exists on_auth_user_created_digimala on auth.users;
create trigger on_auth_user_created_digimala
  after insert on auth.users
  for each row execute procedure public.handle_new_auth_user();

-- 3. Fix / complete RLS policies for all tables
drop policy if exists "profiles_select_own_or_super" on public.profiles;
drop policy if exists "profiles_select_own_comember_or_super" on public.profiles;
create policy "profiles_select_own_comember_or_super" on public.profiles
  for select using (
    id = auth.uid()
    or public.shares_workspace_with(id)
    or public.is_super_admin()
  );

drop policy if exists "profiles_insert_own_basic" on public.profiles;
create policy "profiles_insert_own_basic" on public.profiles
  for insert with check (
    id = auth.uid() and platform_role = 'USER'::public.platform_role
  );

drop policy if exists "profiles_update_own_basic" on public.profiles;
create policy "profiles_update_own_basic" on public.profiles
  for update using (id = auth.uid())
  with check (
    id = auth.uid()
    and platform_role = (select p.platform_role from public.profiles p where p.id = auth.uid())
  );

drop policy if exists "workspaces_insert_owner" on public.workspaces;
create policy "workspaces_insert_owner" on public.workspaces
  for insert with check (owner_id = auth.uid());

drop policy if exists "workspace_members_member_read" on public.workspace_members;
create policy "workspace_members_member_read" on public.workspace_members
  for select using (
    user_id = auth.uid()
    or public.is_active_workspace_member(workspace_id)
    or public.can_admin_workspace(workspace_id)
    or public.is_super_admin()
  );

drop policy if exists "workspace_invitations_admin_or_invitee" on public.workspace_invitations;
create policy "workspace_invitations_admin_or_invitee" on public.workspace_invitations
  for select using (
    public.can_admin_workspace(workspace_id)
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and (
          (p.email is not null and lower(p.email) = lower(identifier))
          or (p.mobile is not null and p.mobile = identifier)
        )
    )
  );

drop policy if exists "jap_sessions_update_own" on public.jap_sessions;
create policy "jap_sessions_update_own" on public.jap_sessions
  for update using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "campaign_contributions_insert_own" on public.campaign_contributions;
create policy "campaign_contributions_insert_own" on public.campaign_contributions
  for insert with check (
    user_id = auth.uid()
    and (workspace_id is null or public.is_active_workspace_member(workspace_id))
  );

drop policy if exists "community_posts_author_or_admin_update" on public.community_posts;
drop policy if exists "community_posts_author_or_mod_update" on public.community_posts;
create policy "community_posts_author_or_mod_update" on public.community_posts
  for update using (
    author_id = auth.uid() or public.can_moderate_workspace(workspace_id)
  )
  with check (
    author_id = auth.uid() or public.can_moderate_workspace(workspace_id)
  );

drop policy if exists "community_comments_update_author_or_mod" on public.community_comments;
create policy "community_comments_update_author_or_mod" on public.community_comments
  for update using (
    author_id = auth.uid() or exists (
      select 1 from public.community_posts p
      where p.id = post_id and public.can_moderate_workspace(p.workspace_id)
    )
  );

drop policy if exists "community_reactions_member" on public.community_reactions;
drop policy if exists "community_reactions_member_read" on public.community_reactions;
create policy "community_reactions_member_read" on public.community_reactions
  for select using (
    exists (
      select 1 from public.community_posts p
      where p.id = post_id
        and (public.is_active_workspace_member(p.workspace_id) or public.is_super_admin())
    )
  );
drop policy if exists "community_reactions_own_write" on public.community_reactions;
create policy "community_reactions_own_write" on public.community_reactions
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "community_reports_own_or_admin" on public.community_reports;
drop policy if exists "community_reports_own_or_mod" on public.community_reports;
create policy "community_reports_own_or_mod" on public.community_reports
  for select using (
    reporter_id = auth.uid()
    or public.is_super_admin()
    or exists (
      select 1 from public.community_posts p
      where p.id = post_id and public.can_moderate_workspace(p.workspace_id)
    )
    or exists (
      select 1 from public.community_comments c
      join public.community_posts p on p.id = c.post_id
      where c.id = comment_id and public.can_moderate_workspace(p.workspace_id)
    )
  );

drop policy if exists "community_reports_mod_update" on public.community_reports;
create policy "community_reports_mod_update" on public.community_reports
  for update using (
    public.is_super_admin()
    or exists (
      select 1 from public.community_posts p
      where p.id = post_id and public.can_moderate_workspace(p.workspace_id)
    )
    or exists (
      select 1 from public.community_comments c
      join public.community_posts p on p.id = c.post_id
      where c.id = comment_id and public.can_moderate_workspace(p.workspace_id)
    )
  );

drop policy if exists "event_registrations_own_or_admin_update" on public.event_registrations;
create policy "event_registrations_own_or_admin_update" on public.event_registrations
  for update using (
    user_id = auth.uid() or exists (
      select 1 from public.workspace_events e
      where e.id = event_id and public.can_admin_workspace(e.workspace_id)
    )
  );

drop policy if exists "audit_logs_admin_insert" on public.audit_logs;
create policy "audit_logs_admin_insert" on public.audit_logs
  for insert with check (
    actor_id = auth.uid()
    and (
      public.is_super_admin()
      or (workspace_id is not null and public.can_admin_workspace(workspace_id))
    )
  );

-- 4. Workspace atomic RPCs (solve RLS chicken-and-egg & 16-digit join code lookup)
create or replace function public.create_workspace_with_owner(
  p_id uuid default null,
  p_code text default null,
  p_name text default '',
  p_short_name text default null,
  p_type text default 'MANDIR',
  p_settings_json jsonb default '{}'::jsonb
)
returns public.workspaces
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid := coalesce(p_id, gen_random_uuid());
  v_code text;
  v_attempts integer := 0;
  v_workspace public.workspaces;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;
  if length(trim(coalesce(p_name, ''))) = 0 then
    raise exception 'workspace_name_required';
  end if;

  if p_code is not null and p_code ~ '^[0-9]{16}$' then
    v_code := p_code;
  else
    loop
      v_attempts := v_attempts + 1;
      v_code := lpad((floor(random() * 100000000)::bigint)::text, 8, '0') ||
                lpad((floor(random() * 100000000)::bigint)::text, 8, '0');
      exit when not exists (select 1 from public.workspaces where code = v_code) or v_attempts >= 12;
    end loop;
  end if;

  insert into public.workspaces (
    id, code, name, short_name, type, status, owner_id, settings_json
  )
  values (
    v_id,
    v_code,
    trim(p_name),
    nullif(trim(coalesce(p_short_name, '')), ''),
    coalesce(nullif(trim(p_type), ''), 'MANDIR'),
    'ACTIVE'::public.workspace_status,
    v_uid,
    coalesce(p_settings_json, '{}'::jsonb)
  )
  on conflict (id) do update set
    name = excluded.name,
    short_name = excluded.short_name,
    type = excluded.type,
    settings_json = excluded.settings_json,
    updated_at = now()
  where public.workspaces.owner_id = v_uid
  returning * into v_workspace;

  insert into public.workspace_members (workspace_id, user_id, role, status)
  values (v_workspace.id, v_uid, 'OWNER'::public.workspace_role, 'ACTIVE'::public.membership_status)
  on conflict (workspace_id, user_id) do update set
    role = 'OWNER'::public.workspace_role,
    status = 'ACTIVE'::public.membership_status;

  return v_workspace;
end;
$$;

create or replace function public.lookup_workspace_by_code(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean text := regexp_replace(coalesce(p_code, ''), '[^0-9]', '', 'g');
  v_ws public.workspaces;
  v_member public.workspace_members;
  v_request public.workspace_join_requests;
  v_count integer := 0;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;
  if length(v_clean) <> 16 then
    return jsonb_build_object('found', false);
  end if;

  select * into v_ws from public.workspaces
  where code = v_clean and status = 'ACTIVE'
  limit 1;

  if not found then
    return jsonb_build_object('found', false);
  end if;

  select count(*) into v_count from public.workspace_members
  where workspace_id = v_ws.id and status = 'ACTIVE';

  select * into v_member from public.workspace_members
  where workspace_id = v_ws.id and user_id = v_uid
  limit 1;

  select * into v_request from public.workspace_join_requests
  where workspace_id = v_ws.id and user_id = v_uid and status = 'PENDING'
  order by created_at desc
  limit 1;

  return jsonb_build_object(
    'found', true,
    'workspace', jsonb_build_object(
      'id', v_ws.id,
      'code', v_ws.code,
      'name', v_ws.name,
      'short_name', v_ws.short_name,
      'type', v_ws.type,
      'status', v_ws.status,
      'owner_id', v_ws.owner_id,
      'settings_json', v_ws.settings_json,
      'created_at', v_ws.created_at,
      'updated_at', v_ws.updated_at
    ),
    'member_count', v_count,
    'existing_member_status', v_member.status,
    'pending_request', (v_request.id is not null)
  );
end;
$$;

create or replace function public.join_workspace_by_code(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean text := regexp_replace(coalesce(p_code, ''), '[^0-9]', '', 'g');
  v_ws public.workspaces;
  v_existing public.workspace_members;
  v_mode text;
  v_allow_code boolean;
  v_profile public.profiles;
  v_invite public.workspace_invitations;
  v_role public.workspace_role := 'MEMBER';
  v_member public.workspace_members;
  v_req public.workspace_join_requests;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;
  select * into v_ws from public.workspaces
  where code = v_clean and status = 'ACTIVE'
  limit 1;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  select * into v_existing from public.workspace_members
  where workspace_id = v_ws.id and user_id = v_uid
  limit 1;
  if found and v_existing.status = 'ACTIVE' then
    return jsonb_build_object('outcome', 'already_member', 'workspace_id', v_ws.id);
  end if;
  if found and v_existing.status = 'SUSPENDED' then
    return jsonb_build_object('outcome', 'blocked');
  end if;

  v_mode := coalesce(v_ws.settings_json ->> 'joiningMode', 'open');
  v_allow_code := coalesce((v_ws.settings_json ->> 'allowCodeJoin')::boolean, true);
  if not v_allow_code then
    return jsonb_build_object('outcome', 'joining_disabled');
  end if;

  select * into v_profile from public.profiles where id = v_uid;
  select * into v_invite from public.workspace_invitations
  where workspace_id = v_ws.id
    and status = 'PENDING'
    and (
      (v_profile.email is not null and lower(identifier) = lower(v_profile.email))
      or (v_profile.mobile is not null and identifier = v_profile.mobile)
    )
  order by created_at desc
  limit 1;

  if v_invite.id is not null then
    v_role := v_invite.role;
    update public.workspace_invitations set status = 'ACCEPTED' where id = v_invite.id;
  elsif v_mode = 'inviteOnly' then
    return jsonb_build_object('outcome', 'invite_required');
  elsif v_mode = 'approvalRequired' or v_mode = 'request' then
    if exists (
      select 1 from public.workspace_join_requests
      where workspace_id = v_ws.id and user_id = v_uid and status = 'PENDING'
    ) then
      return jsonb_build_object('outcome', 'request_pending', 'workspace_id', v_ws.id);
    end if;
    insert into public.workspace_join_requests (workspace_id, user_id, status)
    values (v_ws.id, v_uid, 'PENDING')
    returning * into v_req;
    return jsonb_build_object('outcome', 'requested', 'workspace_id', v_ws.id, 'request_id', v_req.id);
  end if;

  insert into public.workspace_members (workspace_id, user_id, role, status)
  values (v_ws.id, v_uid, v_role, 'ACTIVE'::public.membership_status)
  on conflict (workspace_id, user_id) do update set
    role = excluded.role,
    status = 'ACTIVE'::public.membership_status
  returning * into v_member;

  return jsonb_build_object(
    'outcome', 'joined',
    'workspace_id', v_ws.id,
    'role', v_member.role
  );
end;
$$;

create or replace function public.decide_join_request(
  p_request_id uuid,
  p_approve boolean,
  p_reason text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.workspace_join_requests;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;
  select * into v_req from public.workspace_join_requests where id = p_request_id;
  if not found then
    raise exception 'request_not_found';
  end if;
  if not public.can_admin_workspace(v_req.workspace_id) then
    raise exception 'forbidden';
  end if;

  update public.workspace_join_requests
  set status = case when p_approve then 'APPROVED'::public.join_request_status else 'REJECTED'::public.join_request_status end,
      reason = coalesce(p_reason, reason),
      decided_at = now(),
      decided_by_id = v_uid
  where id = p_request_id;

  if p_approve then
    insert into public.workspace_members (workspace_id, user_id, role, status)
    values (v_req.workspace_id, v_req.user_id, 'MEMBER'::public.workspace_role, 'ACTIVE'::public.membership_status)
    on conflict (workspace_id, user_id) do update set status = 'ACTIVE'::public.membership_status;
  end if;

  return jsonb_build_object('ok', true, 'approved', p_approve);
end;
$$;

-- 5. World Dashboard aggregated stats RPC (no private rows exposed)
create or replace function public.get_world_dashboard_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total_jap bigint := 0;
  v_today_jap bigint := 0;
  v_active_users bigint := 0;
  v_mantras jsonb := '[]'::jsonb;
  v_campaigns jsonb := '[]'::jsonb;
begin
  select coalesce(sum(total_jap), 0) into v_total_jap from public.jap_sessions;
  select coalesce(sum(total_jap), 0) into v_today_jap
  from public.jap_sessions
  where started_at >= date_trunc('day', now());
  select count(distinct user_id) into v_active_users from public.jap_sessions;

  select coalesce(jsonb_agg(row_to_json(t)), '[]'::jsonb) into v_mantras
  from (
    select
      coalesce(nullif(metadata ->> 'japName', ''), 'Ram Naam') as name,
      sum(total_jap)::bigint as jap_count
    from public.jap_sessions
    group by 1
    order by 2 desc
    limit 6
  ) t;

  select coalesce(jsonb_agg(row_to_json(c)), '[]'::jsonb) into v_campaigns
  from (
    select
      jc.id,
      jc.name,
      jc.target_jap,
      coalesce((select sum(cc.total_jap) from public.campaign_contributions cc where cc.campaign_id = jc.id and cc.approved_at is not null), 0)::bigint as total_jap,
      coalesce((select count(distinct cc.user_id) from public.campaign_contributions cc where cc.campaign_id = jc.id), 0)::bigint as contributors
    from public.jap_campaigns jc
    where jc.status = 'ACTIVE'
    order by jc.created_at desc
    limit 6
  ) c;

  return jsonb_build_object(
    'total_jap', v_total_jap,
    'today_jap', v_today_jap,
    'active_users', v_active_users,
    'popular_mantras', v_mantras,
    'global_campaigns', v_campaigns
  );
end;
$$;

-- 6. Super Admin server-verified RPCs (never grantable from client)
create or replace function public.admin_platform_overview()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_users bigint;
  v_active_users bigint;
  v_workspaces bigint;
  v_suspended_workspaces bigint;
  v_open_reports bigint;
  v_global_campaigns bigint;
  v_total_jap bigint;
begin
  if not public.is_super_admin() then
    raise exception 'platform_admin_only';
  end if;

  select count(*) into v_users from public.profiles;
  select count(*) into v_active_users from public.profiles where status = 'ACTIVE';
  select count(*) into v_workspaces from public.workspaces;
  select count(*) into v_suspended_workspaces from public.workspaces where status = 'SUSPENDED';
  select count(*) into v_open_reports from public.community_reports where status = 'OPEN';
  select count(*) into v_global_campaigns from public.jap_campaigns where status = 'ACTIVE';
  select coalesce(sum(total_jap), 0) into v_total_jap from public.jap_sessions;

  return jsonb_build_object(
    'users', v_users,
    'active_users', v_active_users,
    'workspaces', v_workspaces,
    'suspended_workspaces', v_suspended_workspaces,
    'open_reports', v_open_reports,
    'global_campaigns', v_global_campaigns,
    'total_jap', v_total_jap
  );
end;
$$;

create or replace function public.admin_set_user_status(
  p_target_user_id uuid,
  p_status public.user_status
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_super_admin() then
    raise exception 'platform_admin_only';
  end if;
  if p_target_user_id = auth.uid() then
    raise exception 'cannot_modify_self';
  end if;
  update public.profiles set status = p_status, updated_at = now() where id = p_target_user_id;
  insert into public.audit_logs (actor_id, action, target_type, target_id, metadata)
  values (auth.uid(), 'SUPER_ADMIN_ACTION', 'user', p_target_user_id::text, jsonb_build_object('status', p_status));
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.admin_set_workspace_status(
  p_workspace_id uuid,
  p_status public.workspace_status
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_super_admin() then
    raise exception 'platform_admin_only';
  end if;
  update public.workspaces set status = p_status, updated_at = now() where id = p_workspace_id;
  insert into public.audit_logs (actor_id, workspace_id, action, target_type, target_id, metadata)
  values (auth.uid(), p_workspace_id, 'SUPER_ADMIN_ACTION', 'workspace', p_workspace_id::text, jsonb_build_object('status', p_status));
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.admin_resolve_report(
  p_report_id uuid,
  p_status public.report_status,
  p_hide_target boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rep public.community_reports;
begin
  if not public.is_super_admin() then
    raise exception 'platform_admin_only';
  end if;
  select * into v_rep from public.community_reports where id = p_report_id;
  if not found then
    raise exception 'report_not_found';
  end if;

  update public.community_reports
  set status = p_status, reviewed_at = now()
  where id = p_report_id;

  if p_hide_target and v_rep.post_id is not null then
    update public.community_posts set status = 'HIDDEN', updated_at = now() where id = v_rep.post_id;
  end if;
  if p_hide_target and v_rep.comment_id is not null then
    update public.community_comments set status = 'HIDDEN' where id = v_rep.comment_id;
  end if;

  insert into public.audit_logs (actor_id, action, target_type, target_id, metadata)
  values (auth.uid(), 'CONTENT_MODERATION', 'report', p_report_id::text, jsonb_build_object('status', p_status, 'hidden', p_hide_target));
  return jsonb_build_object('ok', true);
end;
$$;

-- 7. Essential PostgreSQL schema/table/function GRANTs for Supabase PostgREST
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on all functions in schema public to authenticated;
grant execute on function public.auth_email_for_mobile(text) to anon, authenticated;
grant execute on function public.get_world_dashboard_stats() to anon, authenticated;

-- 8. Backfill profiles for any already-registered Auth users + set Super Admin
do $$
declare
  u record;
  v_email text;
  v_mobile text;
  v_name text;
  v_lang text;
  v_role public.platform_role;
begin
  for u in select * from auth.users loop
    v_email := case
      when lower(coalesce(u.email, '')) like '%@digimala.local' then null
      else lower(nullif(trim(u.email), ''))
    end;
    v_mobile := coalesce(
      nullif(trim(u.phone), ''),
      nullif(trim(u.raw_user_meta_data ->> 'mobile'), '')
    );
    v_name := coalesce(
      nullif(trim(u.raw_user_meta_data ->> 'full_name'), ''),
      'DigiMala User'
    );
    v_lang := coalesce(
      nullif(trim(u.raw_user_meta_data ->> 'preferred_language'), ''),
      'gu'
    );
    v_role := case
      when lower(coalesce(u.email, '')) = 'mr.yakshu.official@gmail.com'
        then 'SUPER_ADMIN'::public.platform_role
      else 'USER'::public.platform_role
    end;

    if v_mobile is not null and exists (
      select 1 from public.profiles p where p.mobile = v_mobile and p.id <> u.id
    ) then
      v_mobile := null;
    end if;

    begin
      insert into public.profiles (
        id, email, mobile, full_name, preferred_language, platform_role, status
      )
      values (u.id, v_email, v_mobile, v_name, v_lang, v_role, 'ACTIVE'::public.user_status)
      on conflict (id) do update set
        email = coalesce(excluded.email, public.profiles.email),
        platform_role = case
          when lower(coalesce(excluded.email, public.profiles.email, '')) = 'mr.yakshu.official@gmail.com'
            then 'SUPER_ADMIN'::public.platform_role
          else public.profiles.platform_role
        end,
        status = 'ACTIVE'::public.user_status,
        updated_at = now();
    exception when unique_violation then
      insert into public.profiles (
        id, email, mobile, full_name, preferred_language, platform_role, status
      )
      values (u.id, v_email, null, v_name, v_lang, v_role, 'ACTIVE'::public.user_status)
      on conflict (id) do update set
        platform_role = case
          when v_role = 'SUPER_ADMIN'::public.platform_role then 'SUPER_ADMIN'::public.platform_role
          else public.profiles.platform_role
        end,
        status = 'ACTIVE'::public.user_status,
        updated_at = now();
    end;
  end loop;
end
$$;

