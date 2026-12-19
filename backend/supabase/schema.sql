-- DigiMala Supabase/PostgreSQL starter schema.
-- Apply only to a new Supabase project or after reviewing table conflicts.
-- This file intentionally contains no real secrets and no seed production users.

create extension if not exists pgcrypto;

create type public.user_status as enum ('ACTIVE', 'SUSPENDED', 'DELETED');
create type public.workspace_status as enum ('ACTIVE', 'SUSPENDED', 'ARCHIVED', 'DELETED');
create type public.workspace_role as enum ('OWNER', 'ADMIN', 'MODERATOR', 'MEMBER');
create type public.membership_status as enum ('ACTIVE', 'PENDING', 'SUSPENDED', 'REMOVED');
create type public.join_request_status as enum ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED');
create type public.invitation_status as enum ('PENDING', 'ACCEPTED', 'CANCELLED', 'EXPIRED');
create type public.campaign_status as enum ('DRAFT', 'ACTIVE', 'PAUSED', 'COMPLETED', 'CANCELLED');
create type public.post_status as enum ('PUBLISHED', 'PENDING', 'HIDDEN', 'DELETED');
create type public.reaction_type as enum ('LIKE', 'PRAY', 'RESPECT');
create type public.report_status as enum ('OPEN', 'REVIEWED', 'DISMISSED', 'ACTIONED');
create type public.event_registration_status as enum ('REGISTERED', 'WAITLIST', 'CANCELLED', 'ATTENDED', 'NO_SHOW');
create type public.notification_category as enum (
  'DAILY_JAP',
  'DAILY_GOAL',
  'STREAK',
  'EVENT',
  'WORKSPACE_UPDATES',
  'JOIN_APPROVAL',
  'CAMPAIGN_UPDATES',
  'ANNOUNCEMENTS'
);
create type public.sync_operation_status as enum ('PENDING', 'PROCESSING', 'COMPLETED', 'FAILED', 'DEAD_LETTER');
create type public.audit_action as enum (
  'ROLE_CHANGE',
  'MEMBER_SUSPEND',
  'MEMBER_RESTORE',
  'MEMBER_REMOVE',
  'WORKSPACE_DELETE',
  'JOIN_CODE_REGENERATE',
  'CONTENT_MODERATION',
  'CAMPAIGN_CANCEL',
  'SUPER_ADMIN_ACTION'
);
create type public.platform_role as enum ('USER', 'SUPER_ADMIN');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique,
  mobile text unique,
  full_name text not null,
  preferred_language text not null default 'en',
  platform_role public.platform_role not null default 'USER',
  status public.user_status not null default 'ACTIVE',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_settings (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  language text not null default 'en',
  appearance_json jsonb not null default '{}'::jsonb,
  notification_prefs_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.workspaces (
  id uuid primary key default gen_random_uuid(),
  code varchar(16) not null unique check (code ~ '^[0-9]{16}$'),
  name text not null,
  short_name text,
  type text not null,
  status public.workspace_status not null default 'ACTIVE',
  owner_id uuid not null references public.profiles(id),
  settings_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index workspaces_owner_idx on public.workspaces(owner_id);
create index workspaces_status_idx on public.workspaces(status);

create table public.workspace_members (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.workspace_role not null,
  status public.membership_status not null default 'ACTIVE',
  joined_at timestamptz not null default now(),
  suspended_at timestamptz,
  unique (workspace_id, user_id)
);
create index workspace_members_workspace_status_idx on public.workspace_members(workspace_id, status);
create index workspace_members_user_idx on public.workspace_members(user_id);

create table public.workspace_join_requests (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status public.join_request_status not null default 'PENDING',
  reason text,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by_id uuid references public.profiles(id)
);
create index workspace_join_requests_workspace_status_idx on public.workspace_join_requests(workspace_id, status);

create table public.workspace_invitations (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  identifier text not null,
  identifier_type text not null,
  role public.workspace_role not null default 'MEMBER',
  status public.invitation_status not null default 'PENDING',
  invited_by_id uuid not null references public.profiles(id),
  expires_at timestamptz,
  created_at timestamptz not null default now()
);
create index workspace_invitations_workspace_status_idx on public.workspace_invitations(workspace_id, status);
create index workspace_invitations_identifier_idx on public.workspace_invitations(identifier);

create table public.jap_definitions (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid references public.profiles(id) on delete set null,
  workspace_id uuid references public.workspaces(id) on delete cascade,
  name text not null,
  mantra_text text,
  bead_target integer not null default 108 check (bead_target > 0),
  language text not null default 'sa',
  is_official boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index jap_definitions_owner_idx on public.jap_definitions(owner_user_id);
create index jap_definitions_workspace_idx on public.jap_definitions(workspace_id);

create table public.jap_sessions (
  id uuid primary key default gen_random_uuid(),
  client_id text not null unique,
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid references public.workspaces(id) on delete set null,
  jap_definition_id uuid references public.jap_definitions(id) on delete set null,
  started_at timestamptz not null,
  ended_at timestamptz,
  total_jap integer not null default 0 check (total_jap >= 0),
  completed_malas integer not null default 0 check (completed_malas >= 0),
  duration_ms integer not null default 0 check (duration_ms >= 0),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index jap_sessions_user_started_idx on public.jap_sessions(user_id, started_at desc);
create index jap_sessions_workspace_started_idx on public.jap_sessions(workspace_id, started_at desc);

create table public.jap_campaigns (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null,
  status public.campaign_status not null default 'DRAFT',
  target_jap integer not null check (target_jap > 0),
  start_at timestamptz not null,
  end_at timestamptz not null,
  created_by_id uuid not null references public.profiles(id),
  settings_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index jap_campaigns_workspace_status_idx on public.jap_campaigns(workspace_id, status);

create table public.campaign_contributions (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid references public.jap_campaigns(id) on delete set null,
  workspace_id uuid references public.workspaces(id) on delete set null,
  user_id uuid not null references public.profiles(id) on delete cascade,
  jap_session_id uuid references public.jap_sessions(id) on delete set null,
  total_jap integer not null check (total_jap >= 0),
  approved_at timestamptz,
  created_at timestamptz not null default now()
);
create index campaign_contributions_campaign_idx on public.campaign_contributions(campaign_id);
create index campaign_contributions_workspace_user_idx on public.campaign_contributions(workspace_id, user_id);

create table public.community_posts (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  status public.post_status not null default 'PUBLISHED',
  type text not null,
  title text,
  body text not null,
  media_json jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index community_posts_workspace_status_created_idx on public.community_posts(workspace_id, status, created_at desc);

create table public.community_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  status public.post_status not null default 'PUBLISHED',
  created_at timestamptz not null default now()
);
create index community_comments_post_status_idx on public.community_comments(post_id, status);

create table public.community_reactions (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  type public.reaction_type not null,
  created_at timestamptz not null default now(),
  unique (post_id, user_id, type)
);

create table public.community_reports (
  id uuid primary key default gen_random_uuid(),
  post_id uuid references public.community_posts(id) on delete cascade,
  comment_id uuid references public.community_comments(id) on delete cascade,
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  reason text not null,
  status public.report_status not null default 'OPEN',
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create index community_reports_status_created_idx on public.community_reports(status, created_at desc);

create table public.workspace_events (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz,
  capacity integer,
  venue text,
  online_url text,
  created_by_id uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index workspace_events_workspace_starts_idx on public.workspace_events(workspace_id, starts_at);

create table public.event_registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.workspace_events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status public.event_registration_status not null default 'REGISTERED',
  created_at timestamptz not null default now(),
  unique (event_id, user_id)
);

create table public.spiritual_contents (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid references public.workspaces(id) on delete set null,
  title text not null,
  category text not null,
  language text not null,
  text_content text,
  video_url text,
  is_official boolean not null default false,
  media_json jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index spiritual_contents_workspace_category_idx on public.spiritual_contents(workspace_id, category);

create table public.saved_contents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  content_id uuid not null references public.spiritual_contents(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, content_id)
);

create table public.media_assets (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid references public.profiles(id) on delete set null,
  workspace_id uuid references public.workspaces(id) on delete set null,
  storage_key text not null unique,
  url text,
  mime_type text not null,
  size_bytes bigint not null,
  duration_ms integer,
  created_at timestamptz not null default now()
);
create index media_assets_workspace_idx on public.media_assets(workspace_id);
create index media_assets_owner_idx on public.media_assets(owner_user_id);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category public.notification_category not null,
  title text not null,
  body text not null,
  route text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user_read_created_idx on public.notifications(user_id, read_at, created_at desc);

create table public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  preferences jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table public.sync_operations (
  id uuid primary key default gen_random_uuid(),
  client_op_id text not null unique,
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid references public.workspaces(id) on delete set null,
  operation_type text not null,
  payload jsonb not null,
  status public.sync_operation_status not null default 'PENDING',
  attempt_count integer not null default 0,
  last_error_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index sync_operations_user_status_created_idx on public.sync_operations(user_id, status, created_at);
create index sync_operations_workspace_status_idx on public.sync_operations(workspace_id, status);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action public.audit_action not null,
  target_type text not null,
  target_id text not null,
  workspace_id uuid references public.workspaces(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index audit_logs_workspace_created_idx on public.audit_logs(workspace_id, created_at desc);
create index audit_logs_actor_created_idx on public.audit_logs(actor_id, created_at desc);
create index audit_logs_action_created_idx on public.audit_logs(action, created_at desc);

create or replace function public.is_super_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and platform_role = 'SUPER_ADMIN'
      and status = 'ACTIVE'
  );
$$;

create or replace function public.is_active_workspace_member(target_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.workspace_members
    where workspace_id = target_workspace_id
      and user_id = auth.uid()
      and status = 'ACTIVE'
  );
$$;

create or replace function public.can_admin_workspace(target_workspace_id uuid)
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
      and role in ('OWNER', 'ADMIN')
  );
$$;

alter table public.profiles enable row level security;
alter table public.user_settings enable row level security;
alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.workspace_join_requests enable row level security;
alter table public.workspace_invitations enable row level security;
alter table public.jap_definitions enable row level security;
alter table public.jap_sessions enable row level security;
alter table public.jap_campaigns enable row level security;
alter table public.campaign_contributions enable row level security;
alter table public.community_posts enable row level security;
alter table public.community_comments enable row level security;
alter table public.community_reactions enable row level security;
alter table public.community_reports enable row level security;
alter table public.workspace_events enable row level security;
alter table public.event_registrations enable row level security;
alter table public.spiritual_contents enable row level security;
alter table public.saved_contents enable row level security;
alter table public.media_assets enable row level security;
alter table public.notifications enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.sync_operations enable row level security;
alter table public.audit_logs enable row level security;

create policy "profiles_select_own_or_super" on public.profiles
  for select using (id = auth.uid() or public.is_super_admin());
create policy "profiles_update_own_basic" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid() and platform_role = 'USER');

create policy "user_settings_own" on public.user_settings
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "workspaces_member_read" on public.workspaces
  for select using (public.is_active_workspace_member(id) or public.is_super_admin());
create policy "workspaces_owner_admin_update" on public.workspaces
  for update using (public.can_admin_workspace(id)) with check (public.can_admin_workspace(id));

create policy "workspace_members_member_read" on public.workspace_members
  for select using (public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "workspace_members_admin_write" on public.workspace_members
  for all using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "workspace_join_requests_own_or_admin" on public.workspace_join_requests
  for select using (user_id = auth.uid() or public.can_admin_workspace(workspace_id));
create policy "workspace_join_requests_create_own" on public.workspace_join_requests
  for insert with check (user_id = auth.uid());
create policy "workspace_join_requests_admin_update" on public.workspace_join_requests
  for update using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "workspace_invitations_admin_only" on public.workspace_invitations
  for all using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "jap_definitions_visible" on public.jap_definitions
  for select using (owner_user_id = auth.uid() or workspace_id is null or public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "jap_definitions_owner_or_admin_write" on public.jap_definitions
  for all using (owner_user_id = auth.uid() or public.can_admin_workspace(workspace_id)) with check (owner_user_id = auth.uid() or public.can_admin_workspace(workspace_id));

create policy "jap_sessions_own_or_workspace_admin" on public.jap_sessions
  for select using (user_id = auth.uid() or public.can_admin_workspace(workspace_id));
create policy "jap_sessions_insert_own" on public.jap_sessions
  for insert with check (user_id = auth.uid());

create policy "workspace_scoped_read_campaigns" on public.jap_campaigns
  for select using (public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "workspace_admin_write_campaigns" on public.jap_campaigns
  for all using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "campaign_contributions_member_read" on public.campaign_contributions
  for select using (user_id = auth.uid() or public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "campaign_contributions_insert_own" on public.campaign_contributions
  for insert with check (user_id = auth.uid());
create policy "campaign_contributions_admin_update" on public.campaign_contributions
  for update using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "workspace_scoped_read_posts" on public.community_posts
  for select using (public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "community_posts_insert_member" on public.community_posts
  for insert with check (author_id = auth.uid() and public.is_active_workspace_member(workspace_id));
create policy "community_posts_author_or_admin_update" on public.community_posts
  for update using (author_id = auth.uid() or public.can_admin_workspace(workspace_id)) with check (author_id = auth.uid() or public.can_admin_workspace(workspace_id));

create policy "community_comments_member_read" on public.community_comments
  for select using (
    exists (
      select 1 from public.community_posts p
      where p.id = post_id
        and (public.is_active_workspace_member(p.workspace_id) or public.is_super_admin())
    )
  );
create policy "community_comments_insert_member" on public.community_comments
  for insert with check (author_id = auth.uid());

create policy "community_reactions_member" on public.community_reactions
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "community_reports_own_or_admin" on public.community_reports
  for select using (reporter_id = auth.uid() or public.is_super_admin());
create policy "community_reports_insert_own" on public.community_reports
  for insert with check (reporter_id = auth.uid());

create policy "workspace_events_member_read" on public.workspace_events
  for select using (public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "workspace_events_admin_write" on public.workspace_events
  for all using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "event_registrations_own_or_event_admin" on public.event_registrations
  for select using (
    user_id = auth.uid() or exists (
      select 1 from public.workspace_events e
      where e.id = event_id and public.can_admin_workspace(e.workspace_id)
    )
  );
create policy "event_registrations_insert_own" on public.event_registrations
  for insert with check (user_id = auth.uid());

create policy "spiritual_contents_visible" on public.spiritual_contents
  for select using (workspace_id is null or public.is_active_workspace_member(workspace_id) or public.is_super_admin());
create policy "spiritual_contents_admin_write" on public.spiritual_contents
  for all using (public.can_admin_workspace(workspace_id)) with check (public.can_admin_workspace(workspace_id));

create policy "saved_contents_own" on public.saved_contents
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "media_assets_owner_or_workspace" on public.media_assets
  for select using (owner_user_id = auth.uid() or public.is_active_workspace_member(workspace_id) or public.is_super_admin());

create policy "notifications_own" on public.notifications
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "notification_preferences_own" on public.notification_preferences
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "sync_operations_own" on public.sync_operations
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "audit_logs_admin_read" on public.audit_logs
  for select using (public.is_super_admin() or public.can_admin_workspace(workspace_id));
