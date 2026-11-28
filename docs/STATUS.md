# Knect Mobile implementation status

Updated 2026-11-28 after the Talenta alignment batch.

An additional debug APK now targets the hosted Heroku API through the ignored
env/production.json configuration. See [current hosting status](HOSTING_STATUS.md)
for its local artifact path and remaining physical-device checks.

## Implemented

Home, Live Attendance, Attendance Log, request forms, Inbox/Approvals, reimbursements, announcements, Account and login/password screens follow the approved Talenta hierarchy using Knect violet, original SVG icons and bundled Roboto. Shared cards, status chips, bottom sheets and sticky actions support light/dark themes and enlarged text.

Home uses the overlapping attendance card and four-column shortcuts. Attendance follows location confirmation, required camera steps and a result screen. Forms retain validation and required approval notes; redundant summary panels, implementation notes and emoji are absent from the redesigned flows.

Password reset requests and password changes are available. Login/session restoration redirects required-change accounts into the password form. Inactive accounts show activation guidance.

When liveness is required, ML Kit observes two server-selected gestures before taking the final selfie. Retry, expiry, camera denial and lifecycle interruption are handled. The API still decides attendance validity; this device-reported check is not strong anti-spoofing.

Payslips separate Take home pay, Earnings, Deductions and Benefit. Employer contributions do not inflate take home pay, and negative tax refunds stay visible. Amounts remain API decimal strings; mobile performs no payroll calculations.

## Verification and limits

All 120 Flutter tests and analyze passed, including 320/390 px, enlarged text and both themes. Payslip renders were inspected locally. The latest debug APK built and installed on the Android 16 emulator; the app opened. Connected native GPS/selfie/gesture acceptance and physical Pixel UAT remain unverified. See [Talenta alignment report](TALENTA_ALIGNMENT_REPORT.md).

A device needs a reachable API URL and matching server configuration. env/development.json remains local and is excluded from this batch's commits. FCM/APNs production setup and generic document upload remain pending. No release APK or real-device acceptance is claimed.
