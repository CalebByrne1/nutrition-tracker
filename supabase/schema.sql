-- ==========================================================================
-- Daily Intake: the nutrition tables.
--
-- These live in the same Supabase project as Iron Ledger (the workout app)
-- and use the same accounts. One sign-in covers both apps, and every row here
-- belongs to the same user as the workouts and weigh-ins.
--
-- Paste this whole file into Supabase: SQL Editor > New query > Run.
-- Safe to run more than once. It never touches the workout table.
--
--   nutrition_foods     your quick foods, with one serving's numbers each
--   nutrition_entries   what you logged: one row per food each time, with the
--                       numbers already multiplied by the servings
--   nutrition_settings  your daily goals, one row per account
--   nutrition_daily     a view: totals per day, for trends next to your weight
--
-- Security matches the workout table: signed-in users only, and each person
-- sees and changes only their own rows. This project does not expose new
-- tables automatically, so the grants below are what let the app reach them.
-- ==========================================================================

create table if not exists public.nutrition_foods (
  id         uuid        primary key default gen_random_uuid(),
  user_id    uuid        not null default auth.uid()
                         references auth.users (id) on delete cascade,
  name       text        not null check (char_length(name) between 1 and 80),
  serving    text        not null default '1 serving' check (char_length(serving) <= 60),
  category   text        not null default 'Other' check (char_length(category) between 1 and 40),
  cal        numeric     not null default 0 check (cal >= 0),
  protein    numeric     not null default 0 check (protein >= 0),
  fiber      numeric     not null default 0 check (fiber >= 0),
  sodium     numeric     not null default 0 check (sodium >= 0),
  sort       integer     not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint nutrition_foods_name_unique unique (user_id, name)
);

comment on table public.nutrition_foods is
  'Daily Intake: quick foods. Nutrient columns are for ONE serving.';

-- The app makes each entry's id itself, so an upload that is retried after a
-- dropped connection lands once instead of logging the food twice.
create table if not exists public.nutrition_entries (
  id        uuid        primary key default gen_random_uuid(),
  user_id   uuid        not null default auth.uid()
                        references auth.users (id) on delete cascade,
  day       date        not null,
  name      text        not null default '' check (char_length(name) <= 80),
  servings  numeric     not null default 1 check (servings > 0),
  cal       numeric     not null default 0 check (cal >= 0),
  protein   numeric     not null default 0 check (protein >= 0),
  fiber     numeric     not null default 0 check (fiber >= 0),
  sodium    numeric     not null default 0 check (sodium >= 0),
  food_id   uuid        references public.nutrition_foods (id) on delete set null,
  logged_at timestamptz not null default now()
);

comment on table public.nutrition_entries is
  'Daily Intake: logged foods. Nutrient columns are totals (already times servings).';

create index if not exists nutrition_entries_user_day on public.nutrition_entries (user_id, day);
create index if not exists nutrition_entries_food_id  on public.nutrition_entries (food_id);

-- A goal left null means "use the app's default".
create table if not exists public.nutrition_settings (
  user_id      uuid        primary key default auth.uid()
                           references auth.users (id) on delete cascade,
  cal          numeric     check (cal >= 0),
  protein      numeric     check (protein >= 0),
  fiber        numeric     check (fiber >= 0),
  sodium       numeric     check (sodium >= 0),
  foods_seeded boolean     not null default false,
  updated_at   timestamptz not null default now()
);

comment on table public.nutrition_settings is
  'Daily Intake: daily goals per account. foods_seeded: the starter foods were added once.';

-- ------------------------------------------------------------ updated_at

create or replace function public.nutrition_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

revoke all on function public.nutrition_touch() from public, anon, authenticated;

drop trigger if exists nutrition_foods_touch on public.nutrition_foods;
create trigger nutrition_foods_touch
  before update on public.nutrition_foods
  for each row execute function public.nutrition_touch();

drop trigger if exists nutrition_settings_touch on public.nutrition_settings;
create trigger nutrition_settings_touch
  before update on public.nutrition_settings
  for each row execute function public.nutrition_touch();

-- ------------------------------------------------------------ security

alter table public.nutrition_foods    enable row level security;
alter table public.nutrition_entries  enable row level security;
alter table public.nutrition_settings enable row level security;

-- Supabase also hands signed-in users TRUNCATE, TRIGGER and REFERENCES, which
-- the app never needs and row-level security doesn't cover. Clear everything,
-- then grant back only what the app uses.
revoke all on table public.nutrition_foods, public.nutrition_entries, public.nutrition_settings
  from anon, authenticated;
grant select, insert, update, delete on table public.nutrition_foods, public.nutrition_entries
  to authenticated;
grant select, insert, update on table public.nutrition_settings to authenticated;

drop policy if exists "read own foods"   on public.nutrition_foods;
drop policy if exists "create own foods" on public.nutrition_foods;
drop policy if exists "update own foods" on public.nutrition_foods;
drop policy if exists "delete own foods" on public.nutrition_foods;

create policy "read own foods" on public.nutrition_foods
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "create own foods" on public.nutrition_foods
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own foods" on public.nutrition_foods
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "delete own foods" on public.nutrition_foods
  for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "read own entries"   on public.nutrition_entries;
drop policy if exists "create own entries" on public.nutrition_entries;
drop policy if exists "update own entries" on public.nutrition_entries;
drop policy if exists "delete own entries" on public.nutrition_entries;

create policy "read own entries" on public.nutrition_entries
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "create own entries" on public.nutrition_entries
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own entries" on public.nutrition_entries
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "delete own entries" on public.nutrition_entries
  for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "read own settings"   on public.nutrition_settings;
drop policy if exists "create own settings" on public.nutrition_settings;
drop policy if exists "update own settings" on public.nutrition_settings;

create policy "read own settings" on public.nutrition_settings
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "create own settings" on public.nutrition_settings
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own settings" on public.nutrition_settings
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- ------------------------------------------------------------ daily totals

-- security_invoker: the view runs with the reader's rights, so the "only
-- your own rows" rules above still apply through it.
create or replace view public.nutrition_daily
with (security_invoker = true) as
select user_id,
       day,
       round(sum(cal))        as cal,
       round(sum(protein), 1) as protein,
       round(sum(fiber), 1)   as fiber,
       round(sum(sodium))     as sodium,
       count(*)               as items
from public.nutrition_entries
group by user_id, day;

comment on view public.nutrition_daily is
  'Daily Intake: totals per account per day.';

revoke all on table public.nutrition_daily from anon, authenticated;
grant select on table public.nutrition_daily to authenticated;
