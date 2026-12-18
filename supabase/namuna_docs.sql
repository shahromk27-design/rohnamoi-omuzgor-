-- supabase/namuna_docs.sql
-- Намунаҳо (Word/Excel): категорияҳо, ҳуҷҷатҳои админ, ҳуҷҷатҳои омӯзгорон, Storage.
-- Пас аз schema.sql ва live_lessons.sql як маротиба дар Supabase → SQL Editor иҷро кунед.
-- Такрор иҷро кардан бехатар аст.

-- ============================================================
-- 1. НАҚШИ НАВ: editor (ёрдамчии админ)
-- ============================================================
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check
  check (role in ('teacher', 'director', 'editor', 'admin'));

-- Кӣ намуна ва категория идора мекунад: admin ва editor
create or replace function public.can_manage_templates()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role in ('admin', 'editor')
  );
$$;

-- Кӣ ҳуҷҷатҳои омӯзгоронро мебинад: admin ва editor
create or replace function public.can_review_docs()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role in ('admin', 'editor')
  );
$$;

-- Админ ва ёрдамчӣ профили ҳамаро мебинанд (барои номи омӯзгор)
drop policy if exists "profiles_select" on public.profiles;
create policy "profiles_select" on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.is_admin() or public.can_review_docs());

-- ============================================================
-- 2. КАТЕГОРИЯҲО
-- ============================================================
create table if not exists public.doc_categories (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 80),
  icon text not null default 'folder',
  color int not null default 0,
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.doc_categories enable row level security;

drop policy if exists "doc_categories_read" on public.doc_categories;
create policy "doc_categories_read" on public.doc_categories
  for select to authenticated using (true);

drop policy if exists "doc_categories_manage" on public.doc_categories;
create policy "doc_categories_manage" on public.doc_categories
  for all to authenticated
  using (public.can_manage_templates())
  with check (public.can_manage_templates());

