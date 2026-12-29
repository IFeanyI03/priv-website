import { handle, handleReport } from "./handler.js";

Deno.serve((req: Request) => {
    const origin = Deno.env.get("SPONSORSHIP_EXTENSION_ORIGIN");
    if (Deno.env.get("SPONSORSHIP_MODE") !== "simulation" ||
        !origin || !/^chrome-extension:\/\/[a-p]{32}$/.test(origin)) {
        return new Response(null, { status: 404 });
    }
    async function rpc(name: "sponsorship_request" | "sponsorship_reconcile", body: object) {
        const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
        if (!key) throw Error("Unavailable");
        const response = await fetch(Deno.env.get("SUPABASE_URL") + "/rest/v1/rpc/" + name, {
            method: "POST", redirect: "error",
            headers: { "Content-Type": "application/json", apikey: key, Authorization: "Bearer " + key },
            body: JSON.stringify(body),
        });
        if (!response.ok) throw Error("Unavailable");
        return response.json();
    }
    if (new URL(req.url).pathname.endsWith("/provider/report")) {
        return handleReport(req, Deno.env.get("SPONSORSHIP_REPORT_KEY"),
            (body: object) => rpc("sponsorship_reconcile", body));
    }
    return handle(req, origin, (body: object) => rpc("sponsorship_request", body));
});
