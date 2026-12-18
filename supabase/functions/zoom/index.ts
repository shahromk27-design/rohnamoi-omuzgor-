// supabase/functions/zoom/index.ts
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

function publishableKey(): string {
  const legacy = Deno.env.get("SUPABASE_ANON_KEY");
  if (legacy) return legacy;
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}") as Record<string, string>;
    return keys["default"] ?? Object.values(keys)[0] ?? "";
  } catch {
    return "";
  }
}

class HttpError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

async function zoomToken(): Promise<string> {
  const accountId = Deno.env.get("ZOOM_ACCOUNT_ID");
  const clientId = Deno.env.get("ZOOM_CLIENT_ID");
  const secret = Deno.env.get("ZOOM_CLIENT_SECRET");
  if (!accountId || !clientId || !secret) {
    throw new HttpError(500, "Калидҳои Zoom дар Secrets гузошта нашудаанд.");
  }
  const res = await fetch(
    `https://zoom.us/oauth/token?grant_type=account_credentials&account_id=${encodeURIComponent(accountId)}`,
    { method: "POST", headers: { Authorization: "Basic " + btoa(`${clientId}:${secret}`) } },
  );
  const data = await res.json();
  if (!res.ok || !data.access_token) {
    throw new HttpError(502, "Zoom иҷозат надод: " + (data.reason ?? data.error ?? res.status));
  }
  return data.access_token as string;
}

async function zoom(token: string, method: string, path: string, body?: unknown) {
  const res = await fetch(`https://api.zoom.us/v2${path}`, {
    method,
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (res.status === 204) return {};
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new HttpError(res.status === 404 ? 404 : 502, "Zoom: " + (data.message ?? res.status));
  }
  return data;
}

type Settings = {
  waiting_room?: boolean;
  join_before_host?: boolean;
  mute_upon_entry?: boolean;
  host_video?: boolean;
  participant_video?: boolean;
  local_recording?: boolean;
};

function meetingBody(b: Record<string, unknown>) {
  const s = (b.settings ?? {}) as Settings;
  return {
    topic: String(b.title ?? "Дарси зинда").slice(0, 200),
    type: 2,
    start_time: String(b.starts_at),
    duration: Math.min(Math.max(Number(b.minutes ?? 40), 5), 600),
    timezone: "Asia/Dushanbe",
    agenda: String(b.description ?? "").slice(0, 2000),
    settings: {
      waiting_room: s.waiting_room ?? true,
      join_before_host: s.join_before_host ?? false,
      mute_upon_entry: s.mute_upon_entry ?? true,
      host_video: s.host_video ?? true,
      participant_video: s.participant_video ?? false,
      auto_recording: s.local_recording ? "local" : "none",
      approval_type: 2,
      audio: "both",
    },
  };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      publishableKey(),
      { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
    );
    const { data: auth } = await supabase.auth.getUser();
    if (!auth.user) throw new HttpError(401, "Аввал ба барнома ворид шавед.");
    const { data: canHost } = await supabase.rpc("can_host_live");
    if (canHost !== true) throw new HttpError(403, "Танҳо admin ё director дарс идора мекунад.");

    const body = await req.json() as Record<string, unknown>;
    const token = await zoomToken();

    switch (body.action) {
      case "create": {
        const m = await zoom(token, "POST", "/users/me/meetings", meetingBody(body));
        const { data, error } = await supabase.from("live_lessons").insert({
          title: body.title,
          description: body.description ?? "",
          zoom_link: m.join_url,
          passcode: m.password ?? "",
          starts_at: body.starts_at,
          minutes: body.minutes ?? 40,
          audience: body.audience ?? "Ҳама",
          host: body.host ?? "",
          zoom_meeting_id: String(m.id),
          settings: body.settings ?? {},
        }).select().single();
        if (error) {
          await zoom(token, "DELETE", `/meetings/${m.id}`).catch(() => {});
          throw new HttpError(400, error.message);
        }
        return json({ lesson: data });
      }
      case "update": {
        const { data: row, error } = await supabase.from("live_lessons")
          .select("zoom_meeting_id").eq("id", body.id).single();
        if (error || !row) throw new HttpError(404, "Дарс ёфт нашуд.");
        if (row.zoom_meeting_id) {
          await zoom(token, "PATCH", `/meetings/${row.zoom_meeting_id}`, meetingBody(body));
        }
        const { data, error: upErr } = await supabase.from("live_lessons").update({
          title: body.title,
          description: body.description ?? "",
          starts_at: body.starts_at,
          minutes: body.minutes ?? 40,
          audience: body.audience ?? "Ҳама",
          host: body.host ?? "",
          settings: body.settings ?? {},
        }).eq("id", body.id).select().single();
        if (upErr) throw new HttpError(400, upErr.message);
        return json({ lesson: data });
      }
      case "start": {
        const { data: row, error } = await supabase.from("live_lessons")
          .select("zoom_meeting_id").eq("id", body.id).single();
        if (error || !row?.zoom_meeting_id) throw new HttpError(404, "Ин дарс вохӯрии худкори Zoom надорад.");
        const m = await zoom(token, "GET", `/meetings/${row.zoom_meeting_id}`);
        await supabase.from("live_lessons").update({ started_at: new Date().toISOString() }).eq("id", body.id);
        return json({ start_url: m.start_url, meeting_id: String(m.id) });
      }
      case "delete": {
        const { data: row } = await supabase.from("live_lessons")
          .select("zoom_meeting_id").eq("id", body.id).single();
        if (row?.zoom_meeting_id) {
          await zoom(token, "DELETE", `/meetings/${row.zoom_meeting_id}`).catch(() => {});
        }
        const { error } = await supabase.from("live_lessons").delete().eq("id", body.id);
        if (error) throw new HttpError(400, error.message);
        return json({ ok: true });
      }
      case "test": {
        const me = await zoom(token, "GET", "/users/me");
        return json({ ok: true, email: me.email, type: me.type });
      }
      default:
        throw new HttpError(400, "Амали номаълум.");
    }
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    return json({ error: e instanceof Error ? e.message : String(e) }, status);
  }
});
