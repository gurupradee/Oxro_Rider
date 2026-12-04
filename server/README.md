# OXRO API (Node.js + Express)

Backend for the OXRO delivery partner Flutter app.

## Run

```powershell
cd server
npm install
copy .env.example .env
npm run dev
```

Health check: `http://localhost:3000/api/health`

With no `DATABASE_URL`, rider state is kept in memory (fine for local testing).
Set `DATABASE_URL` to persist it in Postgres; the `rider_state` table is created
automatically. The full normalized schema is in `db/migrations/001_schema.sql`.

## Client configuration

The Flutter app switches from the offline demo to this server when
`OXRO_API_BASE_URL` is provided at build time:

```powershell
set OXRO_API_BASE_URL=http://10.0.2.2:3000/api
RUN_APP.bat
```

`10.0.2.2` is the Android emulator's host. The app's network security config
allows cleartext HTTP only to `10.0.2.2`, `localhost` and `127.0.0.1`; all
other traffic must use HTTPS. For a physical device, either serve the API over
HTTPS or add your LAN IP to
`android/app/src/main/res/xml/network_security_config.xml` for local testing.
Never put secrets in `--dart-define` values — they are compiled into the APK.

Set `OXRO_SUPABASE_URL` / `OXRO_SUPABASE_ANON_KEY` only when the COD payment
screen is needed. The Express server accepts Supabase access tokens when
`SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are configured.

## API shape

Every mutation responds with:

```json
{ "snapshot": { ...the PartnerSnapshot JSON blob... } }
```

`lib/data/server_snapshot.dart` turns that blob into the same Dart models the
demo repository produces, so no screen widget changed. Auth endpoints also
return `token` and `riderId`.

Main route groups:

- `/api/auth/*` — OTP request/verify, session, guest/email preview, logout
- `/api/rider/*` — session, setup, profile, preferences, zones, documents, bank change, emergency contact
- `/api/shifts/*`, `/api/duty` — slot bookings and duty sessions
- `/api/offers/*` — offer queue, refresh, accept/decline
- `/api/deliveries/*` — stages, arrival, chat, PIN, payment, completion, exceptions, support
- `/api/wallet/*`, `/api/incentives/*` — ledger, COD deposits, claims
- `/api/notifications/*`, `/api/support/*`, `/api/safety/*` — inbox, tickets, incidents

## Status

P1/P2 vertical slice is functional: auth, session hydration and all 36
`PartnerRepository` methods are wired through Express. Outstanding work:
real SMS OTP, dispatch/order generation, server-authoritative money rules,
Razorpay webhook (currently returns 501), push notifications, object storage,
and moving catalogs from the client bundle to `/api/catalog/*`.
