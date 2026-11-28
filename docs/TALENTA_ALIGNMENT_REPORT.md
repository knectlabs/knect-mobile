# Talenta alignment batch report

Date: 2026-11-28. Scope: approved Tasks 6–18 across API, admin and mobile.

Subsequent hosting work is documented in [HOSTING_STATUS.md](HOSTING_STATUS.md).
The original batch's no-deployment statement below records the state before
the user later authorized Heroku Eco, Supabase and Vercel deployment.

## Delivered

| Task | Result |
| --- | --- |
| 6 | Public activation/reset pages, invitation-first employee creation, account badges and HR delivery actions. |
| 7 | Bundled Roboto, Knect theme tokens and shared sheets, chips, menu rows, skeletons and actions. |
| 8 | Talenta Home hierarchy with an overlapping attendance card, four-column shortcuts and role-aware menus. |
| 9 | Location confirmation, conditional camera steps and attendance result flow; geofence/approval behavior preserved. |
| 10 | Monthly attendance history and cleaner time off, overtime and correction forms/sheets. |
| 11 | Inbox/approval decisions, reimbursements and announcement layout using shared components. |
| 12 | Account/login refresh, reset requests, password changes and forced-change routing. |
| 13–14 | Single-use server liveness challenges, two-gesture ML Kit flow and admin requirement setting. |
| 15 | Effective-dated BPJS/TER/PTKP/progressive references and Decimal calculators verified against official examples. |
| 16 | Tax/BPJS profiles, payroll settings, statutory calculation, frozen snapshots and last-period refunds. |
| 17 | Admin tax profile/settings modals and mobile Take home pay, Earnings, Deductions and Benefit cards. |
| 18 | Full regression, repeatable flow runner and current status/schema/roadmap documentation. |

The visual work follows Talenta structure while retaining Knect violet, original
SVG icons and Roboto. Redesigned flows contain no emoji or decorative implementation
notes. Duplicate payslip summary panels were removed; required approval notes,
security notices for one-time links and actionable errors remain.

## Verification

| Check | Result |
| --- | --- |
| API Jest unit/HTTP suite | 28 suites, 260 tests passed |
| API live PostgreSQL/HTTP suite | 11 suites, 61 tests passed |
| API TypeScript, lint and build | Passed |
| Prisma migrate status | All 22 migrations applied |
| Admin Vitest | 11 files, 71 tests passed |
| Admin typecheck, lint, production build | Passed |
| Flutter analyze | No issues |
| Flutter full suite | 120 tests passed |
| Android debug APK | Built and installed on Android 16/API 36 emulator |
| Synthetic API flow | 115 checks in 13 phases passed |

The flow runner covers login/refresh, employee authorization, attendance, approvals,
leave/overtime/correction/reimbursement, manual payroll immutability, statutory
payroll and matching employee payslip, recruitment hire, activation, reset/session
revocation, password change, performance and announcement permissions. It runs
against an isolated development API with SMTP disabled, creates synthetic tenants,
then deactivates them while preserving immutable audit/payroll evidence. Reports
are written locally under .agents and contain neither passwords nor raw tokens.

Initial full API runs found stale HTTP mock assertions after audit signatures
changed and fixture teardown that conflicted with append-only history. Assertions
now verify actor/tenant arguments; cleanup deactivates integration tenants with
history. Employee test emails include the random tenant code so reruns remain
independent without deleting historical evidence.

Official PMK168 annual liability 64,715,000 and last-period withholding 14,595,000
are reproduced. Database checks cover all 125 TER boundaries, all PTKP statuses,
effective-date isolation, February/March 2026 JP caps, tenant/role restrictions,
negative December refunds and immutable snapshots after profile changes.

## Acceptance limits

- Mobile widget renders were inspected, including narrow/enlarged layouts and
  light/dark themes. The native app opened on the emulator; its restored session
  encountered backend-response errors with the default local API configuration.
  This smoke check does not prove a connected native attendance or payroll flow.
- Browser QA remains blocked by the desktop browser attachment's network-policy
  requirement. Public account forms and admin statutory forms have automated
  component checks; no browser visual or hire-to-mobile manual acceptance is claimed.
- Actual blink/turn/smile detection with a real face and physical Pixel GPS/camera
  UAT remain unverified. Gesture logic, camera denial, timeout/retry, lifecycle
  invalidation, image conversion and final selfie/proof submission have automated
  tests with synthetic face/camera data.
- Liveness trusts a device report and can be fabricated by a modified client.
  AWS/provider verification remains backlog.
- SMTP was not configured or tested against a real provider. No real mail was sent.
  Configure SMTP_* plus APP_WEB_BASE_URL in the API before using email delivery.
- Statutory scope is resident permanent employees on one full calendar-month run.
  Regional minimum, JKK risk class, reported BPJS wage, tax registration and enrollment
  require HR input. NPWP may be blank when NIK is integrated.
- Annual reconciliation requires complete finalized statutory history for every
  earlier employment month in that tax year. Manual historical runs and other-employer
  income cannot be silently imported as zero. PTKP follows the year's first frozen
  statutory profile. Rates require periodic official-source review.
- This batch performs no bank payments, statutory agency submissions, real-device
  release acceptance or deployment. Debug build warnings identify camera/Firebase
  plugins that still use Kotlin Gradle Plugin APIs.

See 04_ROADMAP.md for the full deferred backlog. All feature commits are local;
no push or deployment was performed. .agents, reference screenshots and the local
mobile env/development.json change are excluded from commits.
