import { test } from "node:test";
import assert from "node:assert/strict";
import { createHmac, randomBytes } from "node:crypto";
import { handle, handleReport } from "../functions/sponsorship/handler.js";

const origin = "chrome-extension://" + "a".repeat(32);
const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, false, ["sign", "verify"]);
const encode = buffer => Buffer.from(buffer).toString("base64");
const install = encode(await crypto.subtle.exportKey("raw", pair.publicKey));
async function request(route, payload, tamper = {}) {
    const [method, path] = route.split(" ");
    const time = String(Date.now()), nonce = crypto.randomUUID();
    const body = JSON.stringify(payload);
    const proof = encode(await crypto.subtle.sign({name:"ECDSA",hash:"SHA-256"}, pair.privateKey,
        Buffer.from([origin,route,time,nonce,body || ""].join("\n"))));
    return new Request("https://example.org/sponsorship/" + path, {method,body,headers:{
        origin,"x-install":install,"x-time":time,"x-nonce":nonce,"x-proof":proof,...tamper
    }});
}
test("only correctly signed, narrowly scoped requests reach the RPC", async () => {
    const token = crypto.randomUUID();
    const seen = [];
    for (const [route, body] of [
        ["GET ads/serve"],["POST ads/impression",{token,percent:70.01,duration:1000}],
        ["POST ads/click",{token}],["GET rewards/balance"],["GET rewards/history"],
        ["GET rewards/settings"],["PATCH rewards/settings",{ads:true,rewards:false,glow:false}],
    ]) {
        const res = await handle(await request(route,body),origin,async args => {
            assert.match(args.actor,/^[a-f0-9]{64}$/);
            assert.deepEqual(args.payload,body || {});
            seen.push(args.operation);
            return {};
        });
        assert.equal(res.status,200);
    }
    assert.deepEqual(seen,["serve","impression","click","balance","history","settings","configure"]);
    for (const req of [
        await request("POST ads/impression",{token,percent:90,duration:1000,reward:100000}),
        await request("POST ads/impression",{token,percent:90,duration:1000,status:"confirmed"}),
        await request("POST ads/impression",{token,percent:90,duration:1000,impressionId:"imp_1"}),
        await request("POST ads/impression",{token,percent:"90",duration:1000}),
        await request("POST provider/report",{token,provider:"direct",impressionId:"imp_1",grossMicros:3000,status:"confirmed"}),
        await request("PATCH rewards/settings",{balance:123}),
        await request("GET ads/serve",undefined,{origin:"https://invalid.example"}),
        await request("GET ads/serve",undefined,{"x-proof":install}),
        await request("GET ads/serve",undefined,{authorization:"Bearer invalid"}),
    ]) {
        let called = false;
        const response = await handle(req,origin,() => { called=true; });
        assert.ok(response.status >= 400);
        assert.equal(called,false);
    }
});

const key = randomBytes(32);
const secret = key.toString("hex");
const report = { token:crypto.randomUUID(), provider:"direct", impressionId:"imp_1", grossMicros:3000, status:"confirmed" };
function signedReport(payload, { time = Date.now(), path = "provider/report", headers = {}, raw } = {}) {
    const body = JSON.stringify(payload);
    const signature = createHmac("sha256", key).update(["POST provider/report", time, body].join("\n")).digest("hex");
    return new Request("https://example.org/functions/v1/sponsorship/" + path, {
        method:"POST", body:raw ?? body, headers:{
            "x-report-time":String(time), "x-report-signature":signature, ...headers,
        },
    });
}
test("the separate report key authorizes a receipt or reversal without revealing the wallet", async () => {
    for (const event of [report, { ...report, status:"reversed", grossMicros:0 }]) {
        const response = await handleReport(signedReport(event), secret, async args => {
            assert.deepEqual(args, {receipt_token:event.token, source_provider:"direct", impression_id:"imp_1",
                decision:event.status, gross_micros:event.grossMicros});
            return {status:event.status, reward:1200};
        });
        assert.equal(response.status, 204);
        assert.equal(response.headers.get("Access-Control-Allow-Origin"), null);
        assert.equal(await response.text(), "");
    }
    assert.equal((await handleReport(signedReport(report), secret, async () => ({error:"conflict"}))).status,409);
    assert.equal((await handleReport(signedReport(report), secret, async () => {throw Error();})).status,503);
});
test("extension signatures, altered, expired or invalid receipts never reach reconciliation", async () => {
    let calls = 0;
    const denied = async (req, status, credential = secret) => {
        const res = await handleReport(req, credential, () => { calls++; });
        assert.equal(res.status, status);
    };
    await denied(signedReport(report), 404, "");
    await denied(signedReport(report), 401, randomBytes(32).toString("hex"));
    await denied(await request("POST provider/report", report), 403);
    await denied(signedReport(report, {headers:{origin}}), 403);
    await denied(signedReport(report, {path:"provider/report?track=a"}), 404);
    await denied(signedReport(report, {time:Date.now()-60000}), 401);
    await denied(signedReport(report, {raw:JSON.stringify({...report,token:crypto.randomUUID()})}), 401);
    await denied(signedReport(report, {raw:"x".repeat(1025)}), 413);
    for (const bad of [{token:""}, {provider:"extads"}, {status:"pending"}, {impressionId:"invalid/id"},
        {impressionId:["imp_1"]}, {grossMicros:0}, {grossMicros:1.5}, {status:"reversed"}, {reward:1000},
        {placement:"other"}, {actor:"another-account"}]) {
        await denied(signedReport({...report,...bad}), 400);
    }
    assert.equal(calls, 0);
});
