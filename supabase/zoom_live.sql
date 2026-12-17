-- supabase/zoom_live.sql
-- Барои сохтан ва оғози худкори вохӯриҳои Zoom аз дохили барнома.
-- Баъд аз live_lessons.sql як маротиба дар SQL Editor иҷро кунед.

alter table public.live_lessons add column if not exists zoom_meeting_id text not null default '';
alter table public.live_lessons add column if not exists started_at timestamptz;
alter table public.live_lessons add column if not exists settings jsonb not null default '{}'::jsonb;
