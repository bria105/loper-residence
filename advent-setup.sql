create table if not exists public.advent_days (
 household_id uuid not null references public.households(id) on delete cascade,
 year integer not null, day integer not null check(day between 1 and 24),
 title text, note text, opened boolean not null default false, completed boolean not null default false,
 primary key(household_id,year,day)
);
alter table public.advent_days enable row level security;
grant select,insert,update on public.advent_days to authenticated;
drop policy if exists advent_read on public.advent_days;
create policy advent_read on public.advent_days for select to authenticated using (household_id=public.current_household_id());
drop policy if exists advent_insert on public.advent_days;
create policy advent_insert on public.advent_days for insert to authenticated with check (household_id=public.current_household_id());
drop policy if exists advent_update on public.advent_days;
create policy advent_update on public.advent_days for update to authenticated using (household_id=public.current_household_id()) with check (household_id=public.current_household_id());
-- Enforce admin-only edits to activity content; family members can update progress.
create or replace function public.advent_guard() returns trigger language plpgsql set search_path=public as $$
begin
 if not public.is_household_admin() then
  if tg_op='INSERT' then
   if new.title is not null or new.note is not null then raise exception 'Only admins can edit activities'; end if;
  elsif new.title is distinct from old.title or new.note is distinct from old.note then raise exception 'Only admins can edit activities'; end if;
 end if;
 return new;
end; $$;
drop trigger if exists advent_guard_trigger on public.advent_days;
create trigger advent_guard_trigger before insert or update on public.advent_days for each row execute function public.advent_guard();
