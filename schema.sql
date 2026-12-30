-- =====================================================================
-- Babynou — Supabase schema
-- Run this once in your Supabase project: SQL Editor → New query → paste → Run.
-- It is safe to run again; it only creates what's missing and replaces
-- the functions and access rules.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- tables ----------
create table if not exists public.babies (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  birth       date not null,
  sex         text not null default 'u' check (sex in ('f','m','u')),
  units       text not null default 'imperial' check (units in ('imperial','metric')),
  teeth       jsonb not null default '{}'::jsonb,
  created_by  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.baby_members (
  baby_id      uuid not null references public.babies(id) on delete cascade,
  user_id      uuid not null references auth.users(id) on delete cascade,
  role         text not null default 'parent' check (role in ('owner','parent','viewer')),
  display_name text not null default '',
  joined_at    timestamptz not null default now(),
  primary key (baby_id, user_id)
);

create table if not exists public.invites (
  code        text primary key,
  baby_id     uuid not null references public.babies(id) on delete cascade,
  role        text not null default 'parent' check (role in ('parent','viewer')),
  created_by  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now(),
  expires_at  timestamptz not null default now() + interval '7 days',
  used_by     uuid references auth.users(id) on delete set null,
  used_at     timestamptz
);

create table if not exists public.entries (
  baby_id     uuid not null references public.babies(id) on delete cascade,
  id          text not null,
  type        text not null,
  start_ms    bigint not null,
  end_ms      bigint,
  data        jsonb not null default '{}'::jsonb,
  created_by  uuid default auth.uid() references auth.users(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  primary key (baby_id, id)
);
create index if not exists entries_baby_start on public.entries (baby_id, start_ms desc);
create index if not exists baby_members_user on public.baby_members (user_id);

-- ---------- helpers ----------
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;

drop trigger if exists babies_touch on public.babies;
create trigger babies_touch before update on public.babies
  for each row execute function public.touch_updated_at();
drop trigger if exists entries_touch on public.entries;
create trigger entries_touch before update on public.entries
  for each row execute function public.touch_updated_at();

create or replace function public.member_role(b uuid) returns text
language sql stable security definer set search_path = public as $$
  select role from public.baby_members where baby_id = b and user_id = auth.uid()
$$;
create or replace function public.is_member(b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.baby_members where baby_id = b and user_id = auth.uid())
$$;
create or replace function public.can_write(b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.baby_members
                 where baby_id = b and user_id = auth.uid() and role in ('owner','parent'))
$$;

-- ---------- actions the app calls ----------
-- Create a baby and make the caller its owner.
create or replace function public.create_baby(p_name text, p_birth date, p_sex text, p_units text, p_my_name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  insert into public.babies (name, birth, sex, units, created_by)
  values (coalesce(nullif(trim(p_name),''),'Baby'), p_birth, coalesce(p_sex,'u'), coalesce(p_units,'imperial'), auth.uid())
  returning id into new_id;
  insert into public.baby_members (baby_id, user_id, role, display_name)
  values (new_id, auth.uid(), 'owner', coalesce(nullif(trim(p_my_name),''),'Parent'));
  return new_id;
end $$;

-- Make a one-time invite code (good for 7 days). Owners and parents can invite.
create or replace function public.create_invite(p_baby uuid, p_role text default 'parent')
returns text language plpgsql security definer set search_path = public as $$
declare
  alphabet text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  c text;
begin
  if not public.can_write(p_baby) then raise exception 'Only parents can invite people'; end if;
  if p_role not in ('parent','viewer') then raise exception 'Unknown role'; end if;
  loop
    c := '';
    for i in 1..8 loop
      c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
    end loop;
    begin
      insert into public.invites (code, baby_id, role, created_by) values (c, p_baby, p_role, auth.uid());
      exit;
    exception when unique_violation then
      -- try another code
    end;
  end loop;
  return c;
end $$;

-- Join a baby's log with an invite code.
create or replace function public.accept_invite(p_code text, p_name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare inv public.invites;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into inv from public.invites where code = upper(trim(p_code)) for update;
  if not found then raise exception 'That invite code doesn''t exist. Check it and try again.'; end if;
  if inv.used_by is not null and inv.used_by <> auth.uid() then raise exception 'That invite code was already used. Ask for a new one.'; end if;
  if inv.expires_at < now() then raise exception 'That invite code has expired. Ask for a new one.'; end if;
  insert into public.baby_members (baby_id, user_id, role, display_name)
  values (inv.baby_id, auth.uid(), inv.role, coalesce(nullif(trim(p_name),''),'Parent'))
  on conflict (baby_id, user_id) do nothing;
  update public.invites set used_by = auth.uid(), used_at = now() where code = inv.code;
  return inv.baby_id;
end $$;

revoke all on function public.create_baby(text,date,text,text,text) from public, anon;
revoke all on function public.create_invite(uuid,text) from public, anon;
revoke all on function public.accept_invite(text,text) from public, anon;
grant execute on function public.create_baby(text,date,text,text,text) to authenticated;
grant execute on function public.create_invite(uuid,text) to authenticated;
grant execute on function public.accept_invite(text,text) to authenticated;
grant execute on function public.member_role(uuid), public.is_member(uuid), public.can_write(uuid) to authenticated;

-- ---------- access rules (row level security) ----------
alter table public.babies       enable row level security;
alter table public.baby_members enable row level security;
alter table public.invites      enable row level security;
alter table public.entries      enable row level security;

-- Babies: members read; parents edit; only the owner deletes. Created through create_baby().
drop policy if exists babies_read   on public.babies;
drop policy if exists babies_update on public.babies;
drop policy if exists babies_delete on public.babies;
create policy babies_read   on public.babies for select to authenticated using (public.is_member(id));
create policy babies_update on public.babies for update to authenticated using (public.can_write(id)) with check (public.can_write(id));
create policy babies_delete on public.babies for delete to authenticated using (public.member_role(id) = 'owner');

-- Members: everyone on a baby sees who else is on it. You can rename yourself or leave;
-- the owner can remove others. People join through accept_invite().
drop policy if exists members_read   on public.baby_members;
drop policy if exists members_rename on public.baby_members;
drop policy if exists members_remove on public.baby_members;
create policy members_read   on public.baby_members for select to authenticated using (public.is_member(baby_id));
create policy members_rename on public.baby_members for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy members_remove on public.baby_members for delete to authenticated using (
  (user_id = auth.uid() and role <> 'owner')
  or (public.member_role(baby_id) = 'owner' and user_id <> auth.uid())
);
revoke update on public.baby_members from authenticated, anon;
grant  update (display_name) on public.baby_members to authenticated;

-- Invites: parents can see and cancel their baby's invites. Created through create_invite().
drop policy if exists invites_read   on public.invites;
drop policy if exists invites_delete on public.invites;
create policy invites_read   on public.invites for select to authenticated using (public.can_write(baby_id));
create policy invites_delete on public.invites for delete to authenticated using (public.can_write(baby_id));

-- Entries: members read; owners and parents add, edit and delete. Viewers only read.
drop policy if exists entries_read   on public.entries;
drop policy if exists entries_insert on public.entries;
drop policy if exists entries_update on public.entries;
drop policy if exists entries_delete on public.entries;
create policy entries_read   on public.entries for select to authenticated using (public.is_member(baby_id));
create policy entries_insert on public.entries for insert to authenticated with check (public.can_write(baby_id) and created_by = auth.uid());
create policy entries_update on public.entries for update to authenticated using (public.can_write(baby_id)) with check (public.can_write(baby_id));
create policy entries_delete on public.entries for delete to authenticated using (public.can_write(baby_id));

grant select, insert, update, delete on public.entries to authenticated;
grant select, update, delete on public.babies to authenticated;
grant select, delete on public.baby_members, public.invites to authenticated;

-- ---------- live sync ----------
do $$
begin
  begin alter publication supabase_realtime add table public.entries;      exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.babies;       exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.baby_members; exception when duplicate_object then null; end;
end $$;

-- ---------- account deletion (Google Play requirement) ----------
-- A baby's log no longer depends on the account that created it.
alter table public.babies alter column created_by drop not null;
alter table public.babies drop constraint if exists babies_created_by_fkey;
alter table public.babies add constraint babies_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

-- Delete the signed-in person's account.
-- • A log they own that someone else also uses is handed to that person (a parent first).
-- • A log nobody else uses is deleted with all its entries.
-- • Entries they added to a log that stays are kept for the family, without their name.
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public, auth as $$
declare
  me uuid := auth.uid();
  b record;
  heir uuid;
begin
  if me is null then raise exception 'Sign in first'; end if;
  for b in select baby_id from public.baby_members where user_id = me and role = 'owner' loop
    heir := null;
    select user_id into heir from public.baby_members
      where baby_id = b.baby_id and user_id <> me
      order by (role = 'parent') desc, joined_at
      limit 1;
    if heir is null then
      delete from public.babies where id = b.baby_id;
    else
      update public.baby_members set role = 'owner' where baby_id = b.baby_id and user_id = heir;
    end if;
  end loop;
  delete from auth.users where id = me;
end $$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- ---------- Ask Babynou: daily limits and reports ----------
create table if not exists public.ask_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day     date not null default current_date,
  count   int  not null default 0,
  primary key (user_id, day)
);
alter table public.ask_usage enable row level security;
drop policy if exists ask_usage_read on public.ask_usage;
create policy ask_usage_read on public.ask_usage for select to authenticated using (user_id = auth.uid());
grant select on public.ask_usage to authenticated;

-- Uses one question for the signed-in person and returns how many are left today.
create or replace function public.ask_take_quota(p_limit int) returns int
language plpgsql security definer set search_path = public as $$
declare used int;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  insert into public.ask_usage (user_id, day, count) values (auth.uid(), current_date, 1)
  on conflict (user_id, day) do update set count = public.ask_usage.count + 1
  returning count into used;
  if used > p_limit then
    update public.ask_usage set count = p_limit where user_id = auth.uid() and day = current_date;
    raise exception 'Daily question limit reached';
  end if;
  return p_limit - used;
end $$;
revoke all on function public.ask_take_quota(int) from public, anon;
grant execute on function public.ask_take_quota(int) to authenticated;

-- Reports on AI answers (Google Play requires in-app reporting of AI content).
-- Parents can add reports; only you can read them (Table Editor → ask_reports).
create table if not exists public.ask_reports (
  id         bigint generated always as identity primary key,
  user_id    uuid default auth.uid() references auth.users(id) on delete set null,
  baby_id    uuid references public.babies(id) on delete set null,
  question   text,
  answer     text,
  reason     text check (reason in ('unsafe','unhelpful','offensive')),
  created_at timestamptz not null default now()
);
alter table public.ask_reports enable row level security;
drop policy if exists ask_reports_insert on public.ask_reports;
create policy ask_reports_insert on public.ask_reports for insert to authenticated
  with check (user_id = auth.uid() and (baby_id is null or public.is_member(baby_id)));
grant insert on public.ask_reports to authenticated;


-- =====================================================================
-- Babynou: Premium (one subscription covers the whole family log)
--          and entry photos (private Supabase Storage bucket)
-- Run once in Supabase: SQL Editor → New query → paste → Run. Safe to run again.
-- Also included at the end of schema.sql.
-- =====================================================================

-- 1) Premium status lives on the baby's log, so every family member gets it
--    when anyone in the family subscribes.
alter table public.babies add column if not exists premium_until timestamptz;
alter table public.babies add column if not exists premium_by    uuid references auth.users(id) on delete set null;

-- Parents can edit the baby's profile, but only the server (the "premium"
-- Edge Function, which checks RevenueCat) can change premium fields.
create or replace function public.babies_lock_premium() returns trigger
language plpgsql as $$
begin
  -- Only the server (service role) or you in the SQL editor may change these.
  if current_user not in ('postgres','service_role','supabase_admin') and coalesce(auth.role(),'') <> 'service_role' then
    new.premium_until := old.premium_until;
    new.premium_by    := old.premium_by;
  end if;
  return new;
end $$;
drop trigger if exists babies_lock_premium on public.babies;
create trigger babies_lock_premium before update on public.babies
  for each row execute function public.babies_lock_premium();

-- New logs never start with premium set by the client.
create or replace function public.babies_clear_premium() returns trigger
language plpgsql as $$
begin
  if current_user not in ('postgres','service_role','supabase_admin') and coalesce(auth.role(),'') <> 'service_role' then
    new.premium_until := null; new.premium_by := null;
  end if;
  return new;
end $$;
drop trigger if exists babies_clear_premium on public.babies;
create trigger babies_clear_premium before insert on public.babies
  for each row execute function public.babies_clear_premium();

-- 2) Photos: private bucket. Files are stored as <baby_id>/<entry_id>/<file>.jpg
--    and only members of that baby's log can see them; writers can add/remove.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 3145728, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = false, file_size_limit = 3145728,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists photos_read   on storage.objects;
drop policy if exists photos_insert on storage.objects;
drop policy if exists photos_delete on storage.objects;

