# Current Knect feature inventory

Updated 5 December 2026 from the checked-in source across API, admin and mobile.
This describes implemented code, not a guarantee that every feature is accepted
against real bank/DJP providers, every role/tenant, or both mobile platforms.

| Area | Current implementation | Practical limit |
| --- | --- | --- |
| Accounts | JWT/rotating refresh tokens, device sessions, activation/reset/change-password, role and organization checks | SMTP and public link origins require deployment configuration |
| People/organization | Employees, explicit PKWT/PKWTT contract fields, employment history, departments, positions, offices, shifts | Imported and legacy employment data must be confirmed before statutory processing |
| Attendance | Server geofence/GPS validation, outside-location policies, selfie face comparison, active liveness when required, corrections and pending approvals | Device-reported gesture liveness is not independent/provider-certified anti-spoofing; real device UAT remains necessary |
| Requests | Leave, overtime, reimbursement and shared multi-step approval policy/snapshots | Pending records retain their approval snapshot; no new workflow engine |
| Payroll | Components/compensation, BPJS/PPh21 settings, finalized snapshots, employee payslips and THR policies/runs | Supported statutory employee scenarios only; historical inputs must be complete |
| Tax/bank files | BPMP/BPA1 Coretax XML using checked-in official fixture/XSD references; configurable payroll bank-export profiles/batches | XML generation is not filing; bank files are pilot formats, not successful transfers/provider acceptance |
| Data transfer | CSV templates, row validation, duplicate/partial-import reports, four import kinds and operational exports | Do not advertise XLSX import or automatic full Talenta migration |
| Employee documents | Private attachments, employee/admin access rules, versions and expiry metadata | Preserve privacy and document history; do not publish real files/screenshots |
| Lifecycle | Onboarding/offboarding templates, task owners/due dates, effective-date completion and account/session controls | No arbitrary workflow builder or automatic third-party account provisioning |
| Announcements | Sanitized rich text, inline images/private attachments, categories, office/department audiences, publish notifications | Delivery depends on recipient visibility and configured push services |
| Inbox | Read/unread, mark-all-read, refresh, paginated notifications and role-aware targets; current mobile supports swipe/Undo | OS dismissal is separate; follow current source, not superseded historical parity notes |
| Performance/recruitment | Goals, cycles/reviews; jobs, candidates, protected resumes and hiring | These domains are implemented; the old MVP-only roadmap is not current inventory |
| Mobile UX | System light/dark, local Roboto/Newsreader, native flows/sheets, current Home/attendance cards, readable stale-refresh notice and intended disabled clock labels | Never restore an older rejected mockup or lower the package version over an installed build |
| Admin UX | Scoped filters/search/pagination, Google Maps office setup with Leaflet fallback, lazy form choices/editor | Keep live fallback dependencies; secrets and business rules stay in API |

## Recent cleanup and bounded optimizations

API import preview/commit reference validation now selects catalogs by import kind:
four queries for employees, three for shifts/salary/leave instead of ten for each.
Tenant filters and validation rules remain unchanged. Admin announcement rich-text
editor is code-split and loads with the opened dialog. Mobile Home fetches three
announcements instead of 25; the full announcement list retains 25-item pages.
Unused legacy splash vectors and the orphan section-header/separator components
were removed after entrypoint/reference checks. Integration tests, scripts, audit
records, migrations, model setup and live map fallbacks are retained.

## Working across AI tools

Codex, Antigravity and Kiro must all start at AGENTS.md, then STATUS.md and this
inventory; use 05_DECISIONS.md for accepted architecture/product decisions.
GEMINI.md and .kiro/steering/knect.md are small pointers to those shared sources,
not a second specification. Check git status before editing: local environment
files and untracked research/handoff work may belong to the user or another tool.

Read source/controllers/schema and current tests before describing a feature as
missing or complete. Update status and verification evidence after each change.
Keep local verification, production deployment and real provider/device acceptance
separate. Never write credentials, tokens, salaries, private employee data or face
photos into these documents. No tier/package/add-on gates are introduced.
