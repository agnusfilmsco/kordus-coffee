// Kórdus · avisos no celular (web push).
// GET              → chave pública para o aparelho se inscrever
// POST {acao:teste} → aviso de teste para a própria pessoa (exige login)
// POST {acao:mes}   → "Seu mês em café está pronto" (só o agendamento do banco, com o segredo)
// As chaves nascem aqui na primeira chamada e ficam em avisos_config, que ninguém lê pelo app.
import webpush from "npm:web-push@3.6.7";
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const URL_ = Deno.env.get("SUPABASE_URL")!;
const db = createClient(URL_, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const CORS = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "GET, POST, OPTIONS" };
const sai = (o: unknown, status = 200) => new Response(JSON.stringify(o), { status, headers: { ...CORS, "Content-Type": "application/json" } });
const MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"];

async function config() {
  const ler = async () => { const { data, error } = await db.from("avisos_config").select("*").eq("id", 1).single(); if (error) throw error; return data; };
  let c = await ler();
  if (!c.vapid_publica) {
    const k = webpush.generateVAPIDKeys();
    await db.from("avisos_config").update({ vapid_publica: k.publicKey, vapid_privada: k.privateKey }).eq("id", 1).is("vapid_publica", null);
    c = await ler();
  }
  return c;
}
type Ap = { endpoint: string; p256dh: string; auth: string };
async function enviar(c: any, a: Ap, msg: unknown, ttl: number) {
  try {
    const d = webpush.generateRequestDetails({ endpoint: a.endpoint, keys: { p256dh: a.p256dh, auth: a.auth } }, JSON.stringify(msg),
      { vapidDetails: { subject: "https://agnusfilmsco.github.io/kordus-coffee/", publicKey: c.vapid_publica, privateKey: c.vapid_privada }, TTL: ttl, urgency: "normal" });
    const { "Content-Length": _, ...headers } = d.headers as Record<string, string>;
    const r = await fetch(d.endpoint, { method: "POST", headers, body: d.body as BodyInit });
    if (r.status === 404 || r.status === 410) await db.from("avisos_aparelhos").delete().eq("endpoint", a.endpoint);
    if (!r.ok) console.error("push", new URL(a.endpoint).host, r.status, (await r.text()).slice(0, 200));
    return r.ok;
  } catch (e) { console.error("push", String(e)); return false; }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try {
    const c = await config();
    if (req.method === "GET") return sai({ chave: c.vapid_publica });
    if (req.method !== "POST") return sai({ erro: "método" }, 405);
    const b = await req.json().catch(() => ({}));

    if (b.acao === "teste") {
      const { data: { user } } = await db.auth.getUser((req.headers.get("Authorization") || "").replace(/^Bearer /, ""));
      if (!user) return sai({ erro: "entre na conta" }, 401);
      const { error } = await db.from("avisos_envios").insert({ user_id: user.id, chave: "teste-" + new Date().toISOString().slice(0, 16) });
      if (error) return sai({ erro: "espere um minuto" }, 429);
      const { data } = await db.from("avisos_aparelhos").select("endpoint,p256dh,auth").eq("user_id", user.id).eq("endpoint", String(b.endpoint || ""));
      if (!data?.length) return sai({ erro: "aparelho não encontrado" }, 404);
      const ok = await enviar(c, data[0], { titulo: "Avisos ligados", texto: "No fim do mês, seu resumo de café chega por aqui.", url: "./" }, 300);
      return sai({ ok }, ok ? 200 : 502);
    }

    if (b.acao === "mes") {
      if (req.headers.get("x-segredo") !== c.segredo) return sai({ erro: "sem acesso" }, 403);
      const [ano, mes] = new Intl.DateTimeFormat("en-CA", { timeZone: "America/Sao_Paulo", year: "numeric", month: "2-digit" }).format(new Date()).split("-");
      const { data, error } = await db.rpc("avisos_do_mes"); if (error) throw error;
      const por = new Map<string, Ap[]>(); for (const x of data || []) por.set(x.user_id, [...(por.get(x.user_id) || []), x]);
      const msg = { titulo: `Seu ${MESES[+mes - 1]} em café está pronto`, texto: "Veja o que você tomou, suas notas e o que ainda tem em casa.", url: `./?retro=${ano}-${mes}`, tag: "mes" };
      let pessoas = 0, enviados = 0;
      for (const [user_id, aps] of por) {
        const { error: ja } = await db.from("avisos_envios").insert({ user_id, chave: `mes-${ano}-${mes}` }); if (ja) continue;
        pessoas++; const r = await Promise.all(aps.map((a) => enviar(c, a, msg, 172800))); enviados += r.filter(Boolean).length;
      }
      return sai({ pessoas, enviados });
    }
    return sai({ erro: "ação" }, 400);
  } catch (e) { console.error(String((e as Error)?.message || e)); return sai({ erro: "falhou" }, 500); }
});
