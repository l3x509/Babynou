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
