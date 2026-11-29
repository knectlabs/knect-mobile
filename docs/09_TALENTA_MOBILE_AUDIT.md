# Talenta Mobile behavior audit

Reviewed 28 November 2026 against official Mekari help articles and Knect mobile/API code. This is a scoped comparison of implemented employee flows, not a claim of complete product parity or completed physical-device UAT.

| Flow | Finding and action |
| --- | --- |
| Home | Existing shortcuts, schedule and pending clock action remain. Spacing was increased in the preceding change. |
| Clock timing | Early clock-out is allowed and counted; confirmation warns about early leave. HR-defined opening/closing windows remain authoritative. |
| Missing profile photo | Added a direct Add profile photo action from the blocking attendance dialog. Successful upload refreshes schedule readiness. |
| Photo capture | Previously uploaded immediately after selection. Now shows preview, retake and explicit Save; normalizes EXIF rotation and JPEG format; preserves the selected photo on failure. |
| Photo rejection | Previously grouped worker/model errors with photo-quality rejection. API now distinguishes no face, multiple faces, unreadable image and service failure. Matching threshold and exactly-one-face rule remain. The reported personal photo has not been inspected, so its specific rejection reason still needs a retry against the updated API. |
| Map | Google Maps (`google_maps_flutter`), with Google's required logo and legal link only. See 05_DECISIONS.md (2026-11-29). |
| Policy-dependent steps | Location-only attendance now says Step 1 of 1; selfie/liveness flows remain two steps. |
| Location result | Fixed clock-in result to read clockInLocationValid instead of always treating the location as inside. |
| Outside location | Default organization policy changed from `BLOCK` to `ALLOW_WITH_APPROVAL` so outside-range clock-in/out works with mandatory notes and manager/HR approval. Out-of-range sheet uses a clean left-aligned `×` close icon and proceeds directly without a second confirmation sheet. `BLOCK` / `ALLOW` remain configurable in Admin. |
| Selfie and liveness | Talenta Live Attendance uses a single selfie capture with passive server validation rather than active head-turn/blink/smile prompts. Mobile now routes directly to `ClockSelfieScreen` (with flash toggle and oval guide) and active organizations default `livenessRequired` to `false`; server 1:1 face verification remains active when enabled. |
| Requests and attachments | Existing leave/overtime/correction forms, shared calendar and upload policies remain. Overtime supports up to 5 files/10 MB each; correction uses 5 files/5 MB each. |
| Inbox/approvals | Existing notifications and approval tabs remain, including per-request decisions and approval status. Bulk decisions remain backlog. |
| Profile change approval | Talenta can route photo changes through HR approval. Knect currently applies a validated own-profile update directly; matching that workflow requires a new approval target and is not delivered here. |
| Payslip access | Talenta supports extra verification before viewing payslips. Knect currently uses the authenticated employee session and tenant ownership, without a separate payslip challenge. This remains a documented product difference. |
| Additional Talenta capabilities | Breaks, multi-shift selection, offline attendance syncing, live tracking and assigned overtime claims are not implemented in this batch. Do not expose placeholder actions or describe them as delivered. |

## Official references

- [Mobile overview](https://help-center.talenta.co/hc/en-us/articles/11578076026009-Overview-of-Talenta-Mobile)
- [Attendance policy variants](https://help-center.talenta.co/hc/en-us/articles/11235256760345-How-to-Perform-Live-Attendance-on-Talenta-Mobile)
- [Selfie criteria](https://help-center.talenta.co/hc/en-us/articles/15111654253465-Liveness-Validation-Selfie-Guide-on-Talenta-Live-Attendance)
- [Profile photo change requests](https://help-center.talenta.co/hc/en-us/articles/11374232182553-How-to-Request-a-Profile-Picture-Change-in-Talenta-Mobile)
- [Overtime attachments](https://help-center.talenta.co/hc/en-us/articles/48743315775001-How-to-Request-Overtime-New-Interface)
- [Attendance correction](https://help-center.talenta.co/hc/en-us/articles/9133874017689-How-to-Submit-an-Attendance-Request)
- [Approval inbox](https://help-center.talenta.co/hc/en-us/articles/11339374449945-How-to-Manage-Time-Off-on-Needs-My-Approval)
- [Payslip verification](https://help-center.talenta.co/hc/en-us/articles/11231612095129-How-to-View-Payslip-on-Talenta-Mobile)
- [OSM tile attribution requirements](https://operations.osmfoundation.org/policies/tiles/)

Only public example photos were used for inference checks; no employee biometric records were enrolled by those checks.
