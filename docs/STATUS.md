# Knect Mobile implementation status

Updated 29 November 2026. Later entries in [decisions](05_DECISIONS.md) supersede historical rollout notes.

## Current behavior

- Home, employee directory, requests, approvals, inbox, profile, payroll, performance and announcements use shared Knect components with neutral surfaces and violet action accents.
- System light/dark mode is supported, including Google Maps. Attendance Log filters by month/year. Leave dates are separate single-date fields using the shared calendar; drag-range selection was removed at the user's request.
- Live Attendance checks location and applicable camera/liveness requirements. Early clock-out warns without blocking solely because the shift has not ended; API cutoffs remain authoritative.
- Profile photos support preview/retake/save, orientation normalization, useful rejection errors and refresh of attendance readiness. Face comparison runs on the API; the unused local TensorFlow model was removed.
- Password-reset requests and change-password are implemented; activation/reset links use Admin web.
- Request attachment upload/download supports request-specific formats, size/count limits and policy checks.

## Verification and distribution

On 29 November 2026, 146 mobile automated tests passed and flutter analyze was clean. Release ARM64 APK built at approximately 34.7 MiB and was installed as an update on the connected Pixel 8 Pro. Build configuration and installation commands are in the [README](../README.md).

Installation is not full acceptance. Real GPS/geofence, individual camera photos, face matching, liveness, push delivery, approval flows and financial results still need manual UAT. Device-reported liveness is not independently verified anti-spoofing. Do not infer complete feature parity with Talenta or a bug-free application from automated checks.
