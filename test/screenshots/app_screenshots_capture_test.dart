import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/core/time/format.dart';
import 'package:knect_mobile/features/announcements/presentation/announcement_detail_screen.dart';
import 'package:knect_mobile/features/announcements/presentation/announcements_screen.dart';
import 'package:knect_mobile/features/approvals/presentation/approvals_screen.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/presentation/attendance_screen.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/auth/domain/auth_models.dart';
import 'package:knect_mobile/features/auth/presentation/password_screen.dart';
import 'package:knect_mobile/features/documents/presentation/my_documents_screen.dart';
import 'package:knect_mobile/features/payroll/presentation/payslip_detail_screen.dart';
import 'package:knect_mobile/features/payroll/presentation/payslips_screen.dart';
import 'package:knect_mobile/features/performance/presentation/my_goals_screen.dart';
import 'package:knect_mobile/features/performance/presentation/my_reviews_screen.dart';
import 'package:knect_mobile/features/profile/presentation/profile_photo_screen.dart';
import 'package:knect_mobile/features/reimbursement/presentation/reimbursement_form.dart';
import 'package:knect_mobile/features/reimbursement/presentation/reimbursements_screen.dart';
import 'package:knect_mobile/features/requests/presentation/request_forms.dart';
import 'package:knect_mobile/main.dart';
import 'package:knect_mobile/shared/widgets/startup_splash.dart';

import '../support/fake_auth_repository.dart';
import '../support/fake_token_storage.dart';

/// Automated full-app Golden PNG screenshot suite for Knect Mobile.
///
/// Uses strictly fictional Indonesian sample data (PT Nusantara Digital Solusi)
/// so no real employee PII ever appears in exported documentation screenshots.
///
/// Run capture mode:
///   KNECT_CAPTURE_SCREENSHOTS=1 flutter test test/screenshots/app_screenshots_capture_test.dart
/// Or via PowerShell:
///   .\scripts\capture_screenshots.ps1
const _outputDir = 'docs/screenshots';
const _viewport = Size(390, 844);
const _pixelRatio = 2.0;

const _sampleOrg = OrganizationSummary(
  id: 'org-nds-01',
  name: 'PT Nusantara Digital Solusi',
  code: 'NDS',
  timezone: 'Asia/Jakarta',
);

const _employeeUser = CurrentUser(
  id: 'usr-nadia',
  email: 'nadia.kartika@nusantaradigital.id',
  role: UserRole.employee,
  organization: _sampleOrg,
);

const _managerUser = CurrentUser(
  id: 'usr-budi',
  email: 'budi.santoso@nusantaradigital.id',
  role: UserRole.manager,
  organization: _sampleOrg,
);

/// Realistic fictional API fixtures for all Knect Mobile endpoints.
class _ShowcaseFixtures implements HttpClientAdapter {
  _ShowcaseFixtures({required this.asManager});

  final bool asManager;

  @override
  void close({bool force = false}) {}

  String get _todayIso => Clock.iso(Clock.today('Asia/Jakarta'));

  String _daysAgoIso(int days) =>
      Clock.iso(Clock.today('Asia/Jakarta').subtract(Duration(days: days)));

  String _daysFromNowIso(int days) =>
      Clock.iso(Clock.today('Asia/Jakarta').add(Duration(days: days)));

  Map<String, Object?> _myProfile() {
    if (asManager) {
      return {
        'id': 'emp-budi',
        'employeeCode': 'NDS-2021-004',
        'fullName': 'Budi Santoso',
        'email': 'budi.santoso@nusantaradigital.id',
        'phone': '+62 811-8802-4190',
        'joinDate': '2021-06-14',
        'status': 'ACTIVE',
        'department': {'id': 'dept-prod', 'name': 'Product & Engineering'},
        'position': {'id': 'pos-em', 'name': 'Engineering Manager'},
        'office': {'id': 'off-jkt', 'name': 'Kantor Pusat Jakarta Selatan'},
        'manager': {'id': 'emp-dir', 'name': 'Hendra Kusuma'},
        'emergencyContactName': 'Ratna Santoso',
        'emergencyContactPhone': '+62 812-9044-1182',
      };
    }
    return {
      'id': 'emp-nadia',
      'employeeCode': 'NDS-2024-018',
      'fullName': 'Nadia Kartika',
      'email': 'nadia.kartika@nusantaradigital.id',
      'phone': '+62 812-8840-2190',
      'joinDate': '2024-03-04',
      'status': 'ACTIVE',
      'department': {'id': 'dept-prod', 'name': 'Product & Design'},
      'position': {'id': 'pos-spd', 'name': 'Senior Product Designer'},
      'office': {'id': 'off-jkt', 'name': 'Kantor Pusat Jakarta Selatan'},
      'manager': {'id': 'emp-budi', 'name': 'Budi Santoso'},
      'emergencyContactName': 'Rudi Kartika',
      'emergencyContactPhone': '+62 811-9023-4410',
    };
  }

  Map<String, Object?> _todaySchedule() {
    final nowUtc = DateTime.now().toUtc();
    final today = _todayIso;
    return {
      'date': today,
      'timezone': 'Asia/Jakarta',
      'status': 'SCHEDULED',
      'startsAt': '${today}T02:00:00Z', // 09:00 WIB
      'endsAt': '${today}T11:00:00Z', // 18:00 WIB
      'lateAfter': '${today}T02:15:00Z',
      'clockInOpensAt':
          nowUtc.subtract(const Duration(hours: 4)).toIso8601String(),
      'clockInClosesAt': nowUtc.add(const Duration(hours: 4)).toIso8601String(),
      'clockOutOpensAt':
          nowUtc.subtract(const Duration(hours: 1)).toIso8601String(),
      'clockOutClosesAt':
          nowUtc.add(const Duration(hours: 6)).toIso8601String(),
      'shift': {
        'name': 'Regular Shift',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
      },
      'office': {
        'name': 'Kantor Pusat Jakarta Selatan',
        'latitude': -6.2245,
        'longitude': 106.8095,
        'radiusMeters': 150,
      },
      'outsideLocationAttendancePolicy': 'ALLOW_WITH_APPROVAL',
      'faceVerificationRequired': true,
      'faceReferenceReady': true,
      'livenessRequired': false,
    };
  }

  Map<String, Object?> _todayRecord() {
    final today = _todayIso;
    return {
      'id': 'att-today',
      'employee': {'id': asManager ? 'emp-budi' : 'emp-nadia'},
      'date': today,
      'timezone': 'Asia/Jakarta',
      'status': 'PRESENT',
      'shift': {'name': 'Regular Shift'},
      'office': {'name': 'Kantor Pusat Jakarta Selatan'},
      'clockInAt': '${today}T01:52:00Z', // 08:52 WIB
      'clockOutAt': null,
      'clockInDistanceM': 24.0,
      'clockInLocationValid': true,
      'lateMinutes': 0,
      'earlyLeaveMinutes': 0,
      'workMinutes': null,
      'isSuspicious': false,
      'anomalies': <Object>[],
    };
  }

