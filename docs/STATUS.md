# Knect Mobile implementation status

Updated 6 December 2026. Current release source is 0.1.0+23. Earlier +9/+11/+12 device
notes and the November 29 test count are historical; verify actual package version
before a later install. See [feature inventory](CURRENT_FEATURES.md).

The employee app includes Home, directory/team, native attendance and correction
flows, leave/overtime/reimbursement, approvals, Inbox/push routing, payroll/THR,
private documents, performance goals/reviews, rich-text announcements with filters
and protected attachments, profile photos and password/account flows.

The app follows system light/dark themes and bundles Roboto/Newsreader. Home uses
the current approved card hierarchy, intended Clock In labels when its window is
blocked, and a visible cached-data refresh failure with Retry. The Home preview
fetches only three announcements; the full list keeps pagination/search/category
filters. Legacy vector splash assets and the orphan SectionHeader were removed;
startup remains native Flutter with BrandLight/wordmark and reduced-motion support.
Active gesture liveness is enforced when the server requires it. No attendance
validation, camera/geofence rule, approval or tenant boundary is weakened.

Inbox currently supports read/unread, mark-all-read, paging, foreground refresh and
swipe/Undo. Keep OS notification dismissal separate. Profile-photo avatar preview
is disabled on the current account view by user direction.

See CLEANUP_2026-12-05.md for verification. Android build/install is distinct from
iOS UAT and genuine GPS/camera/push/provider acceptance. No iOS build can be claimed
from this Windows workspace. Keep real employee data out of exported screenshots.
