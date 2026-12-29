// Simulation only. Verify a fresh, ad-specific installation signature. Vault
// authentication is never accepted here. Do not log payloads or headers.
const routes = new Map([
    ["GET ads/serve", "serve"], ["POST ads/impression", "impression"],
    ["POST ads/click", "click"], ["GET rewards/balance", "balance"],
    ["GET rewards/history", "history"], ["GET rewards/settings", "settings"],
    ["PATCH rewards/settings", "configure"],
]);
const uuid = s => typeof s === "string" && /^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/.test(s);
const unpack = s => Uint8Array.from(atob(s), char => char.charCodeAt(0));
const bytes = s => new TextEncoder().encode(s);
async function readBody(req) {
    if (req.method === "GET") return "";
    const reader = req.body.getReader();
    const buffer = new Uint8Array(1024);
    let size = 0;
    for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        if (size + value.byteLength > buffer.length) {
            await reader.cancel();
            return null;
        }
        buffer.set(value, size);
        size += value.byteLength;
    }
    return new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(buffer.subarray(0, size));
}
function valid(operation, body) {
    if (!body || typeof body !== "object" || Array.isArray(body)) return false;
    const keys = Object.keys(body).sort().join(",");
    if (operation === "configure") return keys === "ads,glow,rewards" &&
        Object.values(body).every(x => typeof x === "boolean") && (!body.glow || body.rewards) &&
        (!body.rewards || body.ads);
    if (operation === "click") return keys === "token" && uuid(body.token);
    if (operation === "impression") return keys === "duration,percent,token" &&
        uuid(body.token) && Number.isInteger(body.duration) && body.duration >= 250 && body.duration <= 120000 &&
        Number.isFinite(body.percent) && body.percent > 1 && body.percent <= 100;
    return keys === "";
}
export async function handle(req, origin, rpc) {
    const headers = { "Cache-Control": "no-store", "Access-Control-Allow-Origin": origin || "null",
        "Access-Control-Allow-Headers": "content-type,x-install,x-time,x-nonce,x-proof",
        "Access-Control-Allow-Methods": "GET,POST,PATCH,OPTIONS" };
    const fail = status => new Response(null, { status, headers });
    if (!origin || req.headers.get("origin") !== origin || req.headers.has("authorization")) return fail(403);
    if (req.method === "OPTIONS") return fail(204);
    const url = new URL(req.url);
    const path = url.pathname.match(/^\/(?:functions\/v1\/)?sponsorship\/(ads|rewards)\/[a-z]+$/);
    if (!path || url.search) return fail(404);
    const route = req.method + " " + url.pathname.split("/").slice(-2).join("/");
    const operation = routes.get(route);
    if (!operation) return fail(405);
    const nonce_id = req.headers.get("x-nonce");
    const time = req.headers.get("x-time");
    const install = req.headers.get("x-install");
    const proof = req.headers.get("x-proof");
    if (!uuid(nonce_id) || !/^\d{13}$/.test(time) || Math.abs(Date.now() - Number(time)) > 30000 ||
        !install || install.length > 96 || !proof || proof.length > 96) return fail(401);
    let actor, payload;
    try {
        const raw = await readBody(req);
        if (raw === null) return fail(413);
        payload = JSON.parse(raw || "{}");
        if (!valid(operation, payload)) return fail(400);
        const key = await crypto.subtle.importKey("raw", unpack(install),
            { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"]);
        const message = bytes([origin, route, time, nonce_id, raw].join("\n"));
        if (!await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, key, unpack(proof), message))
            return fail(401);
        const digest = await crypto.subtle.digest("SHA-256", unpack(install));
        actor = Array.from(new Uint8Array(digest), x => x.toString(16).padStart(2, "0")).join("");
    } catch { return fail(400); }
    try {
        const data = await rpc({ actor, operation, nonce_id, payload });
        return Response.json(data, { status: data?.error === "rate" ? 429 : data?.error ? 409 : 200, headers });
    } catch { return fail(503); }
}

// Private, direct-sponsor simulation protocol. An installation signature
// cannot authorize a settlement. No ExtAds integration is assumed here.
export async function handleReport(req, secret, reconcile) {
    const reply = status => new Response(null, { status, headers: { "Cache-Control": "no-store" } });
    const url = new URL(req.url);
    if (!secret || !/^[a-f0-9]{64}$/.test(secret) || url.search ||
        !/^\/(?:functions\/v1\/)?sponsorship\/provider\/report$/.test(url.pathname)) return reply(404);
    if (req.method !== "POST") return reply(405);
    if (["origin","authorization","x-install","x-proof"].some(name => req.headers.has(name))) return reply(403);
    const time = req.headers.get("x-report-time");
    const signature = req.headers.get("x-report-signature");
    if (!/^\d{13}$/.test(time) || Math.abs(Date.now() - Number(time)) > 30000 ||
        !/^[a-f0-9]{64}$/.test(signature)) return reply(401);
    const hex = s => Uint8Array.from(s.match(/../g), pair => parseInt(pair, 16));
    let body;
    try {
        const raw = await readBody(req);
        if (raw === null) return reply(413);
        const key = await crypto.subtle.importKey("raw", hex(secret),
            { name: "HMAC", hash: "SHA-256" }, false, ["verify"]);
        const message = bytes(["POST provider/report", time, raw].join("\n"));
        if (!await crypto.subtle.verify("HMAC", key, hex(signature), message)) return reply(401);
        body = JSON.parse(raw);
        if (Object.keys(body).sort().join(",") !== "grossMicros,impressionId,provider,status,token" ||
            body.provider !== "direct" || !uuid(body.token) || typeof body.impressionId !== "string" ||
            !/^[a-zA-Z0-9_-]{1,128}$/.test(body.impressionId) ||
            !Number.isSafeInteger(body.grossMicros) || body.grossMicros > 1000000 ||
            !(body.status === "confirmed" && body.grossMicros > 0 ||
              body.status === "reversed" && body.grossMicros === 0)) return reply(400);
    } catch { return reply(400); }
    try {
        const result = await reconcile({ receipt_token: body.token, source_provider: body.provider,
            impression_id: body.impressionId, decision: body.status, gross_micros: body.grossMicros });
        // No account details, balance or revenue split go back to the reporter.
        return reply(result?.error ? 409 : result?.status === body.status ? 204 : 503);
    } catch { return reply(503); }
}
