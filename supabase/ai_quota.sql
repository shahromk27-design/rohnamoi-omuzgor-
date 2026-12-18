-- supabase/ai_quota.sql
-- Ҳадди рӯзонаи саволҳо ба МТИТР AI (ҳимояи маблағи ҳисоби OpenAI).
-- Омӯзгор: 40 савол дар як рӯз; admin ва ёрдамчӣ: 300.
-- Як маротиба дар Supabase → SQL Editor иҷро кунед.

create table if not exists public.ai_usage (
  user_id uuid not null references public.profiles (id) on delete cascade,
  day date not null default current_date,
  count int not null default 0,
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;

drop policy if exists "ai_usage_read_own" on public.ai_usage;
create policy "ai_usage_read_own" on public.ai_usage
  for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

grant select on public.ai_usage to authenticated;

create or replace function public.ai_take_quota()
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  lim int;
  used int;
begin
  if auth.uid() is null then
    return false;
  end if;
  lim := case when public.can_review_docs() then 300 else 40 end;
  insert into public.ai_usage (user_id, day, count)
  values (auth.uid(), current_date, 1)
  on conflict (user_id, day) do update set count = ai_usage.count + 1
  returning count into used;
  return used <= lim;
end;
$$;

revoke all on function public.ai_take_quota() from public;
grant execute on function public.ai_take_quota() to authenticated;
