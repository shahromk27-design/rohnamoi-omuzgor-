-- supabase/live_lessons.sql
-- Дарсҳои зинда (Zoom): ҷадвал, нақши «директор», ҳуқуқҳо ва Realtime.
-- Баъд аз schema.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

-- 1. Нақши нав: director
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check check (role in ('teacher', 'director', 'admin'));

-- Оё корбар метавонад дарси зинда эҷод кунад (admin ё director)
create or replace function public.can_host_live()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role in ('admin', 'director')
  );
$$;

-- 2. Ҷадвали дарсҳои зинда
create table if not exists public.live_lessons (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 200),
  description text not null default '',
  zoom_link text not null check (zoom_link ~* '^(https://([a-z0-9-]+\.)*zoom\.(us|com)/|[0-9 -]{9,14}$)'),
  passcode text not null default '',
  starts_at timestamptz not null,
  minutes int not null default 40 check (minutes between 5 and 600),
  audience text not null default 'Ҳама',
  host text not null default '',
  created_by uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists live_lessons_starts_at on public.live_lessons (starts_at);

alter table public.live_lessons enable row level security;

-- Ҳамаи корбарони воридшуда мебинанд
drop policy if exists "live_read" on public.live_lessons;
create policy "live_read" on public.live_lessons
  for select to authenticated
  using (true);

-- Танҳо admin ва director эҷод, таҳрир ва нест мекунанд
drop policy if exists "live_insert" on public.live_lessons;
create policy "live_insert" on public.live_lessons
  for insert to authenticated
  with check (public.can_host_live() and created_by = auth.uid());

drop policy if exists "live_update" on public.live_lessons;
create policy "live_update" on public.live_lessons
  for update to authenticated
  using (public.can_host_live())
  with check (public.can_host_live());

drop policy if exists "live_delete" on public.live_lessons;
create policy "live_delete" on public.live_lessons
  for delete to authenticated
  using (public.can_host_live());

-- Дастрасии API (RLS боз ҳам ҳар сатрро месанҷад)
grant select, insert, update, delete on public.live_lessons to authenticated;

-- 3. Realtime: дарсҳои нав фавран дар барномаи ҳама пайдо мешаванд
alter publication supabase_realtime add table public.live_lessons;

-- 4. Барои таъин кардани директор (номи корбарро иваз кунед):
-- update public.profiles set role = 'director' where username = 'nomi_korbar';
