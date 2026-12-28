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
