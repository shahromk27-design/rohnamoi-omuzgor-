-- supabase/namuna_kinds.sql
-- Намунаҳо акнун Word (.docx, .doc), Excel (.xlsx, .xls) ва PDF-ро қабул мекунанд.
-- Ҳадди як файл: 50 МБ (ҳадди нақшаи ройгони Supabase).
-- Пас аз namuna_docs.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

alter table public.doc_templates drop constraint if exists doc_templates_kind_check;
alter table public.doc_templates
  add constraint doc_templates_kind_check
  check (kind in ('docx', 'doc', 'xlsx', 'xls', 'pdf'));

alter table public.user_docs drop constraint if exists user_docs_kind_check;
alter table public.user_docs
  add constraint user_docs_kind_check
  check (kind in ('docx', 'doc', 'xlsx', 'xls', 'pdf'));

update storage.buckets
   set file_size_limit = 52428800
 where id in ('templates', 'user-docs');
