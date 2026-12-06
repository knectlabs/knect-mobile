# Knect Mobile

Flutter employee self-service app for Knect. Employees can view their shift, record attendance, submit requests, track approvals, read announcements, and access profile, payslip, and performance information.

## Available flows

- Login, session restore/refresh, sign-out, and sign-out on all devices.
- Home with shift status, attendance actions, quick actions, announcements, and manager direct reports.
- Employee directory, team activity, and profile pictures where available.
- Location/geofence decision, required selfie/face verification, attendance result/history, and corrections.
- Leave, overtime, reimbursement, request history, and role-restricted approvals.
- Inbox notifications/approval entry, optional FCM delivery, payslips, goals/reviews, and announcement detail.
- Profile information and profile-photo upload. A separate employee face enrollment is not needed.

Recruitment administration belongs to Admin/API; this mobile app does not provide a recruitment console. Mobile supports requesting a password-reset email and changing the password. Activation and reset links open the Admin web authentication pages.

## Stack and structure

Flutter/Dart, Dio, BLoC/Cubit, go_router, flutter_secure_storage, geolocator, camera/image_picker, google_maps_flutter, Firebase Messaging, and flutter_svg.

| Path                                 | Purpose                                           |
| ------------------------------------ | ------------------------------------------------- |
| `lib/features/`                      | Feature screens, repositories, models, and state  |
| `lib/core/config/`                   | Compile-time environment validation               |
| `lib/core/network/`                  | Shared API client, token refresh, and errors      |
| `lib/core/storage/`                  | Secure tokens and installation device identity    |
| `lib/core/routing/`                  | Routes and authentication redirects               |
| `lib/core/theme/`, `lib/core/brand/` | Theme, tokens, and Knect palette                  |
| `lib/shared/widgets/`                | Reusable UI, profile avatars, and icon components |
| `assets/icons/`, `assets/brand/`     | Original SVG icons and brand artwork              |
| `android/`, `ios/`                   | Platform projects                                 |
| `test/`                              | Widget and unit checks                            |

## Local setup and backend URL

Use a Flutter SDK compatible with the lockfile, Android SDK/JDK for Android, or Xcode on macOS for iOS. Start Knect API first.

```bash
flutter doctor
flutter pub get
flutter run --dart-define-from-file=env/development.json
```

The backend configuration file is `env/development.json`. Values are compiled into the app, so restart/rebuild after editing; changing API `.env` does not change the mobile URL.

| Define         | Values                                                               |
| -------------- | -------------------------------------------------------------------- |
| `APP_ENV`      | `development` (default), `staging`, `production`                     |
| `API_BASE_URL` | Absolute URL ending in `/api/v1`; HTTPS required outside development |

Without an override, development uses `http://10.0.2.2:3000/api/v1`, which reaches the host from the standard Android emulator. A physical Pixel needs the computer's reachable LAN address or an HTTPS tunnel URL; phone `localhost` refers to the phone.

```bash
flutter run --dart-define=API_BASE_URL=https://your-tunnel.example/api/v1
```

For a tunnel, expose the backend's port 3000 and use its HTTPS URL plus `/api/v1`. If it changes, update the define and restart. For LAN access, confirm both devices share a network and the API port is reachable. A healthy emulator connection alone does not prove phone connectivity.

For staging/release, copy `env/staging.example.json` to ignored `env/staging.json`, set the URL, then run:

```bash
flutter build apk --release --dart-define-from-file=env/staging.json
```

Never put Cloudinary secrets, JWT signing secrets, or database credentials in Flutter defines. Images upload through authenticated API endpoints; storage-provider integration is owned by the backend. JPG/PNG/WebP image uploads are supported; request attachments use a separate API contract, including supported PDF/Office formats and per-request limits.

## Attendance behavior

The flow starts with location and geofence checking. When face verification is required, Continue opens the camera and the API compares the selfie against the employee's profile-photo reference. A missing valid reference blocks attendance. When disabled, attendance can submit without a profile photo or selfie.

Outside-location behavior follows the company policy: `BLOCK`, `ALLOW_WITH_APPROVAL` (required note and pending approval), or `ALLOW` (recorded anomaly). The server validates location, face, clock windows, and duplicate attempts.

Clock In is disabled after a recorded entry; Clock Out remains available under the existing clock rules. After a recorded exit, both are disabled for that record. Pending approval is not shown as completed attendance and does not contribute to payroll.

## Visual system and navigation

