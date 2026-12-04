import '../../requests/data/request_attachment.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

class ApprovalStepItem {
  ApprovalStepItem.fromJson(Json json)
      : stepOrder = json.numOrNull('stepOrder')?.toInt() ?? 1,
        label = json.strOrNull('label'),
        approverRole = json.strOrNull('approverRole'),
        isCurrent = json['isCurrent'] == true,
        status = json.strOrNull('status') ?? 'PENDING',
        approverName = json.objOrNull('approver')?.strOrNull('name'),
        comment = json.strOrNull('comment');

  final int stepOrder;
  final String? label;
  final String? approverRole;
  final bool isCurrent;
  final String status;
  final String? approverName;
  final String? comment;

  String get actorLabel {
    if (approverName != null && approverName!.isNotEmpty) return approverName!;
    return switch (approverRole) {
      'COMPANY_ADMIN' => 'Company Admin',
      'HR' => 'HR Pool',
      _ => 'HR Pool',
    };
  }
}

class Approval {
  Approval.fromJson(Json json)
      : id = json.str('id'),
        targetType = json.str('targetType'),
        reason = json.objOrNull('summary')?.strOrNull('reason'),
        attachments = ((json.objOrNull('summary')?['attachments'] as List?) ??
                [])
            .map((file) => RequestAttachment.fromJson(Json.from(file as Map)))
            .toList(),
        status = json.str('status'),
        currentStep = json.numOrNull('currentStep')?.toInt() ?? 1,
        steps = json.list('steps').map(ApprovalStepItem.fromJson).toList(),
        requesterName = json.obj('requester').str('name'),
        title = json.objOrNull('summary')?.str('title'),
        subtitle = json.objOrNull('summary')?.strOrNull('subtitle'),
        comment = json
            .list('steps')
            .map((step) => step.strOrNull('comment'))
            .whereType<String>()
            .lastOrNull,
        createdAt = json.time('createdAt');

  final String id;

  /// `LEAVE_REQUEST`, `OVERTIME_REQUEST`, `ATTENDANCE_CORRECTION`, `ATTENDANCE_LOCATION`, or `REIMBURSEMENT`.
  final String targetType;
  final String? reason;
  final List<RequestAttachment> attachments;
  final String status;
  final int currentStep;
  final List<ApprovalStepItem> steps;
  final String requesterName;
  final String? title;
  final String? subtitle;
  final String? comment;
  final DateTime createdAt;

  bool get isOvertime => targetType == 'OVERTIME_REQUEST';

  String get typeLabel => switch (targetType) {
        'LEAVE_REQUEST' => 'Leave',
        'OVERTIME_REQUEST' => 'Overtime',
        'ATTENDANCE_CORRECTION' => 'Correction',
        'ATTENDANCE_LOCATION' => 'Outside location attendance',
        _ => targetType,
      };
}

class ApprovalsRepository {
  ApprovalsRepository(this._api);

  final ApiClient _api;

  Future<Approval> get(String id) async =>
      Approval.fromJson(data(await _api.dio.get('/approvals/$id')));

  Future<List<Approval>> inbox({required bool pending}) async => dataList(
        await _api.dio.get('/approvals/me', queryParameters: {
          'view': pending ? 'pending' : 'decided',
          'limit': 50,
        }),
      ).map(Approval.fromJson).toList();

  Future<void> decide(
    String id, {
    required bool approve,
    String? comment,
    int? approvedMinutes,
  }) =>
      _api.dio.post(
        '/approvals/$id/${approve ? 'approve' : 'reject'}',
        data: {
          if (comment != null && comment.isNotEmpty) 'comment': comment,
          if (approvedMinutes != null) 'approvedMinutes': approvedMinutes,
        },
      );
}
