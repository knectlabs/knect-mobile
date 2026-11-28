# Request attachments and calendar follow-up — 28 November 2026

Correction and overtime now use uploaded file IDs instead of trusting client-provided URLs. Each request supports up to five files. Correction accepts JPEG/PNG, PDF, CSV and XLSX up to 5 MB per file; overtime additionally accepts legacy Office, DOCX, PPTX and TXT up to 10 MB. Existing correction attachmentUrl remains available for historical clients.

Organization settings independently control correctionAttachmentRequired and overtimeAttachmentRequired (both default false). The API checks uploader ownership, organization, count, format and size when a request is submitted. A legacy URL does not satisfy mandatory evidence. Pending and decided requests retain their file metadata; approval summaries include reason and attachments.

POST /api/v1/files/attachments accepts multipart field file and returns data containing id, name, size, contentType and an authenticated API download path. GET /api/v1/files/attachments/:id checks the organization and permits the uploader, HR/company administrators, or the uploader's direct manager. Authenticated raw Cloudinary assets keep hosted files private. Local storage is used only when Cloudinary is not configured. The new table has RLS enabled with no Supabase browser-role grants.

The mobile forms share one attachment field with upload state, removal, limits, policy loading/retry and submit validation. Request details and approval sheets open documents through an authenticated download and the device's file viewer. Admin details and approvals use a cookie-authenticated download route; access tokens are never embedded in links.

All mobile day inputs use showKnectDatePicker: Select date, close, month/year navigation, Today and explicit Submit. Selecting a day alone does not change the form. Closing discards the selection. Each form retains its valid date range; month-only report/history filters retain month selection.

The visual treatment keeps Knect's violet accent, Roboto, existing form spacing and bottom-sheet structure. Limits and errors appear at the attachment field. The redundant correction introduction and server implementation hint were removed.

Talenta reference sources:
- https://help-center.talenta.co/hc/id/articles/9133874017689-Bagaimana-Cara-Melakukan-Request-Attendance
- https://help-center.talenta.co/hc/id/articles/35171540121625-Bagaimana-Cara-Mengaktifkan-Mandatory-Attachment-pada-Request-Attendance
- https://help-center.talenta.co/hc/id/articles/48743315775001-Bagaimana-Cara-Request-Overtime-Tampilan-Baru

Talenta documents mandatory attendance evidence; Knect's separate overtime requirement is an organization option approved in this follow-up. Reference screenshots remain local and are excluded from commits.

Verification: API unit/security tests, real multipart upload and request/approval integration against local PostgreSQL, private Cloudinary upload/download checksum, admin tests and production build, mobile tests at narrow widths with enlarged text and light/dark date-sheet coverage. A physical Android file-picker/viewer check remains a user acceptance step; automated tests do not substitute for that check.

## Leave evidence follow-up (2026-11-28)

Leave requests now accept the same attachmentIds array (five files, 10 MB each). The selected leave type's requiresProof flag controls mobile validation; the API rejects submission without proof and checks the ownership of uploaded IDs. Existing proofUrl remains supported for older clients. Leave details and approval summaries return attachment snapshots. Admin leave details now read leaveType/requestedDays from the API contract and display private downloads.

## Login revamp (2026-11-28)

Login retains the Knect icon, violet action, Roboto, autofill, password visibility and forgot-password routing. The gradient band and overlapping panel were replaced by a compact header and direct form on the theme surface. Light/dark and enlarged text on narrow displays are covered by widget tests.