The main tabs are Home, Employees, Request, Inbox, and Account. Requests uses an AppBar plus button that opens the request-category sheet.

Knect uses violet action accents, white/light-gray surfaces and neutral dark surfaces. Light/dark mode follows the device through `AppTheme`. Home quick actions and Account rows use original local SVG icons with contrasting theme colors and neutral containers. Employee avatars show profile pictures, falling back to initials for missing/failed images. See [visual system](docs/MOBILE_VISUAL_SYSTEM.md) and [flow guide](docs/FLOW.md).

Attendance Log filters by month/year. Leave Start date and End date use separate single-date selectors through the shared calendar sheet; drag-range selection is not available. Clock-out before shift end is allowed inside the configured cutoff and displays an early-leave warning. Successful profile-photo saves refresh attendance reference readiness. Photo selection includes preview, retake and explicit Save.

## Android release

Configure `MAPS_API_KEY` in ignored `android/local.properties` or the build environment. A key in the API `.env` alone does not configure the Android SDK. Enable Maps SDK for Android and restrict the key to the Android package/signing certificate. Do not commit keys or keystore passwords. Google Maps retains its required logo/legal attribution.

```bash
flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define-from-file=env/production.json
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Create the ignored production environment file with the deployed HTTPS API URL before building. The ARM64 release measured about 34.7 MiB on 29 November 2026; size can change with dependencies. R8 and resource shrinking are enabled. Unused on-device TensorFlow face enrollment/model assets were removed; identity matching runs on the API. Liveness still uses mobile detection plus server challenge checks and does not provide independently verified anti-spoofing.

## Verification and build notes

```bash
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=env/development.json
```

The targeted tests cover priority-screen navigation, request creation, narrow widths/enlarged text, attendance permission/camera error states, profile rendering, and clock-button availability. They do not replace physical-device GPS/camera acceptance. The full suite last passed 146 tests on 29 November 2026; rerun against your checkout. This records automated verification, not complete manual UAT.

Android raises third-party library Java targets to 17 in `android/build.gradle.kts`. Put `MAPS_API_KEY=...` in untracked `android/local.properties` for Google Maps tiles, and an optional release keystore in untracked `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Build per-device APKs with `flutter build apk --release --split-per-abi`. Camera/Firebase Kotlin plugin warnings are separate from a fatal manifest-merger error. Review these settings when upgrading Flutter/Gradle/plugins.

Firebase delivery needs the platform Firebase configuration and server credentials; iOS also needs APNs configuration. Inbox persistence remains the source of truth when push is unavailable.

Start with the [documentation index](docs/README.md), [current status](docs/STATUS.md), and [decisions](docs/05_DECISIONS.md).


## Request and profile usability

Inbox notifications open the related request detail on top of Inbox; Back returns to Inbox. Profile avatars can be tapped for a full, zoomable photo, and thumbnails use a circular avatar with a slightly upper-centered crop. The full photo remains available in the viewer; the API retains the full uploaded photo rather than a biometric face crop. Request reason fields dismiss the keyboard with Done, an outside tap, or a scroll. Leave requests show the earliest start date for minimum-notice leave types and validate notice against the start date, in the organization timezone. Requests labels the leave balance cards separately from submitted requests; UAT leave-type names are test fixture data.

On 29 November 2026 a targeted UAT push test was accepted by FCM and appeared as a Knect notification in Android on the connected Pixel 8 Pro. The notification was persisted in the UAT employee Inbox. No real approval or leave state was changed by the push test.

### Attendance notification refresh (2026-11-30)

Outside-location Inbox notifications open authorized approval details, including status, notes and approver comment. Push links carry `approvalId`; older location push payloads without it open Attendance Log. Foreground notifications refresh the list, badge, today schedule and open history. Attendance Log refresh reloads both history and pending clock actions so approved requests disappear from Pending.


## Reimbursement retry identity (2026-11-30)

New mobile submissions carry a UUID v4 `clientRequestId`, reused for retries while claim details remain unchanged. A nullable unique key on organization, employee and client request ID makes concurrent retries return the original claim and approval without another notification. Reusing the key with different details returns 409 REIMBURSEMENT_SUBMISSION_CONFLICT. Identical expenses with a new key remain valid. Older clients without the key retain their existing behavior. The mobile key lives for the lifetime of the open form; reopening a form starts a new submission.


Current feature coverage and limitations: [STATUS](docs/STATUS.md) and [shared feature inventory](docs/CURRENT_FEATURES.md). Historical device/build notes do not identify the latest installed version.
