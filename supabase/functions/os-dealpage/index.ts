// os-dealpage: the public deal page for a house Destiny Acquisitions is selling (dispositions). GET ?t=<token> (a deal), ?p=<token> (a buyer's plan)
// or ?c=<token> (a sponsor-program member's credit plan) returns
// only what buyers and co-signers should see: town, price, terms, rent, specs, the summary and photos (short-lived links).
// A page exists only while the house is being marketed and the record has data.deal_page_token. Self-contained.
import postgres from "npm:postgres@3.4.5";

const sql = postgres(Deno.env.get("SUPABASE_DB_URL")!, { prepare: false, max: 2, idle_timeout: 20 });
const BASE = Deno.env.get("SUPABASE_URL")!;
const KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const CORS = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "content-type", "Access-Control-Allow-Methods": "GET, OPTIONS" };
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...CORS, "content-type": "application/json", "cache-control": "no-store" } });
const SHOWN = ["under contract", "marketing", "buyer committed", "co-signer signed"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
  const u = new URL(req.url);
  const ct = u.searchParams.get("c")?.trim() ?? "";
  if (ct) {
    // A sponsor-program member's credit-building plan (free education; they do every step themselves).
    if (!/^[a-f0-9]{24,64}$/.test(ct)) return json({ error: "This plan isn't available." }, 404);
    const [m] = await sql`select r.title, r.status, r.data, bz.name as biz from os.records r join os.businesses bz on bz.id = r.business_id and bz.status <> 'archived'
      where r.type = 'sponsor' and r.status <> 'inactive' and r.data->>'credit_token' = ${ct}`;
    if (!m) return json({ error: "This plan isn't available." }, 404);
    const d = m.data ?? {}, g = (k: string) => (d[k] === "" || d[k] == null ? null : d[k]);
    return json({ business: m.biz, status: m.status, name: String(m.title ?? "").split(" ")[0], score_start: g("score_start"), score_now: g("score_now"),
      score_target: g("score_target"), target_date: g("target_date"), next_checkin: g("next_checkin"),
      steps: Array.isArray(d.credit_steps) ? d.credit_steps.slice(0, 15) : [], updated: g("credit_updated") });
  }
  const pt = u.searchParams.get("p")?.trim() ?? "";
  if (pt) {
    // A buyer's plan until refinance: what to set aside each month until the second rental covers the first house.
    if (!/^[a-f0-9]{24,64}$/.test(pt)) return json({ error: "This plan isn't available." }, 404);
    const [b] = await sql`select r.title, r.data, bz.name as biz from os.records r join os.businesses bz on bz.id = r.business_id and bz.status <> 'archived'
      where r.type = 'buyer' and r.data->>'plan_token' = ${pt}`;
    if (!b) return json({ error: "This plan isn't available." }, 404);
    const d = b.data ?? {}, g = (k: string) => (d[k] === "" || d[k] == null ? null : d[k]);
    return json({ business: b.biz, name: String(b.title ?? "").split(" ")[0], monthly_gap: g("plan_monthly_gap"), second_rental_cash_flow: g("plan_second_rental_cash_flow"),
      months_to_second: g("plan_months_to_second"), refi_date: g("plan_refi_date"), reserve_needed: g("plan_reserve_needed"),
      monthly_set_aside: g("plan_monthly_set_aside"), steps: Array.isArray(d.plan_steps) ? d.plan_steps.slice(0, 12) : [], updated: g("plan_updated") });
  }
  const t = u.searchParams.get("t")?.trim() ?? "";
  if (!/^[a-f0-9]{24,64}$/.test(t)) return json({ error: "This deal isn't available." }, 404);
  const [r] = await sql`select r.id, r.business_id, r.status, r.title, r.data, b.name as biz,
      c.config->'owner'->>'email' as owner_email
    from os.records r join os.businesses b on b.id = r.business_id and b.status <> 'archived'
    left join os.business_config c on c.business_id = b.id and c.active
    where r.type = 'property' and r.data->>'deal_page_token' = ${t}`;
  if (!r || !SHOWN.includes(r.status)) return json({ error: "This deal isn't available any more." }, 404);
  const d = r.data ?? {};
  const ids = (Array.isArray(d.photo_ids) ? d.photo_ids : []).map(Number).filter(Number.isFinite).slice(0, 20);
  let photos: string[] = [];
  if (ids.length) {
    const rows = await sql`select id, path from os.media where business_id = ${r.business_id} and kind = 'photo' and status = 'ready' and id = any(${sql.array(ids)}::bigint[])`;
    const s = await fetch(`${BASE}/storage/v1/object/sign/media`, { method: "POST", headers: { Authorization: `Bearer ${KEY}`, apikey: KEY, "content-type": "application/json" },
      body: JSON.stringify({ paths: rows.map((x: any) => x.path), expiresIn: 6 * 3600 }) });
    const signed = await s.json().catch(() => []);
    const byPath = Object.fromEntries((Array.isArray(signed) ? signed : []).filter((x: any) => x.signedURL).map((x: any) => [x.path, `${BASE}/storage/v1${x.signedURL}`]));
    const byId = new Map(rows.map((x: any) => [Number(x.id), byPath[x.path]]));
    photos = ids.map((i: number) => byId.get(i)).filter(Boolean) as string[];
  }
  const town = String(r.title ?? "").split(",").slice(1).join(",").trim() || String(r.title ?? "");
  const pick = (k: string) => (d[k] === "" || d[k] == null ? null : d[k]);
  return json({
    business: r.biz, status: r.status, town, address: pick("public_address"),
    price: pick("dispo_price"), terms: pick("dispo_terms"), summary: pick("deal_summary"),
    rent: pick("rent"), beds: pick("beds"), baths: pick("baths"), sqft: pick("sqft"),
    photos, contact: pick("dispo_contact") ?? r.owner_email ?? null,
  });
});
