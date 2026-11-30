import 'package:dio/dio.dart';
import 'request_attachment.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

class LeaveType {
  LeaveType.fromJson(Json json)
      : id = json.str('id'),
        name = json.str('name'),
        paid = json['paid'] == true,
        requiresProof = json['requiresProof'] == true,
        minimumNoticeDays = json.intOrNull('minimumNoticeDays') ?? 0;

  final String id;
  final String name;
  final bool paid;
  final bool requiresProof;
  final int minimumNoticeDays;
}

class LeaveBalance {
  LeaveBalance.fromJson(Json json)
      : leaveTypeId = json.obj('leaveType').str('id'),
        leaveTypeName = json.obj('leaveType').str('name'),
        year = json.integer('year'),
        remaining = (json['remaining'] as num).toDouble(),
        pending = (json['pending'] as num).toDouble(),
        available = (json['available'] as num).toDouble();

  final String leaveTypeId;
  final String leaveTypeName;
  final int year;
  final double remaining;
  final double pending;
  final double available;
}

/// Common shape of the employee's own requests for list display.
sealed class EmployeeRequest {
  EmployeeRequest(Json json)
      : id = json.str('id'),
        status = json.str('status'),
        reason = json.strOrNull('reason') ?? '',
        approvalId = json.strOrNull('approvalId'),
        submittedAt = json.time('submittedAt'),
        attachments = ((json['attachments'] as List?) ?? [])
            .map((file) => RequestAttachment.fromJson(Json.from(file as Map)))
            .toList();

  final String id;
  final String status;
  final String reason;
  final String? approvalId;
  final DateTime submittedAt;
  final List<RequestAttachment> attachments;

  bool get isPending => status == 'PENDING';
}

class LeaveRequest extends EmployeeRequest {
  LeaveRequest.fromJson(super.json)
      : leaveTypeName = json.obj('leaveType').str('name'),
        startDate = json.str('startDate'),
        endDate = json.str('endDate'),
        requestedDays = (json['requestedDays'] as num).toDouble(),
        proofUrl = json.strOrNull('proofUrl'),
        decidedAt = json.timeOrNull('decidedAt'),
        cancelledAt = json.timeOrNull('cancelledAt');

  final String leaveTypeName;
  final String startDate;
  final String endDate;
  final double requestedDays;
  final String? proofUrl;
  final DateTime? decidedAt;
  final DateTime? cancelledAt;
}

class OvertimeRequest extends EmployeeRequest {
  OvertimeRequest.fromJson(super.json)
      : date = json.str('date'),
        startAt = json.time('startAt'),
        endAt = json.time('endAt'),
        requestedMinutes = json.integer('requestedMinutes'),
        approvedMinutes = json.intOrNull('approvedMinutes'),
        decidedAt = json.timeOrNull('decidedAt');

  final String date;
  final DateTime startAt;
  final DateTime endAt;
  final int requestedMinutes;
  final int? approvedMinutes;
  final DateTime? decidedAt;
}

class CorrectionRequest extends EmployeeRequest {
  CorrectionRequest.fromJson(super.json)
      : date = json.str('date'),
        clockInAt = json.timeOrNull('requestedClockInAt'),
        clockOutAt = json.timeOrNull('requestedClockOutAt'),
        attachmentUrl = json.strOrNull('attachmentUrl'),
        decidedAt = json.timeOrNull('decidedAt');

  final String date;
  final DateTime? clockInAt;
  final DateTime? clockOutAt;
  final String? attachmentUrl;
  final DateTime? decidedAt;
}

/// A notification target for one employee request.
class RequestTarget {
  const RequestTarget({required this.type, required this.id, this.approvalId});

  final String type;
  final String id;
  final String? approvalId;
}

class RequestsRepository {
  RequestsRepository(this._api);

  final ApiClient _api;

  Future<List<LeaveType>> leaveTypes() async => dataList(
        await _api.dio.get('/leave-types', queryParameters: {'limit': 100}),
      ).map(LeaveType.fromJson).toList();

