# Sponsorship simulation API

This is a disabled, first-party simulation in the existing Supabase project layout. No network integration or payout provider is enabled. The development extension runs its mock independently. Do not apply this migration to a production vault project for testing.

Use an isolated local Supabase stack or disposable staging project. Review migrations/20261215153158_sponsorship.sql first. Apply it once to that database. The fixture in tests/sponsorship.sql runs inside a rollback and seeds no persistent campaigns. For a persistent simulation create a reviewed advertiser, campaign and static creative as the database owner. Only the exact demo URLs are permitted. No remote image or executable content is used by the extension mock.

Set SPONSORSHIP_MODE to simulation and SPONSORSHIP_EXTENSION_ORIGIN to the exact test extension origin only in the isolated function environment. The default is disabled. Supabase injects the server URL and service-role key. Never copy the service key into extension configuration. The function rejects Authorization headers and verifies an independent signature in place of a vault JWT. Review the project's gateway behavior before deployment. The server role has broad rights outside this private schema. Prefer a separate project and a least-privilege service identity before real trials.

## Request contract

Prefix paths with /functions/v1/sponsorship. No query parameters or redirects are supported.

| Method | Path | Body or result |
| --- | --- | --- |
| GET | /ads/serve | Eligible creative and single-use ticket or null |
| POST | /ads/impression | token, observed percent and elapsed whole milliseconds in duration. Returns pending and a reward estimate. |
| POST | /ads/click | token only, at most one click per ticket |
| GET | /rewards/balance | available, pending, lifetime in USD micros and eligible=false |
| GET | /rewards/history | Last 50 accepted views with current status, provider, placement and ordered ledger entries |
| GET | /rewards/settings | ads, rewards and glow |
| PATCH | /rewards/settings | All three boolean preferences. Disabling ads also requires rewards and glow off. |

Generate a separate non-extractable ECDSA P-256 key per simulation installation. The x-install header is the base64 raw public point. Send x-time in Unix milliseconds and x-nonce as a fresh random lowercase UUID. Sign the origin, uppercase method plus a space and relative route without a leading slash, timestamp, nonce and exact UTF-8 body, separated by line feeds. GET has an empty body. Use SHA-256 and base64 raw r || s for x-proof. A 30-second clock window applies. See sponsor/transport.js in the extension source for the adapter. Neither distribution includes the transport. Losing the installation key loses access to that simulation account.

The handler whitelists routes and fields and derives an independent account ID from the public key. The public RPC uses invoker privileges. End users have no schema access, RPC execute grants or RLS policies. Access defaults to denial. See [Supabase Data API security](https://supabase.com/docs/guides/api/securing-your-api). The service-role-only operation is one database transaction. It serializes per account, then locks the campaign before final budget validation. Duplicate accepted tickets return a duplicate status with no additional entry. Retrying after response loss requires a new signed nonce with the same ticket.

The default minimum is strictly above 70% for at least 1,000 ms. The popup measures only after the sandbox reports a successful render. The server checks the campaign rule, elapsed time since issue, consent, frequency limits and available budget. The installation may submit only the ticket and measurements. The server binds the account, direct provider, native-popup placement and price at issue. No network receives a second impression request.

## Independent reports

The following protocol belongs only to the direct sponsorship simulation. No third-party SDK or reporting API is connected.

Keep SPONSORSHIP_REPORT_KEY empty to disable reports. To simulate a trusted reporter, provision an independent 32-byte random key as 64 lowercase hex digits in the function and the server-side test reporter. Do not reuse the installation key, service-role key, vault credentials or any secret in the browser. The report route rejects Origin, Authorization and installation authentication headers.

Send a server-to-server POST to `/functions/v1/sponsorship/provider/report` with an exact UTF-8 JSON body of at most 1,024 bytes. Replace the token with the ticket for an accepted view.

```json
{
  "provider": "direct",
  "token": "11111111-1111-4111-8111-111111111111",
  "impressionId": "imp_123",
  "status": "confirmed",
  "grossMicros": 3000
}
```

Set `x-report-time` to Unix milliseconds within 30 seconds. Compute HMAC-SHA-256 using the decoded key over the UTF-8 bytes of `POST provider/report`, one line feed, the exact timestamp, one line feed and the unmodified request body. Set `x-report-signature` to the lowercase hex digest. Success returns 204 with no wallet information. Conflicts return 409. A report arriving before its matching pending view must be retried. Use the same ticket, provider and impression ID when retrying. Refresh the signed timestamp as needed. For a rejection or chargeback, supply `"status": "reversed"` and `"grossMicros": 0`. A reversal is final.

From `priv-website/supabase`, run `node --test tests/handler.test.mjs` and `bash tests/run.sh` with local PostgreSQL tools. With both repositories and Node 24, use `WITH_EXTENSION=1 bash tests/run.sh` for the SQL suite plus an offline round trip through the signed extension adapter, Edge entry point, signed reporter and PostgreSQL. The test substitutes a local SQL adapter for the Data API and uses a disposable socket-only cluster.

## Accounting and production gaps

All money is integer USD millionths. CPM must be divisible by 1,000. A 3,000,000 micro CPM yields 3,000 micros per verified impression. The default 4,000 basis points gives 1,200 to a participating user and 1,800 to the publisher. With rewards off, the publisher receives all 3,000 and the wallet receives no entry. Truncation remainder stays with the publisher. The default server daily maximum is 100,000 micros per installation. Daily caps use UTC. The mock uses a rolling 24-hour window. A single open ticket, minimum inter-serve delay, campaign cooldown, per-minute request limit, expiry, nonce uniqueness and spend guards limit repeated opens.

Accepting a view reserves the quoted gross and appends a pending estimate for an eligible user. Pending amounts are excluded from both available and lifetime totals. The reservation remains open until a trusted report arrives. There is no automatic approval or expiration of pending rewards.

The report processor calls `sponsorship_reconcile` under the service role. It locks the ticket and binds a unique provider and impression ID pair, even for a rejection. A confirmation must match the fixed price exactly. The transaction moves the reservation to spend, records gross, user and publisher amounts and appends the confirmed reward. A reversal releases the reservation or refunds spend and removes the credit. The latest ledger entry determines balances. Identical retries have no effect. A future payout processor would reserve confirmed lots under lock, use an idempotent transfer ID and append withdrawn only after settlement.

Client focus and visibility can be fabricated. A signed installation can also be replaced. This is insufficient proof of paid impressions or unique people. A live provider would need its own verified reporting contract, permission for rewards and an agreed process for disputed, unmatched or overdue reports. Add fraud monitoring, gateway rate limits and anti-Sybil controls before any live use. Define privacy-preserving deletion and retention, prune expired unused tickets and nonces outside the replay window, reconcile billing and review operational logging. No production credentials, deployment or scheduled cleanup are provided.
