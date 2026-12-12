# Chai Subscription Platform: Version 1 architecture plan (Stage 1)

Status: **draft for owner confirmation**. Nothing below Stage 2 is built until the
defaults in section 9 and the decisions in section 10 are confirmed.

---

## 1. What the existing repository contains

| Item | What it is | Action |
|---|---|---|
| `contracts/`, `scripts/`, `ignition/`, `test/Lock.js`, `hardhat.config.js`, `.openzeppelin/`, `contract.txt`, `proxiedContract.txt` | A 2024 Hardhat project that deploys a "hello message" contract to the Swisstronik testnet | **Left untouched** |
| `dtt.sh`, `loader.sh` | Setup scripts for that project. `dtt.sh` downloads and runs a third-party script from GitHub and asks for a wallet private key | Left untouched (see note) |
| `package.json` / `package-lock.json` (root) | Hardhat dependencies | Left untouched |
| `README.md` | One line (`# dtt`) | Gets a short pointer to `chai/` later |

None of this code is related to the chai platform, and none of it can be reused.
The safest choice is to build the new app in its own folder, **`chai/`**, with its
own `package.json`. That way no existing file is overwritten and the two projects
never share dependencies.

> Security note (not part of the chai work): `dtt.sh` pipes a script from a third-party
> GitHub account straight into the shell and writes a private key to `.env`. `.env` is
> gitignored, so no key is committed. Don't run that script on a machine that holds anything
> valuable.

---

## 2. Technology stack

| Layer | Choice | Why |
|---|---|---|
| Framework | **Next.js 16** (App Router, TypeScript, Route Handlers for the API) | One deployable unit for the website, the API, the staff screen and the admin area. No microservices. |
| Styling | **Tailwind CSS 4** | Fast, consistent, mobile-first. No component-kit lock-in. |
| Database | **PostgreSQL 16** | Required. Partial unique indexes, CHECK constraints, row locks and triggers do the hard work. |
| DB access | **Drizzle ORM** + **`pg`** driver. Migrations are plain, reviewable `.sql` files | Typed queries, explicit `SELECT … FOR UPDATE`, and no hidden ORM behaviour around transactions. |
| Validation | **Zod** on every request body and query string | One schema per endpoint, enforced on the server. |
| Time zones | **Luxon** (`Asia/Kolkata`) | IST is fixed at +05:30, but a real tz library prevents silent errors. All storage is UTC `timestamptz`. |
| Hashing | **argon2id** for staff and admin passwords. **HMAC-SHA256 with a server secret** for OTP codes (short-lived, so this is fast enough and safe) | Section 12: no plain-text OTPs or passwords. |
| QR | `qrcode` (generates the static stall QR as SVG/PNG) | One small dependency, used only for the printable QR page. |
| CSV | Hand-written streaming CSV encoder | No extra dependency is needed. |
| Tests | **Vitest** (unit and integration against a real Postgres) + **Playwright** (end-to-end smoke tests) | Concurrency and locking tests must run against real Postgres, not mocks. Postgres 16 is installed in this environment. |

**Not installed (Section 16):** Razorpay, any webhook library, WhatsApp SDKs, any queue,
cron, worker or Redis, and any QR-token or rotating-QR library.

---

## 3. Architecture overview

```
 Stall QR (static) ──► https://<domain>/?stall=main      (opens the website only)
                                │
        ┌───────────────────────┼──────────────────────────────┐
        │            Next.js app (one deployment)              │
        │                                                      │
        │  Public pages   Customer area   Staff area   Admin   │
        │  /, /how-it-works /dashboard    /staff       /admin  │
        │  /subscription   /referral      (queue,      (all    │
        │  /contact /terms /privacy        lookup)     mgmt)   │
        │                                                      │
        │  API route handlers: /api/auth/*  /api/customer/*    │
        │                      /api/staff/*  /api/admin/*      │
        │        │ every handler: requireRole(...) + Zod + CSRF│
        │        ▼                                             │
        │  Domain services (pure TS, no HTTP):                 │
        │   eligibility.ts  ← computeNextEligible (ONE source) │
        │   subscriptions.ts  claims.ts  referrals.ts          │
        │   payments.ts  reminder.ts  audit.ts  otp.ts         │
        │        │                                             │
        │  SmsProvider interface ─► ConsoleProvider (dev only) │
        │                        └► <real provider> (prod)     │
        └────────┼─────────────────────────────────────────────┘
                 ▼
            PostgreSQL (managed)
```

