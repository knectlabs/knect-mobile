# Hosting status

Deployed 2026-11-28 with the user's approval to reuse the existing Heroku Eco
subscription and Supabase database, with Vercel for the admin.

| Component | Address / status |
| --- | --- |
| Admin | https://knect-admin.vercel.app |
| API base | https://knect-api-2acf06a89169.herokuapp.com/api/v1 |
| API readiness | https://knect-api-2acf06a89169.herokuapp.com/api/v1/health |
| API documentation | https://knect-api-2acf06a89169.herokuapp.com/docs |
| Database | Supabase PostgreSQL 17, session pooler, TLS required |
| Images | Authenticated Cloudinary assets |
| API compute | One Eco web dyno; existing account-wide quota |

No Basic dyno or Heroku PostgreSQL add-on was provisioned. Existing unrelated
Heroku applications were not modified. Eco may sleep after inactivity; the
first request may take longer. Supabase Free quotas/pausing still apply.

## Migration

A fresh local custom-format database backup was restored into the previously
empty Supabase public schema in one transaction, without overwriting Supabase's
auth/storage/realtime schemas. Baseline counts matched: 152 employees, 351 users,
7 payroll snapshots and 22 completed migrations. An ignored manifest contains
the backup checksum. The local source and original backups were preserved.

All 49 imported tables have RLS enabled. Grants to anon/authenticated were
revoked, so HR data is accessed through the existing Nest API rather than the
Supabase Data API. The backend database owner bypasses RLS; tenant/RBAC checks
remain in the Nest services. No Supabase Auth replacement was introduced.

Four active historical integration-test tenants were deactivated in the hosted
copy; their immutable history was retained. Hosted smoke-test tenants were also
deactivated after verification. Other migrated accounts keep their existing
passwords; no new login password is published in this document.

All 20 legacy local image files were uploaded as authenticated Cloudinary assets
under their existing identifiers. Private download checksums matched the source.
A storage fallback resolves legacy filenames from Cloudinary when the local file
is absent; stored historical image URLs were not rewritten. Mobile already
rebases protected file paths onto its configured API host.

## Environment and deployments

- Heroku uses Python then Node buildpacks, Node 22, Python 3.12 and the existing
  pinned headless OpenCV/NumPy dependencies. Both face models passed build-time
  checksums; release migrations reported no pending migrations.
- Firebase credentials are stored as secret FIREBASE_SERVICE_ACCOUNT_JSON;
  no credential file was uploaded in source. Existing SMTP/Cloudinary/face-key
  values were configured in the host's secret settings.
- APP_WEB_BASE_URL points to the HTTPS admin origin.
- Vercel explicitly selects the Next.js framework and uses APP_ENV=production
  with the hosted API_BASE_URL. Sessions remain server-managed httpOnly cookies.
- Local admin API_BASE_URL and API APP_WEB_BASE_URL were aligned with hosting.
  Duplicate local DATABASE_URL definitions were consolidated; TLS and a pool
  limit of five connections are required.
- Mobile env/production.json points to the hosted API and stays ignored. The
  tracked production example documents the same address. The user's modified
  env/development.json was preserved and was not committed.

Heroku deployed API source commit 558f7ba (including c7dc4ea legacy storage fix).
Admin production deployment uses the Next.js configuration recorded in 061907e.
Subsequent documentation-only commits do not change deployed runtime code.

## Validation

- Supabase: migration count, record counts and public-access restrictions verified.
- Hosted API: readiness 200; anonymous protected route 401; login, current user,
  employee list, organization settings, refresh and refreshed identity passed.
- Vercel: login page 200; actual server-action login returned 303; session cookies
  verified Secure and HttpOnly. Public activation page responds 200.
- Heroku runtime: Gmail SMTP TLS/authentication, Firebase service-account token
  authentication and OpenCV loading of both face models passed. These checks
  sent no email or push notification and did not use a real face.
- Local legacy-storage regression: three tests passed; TypeScript and scoped lint
  passed. Earlier deployment preparation had 73 API scoped tests and 71 admin
  tests/typecheck/lint/build passing.
- Mobile hosted debug APK built successfully using env/production.json. A local
  copy is at .agents/tasks/hosting-preparation/knect-hosted-debug.apk.

## Remaining acceptance

Real-mail inbox delivery, push to a physical device, native GPS/selfie/gesture
flows and physical Pixel acceptance remain unverified. Loading models verifies
runtime availability, not real biometric matching. Browser visual automation
remains unavailable; the hosted admin login was checked over HTTP, not visually.

The APK is a debug build, not a signed store release. Source changes are committed
locally and deployed directly to Heroku/Vercel; no GitHub push was required.
Secrets, backups, APKs, .agents and local development env changes are excluded
from commits.
