// supabase/functions/ai/index.ts
// МТИТР AI: дархостро ба OpenAI мефиристад. Калиди OpenAI танҳо дар Supabase Secrets аст.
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

const DEFAULT_SYSTEM =
  "Ту МТИТР AI — ёвари омӯзгорони мактабҳои Тоҷикистон ҳастӣ. " +
  "Ба забони тоҷикӣ (алифбои кириллӣ), возеҳ ва кӯтоҳ ҷавоб деҳ. " +
  "Агар маълумот дақиқ набошад, инро бигӯ ва далел насоз.";

type Msg = { role: "user" | "assistant"; content: string };

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Танҳо POST." }, 405);

  // 1) Корбар бояд ворид шуда бошад
  const auth = req.headers.get("Authorization") ?? "";
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, publishableKey(), {
    global: { headers: { Authorization: auth } },
  });
  const { data: userData } = await supabase.auth.getUser();
  if (!userData?.user) return json({ error: "Аввал ворид шавед." }, 401);

  // 2) Ҳадди рӯзона (ҳимояи пули ҳисоби OpenAI)
  const { data: allowed, error: quotaError } = await supabase.rpc("ai_take_quota");
  if (quotaError) return json({ error: "Хатои база: " + quotaError.message }, 500);
  if (allowed !== true) {
    return json({ error: "Ҳадди саволҳои имрӯза тамом шуд. Пагоҳ боз кӯшиш кунед." }, 429);
  }

  // 3) Паёмҳо
  const body = await req.json().catch(() => ({}));
  const system = typeof body.system === "string" && body.system.trim()
    ? body.system.slice(0, 3000)
    : DEFAULT_SYSTEM;
  let messages: Msg[] = [];
  if (Array.isArray(body.messages)) {
    messages = body.messages
      .filter((m: Msg) => (m?.role === "user" || m?.role === "assistant") && typeof m.content === "string")
      .slice(-14)
      .map((m: Msg) => ({ role: m.role, content: m.content.slice(0, 4000) }));
  } else if (typeof body.prompt === "string") {
    messages = [{ role: "user", content: body.prompt.slice(0, 8000) }];
  }
  if (messages.length === 0) return json({ error: "Савол холӣ аст." }, 400);

  // 4) OpenAI
  const key = Deno.env.get("OPENAI_API_KEY");
  if (!key) return json({ error: "Калиди OpenAI дар Supabase Secrets гузошта нашудааст." }, 503);
  const model = Deno.env.get("OPENAI_MODEL") || "gpt-6-luna";

  const res = await fetch("https://api.openai.com/v1/chat/completions", {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      model,
      messages: [{ role: "system", content: system }, ...messages],
      max_completion_tokens: 4000,
    }),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const msg = data?.error?.message ?? `HTTP ${res.status}`;
    const status = res.status === 401 ? 503 : res.status === 429 ? 429 : 502;
    const text = res.status === 401
      ? "Калиди OpenAI нодуруст аст."
      : res.status === 429
      ? "OpenAI банд аст ё маблағи ҳисоб тамом шудааст."
      : "OpenAI ҷавоб надод: " + msg;
    return json({ error: text }, status);
  }
  const text = (data?.choices?.[0]?.message?.content ?? "").trim();
  if (!text) return json({ error: "МТИТР AI ҷавоб надод. Боз кӯшиш кунед." }, 502);
  return json({ text, model });
});