  List<Map<String, Object?>> _attendanceHistory() {
    final empId = asManager ? 'emp-budi' : 'emp-nadia';
    final d0 = _todayIso;
    final d1 = _daysAgoIso(1);
    final d2 = _daysAgoIso(2);
    final d3 = _daysAgoIso(3);
    final d4 = _daysAgoIso(4);
    final d5 = _daysAgoIso(5);
    return [
      {
        'id': 'att-0',
        'employee': {'id': empId},
        'date': d0,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d0}T01:52:00Z',
        'clockOutAt': null,
        'clockInDistanceM': 24.0,
        'clockInLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': null,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'att-1',
        'employee': {'id': empId},
        'date': d1,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d1}T01:48:00Z',
        'clockOutAt': '${d1}T11:12:00Z',
        'clockInDistanceM': 18.0,
        'clockInLocationValid': true,
        'clockOutLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': 504,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'att-2',
        'employee': {'id': empId},
        'date': d2,
        'timezone': 'Asia/Jakarta',
        'status': 'LATE',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d2}T02:14:00Z',
        'clockOutAt': '${d2}T11:05:00Z',
        'clockInDistanceM': 31.0,
        'clockInLocationValid': true,
        'clockOutLocationValid': true,
        'lateMinutes': 14,
        'earlyLeaveMinutes': 0,
        'workMinutes': 471,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'att-3',
        'employee': {'id': empId},
        'date': d3,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d3}T01:55:00Z',
        'clockOutAt': '${d3}T11:20:00Z',
        'clockInDistanceM': 22.0,
        'clockInLocationValid': true,
        'clockOutLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': 505,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'att-4',
        'employee': {'id': empId},
        'date': d4,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d4}T01:45:00Z',
        'clockOutAt': '${d4}T11:00:00Z',
        'clockInDistanceM': 15.0,
        'clockInLocationValid': true,
        'clockOutLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': 495,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'att-5',
        'employee': {'id': empId},
        'date': d5,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${d5}T01:57:00Z',
        'clockOutAt': '${d5}T11:30:00Z',
        'clockInDistanceM': 42.0,
        'clockInLocationValid': true,
        'clockOutLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': 513,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
    ];
  }

  List<Map<String, Object?>> _directory() => [
        {
          'id': 'emp-ayu',
          'employeeCode': 'NDS-2023-012',
          'fullName': 'Ayu Lestari',
          'position': 'QA Automation Engineer',
          'department': 'Product & Engineering',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'ayu.lestari@nusantaradigital.id',
          'phone': '0812-3310-8841',
          'managerId': 'emp-budi',
          'onLeaveToday': true,
        },
        {
          'id': 'emp-budi',
          'employeeCode': 'NDS-2021-004',
          'fullName': 'Budi Santoso',
          'position': 'Engineering Manager',
          'department': 'Product & Engineering',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'budi.santoso@nusantaradigital.id',
          'phone': '0811-8802-4190',
          'managerId': 'emp-hendra',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-dimas',
          'employeeCode': 'NDS-2024-021',
          'fullName': 'Dimas Wijaya',
          'position': 'Backend Engineer',
          'department': 'Product & Engineering',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'dimas.wijaya@nusantaradigital.id',
          'phone': '0813-4421-0932',
          'managerId': 'emp-budi',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-fajar',
          'employeeCode': 'NDS-2022-009',
          'fullName': 'Fajar Nugroho',
          'position': 'People Operations Lead',
          'department': 'Human Resources',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'fajar.nugroho@nusantaradigital.id',
          'phone': '0812-7761-2045',
          'managerId': 'emp-hendra',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-nadia',
          'employeeCode': 'NDS-2024-018',
          'fullName': 'Nadia Kartika',
          'position': 'Senior Product Designer',
          'department': 'Product & Design',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'nadia.kartika@nusantaradigital.id',
          'phone': '0812-8840-2190',
          'managerId': 'emp-budi',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-raka',
          'employeeCode': 'NDS-2023-015',
          'fullName': 'Raka Pratama',
          'position': 'Mobile Engineer (Flutter)',
          'department': 'Product & Engineering',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'raka.pratama@nusantaradigital.id',
          'phone': '0856-9120-7743',
          'managerId': 'emp-budi',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-siti',
          'employeeCode': 'NDS-2024-025',
          'fullName': 'Siti Rahmawati',
          'position': 'Frontend Engineer',
          'department': 'Product & Engineering',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'siti.rahmawati@nusantaradigital.id',
          'phone': '0815-6630-1988',
          'managerId': 'emp-budi',
          'onLeaveToday': false,
        },
        {
          'id': 'emp-tari',
          'employeeCode': 'NDS-2023-019',
          'fullName': 'Tari Wulandari',
          'position': 'Finance & Payroll Specialist',
          'department': 'Finance',
          'office': 'Kantor Pusat Jakarta Selatan',
          'email': 'tari.wulandari@nusantaradigital.id',
          'phone': '0812-9901-5534',
          'managerId': 'emp-hendra',
          'onLeaveToday': true,
        },
      ];

  List<Map<String, Object?>> _teamAttendance() {
    final today = _todayIso;
    return [
      {
        'id': 'tatt-nadia',
        'employee': {'id': 'emp-nadia'},
        'date': today,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'clockInAt': '${today}T01:52:00Z',
        'clockOutAt': null,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'tatt-raka',
        'employee': {'id': 'emp-raka'},
        'date': today,
        'timezone': 'Asia/Jakarta',
        'status': 'LATE',
        'clockInAt': '${today}T02:18:00Z',
        'clockOutAt': null,
        'lateMinutes': 18,
        'earlyLeaveMinutes': 0,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
      {
        'id': 'tatt-dimas',
        'employee': {'id': 'emp-dimas'},
        'date': today,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'clockInAt': '${today}T01:47:00Z',
        'clockOutAt': null,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'isSuspicious': false,
        'anomalies': <Object>[],
      },
    ];
  }

  List<Map<String, Object?>> _announcements() => [
        {
          'id': 'ann-1',
          'title': 'Jadwal Cuti Bersama & Operasional Akhir Tahun 2026',
          'category': 'HOLIDAY',
          'status': 'PUBLISHED',
          'authorName': 'People Operations',
          'publishedAt': '2026-12-05T03:15:00Z',
          'createdAt': '2026-12-05T03:15:00Z',
          'bodyText':
              'Sehubungan dengan libur Natal dan Tahun Baru, operasional kantor disesuaikan mulai 24 Desember 2026 hingga 1 Januari 2027.',
          'body': '''
<h2>Ketentuan Libur &amp; Cuti Bersama</h2>
<p>Halo rekan-rekan tim Nusantara Digital Solusi, berikut jadwal penyesuaian operasional kantor untuk periode akhir tahun 2026:</p>
<ul>
  <li><strong>24 Desember 2026:</strong> Kerja fleksibel hingga pukul 15.00 WIB</li>
  <li><strong>25 – 26 Desember 2026:</strong> Libur Nasional &amp; Cuti Bersama Natal</li>
  <li><strong>31 Desember 2026:</strong> Cuti Bersama Akhir Tahun</li>
  <li><strong>1 Januari 2027:</strong> Libur Tahun Baru Masehi</li>
</ul>
<blockquote>Pastikan pengajuan cuti tambahan diajukan minimal H-3 melalui tab Request di aplikasi Knect agar manajer dapat mengatur rotasi tim.</blockquote>
<h3>Dukungan On-Call</h3>
<p>Tim infrastruktur dan dukungan pelanggan yang bertugas sesuai jadwal piket akan menerima kompensasi lembur hari libur sesuai ketentuan perusahaan.</p>
''',
          'attachments': [
            {
              'id': 'att-file-1',
              'name': 'SK_Cuti_Bersama_NDS_2026.pdf',
              'contentType': 'application/pdf',
              'size': 248320,
              'url': '/api/v1/files/attachments/att-file-1',
            },
            {
              'id': 'att-file-2',
              'name': 'Jadwal_Piket_OnCall_Desember.xlsx',
              'contentType':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'size': 46080,
              'url': '/api/v1/files/attachments/att-file-2',
            },
          ],
        },
        {
          'id': 'ann-2',
          'title': 'Undangan Company Town Hall Q4 & Year-End Gathering',
          'category': 'EVENT',
          'status': 'PUBLISHED',
          'authorName': 'Internal Comms',
          'publishedAt': '2026-12-03T07:00:00Z',
          'createdAt': '2026-12-03T07:00:00Z',
          'bodyText':
              'Mari hadir dalam Town Hall Q4 untuk meninjau capaian produk 2026, roadmap 2027, serta penghargaan karyawan terbaik.',
          'body':
              '<p>Mari hadir dalam Town Hall Q4 di Auditorium Lantai 8 pada hari Jumat, 18 Desember 2026 pukul 14.00 WIB.</p>',
          'attachments': [
            {
              'id': 'att-file-3',
              'name': 'Rundown_TownHall_Q4_2026.pdf',
              'contentType': 'application/pdf',
              'size': 182400,
              'url': '/api/v1/files/attachments/att-file-3',
            },
          ],
        },
        {
          'id': 'ann-3',
          'title': 'Pembaruan Kebijakan Reimbursement Perjalanan Dinas',
          'category': 'POLICY',
          'status': 'PUBLISHED',
          'authorName': 'Finance & HR',
          'publishedAt': '2026-11-28T02:30:00Z',
          'createdAt': '2026-11-28T02:30:00Z',
          'bodyText':
              'Efektif 1 Desember 2026, seluruh klaim transportasi dan akomodasi wajib melampirkan struk digital melalui menu Reimbursement.',
          'body':
              '<p>Efektif 1 Desember 2026, seluruh klaim perjalanan dinas diproses otomatis maksimal 5 hari kerja setelah persetujuan manajer.</p>',
          'attachments': <Object>[],
        },
        {
          'id': 'ann-4',
          'title': 'Pembukaan Siklus Performance Review H2 2026',
          'category': 'HR',
          'status': 'PUBLISHED',
          'authorName': 'People Operations',
          'publishedAt': '2026-11-20T04:00:00Z',
          'createdAt': '2026-11-20T04:00:00Z',
          'bodyText':
              'Self-assessment karyawan dibuka hingga 20 Desember 2026. Perbarui progres My Goals Anda sebelum mengisi review.',
          'body':
              '<p>Silakan selesaikan evaluasi mandiri Anda melalui menu My Reviews sebelum tenggat waktu.</p>',
          'attachments': <Object>[],
        },
      ];

  List<Map<String, Object?>> _notifications() => [
        {
          'id': 'notif-1',
          'type': 'REQUEST_APPROVED',
          'title': 'Overtime request approved',
          'message':
              'Budi Santoso approved your 2h 30m overtime for Sprint Release Deployment.',
          'data': {
            'approvalId': 'apr-hist-1',
            'targetType': 'OVERTIME_REQUEST',
            'targetId': 'ot-1',
          },
          'readAt': null,
          'createdAt': '${_todayIso}T02:10:00Z',
        },
        {
          'id': 'notif-2',
          'type': 'ANNOUNCEMENT_PUBLISHED',
          'title':
              'New announcement: Jadwal Cuti Bersama & Operasional Akhir Tahun 2026',
          'message':
              'Sehubungan dengan libur Natal dan Tahun Baru, operasional kantor disesuaikan mulai 24 Desember 2026.',
          'data': {'announcementId': 'ann-1'},
          'readAt': null,
          'createdAt': '${_daysAgoIso(1)}T03:15:00Z',
        },
        {
          'id': 'notif-3',
          'type': 'APPROVAL_REQUESTED',
          'title': 'Leave request awaiting review',
          'message': 'Nadia Kartika submitted Annual Leave (2 days).',
          'data': {
            'approvalId': 'apr-1',
            'targetType': 'LEAVE_REQUEST',
            'targetId': 'lv-1',
          },
          'readAt': null,
          'createdAt': '${_daysAgoIso(1)}T08:40:00Z',
        },
        {
          'id': 'notif-4',
          'type': 'REQUEST_APPROVED',
          'title': 'Payslip November 2026 is ready',
          'message':
              'Your finalized monthly payslip for November 2026 is now available to view.',
          'data': null,
          'readAt': '${_daysAgoIso(2)}T05:00:00Z',
          'createdAt': '${_daysAgoIso(3)}T02:00:00Z',
        },
        {
          'id': 'notif-5',
          'type': 'REQUEST_REJECTED',
          'title': 'Reimbursement claim returned',
          'message':
              'Office supplies claim Rp 195.000 requires itemized tax invoice receipt.',
          'data': null,
          'readAt': '${_daysAgoIso(4)}T09:15:00Z',
          'createdAt': '${_daysAgoIso(5)}T06:20:00Z',
        },
      ];

  List<Map<String, Object?>> _approvals({required bool pending}) {
    if (pending) {
      return [
        {
          'id': 'apr-1',
          'targetType': 'LEAVE_REQUEST',
          'status': 'PENDING',
          'currentStep': 1,
          'requester': {'id': 'emp-nadia', 'name': 'Nadia Kartika'},
          'summary': {
            'title': 'Annual Leave',
            'subtitle': '22 Dec – 23 Dec · 2 days',
            'reason':
                'Family year-end trip to Yogyakarta. Design handoff for Sprint 24 is already completed and documented.',
            'attachments': <Object>[],
          },
          'steps': [
            {
              'stepOrder': 1,
              'label': 'Direct Manager',
              'approverRole': 'MANAGER',
              'isCurrent': true,
              'status': 'PENDING',
              'approver': {'name': 'Budi Santoso'},
            },
            {
              'stepOrder': 2,
              'label': 'HR Verification',
              'approverRole': 'HR',
              'isCurrent': false,
              'status': 'PENDING',
              'approver': null,
            },
          ],
          'createdAt': '${_todayIso}T01:30:00Z',
        },
        {
          'id': 'apr-2',
          'targetType': 'OVERTIME_REQUEST',
          'status': 'PENDING',
          'currentStep': 1,
          'requester': {'id': 'emp-raka', 'name': 'Raka Pratama'},
          'summary': {
            'title': '2h 0m overtime',
            'subtitle': '${_daysAgoIso(1)} · 18:30–20:30',
            'reason': 'Hotfix build & regression verification for v2.4 release',
            'attachments': <Object>[],
          },
          'steps': [
            {
              'stepOrder': 1,
              'label': 'Direct Manager',
              'approverRole': 'MANAGER',
              'isCurrent': true,
              'status': 'PENDING',
              'approver': {'name': 'Budi Santoso'},
            },
          ],
          'createdAt': '${_daysAgoIso(1)}T11:45:00Z',
        },
        {
          'id': 'apr-3',
          'targetType': 'ATTENDANCE_CORRECTION',
          'status': 'PENDING',
          'currentStep': 1,
          'requester': {'id': 'emp-dimas', 'name': 'Dimas Wijaya'},
          'summary': {
            'title': 'Correction · 10 Dec',
            'subtitle': 'In 08:55 · Out 18:10',
            'reason':
                'Phone battery ran out before clocking out after client migration call.',
            'attachments': <Object>[],
          },
          'steps': [
            {
              'stepOrder': 1,
              'label': 'Direct Manager',
              'approverRole': 'MANAGER',
              'isCurrent': true,
              'status': 'PENDING',
              'approver': {'name': 'Budi Santoso'},
            },
          ],
          'createdAt': '${_daysAgoIso(2)}T04:15:00Z',
        },
      ];
    }
    return [
      {
        'id': 'apr-d1',
        'targetType': 'LEAVE_REQUEST',
        'status': 'APPROVED',
        'currentStep': 1,
        'requester': {'id': 'emp-ayu', 'name': 'Ayu Lestari'},
        'summary': {
          'title': 'Annual Leave',
          'subtitle': '$_todayIso · 1 day',
          'reason': 'Personal family matter in Bandung.',
          'attachments': <Object>[],
        },
        'steps': [
          {
            'stepOrder': 1,
            'label': 'Direct Manager',
            'approverRole': 'MANAGER',
            'isCurrent': false,
            'status': 'APPROVED',
            'approver': {'name': 'Budi Santoso'},
            'comment': 'Approved, safe travels.',
          },
        ],
        'createdAt': '${_daysAgoIso(4)}T03:00:00Z',
      },
      {
        'id': 'apr-d2',
        'targetType': 'OVERTIME_REQUEST',
        'status': 'APPROVED',
        'currentStep': 1,
        'requester': {'id': 'emp-nadia', 'name': 'Nadia Kartika'},
        'summary': {
          'title': '2h 30m overtime',
          'subtitle': '${_daysAgoIso(3)} · 18:00–20:30',
          'reason': 'Sprint 24 UI polish and design QA before release freeze.',
          'attachments': <Object>[],
        },
        'steps': [
          {
            'stepOrder': 1,
            'label': 'Direct Manager',
            'approverRole': 'MANAGER',
            'isCurrent': false,
            'status': 'APPROVED',
            'approver': {'name': 'Budi Santoso'},
            'comment': 'Thanks for wrapping up the release assets.',
          },
        ],
        'createdAt': '${_daysAgoIso(3)}T12:15:00Z',
      },
      {
        'id': 'apr-d3',
        'targetType': 'ATTENDANCE_CORRECTION',
        'status': 'REJECTED',
        'currentStep': 1,
        'requester': {'id': 'emp-siti', 'name': 'Siti Rahmawati'},
        'summary': {
          'title': 'Correction · 02 Dec',
          'subtitle': 'In 09:00 · Out 18:00',
          'reason': 'Forgot to tap clock-in.',
          'attachments': <Object>[],
        },
        'steps': [
          {
            'stepOrder': 1,
            'label': 'Direct Manager',
            'approverRole': 'MANAGER',
            'isCurrent': false,
            'status': 'REJECTED',
            'approver': {'name': 'Budi Santoso'},
            'comment': 'Please attach supporting screenshot or WFH log.',
          },
        ],
        'createdAt': '${_daysAgoIso(7)}T06:00:00Z',
      },
    ];
  }

  Map<String, Object?> _payslipDetail() => {
        'id': 'pe-nov-2026',
        'payrollPeriodId': 'pp-nov-2026',
        'employee': {'name': 'Nadia Kartika', 'code': 'NDS-2024-018'},
        'basicSalary': '12500000.00',
        'totalAllowance': '2250000.00',
        'overtimeAmount': '650000.00',
        'grossSalary': '15400000.00',
        'totalDeduction': '1275000.00',
        'taxAmount': '645000.00',
        'netSalary': '14125000.00',
        'status': 'FINALIZED',
        'lines': [
          {
            'id': 'ln-1',
            'componentType': 'EARNING',
            'code': 'BASIC',
            'name': 'Gaji Pokok (Basic Salary)',
            'amount': '12500000.00',
          },
          {
            'id': 'ln-2',
            'componentType': 'EARNING',
            'code': 'ALW_TRANS',
            'name': 'Tunjangan Transportasi',
            'amount': '1000000.00',
          },
          {
            'id': 'ln-3',
            'componentType': 'EARNING',
            'code': 'ALW_MEAL',
            'name': 'Tunjangan Makan',
            'amount': '1250000.00',
          },
          {
            'id': 'ln-4',
            'componentType': 'EARNING',
            'code': 'OVERTIME',
            'name': 'Lembur Disetujui (4.5 jam)',
            'amount': '650000.00',
          },
          {
            'id': 'ln-5',
            'componentType': 'DEDUCTION',
            'code': 'BPJS_KES_EMP',
            'name': 'BPJS Kesehatan (1%)',
            'amount': '120000.00',
          },
          {
            'id': 'ln-6',
            'componentType': 'DEDUCTION',
            'code': 'BPJS_JHT_EMP',
            'name': 'BPJS Ketenagakerjaan JHT (2%)',
            'amount': '250000.00',
          },
          {
            'id': 'ln-7',
            'componentType': 'DEDUCTION',
            'code': 'BPJS_JP_EMP',
            'name': 'BPJS Jaminan Pensiun (1%)',
            'amount': '100423.00',
          },
          {
            'id': 'ln-8',
            'componentType': 'DEDUCTION',
            'code': 'PPH21_TER',
            'name': 'PPh 21 (TER Kategori A)',
            'amount': '804577.00',
          },
          {
            'id': 'ln-9',
            'componentType': 'BENEFIT',
            'code': 'BPJS_KES_COMP',
            'name': 'BPJS Kesehatan (Perusahaan 4%)',
            'amount': '480000.00',
          },
          {
            'id': 'ln-10',
            'componentType': 'BENEFIT',
            'code': 'BPJS_JHT_COMP',
            'name': 'BPJS JHT (Perusahaan 3.7%)',
            'amount': '462500.00',
          },
        ],
      };

  Map<String, Object?> _reviewPendingDetail() => {
        'id': 'rev-h2-self',
        'cycle': {'name': 'H2 2026 Performance Review'},
        'employee': {'name': 'Nadia Kartika'},
        'reviewer': {'name': 'Nadia Kartika'},
        'reviewType': 'SELF',
        'status': 'PENDING',
        'overallRating': '4.5',
        'submittedAt': null,
        'answers': [
          {
            'id': 'ans-1',
            'questionKey': '1. Delivery & Product Craft',
            'rating': '4.5',
            'answer':
                'Led the design system unification across Knect Mobile and Admin Web, reducing UI handoff defects by 35%.',
          },
          {
            'id': 'ans-2',
            'questionKey': '2. Cross-team Collaboration',
            'rating': '4.5',
            'answer':
                'Facilitated weekly design-engineering syncs and usability testing sessions with HR pilot users.',
          },
          {
            'id': 'ans-3',
            'questionKey': '3. Growth Priorities for 2027',
            'rating': '',
            'answer':
                'Deepen accessibility auditing (WCAG AA) and mentor two junior product designers.',
          },
        ],
      };

  Map<String, Object?> _reviewSubmittedDetail() => {
        'id': 'rev-h1-mgr',
        'cycle': {'name': 'H1 2026 Performance Review'},
        'employee': {'name': 'Nadia Kartika'},
        'reviewer': {'name': 'Budi Santoso'},
        'reviewType': 'MANAGER',
        'status': 'SUBMITTED',
        'overallRating': '4.6',
        'submittedAt': '2026-07-10T08:30:00Z',
        'answers': [
          {
            'id': 'ans-m1',
            'questionKey': 'Product Craft & UX Quality',
            'rating': '4.8',
            'answer':
                'Consistently delivers crisp, user-tested flows with high attention to edge cases and mobile ergonomics.',
          },
          {
            'id': 'ans-m2',
            'questionKey': 'Ownership & Initiative',
            'rating': '4.5',
            'answer':
                'Proactively audited attendance and leave request journeys, cutting completion time significantly.',
          },
          {
            'id': 'ans-m3',
            'questionKey': 'Communication & Stakeholder Alignment',
            'rating': '4.5',
            'answer':
                'Clear design specs and responsive collaboration with Flutter and NestJS engineers.',
          },
        ],
      };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    Object? value;
    Map<String, Object?>? meta;

    if (path == '/organization') {
      value = {
        'correctionAttachmentRequired': false,
        'overtimeAttachmentRequired': false,
      };
    } else if (path == '/employees/me') {
      value = _myProfile();
    } else if (path == '/schedules/me/today') {
      value = _todaySchedule();
    } else if (path == '/attendance/me/today') {
      value = _todayRecord();
    } else if (path == '/attendance/me/history') {
      value = _attendanceHistory();
      meta = {'page': 1, 'totalPages': 1};
    } else if (path == '/attendance') {
      value = _teamAttendance();
    } else if (path == '/directory') {
      value = _directory();
      meta = {'page': 1, 'totalPages': 1};
    } else if (path == '/leave-types') {
      value = [
        {
          'id': 'lt-annual',
          'name': 'Annual Leave',
          'paid': true,
          'requiresProof': false,
          'minimumNoticeDays': 3,
        },
        {
          'id': 'lt-sick',
          'name': 'Sick Leave',
          'paid': true,
          'requiresProof': true,
          'minimumNoticeDays': 0,
        },
        {
          'id': 'lt-marriage',
          'name': 'Marriage Leave',
          'paid': true,
          'requiresProof': true,
          'minimumNoticeDays': 7,
        },
        {
          'id': 'lt-unpaid',
          'name': 'Unpaid Leave',
          'paid': false,
          'requiresProof': false,
          'minimumNoticeDays': 3,
        },
      ];
    } else if (path == '/leave-balances/me') {
      value = [
        {
          'leaveType': {'id': 'lt-annual', 'name': 'Annual Leave'},
          'year': 2026,
          'remaining': 11,
          'pending': 2,
          'available': 9,
        },
        {
          'leaveType': {'id': 'lt-sick', 'name': 'Sick Leave'},
          'year': 2026,
          'remaining': 12,
          'pending': 0,
          'available': 12,
        },
        {
          'leaveType': {'id': 'lt-marriage', 'name': 'Marriage Leave'},
          'year': 2026,
          'remaining': 3,
          'pending': 0,
          'available': 3,
        },
      ];
    } else if (path == '/leave-requests/me') {
      value = [
        {
          'id': 'lv-1',
          'status': 'PENDING',
          'reason': 'Family year-end trip to Yogyakarta',
          'approvalId': 'apr-1',
          'submittedAt': '${_todayIso}T01:30:00Z',
          'startDate': _daysFromNowIso(8),
          'endDate': _daysFromNowIso(9),
          'requestedDays': 2,
          'leaveType': {'name': 'Annual Leave'},
        },
        {
          'id': 'lv-2',
          'status': 'APPROVED',
          'reason': 'Medical checkup and rest per doctor note',
          'approvalId': 'apr-old-1',
          'submittedAt': '${_daysAgoIso(18)}T02:00:00Z',
          'startDate': _daysAgoIso(17),
          'endDate': _daysAgoIso(17),
          'requestedDays': 1,
          'leaveType': {'name': 'Sick Leave'},
        },
      ];
    } else if (path == '/overtime/me') {
      value = [
        {
          'id': 'ot-1',
          'status': 'APPROVED',
          'reason': 'Sprint 24 UI polish and release sign-off',
          'approvalId': 'apr-d2',
          'submittedAt': '${_daysAgoIso(3)}T12:15:00Z',
          'date': _daysAgoIso(3),
          'startAt': '${_daysAgoIso(3)}T11:00:00Z',
          'endAt': '${_daysAgoIso(3)}T13:30:00Z',
          'requestedMinutes': 150,
          'approvedMinutes': 150,
        },
        {
          'id': 'ot-2',
          'status': 'PENDING',
          'reason': 'Client workshop deck & interactive prototype preparation',
          'approvalId': 'apr-ot-2',
          'submittedAt': '${_daysAgoIso(1)}T11:00:00Z',
          'date': _daysAgoIso(1),
          'startAt': '${_daysAgoIso(1)}T11:30:00Z',
          'endAt': '${_daysAgoIso(1)}T13:30:00Z',
          'requestedMinutes': 120,
          'approvedMinutes': null,
        },
      ];
    } else if (path == '/attendance-corrections/me') {
      value = [
        {
          'id': 'corr-1',
          'status': 'PENDING',
          'reason':
              'Forgot to clock out after late client demo at Senayan office.',
          'approvalId': 'apr-corr-1',
          'submittedAt': '${_daysAgoIso(2)}T02:20:00Z',
          'date': _daysAgoIso(3),
          'requestedClockInAt': '${_daysAgoIso(3)}T01:55:00Z',
          'requestedClockOutAt': '${_daysAgoIso(3)}T11:15:00Z',
        },
        {
          'id': 'corr-2',
          'status': 'APPROVED',
          'reason': 'GPS signal drift inside basement parking lot.',
          'approvalId': 'apr-corr-2',
          'submittedAt': '${_daysAgoIso(12)}T03:00:00Z',
          'date': _daysAgoIso(13),
          'requestedClockInAt': '${_daysAgoIso(13)}T01:58:00Z',
          'requestedClockOutAt': '${_daysAgoIso(13)}T11:02:00Z',
        },
      ];
    } else if (path == '/announcements') {
      final limit = (options.queryParameters['limit'] as num?)?.toInt() ?? 25;
      final list = _announcements();
      value = list.take(limit).toList();
      meta = {'page': 1, 'totalPages': 1};
    } else if (path.startsWith('/announcements/')) {
      final id = path.split('/').last;
      value = _announcements().firstWhere(
        (a) => a['id'] == id,
        orElse: () => _announcements().first,
      );
    } else if (path == '/notifications/me') {
      value = _notifications();
      meta = {'page': 1, 'totalPages': 1};
    } else if (path == '/notifications/me/unread-count') {
      value = {'unread': 3};
    } else if (path == '/approvals/me') {
      final view = options.queryParameters['view']?.toString() ?? 'pending';
      value = _approvals(pending: view == 'pending');
    } else if (path == '/payroll/me/payslips') {
      value = [
        {
          'payrollEmployeeId': 'pe-nov-2026',
          'period': {
            'id': 'pp-nov-2026',
            'name': 'November 2026',
            'startDate': '2026-11-01',
            'endDate': '2026-11-30',
            'finalizedAt': '2026-11-28T08:00:00Z',
          },
          'grossSalary': '15400000.00',
          'totalDeduction': '1275000.00',
          'netSalary': '14125000.00',
        },
        {
          'payrollEmployeeId': 'pe-oct-2026',
          'period': {
            'id': 'pp-oct-2026',
            'name': 'October 2026',
            'startDate': '2026-10-01',
            'endDate': '2026-10-31',
            'finalizedAt': '2026-10-28T08:00:00Z',
          },
          'grossSalary': '14750000.00',
          'totalDeduction': '1180000.00',
          'netSalary': '13570000.00',
        },
        {
          'payrollEmployeeId': 'pe-sep-2026',
          'period': {
            'id': 'pp-sep-2026',
            'name': 'September 2026',
            'startDate': '2026-09-01',
            'endDate': '2026-09-30',
            'finalizedAt': '2026-09-28T08:00:00Z',
          },
          'grossSalary': '14750000.00',
          'totalDeduction': '1180000.00',
          'netSalary': '13570000.00',
        },
      ];
    } else if (path.startsWith('/payroll/me/payslips/')) {
      value = _payslipDetail();
    } else if (path == '/payroll/thr/me') {
      value = [
        {
          'id': 'thr-2026-idulfitri',
          'name': 'THR Idul Fitri 2026',
          'holidayType': 'IDUL_FITRI',
          'holidayDate': '2026-03-20',
          'serviceMonths': 24,
          'prorationNumerator': 12,
          'prorationDenominator': 12,
          'grossThr': '14750000.00',
          'taxAmount': '737500.00',
          'netThr': '14012500.00',
        },
      ];
    } else if (path == '/reimbursements/me') {
      value = [
        {
          'id': 'reimb-1',
          'category': 'TRANSPORT',
          'amount': '285000.00',
          'currency': 'IDR',
          'expenseDate': _daysAgoIso(1),
          'description':
              'Taxi & toll fees for client usability testing session at SCBD',
          'receiptUrl': '/api/v1/files/images/receipt-1.jpg',
          'status': 'PENDING',
          'decisionNote': null,
          'approvalId': 'apr-r1',
          'submittedAt': '${_daysAgoIso(1)}T09:15:00Z',
        },
        {
          'id': 'reimb-2',
          'category': 'MEALS',
          'amount': '420000.00',
          'currency': 'IDR',
          'expenseDate': _daysAgoIso(5),
          'description':
              'Team lunch during Sprint 24 release retrospective (6 pax)',
          'receiptUrl': '/api/v1/files/images/receipt-2.jpg',
          'status': 'APPROVED',
          'decisionNote': 'Approved per monthly team allowance.',
          'approvalId': 'apr-r2',
          'submittedAt': '${_daysAgoIso(5)}T10:00:00Z',
        },
        {
          'id': 'reimb-3',
          'category': 'MEDICAL',
          'amount': '750000.00',
          'currency': 'IDR',
          'expenseDate': _daysAgoIso(14),
          'description': 'Outpatient clinic consultation & prescription',
          'receiptUrl': '/api/v1/files/images/receipt-3.jpg',
          'status': 'APPROVED',
          'decisionNote': 'Covered under outpatient benefit.',
          'approvalId': 'apr-r3',
          'submittedAt': '${_daysAgoIso(13)}T04:00:00Z',
        },
        {
          'id': 'reimb-4',
          'category': 'OFFICE_SUPPLIES',
          'amount': '195000.00',
          'currency': 'IDR',
          'expenseDate': _daysAgoIso(20),
          'description': 'Ergonomic laptop stand & USB-C adapter',
          'receiptUrl': null,
          'status': 'REJECTED',
          'decisionNote': 'Please attach itemized store invoice.',
          'approvalId': 'apr-r4',
          'submittedAt': '${_daysAgoIso(19)}T07:30:00Z',
        },
      ];
    } else if (path == '/performance/goals/me') {
      value = [
        {
          'id': 'goal-1',
          'title': 'Ship Knect Mobile Design System v2.0',
          'description':
              'Standardize spacing, typography, dark-mode tokens, and component specs across all 14 employee modules.',
          'goalType': 'OKR',
          'targetValue': '100',
          'currentValue': '85',
          'weight': '40',
          'startDate': '2026-10-01',
          'endDate': '2026-12-31',
          'status': 'ACTIVE',
        },
        {
          'id': 'goal-2',
          'title': 'Conduct Quarterly HR & Employee Usability Studies',
          'description':
              'Complete 4 moderated usability sessions covering Live Attendance, Leave Requests, and Payslip flows.',
          'goalType': 'KPI',
          'targetValue': '4',
          'currentValue': '3',
          'weight': '30',
          'startDate': '2026-10-01',
          'endDate': '2026-12-20',
          'status': 'ACTIVE',
        },
        {
          'id': 'goal-3',
          'title': 'Reduce Mobile Onboarding Drop-off by 20%',
          'description':
              'Streamline first-time activation, password setup, and face enrollment guidance.',
          'goalType': 'OKR',
          'targetValue': '100',
          'currentValue': '100',
          'weight': '30',
          'startDate': '2026-07-01',
          'endDate': '2026-09-30',
          'status': 'COMPLETED',
        },
      ];
    } else if (path == '/performance/reviews/me') {
      value = {
        'toWrite': [
          {
            'id': 'rev-h2-self',
            'cycle': {'name': 'H2 2026 Performance Review'},
            'employee': {'name': 'Nadia Kartika'},
            'reviewer': {'name': 'Nadia Kartika'},
            'reviewType': 'SELF',
            'status': 'PENDING',
            'overallRating': null,
            'submittedAt': null,
            'answers': <Object>[],
          },
        ],
        'aboutMe': [
          {
            'id': 'rev-h1-mgr',
            'cycle': {'name': 'H1 2026 Performance Review'},
            'employee': {'name': 'Nadia Kartika'},
            'reviewer': {'name': 'Budi Santoso'},
            'reviewType': 'MANAGER',
            'status': 'SUBMITTED',
            'overallRating': '4.6',
            'submittedAt': '2026-07-10T08:30:00Z',
            'answers': <Object>[],
          },
        ],
      };
    } else if (path == '/performance/reviews/rev-h2-self') {
      value = _reviewPendingDetail();
    } else if (path == '/performance/reviews/rev-h1-mgr') {
      value = _reviewSubmittedDetail();
    } else if (path == '/documents/me') {
      value = [
        {
          'id': 'doc-1',
          'attachmentId': 'att-doc-1',
          'category': 'CONTRACT',
          'title': 'Perjanjian Kerja PKWTT — Senior Product Designer',
          'documentNumber': 'HR/PKWTT/2024/018',
          'version': 2,
          'expiresAt': null,
          'fileName': 'PKWTT_Nadia_Kartika_v2.pdf',
          'contentType': 'application/pdf',
          'attachmentUrl': '/api/v1/files/attachments/att-doc-1',
          'createdAt': '2026-03-04T02:00:00Z',
        },
        {
          'id': 'doc-2',
          'attachmentId': 'att-doc-2',
          'category': 'TAX',
          'title': 'Bukti Potong PPh 21 (Form 1721-A1) Tahun 2025',
          'documentNumber': '1721A1-2025-0018',
          'version': 1,
          'expiresAt': null,
          'fileName': 'Form_1721A1_2025_Nadia.pdf',
          'contentType': 'application/pdf',
          'attachmentUrl': '/api/v1/files/attachments/att-doc-2',
          'createdAt': '2026-02-15T04:00:00Z',
        },
        {
          'id': 'doc-3',
          'attachmentId': 'att-doc-3',
          'category': 'POLICY',
          'title': 'Employee Handbook & Code of Conduct 2026',
          'documentNumber': 'POL-HR-2026-01',
          'version': 3,
          'expiresAt': null,
          'fileName': 'NDS_Employee_Handbook_2026.pdf',
          'contentType': 'application/pdf',
          'attachmentUrl': '/api/v1/files/attachments/att-doc-3',
          'createdAt': '2026-01-10T03:00:00Z',
        },
        {
          'id': 'doc-4',
          'attachmentId': 'att-doc-4',
          'category': 'INSURANCE',
          'title': 'Kartu Kepesertaan BPJS Kesehatan & Asuransi Rawat Inap',
          'documentNumber': 'INS-2026-88412',
          'version': 1,
          'expiresAt': '2027-03-31',
          'fileName': 'Asuransi_Kesehatan_2026.pdf',
          'contentType': 'application/pdf',
          'attachmentUrl': '/api/v1/files/attachments/att-doc-4',
          'createdAt': '2026-04-01T02:30:00Z',
        },
      ];
    } else {
      value = <Object>[];
    }

    final body = <String, Object?>{'data': value};
    if (meta != null) body['meta'] = meta;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Future<void> _loadFonts() async {
  // Load bundled DMSans weights so golden PNGs render exact typography.
  final dmSans = FontLoader('DMSans');
  for (final path in const [
    'assets/fonts/DMSans-Regular.ttf',
    'assets/fonts/DMSans-Medium.ttf',
    'assets/fonts/DMSans-SemiBold.ttf',
    'assets/fonts/DMSans-Bold.ttf',
  ]) {
    final file = File(path);
    if (file.existsSync()) {
      dmSans.addFont(file.readAsBytes().then(ByteData.sublistView));
    }
  }
  await dmSans.load();

  // Locate MaterialIcons font from env override or Flutter SDK cache.
  final iconCandidates = <String>[
    if (Platform.environment['KNECT_UI_ICON_FONT'] case final String p) p,
    if (Platform.environment['FLUTTER_ROOT'] case final String root)
      '$root${Platform.pathSeparator}bin${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts${Platform.pathSeparator}material_fonts${Platform.pathSeparator}materialicons-regular.otf',
    ..._discoverIconFontsFromExecutable(),
  ];
  for (final path in iconCandidates) {
    final file = File(path);
    if (file.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(file.readAsBytes().then(ByteData.sublistView));
      await loader.load();
      break;
    }
  }
}

List<String> _discoverIconFontsFromExecutable() {
  final results = <String>[];
  var dir = File(Platform.resolvedExecutable).parent;
  for (var depth = 0; depth < 8; depth++) {
    final sep = Platform.pathSeparator;
    final candidate =
        '${dir.path}${sep}material_fonts${sep}materialicons-regular.otf';
    results.add(candidate);
    final cacheCandidate =
        '${dir.path}${sep}bin${sep}cache${sep}artifacts${sep}material_fonts${sep}materialicons-regular.otf';
    results.add(cacheCandidate);
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return results;
}

void _configureViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.physicalSize = _viewport * _pixelRatio;
  tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
  tester.platformDispatcher.textScaleFactorTestValue = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _pumpApp(
  WidgetTester tester, {
  bool signedIn = true,
  bool asManager = false,
}) async {
  _configureViewport(tester);
  final user = asManager ? _managerUser : _employeeUser;
  final authRepo = FakeAuthRepository(stored: signedIn)..user = user;
  final authCubit = AuthCubit(authRepo);
  await authCubit.restoreSession();
  final config = AppConfig.fromEnvironment(
    environmentName: 'development',
    apiBaseUrl: 'http://localhost:3000/api/v1',
  );
  final dio = Dio()..httpClientAdapter = _ShowcaseFixtures(asManager: asManager);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('screenshot.root'),
      child: KnectApp(
        config: config,
        apiClient: ApiClient(
          config: config,
          tokenStorage: FakeTokenStorage(),
          dio: dio,
        ),
        authRepository: authRepo,
        authCubit: authCubit,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String fileName) async {
  await tester.pump();
  expect(tester.takeException(), isNull);
  if (Platform.environment['KNECT_CAPTURE_SCREENSHOTS'] != '1') return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('screenshot.root')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_outputDir);
    await dir.create(recursive: true);
    await File('${dir.path}/$fileName')
        .writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
  });
}

