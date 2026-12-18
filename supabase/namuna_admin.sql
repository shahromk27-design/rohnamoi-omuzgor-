-- supabase/namuna_admin.sql
-- Панели идораи «Намунаҳо»: админ ёрдамчӣ (editor) таъин мекунад ё бекор мекунад.
-- Пас аз namuna_docs.sql як маротиба дар Supabase → SQL Editor иҷро кунед.

-- Нақши корбарро танҳо admin иваз мекунад: teacher ↔ editor.
-- Admin ва director-ро ин функсия иваз намекунад.
create or replace function public.set_user_role(p_username text, p_role text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Танҳо admin нақш таъин мекунад' using errcode = '42501';
  end if;
  if p_role not in ('teacher', 'editor') then
    raise exception 'Нақши нодуруст' using errcode = '22023';
  end if;
  update public.profiles
     set role = p_role
   where username = lower(trim(p_username))
     and role in ('teacher', 'editor');
  if not found then
    raise exception 'Корбар ёфт нашуд' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_user_role(text, text) from public;
grant execute on function public.set_user_role(text, text) to authenticated;
