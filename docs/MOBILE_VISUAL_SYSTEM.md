# Knect Mobile visual system

Historical notes from 2026-11-27. Current styling is documented in STATUS.md, CURRENT_FEATURES.md and the latest accepted decisions. The old shared SectionHeader and legacy vector splash have been removed.

Original snapshot: The design uses the original Knect violet palette and system light/dark mode, following the user's reversal of the earlier bright-only palette.

## Talenta alignment

Layout, flow order, sizes, spacing, and component style follow Talenta Mobile closely (decision "Talenta-aligned mobile layout" in 05_DECISIONS.md). This supersedes the earlier "hierarchy/interaction reference only" scope. Knect keeps its SVG icons, logo, Roboto font (`KnectTypography`), and violet palette; Talenta's red/blue map to the Knect primary, and Talenta illustrations become a Knect icon in a tinted circle. Mekari images, icons, illustrations, and logos are not copied.

Per-screen measurements (header heights, padding, radius, button and text sizes, bottom-sheet patterns) are kept outside git in `.agents/talenta-ref/INDEX.md`, built from Talenta help-center articles. The redesign covers existing screens only: Home, Live Attendance, Attendance Log, Time Off, Overtime, Correction, Approvals, Inbox, Payslip, Reimbursement, Announcements, Account, and auth. The "Current screens" section below describes the state before that redesign and is updated as screens change.

## Theme and assets

- `lib/core/brand/brand.dart` owns the original brand palette and raster asset paths.
- `lib/core/theme/app_theme.dart` supplies `AppTheme.light` and `AppTheme.dark` to `main.dart` with `ThemeMode.system`.
- `lib/core/theme/knect_tokens.dart` contains compatible colors, spacing, radius, and typography tokens.
- `lib/shared/widgets/knect_feature_icon.dart` renders the original SVG feature icons in `assets/icons/` using theme `onSurface` contrast.
- `lib/shared/widgets/clock_action_buttons.dart` shares attendance buttons, SVG action icons, availability, and responsive layout.
- `lib/shared/widgets/profile_photo_avatar.dart` renders employee photos; missing/download/decode failures fall back to initials. Protected images follow the configured API host. Public HTTPS images use a separate client without session credentials.

## Current screens

Task 14: organizations can require a two-gesture face check before the attendance
selfie. The camera page shows one instruction, progress, time remaining and retry.
Camera permission and frame-processing errors are actionable; pause/resume starts
a fresh challenge. Android YUV420 planes are packed into NV21 with their strides;
iOS uses BGRA8888. Streams stop and finish their pending frame before takePicture
or disposal. Exactly one detected face is accepted. Pure evaluator and widget tests
cover gesture ordering, timeouts, denied camera, retry, upload and proof submission.
This is device-reported liveness, not provider-verified anti-spoofing. Native camera
acceptance remains unverified when no Android/iOS emulator or device is connected.

Tasks 8–12 (2026-11-27): Home uses a full-width Knect header, overlapping shift
card and four-column app grid; All Apps opens the shared sheet. Live Attendance
keeps the map/location policy flow and opens a confirmation sheet before selfie
or submission. Attendance history has server-side month boundaries and totals.
Requests use date/time sheets and a pinned submit action. Inbox uses a centered
header, notification/approval tabs and the shared approval sheet. Account groups
info and settings into cards and reuses MenuTile rather than a second menu class.
Login removes promotional copy and links to the functional password reset flow;
required password changes redirect from both sign-in and session restoration.

Roboto regular/medium/bold and its license are bundled in `assets/fonts`.
Empty states use a small icon and concise text without an extra bordered card.
No emoji are used. Explanatory copy and duplicate schedule bands were removed;
required attendance notes and actionable errors remain. Shared section actions
are width constrained so their titles fit narrow screens and enlarged text.
Actual Roboto renders of Home, Inbox and Account were visually inspected at
390 dp; automated checks also cover 320 dp, 1.3× text and dark theme.

Task 7 (2026-11-27): central theme applies Roboto typography, 8 dp fields,
12 dp cards, 16 dp sheet corners, 48 dp buttons and a 64 dp navigation bar.
Shared sheet, section header, menu row, skeleton, existing empty/error views,
and status labels support the screen work. ENERGY 2 / RHYTHM 2 / MOTION 1:
violet identifies primary work actions, flat grouped surfaces separate content,
and sheets use only platform transitions. Neutral SVG containers preserve Knect
icons and readable contrast; status colors encode approval outcomes.
Verified: analyzer clean; 10 targeted widget/contrast checks, including shared
components at 320/390 dp, enlarged text, and both brightness modes.

Home uses greeting/photo/bell, a shift/attendance card, quick actions, announcements, and manager direct reports. Quick actions use neutral icon containers rather than purple-on-purple.

Inbox retains Notifications and Need My Approval with role restrictions and clear loading/empty/error states. Requests retains approval inbox/categories and uses a bottom-right floating plus to open the category sheet. Bottom list padding clears the floating action.

Account uses one SVG icon family and neutral containers, consistent separators, and a real profile picture when available. Announcement detail provides publication chip, title, author/date, and readable body.

Forms inherit central theme fields and surfaces. Attendance keeps schedule context, location/map then conditional selfie, and existing geofence/approval handling. Clock actions preserve the server-aligned availability rules.

Dark theme, brand headers, and camera scrims are intentional parts of the current implementation. Earlier forced-light screenshots and text are historical, not current design requirements.

## Verification

`flutter analyze` and targeted `test/mobile_visual_system_test.dart` / `test/employee_photo_test.dart` checks cover priority screens, navigation, request-sheet creation, 320/390 px widths, enlarged text, light/dark behavior, location/camera error states, employee-photo loading, and action availability. Optional screenshot capture uses `KNECT_CAPTURE_UI=1`; preview fonts use `KNECT_UI_FONT` and `KNECT_UI_ICON_FONT`.

These checks do not establish physical Pixel camera/GPS acceptance or a newly built release APK. No full regression is required for documentation-only edits.

## Batch completion — 2026-11-28

The full suite now contains 120 passing tests and analyze is clean. Statutory
payslips use 12 dp cards with 16 dp padding, one Take home pay summary and separate
Earnings, Deductions and Benefit sections. Money aligns to the right; narrow or
enlarged layouts stack labels and amounts. Signed PPh21 refunds remain visible.
No fake download control or duplicate totals panel is shown.

Optional payslip renders are generated by test/statutory_payslip_test.dart with
KNECT_CAPTURE_UI=1 and the bundled Roboto font. Native debug APK build/install
passed; connected backend acceptance and real face gestures remain separate
limits documented in TALENTA_ALIGNMENT_REPORT.md.

## Shared calendar — 2026-11-28

All day-level date selection uses showKnectDatePicker in
lib/shared/widgets/knect_date_picker.dart. Leave, overtime, corrections,
reimbursements and performance goals share the same calendar bottom sheet,
theme, close action and selection behavior. Each form retains its own date
range. Initial values are clamped to that range and time-of-day is removed.
Month-only attendance filters remain month selectors.

Four shared-picker tests cover both themes at 320/390 dp with enlarged text,
range clamping, selection and cancellation; the existing request/visual tests
also pass. No attachment requirement was added: correction API attachments are
optional and not yet exposed by its mobile form; overtime has no attachment field.