  Future<List<LeaveBalance>> leaveBalances() async =>
      dataList(await _api.dio.get('/leave-balances/me'))
          .map(LeaveBalance.fromJson)
          .toList();

  Future<List<LeaveRequest>> leaveRequests() async => dataList(
        await _api.dio
            .get('/leave-requests/me', queryParameters: {'limit': 50}),
      ).map(LeaveRequest.fromJson).toList();

  Future<List<OvertimeRequest>> overtime() async => dataList(
        await _api.dio.get('/overtime/me', queryParameters: {'limit': 50}),
      ).map(OvertimeRequest.fromJson).toList();

  Future<List<CorrectionRequest>> corrections() async => dataList(
        await _api.dio
            .get('/attendance-corrections/me', queryParameters: {'limit': 50}),
      ).map(CorrectionRequest.fromJson).toList();

  /// Fetches the exact request referenced by an in-app or push notification.
  Future<EmployeeRequest> request(RequestTarget target) async {
    final path = switch (target.type) {
      'LEAVE_REQUEST' => '/leave-requests',
      'OVERTIME_REQUEST' => '/overtime',
      'ATTENDANCE_CORRECTION' => '/attendance-corrections',
      _ => throw ArgumentError.value(
          target.type,
          'target.type',
          'Unknown request type',
        ),
    };
    final json = data(await _api.dio.get('$path/${target.id}'));
    return switch (target.type) {
      'LEAVE_REQUEST' => LeaveRequest.fromJson(json),
      'OVERTIME_REQUEST' => OvertimeRequest.fromJson(json),
      'ATTENDANCE_CORRECTION' => CorrectionRequest.fromJson(json),
      _ => throw StateError('Unknown request type'),
    };
  }

  Future<void> submitLeave({
    required String leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    List<String> attachmentIds = const [],
  }) =>
      _api.dio.post('/leave-requests', data: {
        'leaveTypeId': leaveTypeId,
        'startDate': startDate,
        'endDate': endDate,
        'reason': reason,
        if (attachmentIds.isNotEmpty) 'attachmentIds': attachmentIds,
      });

  Future<void> submitOvertime({
    required String date,
    required String startTime,
    required String endTime,
    required String reason,
    List<String> attachmentIds = const [],
  }) =>
      _api.dio.post('/overtime', data: {
        'date': date,
        'startTime': startTime,
        'endTime': endTime,
        'reason': reason,
        if (attachmentIds.isNotEmpty) 'attachmentIds': attachmentIds,
      });

  Future<void> submitCorrection({
    required String date,
    DateTime? clockInAt,
    DateTime? clockOutAt,
    required String reason,
    List<String> attachmentIds = const [],
  }) =>
      _api.dio.post('/attendance-corrections', data: {
        'date': date,
        if (clockInAt != null) 'clockInAt': clockInAt.toUtc().toIso8601String(),
        if (clockOutAt != null)
          'clockOutAt': clockOutAt.toUtc().toIso8601String(),
        'reason': reason,
        if (attachmentIds.isNotEmpty) 'attachmentIds': attachmentIds,
      });

  Future<bool> attachmentRequired(String kind) async {
    final organization = data(await _api.dio.get('/organization'));
    return organization['${kind}AttachmentRequired'] == true;
  }

  Future<RequestAttachment> uploadAttachment(
          String name, List<int> bytes) async =>
      RequestAttachment.fromJson(data(await _api.dio.post('/files/attachments',
          data: FormData.fromMap(
              {'file': MultipartFile.fromBytes(bytes, filename: name)}))));

  Future<List<int>> downloadAttachment(String id) async {
    final response = await _api.dio.get<List<int>>('/files/attachments/$id',
        options: Options(responseType: ResponseType.bytes));
    return response.data!;
  }

  Future<void> cancel(EmployeeRequest request) {
    final path = switch (request) {
      LeaveRequest() => '/leave-requests',
      OvertimeRequest() => '/overtime',
      CorrectionRequest() => '/attendance-corrections',
    };
    return _api.dio.post('$path/${request.id}/cancel');
  }
}