-- ============================================================
-- 3. ҲУҶҶАТҲОИ НАМУНАВИИ АДМИН
-- ============================================================
create table if not exists public.doc_templates (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.doc_categories (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  description text not null default '',
  file_path text not null,
  file_name text not null,
  kind text not null check (kind in ('docx', 'xlsx')),
  size int not null default 0,
  due_date date,
  published boolean not null default true,
  created_by uuid default auth.uid() references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists doc_templates_category on public.doc_templates (category_id);

alter table public.doc_templates enable row level security;

drop policy if exists "doc_templates_read" on public.doc_templates;
create policy "doc_templates_read" on public.doc_templates
  for select to authenticated
  using (published or public.can_manage_templates());

drop policy if exists "doc_templates_manage" on public.doc_templates;
create policy "doc_templates_manage" on public.doc_templates
  for all to authenticated
  using (public.can_manage_templates())
  with check (public.can_manage_templates());

drop trigger if exists doc_templates_touch on public.doc_templates;
create trigger doc_templates_touch
  before update on public.doc_templates
  for each row execute function public.touch_updated_at();

-- ============================================================
-- 4. ҲУҶҶАТҲОИ ОМӮЗГОРОН (ба админ худкор мераванд)
-- ============================================================
create table if not exists public.user_docs (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  owner_name text not null default '',
  owner_school text not null default '',
  template_id uuid references public.doc_templates (id) on delete set null,
  category_title text not null default '',
  title text not null check (char_length(title) between 1 and 200),
  file_path text not null,
  file_name text not null,
  kind text not null check (kind in ('docx', 'xlsx')),
  size int not null default 0,
  version int not null default 1,
  status text not null default 'sent' check (status in ('sent', 'seen')),
  seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists user_docs_owner on public.user_docs (owner);
create index if not exists user_docs_updated on public.user_docs (updated_at desc);

alter table public.user_docs enable row level security;

drop policy if exists "user_docs_owner" on public.user_docs;
create policy "user_docs_owner" on public.user_docs
  for all to authenticated
  using (owner = auth.uid())
  with check (owner = auth.uid());

drop policy if exists "user_docs_review_read" on public.user_docs;
create policy "user_docs_review_read" on public.user_docs
  for select to authenticated
  using (public.can_review_docs());

drop policy if exists "user_docs_review_update" on public.user_docs;
create policy "user_docs_review_update" on public.user_docs
  for update to authenticated
  using (public.can_review_docs())
  with check (public.can_review_docs());

-- Ном ва мактаби омӯзгор худкор аз профил гузошта мешавад.
-- Омӯзгор ҳолатро худаш «дида шуд» карда наметавонад;
-- ҳар нигоҳдории нав версияро зиёд мекунад ва ҳолат боз «sent» мешавад.
create or replace function public.user_docs_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  p public.profiles%rowtype;
begin
  if tg_op = 'INSERT' then
    select * into p from public.profiles where id = auth.uid();
    new.owner := auth.uid();
    new.owner_name := coalesce(nullif(p.full_name, ''), p.username, '');
    new.owner_school := coalesce(p.school, '');
    new.version := 1;
    new.status := 'sent';
    new.seen_at := null;
    return new;
  end if;

  new.owner := old.owner;
  new.owner_name := old.owner_name;
  new.owner_school := old.owner_school;
  new.created_at := old.created_at;

  if auth.uid() = old.owner then
    -- Омӯзгор сатрро танҳо ҳангоми нигоҳдории файл навсозӣ мекунад
    new.version := old.version + 1;
    new.status := 'sent';
    new.seen_at := null;
    new.updated_at := now();
  else
    -- Админ танҳо ҳолатро иваз мекунад
    new.version := old.version;
    new.file_path := old.file_path;
    new.size := old.size;
    new.updated_at := old.updated_at;
    if new.status = 'seen' and old.status <> 'seen' then
      new.seen_at := now();
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists user_docs_guard on public.user_docs;
create trigger user_docs_guard
  before insert or update on public.user_docs
  for each row execute function public.user_docs_guard();

-- ============================================================
-- 5. STORAGE: файлҳои Word/Excel
--   templates/  — намунаҳои админ (ҳама мехонанд, admin/editor менависанд)
--   user-docs/<id-и омӯзгор>/… — ҳуҷҷатҳои омӯзгор (худаш ва админ)
-- ============================================================
insert into storage.buckets (id, name, public, file_size_limit)
values
  ('templates', 'templates', false, 20971520),
  ('user-docs', 'user-docs', false, 20971520)
on conflict (id) do update set file_size_limit = excluded.file_size_limit;

drop policy if exists "tpl_files_read" on storage.objects;
create policy "tpl_files_read" on storage.objects
  for select to authenticated
  using (bucket_id = 'templates');

drop policy if exists "tpl_files_insert" on storage.objects;
create policy "tpl_files_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'templates' and public.can_manage_templates());

drop policy if exists "tpl_files_update" on storage.objects;
create policy "tpl_files_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'templates' and public.can_manage_templates())
  with check (bucket_id = 'templates' and public.can_manage_templates());

drop policy if exists "tpl_files_delete" on storage.objects;
create policy "tpl_files_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'templates' and public.can_manage_templates());

drop policy if exists "user_files_own" on storage.objects;
create policy "user_files_own" on storage.objects
  for all to authenticated
  using (bucket_id = 'user-docs' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'user-docs' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "user_files_review" on storage.objects;
create policy "user_files_review" on storage.objects
  for select to authenticated
  using (bucket_id = 'user-docs' and public.can_review_docs());

-- ============================================================
-- 6. REALTIME ва ҲУҚУҚҲОИ API
-- ============================================================
do $$
declare
  t text;
begin
  foreach t in array array['doc_categories', 'doc_templates', 'user_docs'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end;
$$;

grant select, insert, update, delete on public.doc_categories to authenticated;
grant select, insert, update, delete on public.doc_templates to authenticated;
grant select, insert, update, delete on public.user_docs to authenticated;

-- ============================================================
-- 7. КАТЕГОРИЯҲОИ АВВАЛИН (агар ҳанӯз набошанд)
-- ============================================================
insert into public.doc_categories (title, icon, color, sort)
select * from (values
  ('Дарс ва нақшаҳо', 'plan', 0, 1),
  ('Ҳисоботҳо', 'report', 1, 2),
  ('Ҳуҷҷатҳои расмӣ', 'official', 2, 3),
  ('Таълим', 'school', 3, 4),
  ('Кабинет ва техника', 'room', 4, 5),
  ('Тақвим ва чорабиниҳо', 'calendar', 5, 6)
) as v(title, icon, color, sort)
where not exists (select 1 from public.doc_categories);
