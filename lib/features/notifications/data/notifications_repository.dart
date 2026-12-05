import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

class AppNotification {
  AppNotification.fromJson(Json json)
      : id = json.str('id'),
        type = json.str('type'),
        title = json.str('title'),
        message = json.strOrNull('message') ?? '',
        target = NotificationTarget.fromJson(json.objOrNull('data')),
        announcementId =
            _nonEmptyStr(json.objOrNull('data')?.strOrNull('announcementId')),
        readAt = json.timeOrNull('readAt'),
        createdAt = json.time('createdAt');

  static String? _nonEmptyStr(String? value) =>
      (value == null || value.trim().isEmpty) ? null : value;

  final String id;
  final String type;
  final String title;
  final String message;
  final NotificationTarget? target;
  final String? announcementId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get unread => readAt == null;
}

/// The API attaches this to approval notifications so the app can open the
/// relevant employee request or manager approval inbox.
class NotificationTarget {
  const NotificationTarget({
    required this.approvalId,
    required this.type,
    required this.id,
  });

  static NotificationTarget? fromJson(Json? json) {
    if (json == null) return null;
    final approvalId = json.strOrNull('approvalId');
    final type = json.strOrNull('targetType');
    final id = json.strOrNull('targetId');
    if (approvalId == null || type == null || id == null) {
      return null;
    }
    return NotificationTarget(approvalId: approvalId, type: type, id: id);
  }

  final String approvalId;
  final String type;
  final String id;
}

class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;
  final StreamController<void> _foregroundUpdates =
      StreamController<void>.broadcast();

  Stream<void> get foregroundUpdates => _foregroundUpdates.stream;

  void notifyForegroundReceived() {
    if (!_foregroundUpdates.isClosed) {
      _foregroundUpdates.add(null);
    }
  }

  Future<void> dispose() => _foregroundUpdates.close();

  Future<List<AppNotification>> list() async => dataList(
        await _api.dio.get('/notifications/me', queryParameters: {'limit': 50}),
      ).map(AppNotification.fromJson).toList();

  Future<({List<AppNotification> items, bool hasMore})> listPage({
    int page = 1,
    int limit = 25,
  }) async {
    final response = await _api.dio.get(
      '/notifications/me',
      queryParameters: {'page': page, 'limit': limit},
    );
    final items = dataList(response).map(AppNotification.fromJson).toList();
    final raw = response.data;
    var hasMore = false;
    if (raw is Map<String, dynamic>) {
      final meta = raw['meta'];
      if (meta is Map<String, dynamic>) {
        final currentPage = (meta['page'] as num?)?.toInt() ?? page;
        final totalPages = (meta['totalPages'] as num?)?.toInt() ?? 1;
        hasMore = currentPage < totalPages;
      }
    }
    return (items: items, hasMore: hasMore);
  }

  Future<int> unreadCount() async =>
      data(await _api.dio.get('/notifications/me/unread-count'))
          .integer('unread');

  Future<void> markRead(String id) => _api.dio.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.dio.post('/notifications/read-all');

  Future<void> dismiss(String id) => _api.dio.delete('/notifications/$id');

  Future<void> restore(String id) => _api.dio.post('/notifications/$id/restore');

  Future<void> dismissRead() => _api.dio.post('/notifications/dismiss-read');
}

/// Unread badge count shared by the app bar bell; failures keep the last value.
class UnreadCountCubit extends Cubit<int> {
  UnreadCountCubit(this._repository) : super(0) {
    _foregroundSub = _repository.foregroundUpdates.listen((_) => refresh());
  }

  final NotificationsRepository _repository;
  StreamSubscription<void>? _foregroundSub;

  Future<void> refresh() async {
    try {
      final count = await _repository.unreadCount();
      if (!isClosed) emit(count);
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    await _foregroundSub?.cancel();
    return super.close();
  }
}