NavigatorState _rootNav(WidgetTester tester) {
  final ctx = tester.element(find.byType(KnectApp));
  final appRouterNav =
      tester.state<NavigatorState>(find.byType(Navigator).first);
  assert(ctx.mounted);
  return appRouterNav;
}

void main() {
  setUpAll(_loadFonts);

  group('01-04 Startup & Auth', () {
    testWidgets('01 splash screen', (tester) async {
      _configureViewport(tester);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('screenshot.root'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: const Scaffold(
              body: MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: SplashArtwork(milliseconds: 2000, dark: false),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Your workspace, connected.'), findsOneWidget);
      await _capture(tester, '01_splash_screen.png');
    });

    testWidgets('02-03 login and forgot password', (tester) async {
      await _pumpApp(tester, signedIn: false);
      await tester.enterText(
        find.byKey(const Key('login.email')),
        'nadia.kartika@nusantaradigital.id',
      );
      await tester.enterText(
        find.byKey(const Key('login.password')),
        'KnectSample2026!',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '02_auth_login.png');

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('password.email')),
        'nadia.kartika@nusantaradigital.id',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '03_auth_forgot_password.png');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('04 change password', (tester) async {
      await _pumpApp(tester);
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const PasswordScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Change password'), findsWidgets);
      await _capture(tester, '04_auth_change_password.png');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('05-10 Home & Attendance', () {
    testWidgets('05-06 home employee and all apps sheet', (tester) async {
      await _pumpApp(tester);
      expect(find.text('Nadia Kartika'), findsOneWidget);
      await _capture(tester, '05_home_employee.png');

      await tester.tap(find.byKey(const Key('home.app.All Apps')));
      await tester.pumpAndSettle();
      expect(find.text('All apps'), findsOneWidget);
      await _capture(tester, '06_home_all_apps_sheet.png');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('07-10 attendance live, log, result, and outside-range sheet',
        (tester) async {
      await _pumpApp(tester);

      // 07 Live Attendance
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const AttendanceScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Live Attendance'), findsOneWidget);
      await _capture(tester, '07_attendance_live.png');

      // 08 Attendance Log
      await tester.tap(find.byKey(const Key('attendance.viewLog')));
      await tester.pumpAndSettle();
      expect(find.text('Attendance log'), findsOneWidget);
      await _capture(tester, '08_attendance_log.png');

      // 09 Clock Result
      final today = Clock.iso(Clock.today('Asia/Jakarta'));
      final sampleRecord = AttendanceRecord.fromJson({
        'id': 'att-result-1',
        'employee': {'id': 'emp-nadia'},
        'date': today,
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'office': {'name': 'Kantor Pusat Jakarta Selatan'},
        'clockInAt': '${today}T01:52:00Z',
        'clockOutAt': null,
        'clockInDistanceM': 24.0,
        'clockInLocationValid': true,
        'lateMinutes': 0,
        'earlyLeaveMinutes': 0,
        'workMinutes': null,
        'isSuspicious': false,
        'anomalies': <Object>[],
      });
      _rootNav(tester).push(
        MaterialPageRoute<void>(
          builder: (_) => ClockResultScreen(
            action: ClockAction.clockIn,
            record: sampleRecord,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('You are clocked in'), findsOneWidget);
      await _capture(tester, '09_attendance_clock_result.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 10 Outside Office Location Attendance Sheet
      showModalBottomSheet<void>(
        context: tester.element(find.text('Live Attendance')),
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => ClockOutsideLocationSheet(
          action: ClockAction.clockIn,
          distance: 420,
          office: AttendanceOffice.fromJson({
            'name': 'Kantor Pusat Jakarta Selatan',
            'latitude': -6.2245,
            'longitude': 106.8095,
            'radiusMeters': 150,
          }),
          policy: 'ALLOW_WITH_APPROVAL',
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('clock.outsideNote')),
        'On-site design review at client office in SCBD',
      );
      await tester.pumpAndSettle();
      expect(find.text('Outside office range'), findsOneWidget);
      await _capture(tester, '10_attendance_outside_location.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('11-16 Requests & Forms', () {
    testWidgets('11-16 requests segments and forms', (tester) async {
      await _pumpApp(tester);

      // Navigate to Requests tab
      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(find.text('Leave balances'), findsOneWidget);
      await _capture(tester, '11_requests_leave.png');

      // Overtime segment
      await tester.tap(find.text('Overtime'));
      await tester.pumpAndSettle();
      expect(find.textContaining('overtime'), findsWidgets);
      await _capture(tester, '12_requests_overtime.png');

      // Correction segment
      await tester.tap(find.text('Correction'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Correction ·'), findsWidgets);
      await _capture(tester, '13_requests_correction.png');

      // 14 Leave Form
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const LeaveFormScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('leave.type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annual Leave').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('request.reason')),
        'Family year-end holiday to Bandung',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '14_request_form_leave.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 15 Overtime Form
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const OvertimeFormScreen()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('request.reason')),
        'Production release deployment & post-deploy monitoring',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '15_request_form_overtime.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 16 Attendance Correction Form
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const CorrectionFormScreen()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('request.reason')),
        'Forgot to clock out after client presentation at Senayan',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '16_request_form_correction.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('17-20 Announcements & Inbox', () {
    testWidgets('17-18 announcements list and detail', (tester) async {
      await _pumpApp(tester);

      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const AnnouncementsScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Announcements'), findsOneWidget);
      await _capture(tester, '17_announcements_list.png');

      await tester.tap(
        find.text('Jadwal Cuti Bersama & Operasional Akhir Tahun 2026'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
      await _capture(tester, '18_announcement_detail.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('19 inbox notifications (employee)', (tester) async {
      await _pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav.inbox')));
      await tester.pumpAndSettle();
      expect(find.text('Mark all as read'), findsOneWidget);
      await _capture(tester, '19_inbox_notifications.png');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('20 inbox need my approval (manager/HR)', (tester) async {
      await _pumpApp(tester, asManager: true);
      await tester.tap(find.byKey(const Key('nav.inbox')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Need My Approval'));
      await tester.pumpAndSettle();
      expect(find.text('Nadia Kartika'), findsOneWidget);
      await _capture(tester, '20_inbox_manager_approvals.png');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('21-24 Payslip & Reimbursement', () {
    testWidgets('21-22 payslip list (with THR) and payslip detail',
        (tester) async {
      await _pumpApp(tester);

      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const PayslipsScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('THR Idul Fitri 2026'), findsOneWidget);
      await _capture(tester, '21_payslips_list.png');

      await tester.tap(find.byKey(const Key('payslip.item.pp-nov-2026')));
      await tester.pumpAndSettle();
      expect(find.byType(PayslipDetailScreen), findsOneWidget);
      expect(find.text('Take home pay'), findsOneWidget);
      await _capture(tester, '22_payslip_detail.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('23-24 reimbursement list and claim form', (tester) async {
      await _pumpApp(tester);

      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const ReimbursementsScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Transport'), findsOneWidget);
      await _capture(tester, '23_reimbursements_list.png');

      await tester.tap(find.byKey(const Key('reimbursement.new')));
      await tester.pumpAndSettle();
      expect(find.byType(ReimbursementFormScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('reimbursement.category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transport').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('reimbursement.amount')),
        '285000',
      );
      await tester.enterText(
        find.byKey(const Key('reimbursement.description')),
        'Taxi & toll fees for client usability testing session at SCBD',
      );
      await tester.pumpAndSettle();
      await _capture(tester, '24_reimbursement_form.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('25-29 Performance (Goals & Reviews)', () {
    testWidgets('25-26 my goals list and edit goal form', (tester) async {
      await _pumpApp(tester);

      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const MyGoalsScreen()),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Ship Knect Mobile Design System v2.0'),
        findsOneWidget,
      );
      await _capture(tester, '25_goals_list.png');

      await tester.tap(find.byKey(const Key('goal.item.goal-1')));
      await tester.pumpAndSettle();
      expect(find.text('Update goal'), findsOneWidget);
      await _capture(tester, '26_goal_detail_edit.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('27-29 my reviews list, submitted detail, and pending form',
        (tester) async {
      await _pumpApp(tester);

      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const MyReviewsScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('To complete'), findsOneWidget);
      expect(find.text('About me'), findsOneWidget);
      await _capture(tester, '27_reviews_list.png');

      await tester.tap(find.byKey(const Key('review.item.rev-h1-mgr')));
      await tester.pumpAndSettle();
      expect(find.text('Overall rating'), findsOneWidget);
      expect(find.text('4.6'), findsOneWidget);
      await _capture(tester, '28_review_detail_submitted.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('review.item.rev-h2-self')));
      await tester.pumpAndSettle();
      expect(find.text('Save & submit'), findsOneWidget);
      await _capture(tester, '29_review_form_pending.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('30-34 Documents, Account & Directory', () {
    testWidgets('30-34 documents, account, employment info, photo, directory',
        (tester) async {
      await _pumpApp(tester);

      // 30 My Documents
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const MyDocumentsScreen()),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Perjanjian Kerja PKWTT — Senior Product Designer'),
        findsOneWidget,
      );
      await _capture(tester, '30_documents_list.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 31 Account / Profile tab
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();
      expect(find.text('Personal Info'), findsOneWidget);
      await _capture(tester, '31_account_profile.png');

      // 32 Employment Info
      await tester.tap(find.text('Employment Info'));
      await tester.pumpAndSettle();
      expect(find.text('Senior Product Designer'), findsOneWidget);
      await _capture(tester, '32_account_employment_info.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 33 Profile Photo screen
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const ProfilePhotoScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add a profile photo'), findsOneWidget);
      await _capture(tester, '33_account_profile_photo.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 34 Employees Directory tab
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      expect(find.text('On leave today'), findsOneWidget);
      await _capture(tester, '34_employees_directory.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('35-39 Manager/HR Approvals & Team Activity', () {
    testWidgets('35-39 manager direct reports, team activity, and approvals',
        (tester) async {
      await _pumpApp(tester, asManager: true);

      // 35 Home scrolled to My direct reports
      await tester.scrollUntilVisible(
        find.byKey(const Key('home.viewActivity')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('My direct reports'), findsOneWidget);
      await _capture(tester, '35_manager_home_direct_reports.png');

      // 36 Team Activity screen
      await tester.tap(find.byKey(const Key('home.viewActivity')));
      await tester.pumpAndSettle();
      expect(find.text('Team activity'), findsOneWidget);
      await _capture(tester, '36_manager_team_activity.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 37 Approvals Pending tab
      _rootNav(tester).push(
        MaterialPageRoute<void>(builder: (_) => const ApprovalsScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Approvals'), findsOneWidget);
      expect(find.text('Nadia Kartika'), findsOneWidget);
      await _capture(tester, '37_manager_approvals_pending.png');

      // 38 Approval Decision Review bottom sheet (multi-step approval)
      await tester.tap(find.text('Nadia Kartika'));
      await tester.pumpAndSettle();
      expect(find.text('Review request'), findsOneWidget);
      expect(find.textContaining('Approval stages · 1 of 2'), findsOneWidget);
      await _capture(tester, '38_manager_approval_review_sheet.png');
      _rootNav(tester).pop();
      await tester.pumpAndSettle();

      // 39 Approvals Decided tab
      await tester.tap(find.text('Decided'));
      await tester.pumpAndSettle();
      expect(find.text('Ayu Lestari'), findsOneWidget);
      await _capture(tester, '39_manager_approvals_decided.png');

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
