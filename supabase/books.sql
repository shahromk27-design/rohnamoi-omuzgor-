-- supabase/books.sql
-- «КИтобҳои дарсӣ»: синфҳои 1–11 → фанҳо (бахшҳо) → китобҳо (PDF ё пайванд).
-- Пас аз namuna_docs.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

-- Бахш (фан) дар дохили синф, масалан «Математика» дар синфи 5
create table if not exists public.book_sections (
  id uuid primary key default gen_random_uuid(),
  grade int not null check (grade between 1 and 11),
  title text not null check (char_length(title) between 1 and 80),
  sort int not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists book_sections_grade on public.book_sections (grade, sort);

-- Китоб: ном, маълумот ва файли PDF (дар Storage) ё пайванд (масалан, maorif.tj)
create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  section_id uuid not null references public.book_sections (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 200),
  authors text not null default '',
  year text not null default '',
  language text not null default 'Тоҷикӣ',
  description text not null default '',
  pdf_path text not null default '',
  pdf_name text not null default '',
  size int not null default 0,
  url text not null default '',
  published boolean not null default true,
  created_at timestamptz not null default now(),
  constraint books_file_or_url check (pdf_path <> '' or url ~* '^https?://')
);

create index if not exists books_section on public.books (section_id);

alter table public.book_sections enable row level security;
alter table public.books enable row level security;

drop policy if exists "book_sections_read" on public.book_sections;
create policy "book_sections_read" on public.book_sections
  for select to authenticated using (true);

drop policy if exists "book_sections_manage" on public.book_sections;
create policy "book_sections_manage" on public.book_sections
  for all to authenticated
  using (public.can_manage_templates())
  with check (public.can_manage_templates());

drop policy if exists "books_read" on public.books;
create policy "books_read" on public.books
  for select to authenticated
  using (published or public.can_manage_templates());

drop policy if exists "books_manage" on public.books;
create policy "books_manage" on public.books
  for all to authenticated
  using (public.can_manage_templates())
  with check (public.can_manage_templates());

-- Storage: books/ (ҳама мехонанд, admin ва ёрдамчӣ менависанд). Ҳадди файл — 50 МБ.
insert into storage.buckets (id, name, public, file_size_limit)
values ('books', 'books', false, 52428800)
on conflict (id) do update set file_size_limit = excluded.file_size_limit;

drop policy if exists "books_files_read" on storage.objects;
create policy "books_files_read" on storage.objects
  for select to authenticated using (bucket_id = 'books');

drop policy if exists "books_files_insert" on storage.objects;
create policy "books_files_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'books' and public.can_manage_templates());

drop policy if exists "books_files_delete" on storage.objects;
create policy "books_files_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'books' and public.can_manage_templates());

do $$
declare
  t text;
begin
  foreach t in array array['book_sections', 'books'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end;
$$;

grant select, insert, update, delete on public.book_sections to authenticated;
grant select, insert, update, delete on public.books to authenticated;
