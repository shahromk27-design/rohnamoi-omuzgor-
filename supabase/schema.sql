-- supabase/schema.sql
-- Роҳнамои омӯзгор: ҷадвалҳо, ҳуқуқҳо (RLS) ва ҳисоботи худкор барои admin.
-- Ин файлро як маротиба дар Supabase → SQL Editor иҷро кунед.

-- ============================================================
-- 1. ПРОФИЛИ КОРБАРОН
-- ============================================================
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text unique not null,
  full_name text not null default '',
  school text not null default '',
  role text not null default 'teacher' check (role in ('teacher', 'admin')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Оё корбари ҷорӣ admin аст
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = 'admin'
  );
$$;

drop policy if exists "profiles_select" on public.profiles;
create policy "profiles_select" on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.is_admin());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Корбар фақат ному насаб ва мактабро иваз карда метавонад, на нақшро (role)
revoke update on public.profiles from authenticated;
grant update (full_name, school) on public.profiles to authenticated;

-- Ҳангоми бақайдгирӣ профил худкор сохта мешавад (нақш ҳамеша 'teacher')
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, username, full_name, school)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'username', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'school', '')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Санаи тағйирро худкор навсозӣ мекунад
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ============================================================
-- 2. НАМУНАҲО (фақат admin нашр мекунад, ҳама мебинанд)
-- ============================================================
create table if not exists public.templates (
  id uuid primary key default gen_random_uuid(),
  section int not null check (section between 1 and 37),
  kind text not null,
  title text not null,
  fields jsonb not null default '{}'::jsonb,
  published boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.templates enable row level security;

drop policy if exists "templates_read" on public.templates;
create policy "templates_read" on public.templates
  for select to authenticated
  using (published or public.is_admin());

drop policy if exists "templates_admin_write" on public.templates;
create policy "templates_admin_write" on public.templates
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop trigger if exists templates_touch on public.templates;
create trigger templates_touch
  before update on public.templates
  for each row execute function public.touch_updated_at();

-- ============================================================
-- 3. ҲУҶҶАТҲОИ ОМӮЗГОР («Ҳуҷҷатҳои ман» — танҳо соҳиб мебинад)
-- ============================================================
create table if not exists public.user_records (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  template_id uuid references public.templates (id) on delete set null,
  section int not null check (section between 1 and 37),
  kind text not null,
  title text not null,
  fields jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.user_records enable row level security;

drop policy if exists "records_owner" on public.user_records;
create policy "records_owner" on public.user_records
  for all to authenticated
  using (owner = auth.uid())
  with check (owner = auth.uid());

drop policy if exists "records_admin_read" on public.user_records;
create policy "records_admin_read" on public.user_records
  for select to authenticated
  using (public.is_admin());

drop trigger if exists records_touch on public.user_records;
create trigger records_touch
  before update on public.user_records
  for each row execute function public.touch_updated_at();

-- ============================================================
-- 4. ҲИСОБОТҲО БАРОИ ADMIN (худкор, корбар онҳоро намебинад)
-- ============================================================
create table if not exists public.reports (
  id bigint generated always as identity primary key,
  record_id uuid,
  owner uuid references public.profiles (id) on delete cascade,
  username text,
  full_name text,
  school text,
  section int,
  kind text,
  title text,
  fields jsonb,
  action text not null,
  seen boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.reports enable row level security;

-- Танҳо admin мехонад ва «дида шуд» қайд мекунад.
-- Сиёсати insert нест: ҳисоботро фақат trigger-и зерин менависад.
drop policy if exists "reports_admin_read" on public.reports;
create policy "reports_admin_read" on public.reports
  for select to authenticated
  using (public.is_admin());

drop policy if exists "reports_admin_update" on public.reports;
create policy "reports_admin_update" on public.reports
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Ҳар вақте омӯзгор ҳуҷҷатро нигоҳ медорад, нусхаи пурра ба admin меравад
create or replace function public.report_record()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  p public.profiles;
begin
  select * into p from public.profiles where id = new.owner;
  insert into public.reports (
    record_id, owner, username, full_name, school,
    section, kind, title, fields, action
  ) values (
    new.id, new.owner, p.username, p.full_name, p.school,
    new.section, new.kind, new.title, new.fields,
    case when tg_op = 'INSERT' then 'нав' else 'таҳрир' end
  );
  return new;
end;
$$;

drop trigger if exists records_report on public.user_records;
create trigger records_report
  after insert or update on public.user_records
  for each row execute function public.report_record();

-- ============================================================
-- 5. REALTIME (ҳисоботҳо ва намунаҳо фавран пайдо мешаванд)
-- ============================================================
alter publication supabase_realtime add table public.reports;
alter publication supabase_realtime add table public.templates;

-- ============================================================
-- 6. ДАСТРАСИИ API (ҳуқуқҳои асосӣ; RLS боз ҳам ҳар сатрро месанҷад)
-- ============================================================
grant select on public.profiles to authenticated;
grant select, insert, update, delete on public.templates to authenticated;
grant select, insert, update, delete on public.user_records to authenticated;
grant select, update on public.reports to authenticated;
