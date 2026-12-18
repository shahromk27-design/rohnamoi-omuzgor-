-- supabase/chat_files.sql
-- Файлҳо (Word, Excel, PDF, расм) дар «Мушовир» ва канали «Эълонҳои мактаб».
-- Пас аз support_chat.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

-- ============================================================
-- 1. ФАЙЛ ДАР «МУШОВИР»
-- ============================================================
alter table public.support_messages add column if not exists file_path text not null default '';
alter table public.support_messages add column if not exists file_name text not null default '';
alter table public.support_messages add column if not exists file_size int not null default 0;

alter table public.support_messages drop constraint if exists support_messages_body_check;
alter table public.support_messages drop constraint if exists support_body_or_file;
alter table public.support_messages
  add constraint support_body_or_file
  check (char_length(body) <= 4000 and (body <> '' or file_path <> ''));
alter table public.support_messages alter column body set default '';

create or replace function public.support_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  t public.profiles%rowtype;
  s public.profiles%rowtype;
begin
  if tg_op = 'INSERT' then
    new.sender := auth.uid();
    new.from_admin := public.can_review_docs() and new.teacher <> auth.uid();
    if not new.from_admin then
      new.teacher := auth.uid();
    end if;
    select * into t from public.profiles where id = new.teacher;
    select * into s from public.profiles where id = auth.uid();
    new.teacher_name := coalesce(nullif(t.full_name, ''), t.username, '');
    new.teacher_school := coalesce(t.school, '');
    new.sender_name := case
      when new.from_admin then 'Маъмурият'
      else coalesce(nullif(s.full_name, ''), s.username, '')
    end;
    new.read_by_admin := new.from_admin;
    new.read_by_teacher := not new.from_admin;
    new.created_at := now();
    return new;
  end if;

  new.teacher := old.teacher;
  new.teacher_name := old.teacher_name;
  new.teacher_school := old.teacher_school;
  new.sender := old.sender;
  new.sender_name := old.sender_name;
  new.from_admin := old.from_admin;
  new.body := old.body;
  new.file_path := old.file_path;
  new.file_name := old.file_name;
  new.file_size := old.file_size;
  new.created_at := old.created_at;
  if auth.uid() = old.teacher then
    new.read_by_admin := old.read_by_admin;
  else
    new.read_by_teacher := old.read_by_teacher;
  end if;
  return new;
end;
$$;

-- ============================================================
-- 2. КАНАЛИ «ЭЪЛОНҲОИ МАКТАБ» (танҳо admin ва ёрдамчӣ менависанд)
-- ============================================================
create table if not exists public.announcements (
  id bigint generated always as identity primary key,
  body text not null default '',
  file_path text not null default '',
  file_name text not null default '',
  file_size int not null default 0,
  author uuid default auth.uid() references public.profiles (id) on delete set null,
  author_name text not null default 'Маъмурият',
  created_at timestamptz not null default now(),
  constraint announce_body_or_file
    check (char_length(body) <= 4000 and (body <> '' or file_path <> ''))
);

alter table public.announcements enable row level security;

drop policy if exists "announce_read" on public.announcements;
create policy "announce_read" on public.announcements
  for select to authenticated using (true);

drop policy if exists "announce_write" on public.announcements;
create policy "announce_write" on public.announcements
  for insert to authenticated with check (public.can_review_docs());

drop policy if exists "announce_delete" on public.announcements;
create policy "announce_delete" on public.announcements
  for delete to authenticated using (public.can_review_docs());

create or replace function public.announce_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.author := auth.uid();
  new.author_name := 'Маъмурият';
  new.created_at := now();
  return new;
end;
$$;

drop trigger if exists announce_guard on public.announcements;
create trigger announce_guard
  before insert on public.announcements
  for each row execute function public.announce_guard();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'announcements'
  ) then
    alter publication supabase_realtime add table public.announcements;
  end if;
end;
$$;

grant select, insert, delete on public.announcements to authenticated;

-- ============================================================
-- 3. STORAGE: chat-files
--   support/<id-и омӯзгор>/… — файлҳои «Мушовир» (омӯзгор ва маъмурият)
--   announce/… — файлҳои эълонҳо (ҳама мехонанд, маъмурият менависад)
-- ============================================================
insert into storage.buckets (id, name, public, file_size_limit)
values ('chat-files', 'chat-files', false, 20971520)
on conflict (id) do update set file_size_limit = excluded.file_size_limit;

drop policy if exists "chat_files_read" on storage.objects;
create policy "chat_files_read" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-files' and (
      (storage.foldername(name))[1] = 'announce'
      or ((storage.foldername(name))[1] = 'support'
          and ((storage.foldername(name))[2] = auth.uid()::text
               or public.can_review_docs()))
    )
  );

drop policy if exists "chat_files_insert" on storage.objects;
create policy "chat_files_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-files' and (
      ((storage.foldername(name))[1] = 'announce' and public.can_review_docs())
      or ((storage.foldername(name))[1] = 'support'
          and ((storage.foldername(name))[2] = auth.uid()::text
               or public.can_review_docs()))
    )
  );

drop policy if exists "chat_files_delete" on storage.objects;
create policy "chat_files_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'chat-files' and public.can_review_docs());