create policy photos_read on storage.objects for select to authenticated
  using (bucket_id = 'photos' and public.is_member(((storage.foldername(name))[1])::uuid));
create policy photos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and public.can_write(((storage.foldername(name))[1])::uuid));
create policy photos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and public.can_write(((storage.foldername(name))[1])::uuid));

-- =====================================================================
-- Babynou: Premium on/off switch per person
-- Run once in Supabase: SQL Editor → New query → paste → Run. Safe to run again.
--
-- How to use it: Table Editor → premium_access. Every account has a row
-- (new sign-ups are added on their own). Tick "premium" to turn Premium on,
-- untick to turn it off. Everyone on that person's baby logs gets it too.
-- Optional "ends" date: Premium turns itself off after that day (a free
-- month, a trial). Leave it empty to keep it on until you untick it.
-- It sits on top of paid subscriptions and never changes them.
-- =====================================================================

create table if not exists public.premium_access (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  email      text,
  premium    boolean not null default false,
  ends       date,
  note       text,
  updated_at timestamptz not null default now()
);
alter table public.premium_access add column if not exists ends date;

-- Private: only you (the dashboard) can see or change this table.
alter table public.premium_access enable row level security;
revoke all on public.premium_access from anon, authenticated;

-- Add everyone who already has an account.
insert into public.premium_access (user_id, email)
select id, email from auth.users
on conflict (user_id) do update set email = excluded.email;

