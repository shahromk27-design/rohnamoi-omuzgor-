-- supabase/support_chat.sql
-- «Мушовири барнома»: гуфтугӯи ҳар омӯзгор бо маъмурият (admin ва ёрдамчиён).
-- Пас аз namuna_docs.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

create table if not exists public.support_messages (
  id bigint generated always as identity primary key,
  teacher uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  teacher_name text not null default '',
  teacher_school text not null default '',
  sender uuid default auth.uid() references public.profiles (id) on delete set null,
  sender_name text not null default '',
  from_admin boolean not null default false,
  body text not null check (char_length(body) between 1 and 4000),
  read_by_teacher boolean not null default false,
  read_by_admin boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists support_teacher_time
  on public.support_messages (teacher, created_at);

alter table public.support_messages enable row level security;

-- Омӯзгор танҳо гуфтугӯи худро мебинад ва менависад
drop policy if exists "support_teacher" on public.support_messages;
create policy "support_teacher" on public.support_messages
  for select to authenticated
  using (teacher = auth.uid() or public.can_review_docs());

drop policy if exists "support_insert" on public.support_messages;
create policy "support_insert" on public.support_messages
  for insert to authenticated
  with check (teacher = auth.uid() or public.can_review_docs());

drop policy if exists "support_update" on public.support_messages;
create policy "support_update" on public.support_messages
  for update to authenticated
  using (teacher = auth.uid() or public.can_review_docs())
  with check (teacher = auth.uid() or public.can_review_docs());

-- Ном, мактаб, фиристанда ва «аз маъмурият»-ро сервер худаш мегузорад.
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

  -- Навсозӣ: танҳо нишонаҳои «хонда шуд» иваз мешаванд
  new.teacher := old.teacher;
  new.teacher_name := old.teacher_name;
  new.teacher_school := old.teacher_school;
  new.sender := old.sender;
  new.sender_name := old.sender_name;
  new.from_admin := old.from_admin;
  new.body := old.body;
  new.created_at := old.created_at;
  if auth.uid() = old.teacher then
    new.read_by_admin := old.read_by_admin;
  else
    new.read_by_teacher := old.read_by_teacher;
  end if;
  return new;
end;
$$;

drop trigger if exists support_guard on public.support_messages;
create trigger support_guard
  before insert or update on public.support_messages
  for each row execute function public.support_guard();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'support_messages'
  ) then
    alter publication supabase_realtime add table public.support_messages;
  end if;
end;
$$;

grant select, insert, update on public.support_messages to authenticated;
grant usage, select on sequence public.support_messages_id_seq to authenticated;
