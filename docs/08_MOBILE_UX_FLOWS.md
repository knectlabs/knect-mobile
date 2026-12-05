# Knect — Mobile UX Flow Notes

Primary UI reference: **Mekari Talenta**, visually differentiated.

Secondary interaction references:
- `qyupaww/flutter-hris`
- Horilla HR Mobile

## Design Principle

Use familiar HRIS patterns but do not copy pixel-for-pixel.

Knect should feel:
- modern
- clean
- enterprise-ready
- mobile-first
- simple for employees
- distinct from Talenta visually

## Main Employee Navigation

Recommended tabs:

```text
Home
Attendance
Requests
Payroll
Profile
```

Potential future:
- Team for manager role

## Home

Should show:

- greeting
- current date/time
- today's shift
- work status
- clock-in / clock-out CTA
- worked hours
- break status
- late status
- leave balance summary
- quick request
- announcement card
- notification badge

## Attendance

Flow:

```text
Open attendance
→ request/check location permission
→ obtain GPS
→ show map/current location
→ show office/geofence context
→ capture selfie
→ submit
→ backend validates
→ result screen
```

States:

- loading GPS
- permission denied
- GPS disabled
- low accuracy
- outside geofence
- camera denied
- upload failed
- success
- flagged/suspicious
- already clocked in

## Requests

Contains:

- leave
- overtime
- attendance correction
- future shift change
- future work type

## Payroll

- payroll periods
- payslip detail
- earnings
- deductions
- net salary

## Profile

- employee identity
- department
- position
- manager
- office
- employment type
- contract
- documents
- settings
- logout

## Manager Mode

Additional features:

- approval inbox
- My Team
- team attendance
- leave overlap warning
- pending requests
- team status

## Loading Convention

Every screen must define:

- initial loading
- pull-to-refresh/loading
- empty
- error
- content

Use skeleton loading where it improves perceived performance.

## Environments

Mobile should support:

- dev
- staging
- production

API base URL must never be hardcoded in UI code.


## Home visual integration (2026-12-05)
Home: brand/notifications/account -> greeting/date -> today's attendance ->
Services (existing shortcut routes plus All Apps) -> Recent requests (latest two
by submittedAt) -> Announcements -> direct reports when applicable.
Recent request rows open existing RequestTargetScreen, retaining server ownership
checks and normal request detail errors/retry. View all opens the Requests tab.
Clock action selection still uses TodayStatus.next; pending server approvals are
shown explicitly. No submission or approval is performed by opening Home.


### Home attendance action and refresh feedback (2026-12-05)
The button label follows the outstanding action (needsClockIn); enabling and
submission still follow TodayStatus.next. Before clock-in opens and after its
window closes, Clock In remains visible but disabled with the existing window
explanation. Clock-out and pending approval behavior are unchanged.
A failed schedule refresh retains the last loaded schedule and displays an inline
live-region notice with Retry. Retry reloads TodayCubit; a successful response
removes the notice. An initial load failure keeps its existing full error state.