-- Add new accounts automatically, and keep the email current.
create or replace function public.premium_access_sync_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.premium_access (user_id, email) values (new.id, new.email)
  on conflict (user_id) do update set email = excluded.email;
  return new;
exception when others then
  return new;  -- never block a sign-up
end $$;
drop trigger if exists premium_access_sync_user on auth.users;
create trigger premium_access_sync_user after insert or update of email on auth.users
  for each row execute function public.premium_access_sync_user();

create or replace function public.premium_access_touch() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;
drop trigger if exists premium_access_touch on public.premium_access;
create trigger premium_access_touch before update on public.premium_access
  for each row execute function public.premium_access_touch();

-- The app asks: does anyone on this baby's log have the switch on?
-- Answers only for logs you belong to, and reveals nothing else.
create or replace function public.log_premium_grant(b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_member(b) and exists (
    select 1 from public.baby_members m
    join public.premium_access p on p.user_id = m.user_id
    where m.baby_id = b and p.premium and (p.ends is null or p.ends >= current_date)
  )
$$;
revoke all on function public.log_premium_grant(uuid) from public, anon;
grant execute on function public.log_premium_grant(uuid) to authenticated;

-- 006: private usage counts (no third-party analytics).
-- Run once in Supabase → SQL Editor. Safe to run again.
-- Then, any time:   select * from public.usage_counts;
-- Only you (in the dashboard / SQL Editor) can read it: the app's users and the public API can't.
-- Everything is counted per family or per account. No baby names, no entries, no emails.

create or replace view public.usage_counts as
with
  logs as (
    select b.id, b.created_at,
           (select count(*) from public.baby_members m where m.baby_id = b.id)                       as people,
           (select min(e.created_at) from public.entries e where e.baby_id = b.id and e.type <> 'formula') as first_entry,
           (select count(*) from public.entries e where e.baby_id = b.id and e.type <> 'formula'
                                                   and e.created_at > now() - interval '7 days')        as entries_7d,
           (select count(*) from public.entries e where e.baby_id = b.id and e.type <> 'formula'
                                                   and e.created_at > now() - interval '1 day')         as entries_1d
    from public.babies b
  ),
  accounts as (select id, created_at from auth.users)
select
  -- accounts
  (select count(*) from accounts)                                                        as accounts,
  (select count(*) from accounts where created_at > now() - interval '7 days')            as new_accounts_7d,
  (select count(*) from accounts where created_at > now() - interval '30 days')           as new_accounts_30d,
  -- activation: accounts that belong to a log with at least one entry
  (select count(distinct m.user_id) from public.baby_members m
     join logs l on l.id = m.baby_id where l.first_entry is not null)                     as accounts_with_a_log,
  round(100.0 * (select count(distinct m.user_id) from public.baby_members m
     join logs l on l.id = m.baby_id where l.first_entry is not null)
     / nullif((select count(*) from accounts), 0), 1)                                     as pct_signup_to_first_log,
  -- families (logs)
  (select count(*) from logs)                                                             as logs,
  (select count(*) from logs where first_entry is not null)                               as logs_started,
  (select count(*) from logs where entries_1d > 0)                                        as active_logs_today,
  (select count(*) from logs where entries_7d > 0)                                        as active_logs_7d,
  (select round(avg(entries_7d)/7.0, 1) from logs where entries_7d > 0)                   as entries_per_day_per_active_log,
  -- sharing
  (select count(*) from logs where people >= 2)                                           as shared_logs,
  (select count(*) from public.invites where created_at > now() - interval '30 days')     as invites_30d,
  (select count(*) from public.invites where used_at   > now() - interval '30 days')     as invites_accepted_30d,
  round(100.0 * (select count(*) from public.invites where used_at is not null and created_at > now() - interval '30 days')
     / nullif((select count(*) from public.invites where created_at > now() - interval '30 days'), 0), 1)
                                                                                          as pct_invites_accepted_30d,
  -- retention: logs started 8–35 days ago that still had entries in the last 7 days
  round(100.0 * (select count(*) from logs where first_entry between now() - interval '35 days' and now() - interval '8 days' and entries_7d > 0)
     / nullif((select count(*) from logs where first_entry between now() - interval '35 days' and now() - interval '8 days'), 0), 1)
                                                                                          as pct_logs_still_active_after_week_1,
  -- Ask and Premium
  (select coalesce(sum(count), 0) from public.ask_usage where day > current_date - 7)     as ask_questions_7d,
  (select count(distinct user_id) from public.ask_usage where day > current_date - 7)    as ask_users_7d,
  (select count(*) from public.premium_access where premium and (ends is null or ends >= current_date)) as premium_accounts,
  now()                                                                                   as counted_at;

-- Keep it private: only the database owner (you, in the dashboard) can read it.
revoke all on public.usage_counts from public, anon, authenticated;

-- One row per day for the last 30 days, for a simple trend.
create or replace view public.usage_by_day as
select d::date as day,
       (select count(*) from auth.users u where u.created_at::date = d::date)                          as new_accounts,
       (select count(distinct e.baby_id) from public.entries e where e.type <> 'formula' and e.created_at::date = d::date) as active_logs,
       (select count(*) from public.entries e where e.type <> 'formula' and e.created_at::date = d::date) as entries,
       (select count(*) from public.invites i where i.used_at::date = d::date)                          as invites_accepted
from generate_series(current_date - 29, current_date, interval '1 day') d
order by 1 desc;
revoke all on public.usage_by_day from public, anon, authenticated;

-- Babynou: private, anonymous daily counts (no cookies, no IPs, no device or user IDs).
-- Each row is a total for one day, one event and one optional key (e.g. "android", "google", "fr").
-- The app and website call count_event(); only you (the database owner) can read the totals.
-- Safe to run more than once.

create table if not exists public.daily_counts (
  day   date   not null default (now() at time zone 'utc')::date,
  event text   not null,
  key   text   not null default '',
  n     bigint not null default 0,
  primary key (day, event, key)
);
alter table public.daily_counts enable row level security;   -- no policies: nobody can read it through the API
revoke all on public.daily_counts from public, anon, authenticated;

create or replace function public.count_event(p_event text, p_key text default '')
returns void language plpgsql security definer set search_path = public as $$
declare k text := lower(coalesce(p_key, ''));
begin
  -- Only these events are counted; anything else is ignored.
  if p_event not in ('app_open','lang','version','home_visit','start_free','play_click','signup',
                     'first_entry','ask','summary_shared','month_card','invite_created') then return; end if;
  if k !~ '^[a-z0-9_:.\-]{0,32}$' then k := 'other'; end if;
  insert into public.daily_counts as d (day, event, key, n)
  values ((now() at time zone 'utc')::date, p_event, k, 1)
  on conflict (day, event, key) do update set n = d.n + 1
  where d.n < 500000;   -- a ceiling so nobody can flood the numbers
end $$;
revoke all on function public.count_event(text, text) from public;
grant execute on function public.count_event(text, text) to anon, authenticated;

-- Last 30 days, newest first. Read it in the SQL Editor: select * from counts_by_day;
create or replace view public.counts_by_day as
  select day, event, key, n from public.daily_counts
  where day >= (now() at time zone 'utc')::date - 30
  order by day desc, event, n desc;
revoke all on public.counts_by_day from public, anon, authenticated;

-- Totals for the last 7 and 30 days per event and key.
create or replace view public.counts_summary as
  select event, key,
         sum(n) filter (where day >= (now() at time zone 'utc')::date - 6)  as last_7_days,
         sum(n) filter (where day >= (now() at time zone 'utc')::date - 29) as last_30_days,
         sum(n) as all_time
  from public.daily_counts group by event, key order by event, all_time desc;
revoke all on public.counts_summary from public, anon, authenticated;