Key structural rules:

* **Domain logic lives in `src/server/domain/`** and has no knowledge of HTTP. Route
  handlers are thin: authenticate, validate, call the service, return the result. That makes the
  business rules unit-testable and keeps the API layer free of logic.
* **`computeNextEligible(lastConfirmedAt, schedule, closures, now)` is the only
  eligibility code.** The claim check, the customer dashboard, the staff screen and the
  reminder banner all import it. A lint-style test checks that no other module
  compares cooldown times.
* **Clock injection.** Every service takes a `Clock` (`now(): Date`). Production uses the
  database clock (`SELECT now()`) for anything that is written. Tests use a fixed clock.
* **No background jobs.** Anything time-based is computed when it's read (lazy evaluation):
  * PENDING claims older than the TTL are treated as EXPIRED on every read. They are written
    as `EXPIRED` the next time anything touches that customer or the staff queue.
  * Subscription status (active or expired) is derived from `expires_at` against `now`.
  * The reminder banner is computed when the dashboard loads.

---

## 4. Folder layout (inside `chai/`)

```
chai/
  src/
    app/                     Next.js routes (pages + /api route handlers)
      (public)/              home, how-it-works, subscription, contact, terms, privacy
      (auth)/login/          mobile + OTP
      dashboard/ referral/   customer area
      staff/                 staff login, live queue, lookup
      admin/                 admin login + all admin screens
      qr/                    printable stall QR page
      api/...
    server/
      db/                    drizzle schema, pool, transaction helper
      domain/                eligibility, claims, subscriptions, payments, referrals,
                             reminder, settings, audit, stats
      auth/                  sessions, otp, csrf, rate-limit, role guards
      sms/                   SmsProvider interface + console provider
    components/              UI components
    lib/                     shared client helpers (server-time offset, formatting)
  migrations/                0001_init.sql, 0002_... (plain SQL, applied in order)
  scripts/                   migrate.ts, seed-dev.ts, create-admin.ts, backup/restore docs
  tests/
    unit/                    eligibility table, reminder, subscription maths
    integration/             real Postgres: claims, concurrency, permissions, audit
    e2e/                     Playwright smoke tests
  README.md
```

---

## 5. Data model (summary; the full SQL comes in Stage 2)

All tables use `uuid` primary keys and `timestamptz` columns that default to `now()` (server-side).

| Table | Purpose / key constraints |
|---|---|
| `stalls` | `id`, `code` (e.g. `main`), name, `timezone` (default `Asia/Kolkata`). V1 has one row. |
| `users` (customers) | `customer_id`, `membership_id` (unique, e.g. `CHAI-000123`), `name`, `mobile` (**unique**, E.164), `referral_code` (**unique**), `referred_by_user_id`, `suspended_at`, `suspension_reason`, `reminder_shown_for` (timestamp of the eligible-period marker), `reminder_dismissed_for`, `created_at`. No other personal data. |
| `subscriptions` | `user_id`, `payment_id`, `price_paise` and `duration_days` **copied at purchase**, `starts_at`, `expires_at`, `kind` (`new`/`renewal`/`manual`), `status` CHECK (`active`, `cancelled`). Expiry is derived from `expires_at`. |
| `payment_requests` | Customer-submitted: `user_id`, `amount_paise`, `reference` (UTR), `note`, `status` CHECK (`pending`, `approved`, `rejected`), reviewer, reason. |
| `payments` | Admin-approved money: `provider` (`manual` now, `razorpay` later), `provider_reference` (**unique**: one UTR can never activate twice), `amount_paise`, `status` CHECK (`captured`, `refunded`, `partially_refunded`), `refunded_amount_paise`, `refund_reason`. |
| `redemptions` | The claims: `user_id`, `stall_id`, `status` CHECK (`PENDING`, `CONFIRMED`, `REJECTED`, `EXPIRED`, `CANCELLED`), `idempotency_key` (**unique**), `created_at`, `expires_at`, `confirmed_at`, `confirmed_by_staff_id`, `rejected_by_staff_id`, `reject_reason`, `source` (`digital`/`manual_paper`), `manual_reason`, `entered_by_admin_id`. **Partial unique index**: one `PENDING` row per user. |
| `referrals` | `referrer_user_id`, `referred_user_id` (**unique**: a user can be referred only once), `status` (`pending`/`successful`), CHECK `referrer <> referred`. |
| `referral_rewards` | `referral_id`, `user_id`, `days`, `trigger_payment_id`; **unique (`trigger_payment_id`, `user_id`)** stops duplicate rewards. |
| `otp_requests` | `mobile`, `code_hash`, `expires_at`, `attempts`, `consumed_at`, `ip_hash`. |
| `sessions` | `token_hash` (the raw token only lives in the cookie), `principal_type` CHECK (`customer`,`staff`,`admin`), `principal_id`, `expires_at`, `revoked_at`, `csrf_secret`. |
| `admin_users`, `staff_users` | `username` (unique), `password_hash` (argon2id), `display_name`, `disabled_at`; staff have `stall_id`. |
| `operating_hours` | `stall_id`, `weekday` (0–6), `open_time`, `close_time`. Several rows per day give the two windows (10:00–15:00, 17:00–22:00). A weekday with no rows is the weekly holiday. |
| `closures` | `stall_id`, `date` (full-day special closure), `reason`, `created_by`. |
| `business_settings` | `stall_id`, price, duration, cooldown minutes (60), claim TTL (3 min), reminder hours (6), referral bonus days (2), UPI ID/name, contact details. |
| `audit_logs` | `actor_type`, `actor_id`, `action`, `entity`, `entity_id`, `old_value` jsonb, `new_value` jsonb, `reason`, `created_at`. **Append-only**: a trigger rejects every `UPDATE` and `DELETE`. |
| `rate_limits` *(addition)* | `bucket_key`, `window_start`, `count`. A Postgres-backed limiter, so no Redis is needed. Keys contain hashed IPs and phone numbers, never raw values. |

Money is stored as integer **paise** (`50000` = Rs 500) to avoid rounding errors.

---

## 6. Time and eligibility rules (exact definitions)

* Operating windows are **half-open**: `[10:00, 15:00)` and `[17:00, 22:00)` IST.
  At exactly 15:00:00 or 22:00:00 the stall is closed.
* `computeNextEligible(lastConfirmedAt | null, schedule, closures, now)`:
  1. `candidate = lastConfirmedAt + 60 min`, or `now` if the customer has never redeemed.
  2. If `candidate` falls inside an open window on a non-closed day, return it.
  3. Otherwise return the start of the next open window after `candidate`, skipping weekly
     holidays and closure dates. The search is bounded (about 60 days). If nothing is open, return `null` ("no opening scheduled").
* The function returns `{ nextEligibleAt, eligibleNow, stallOpenNow }`, so every screen
  shows the same answer.
* Boundary consequence (consistent with the rule): a cup confirmed at 13:59:59 makes the
  next cup due 14:59:59 (open, so allowed). A cup confirmed at 14:00:00 makes the next cup
  due 15:00:00 (closed), so the next eligible time is 17:00. Planned test rows: the 7 required rows,
  plus holidays, special closures, consecutive closed days, first-ever claim, a claim at
  9:59:59 PM, and the exact window edges.

---

## 7. Claim lifecycle and concurrency

```
 customer taps CLAIM ──► POST /api/customer/claims  (Idempotency-Key header)
     transaction:
       SELECT … FROM users WHERE id=$1 FOR UPDATE          ← per-customer lock
       expire stale PENDING rows for this user
       check: not suspended, active subscription, stall open now,
              computeNextEligible(lastConfirmed).eligibleNow, no PENDING
       INSERT redemptions(status='PENDING', expires_at=now()+TTL)
       (same idempotency key again → returns the same claim, no new row)

 staff taps CONFIRM ──► POST /api/staff/claims/:id/confirm
     transaction:
       SELECT … FROM users WHERE id=<claim.user_id> FOR UPDATE
       SELECT … FROM redemptions WHERE id=$1 FOR UPDATE
       if status≠PENDING  → 409 "already handled" (second staff gets this)
       if now() > expires_at → mark EXPIRED, 409
       UPDATE status='CONFIRMED', confirmed_at=now(), confirmed_by_staff_id
```

* The cooldown is driven only by `max(confirmed_at)` over `CONFIRMED` rows.
* Defence in depth: the partial unique index on `(user_id) WHERE status='PENDING'` makes
  a second PENDING row impossible, even if the application has a bug.
* **Suspension is re-checked at confirm time** (safer: a customer suspended while waiting
  can't receive a cup). Open hours are checked only at claim time, as specified.
* Customers can cancel their own PENDING claim (status `CANCELLED`, no cooldown). This
  state is an addition to the four in the spec, so the audit trail shows who ended the claim.

---

## 8. Authentication, sessions and security

* **Customer login:** mobile number → OTP (6 digits, HMAC-hashed, 5-minute expiry, max 5
  attempts per code). Rate limits: 1 send per 60 s and 5 per hour per number, 20 per hour per IP.
  Registration (name + optional referral code) happens on the first successful OTP.
* **One active customer session:** a successful login revokes every other customer
  session for that user, so the old device is logged out on its next request.
* **Staff and admin:** username + password (argon2id), with separate login pages, and every
  request goes through a role check. Staff can't call any `/api/admin/*` route. Customers can't call `/api/staff/*` or
  `/api/admin/*`. Enforced on the server by a `requireRole()` guard in every handler,
  and covered by permission tests that call every endpoint with every role.
* **Cookies:** `HttpOnly; Secure; SameSite=Lax; Path=/`, with a random 256-bit token. The DB
  stores only its SHA-256 hash. Idle and absolute expiry. Logout revokes the session.
* **CSRF:** every state-changing request must carry an `X-CSRF-Token` header that matches the
  session's secret, *and* an `Origin` that matches the site. SameSite adds a third layer.
* **API rate limiting** on login, OTP, claim creation and payment submission.
* **Secrets** come only from environment variables, validated at startup. The app refuses to
  start in production if the console OTP provider is selected.
* **Live updates** use **polling**, which works on serverless without websockets: the staff
  queue every 3 s, and the customer dashboard every 4 s while a claim is PENDING (30 s otherwise,
  and again on refocus). The server-time offset is fetched on load and on refocus.
* **DPDP Act:** only name and mobile number are stored. IPs are kept only as salted hashes inside
  short-lived rate-limit rows. The privacy policy and a deletion-request flow are included. On deletion, the user's personal data is anonymised and
  the financial and audit records are kept, as accounting law requires.

---

## 9. Default settings from Section 3: please confirm

| # | Default | How it will be implemented |
|---|---|---|
| 1 | **Manual renewal.** The customer pays Rs 500 again, then the admin approves the payment request. | Same flow as a first purchase. There is no auto-renew. |
| 2 | **Early renewal adds 30 days to the current expiry.** No days are lost. | `new_expires_at = max(current_expires_at, activation_start) + 30 days`. |
| 3 | **Days keep running while the stall is closed.** Admin can grant bonus days with a reason (audit-logged). | Bonus days extend `expires_at`. |
| 4 | **Refunds are manual.** Admin records them. | Admin records the amount and reason. Admin then chooses separately whether to end the subscription now. |
| 5 | **The 30 days start on the admin-entered activation date** (default: today). | See decision D1 for the exact counting. |

---

## 10. Decisions I made (the safest option). Confirm or change.

| ID | Ambiguity | My choice |
|---|---|---|
| D1 | How "30 days" is counted | The activation date counts as **day 1**. Activated 12 Dec → valid through **10 Jan inclusive**, expires 11 Jan 00:00 IST. |
| D2 | Referral bonus when the referrer has no active subscription | The 2 days are **banked** and added when the referrer next activates, so the reward is never lost. If the referrer is active, the days are added to their current expiry right away. |
| D3 | Window edges | Half-open windows. 15:00:00 and 22:00:00 count as closed. |
| D4 | Special closing days | Full days only (by date). Partial-day closures are not in V1. |
| D5 | Customer cancelling a pending claim | Adds a `CANCELLED` status, which starts no cooldown. |
| D6 | Suspension between claim and confirm | Re-checked at confirm, and the claim is rejected. |
| D7 | Payment amount below Rs 500 | The customer can submit any amount. The admin sees the mismatch highlighted and can only approve at the current price. |
| D8 | QR URL | `https://<domain>/?stall=main`. The QR only opens the site, and the stall code is there for future multi-stall use. |
| D9 | Live updates | Polling (see section 8). No websocket server, which keeps hosting simple. |
| D10 | Admin accounts | The first admin is created with a one-time CLI script (`npm run create-admin`). There is no public sign-up for admin or staff. |

---

## 11. Hosting recommendation (Section 13)

**Recommended: Vercel Pro (functions in the Mumbai region `bom1`) + Neon Postgres.**

* Why: zero server maintenance, HTTPS and custom domain included, deploy from GitHub,
  and Neon gives branching (a safe staging DB) plus point-in-time restore.
* **Cost caveat:** Vercel's **Hobby (free) plan is for non-commercial use only**, so a
  paid chai business needs **Pro** (roughly US $20/month; check the current price). Neon has a free tier,
  but its restore window is only about 6 hours, so for real backups use a paid Neon plan, or the nightly
  `pg_dump` described below. Check whether Neon offers a Mumbai region. If not, Singapore
  adds roughly 30–60 ms per query, which is not noticeable for this app.
* **Main trade-off:** the fixed monthly fee (about Rs 1,700, i.e. about 3–4 memberships) in exchange
  for no server administration. **Cheaper alternative:** a small VPS in Mumbai (about US $5–12/month)
  running Node and Postgres. That's about a third of the cost, but you or someone you hire must handle OS updates,
  security, TLS renewal and backups. For a single owner without a developer on call, I
  recommend the managed option.
* **Daily backups:** a nightly `pg_dump` run by a GitHub Actions schedule into private
  storage, plus the provider's point-in-time restore. The restore procedure goes in the README.
  (This is an *operations* schedule outside the app. The app itself has no scheduled jobs.)

---

## 12. External items you must arrange (Section 15): start now

1. **SMS OTP (longest lead time).** India requires **DLT registration** (entity, sender ID
   header, OTP content template) before any provider can deliver transactional SMS. Typical
   cost is about Rs 5,900–10,000 one-time with the operator, and approval takes days to weeks. Typical providers
   (MSG91, 2Factor, Exotel, Twilio) charge roughly Rs 0.18–0.45 per OTP.
   **Alternative channel:** Firebase Phone Auth. Google delivers the SMS, so you don't need your own DLT,
   and it costs about US $0.07 per SMS in India (third-party figure, so verify it). The trade-off: the OTP step
   runs through Google's SDK on the page and our server verifies Google's token instead of
   its own hashed OTP. The `SmsProvider` interface keeps either option pluggable.
   **Decision needed:** which provider you want (see the questions at the end).
2. **Domain name** (for example `.in`, about Rs 500–900/year) and HTTPS (automatic on Vercel).
3. **Hosting and database accounts:** Vercel (Pro) and Neon, ideally under a business email address.
4. **UPI details** for the Subscription page: UPI ID, payee name, and optionally a UPI QR image.
   (This payment QR is separate from the stall QR.)

---

## 13. Build plan and checkpoints

Stages 2–14 follow the order in Section 17. After each stage you get a short status (works /
tested / blocked). Integration tests run against a real Postgres 16 in this environment.
The required "20 simultaneous claim + confirm" test and the "two staff confirm at once"
test use real parallel database connections.
