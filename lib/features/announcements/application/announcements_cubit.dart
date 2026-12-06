import 'dart:async';

import '../../../core/async/async_value.dart';
import '../data/announcements_repository.dart';

class _AnnouncementsParams {
  _AnnouncementsParams({required this.pageSize})
      : assert(pageSize > 0 && pageSize <= 100);
  final int pageSize;
  String search = '';
  String? category;
  int page = 1;
  bool hasMore = false;
  bool loadingMore = false;
}

/// Published announcements; load/refresh with [LoadCubit] and optional
/// debounced search + category filter.
class AnnouncementsCubit extends LoadCubit<List<Announcement>> {
  AnnouncementsCubit(AnnouncementsRepository repository,
      {bool autoload = true, int pageSize = 25})
      : this._(repository, _AnnouncementsParams(pageSize: pageSize),
            autoload: autoload);

  AnnouncementsCubit._(
    this._repository,
    this._params, {
    super.autoload = true,
  }) : super(
          () async {
            _params.page = 1;
            final result = await _repository.listPage(
              search: _params.search,
              category: _params.category,
              page: 1,
              limit: _params.pageSize,
            );
            _params.hasMore = result.hasMore;
            return result.items;
          },
        );

  final AnnouncementsRepository _repository;
  final _AnnouncementsParams _params;
  Timer? _searchDebounce;

  String get search => _params.search;
  String? get category => _params.category;
  bool get hasMore => _params.hasMore;
  bool get loadingMore => _params.loadingMore;
  bool get hasActiveFilters =>
      _params.search.trim().isNotEmpty ||
      (_params.category != null && _params.category!.isNotEmpty);

  void setSearch(String value) {
    if (_params.search == value) return;
    _params.search = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!isClosed) unawaited(load());
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    if (_params.search.isEmpty) return;
    _params.search = '';
    unawaited(load());
  }

  void setCategory(String? category) {
    final normalized = (category == null || category.isEmpty) ? null : category;
    if (_params.category == normalized) return;
    _params.category = normalized;
    unawaited(load());
  }

  void clearFilters() {
    _searchDebounce?.cancel();
    if (!hasActiveFilters) return;
    _params.search = '';
    _params.category = null;
    unawaited(load());
  }

  Future<bool> loadMore() async {
    if (!_params.hasMore || _params.loadingMore) return true;
    final current = state.valueOrPrevious;
    if (current == null) return true;
    final querySearch = _params.search;
    final queryCategory = _params.category;
    _params.loadingMore = true;
    try {
      final res = await _repository.listPage(
        search: querySearch,
        category: queryCategory,
        page: _params.page + 1,
        limit: _params.pageSize,
      );
      if (isClosed ||
          _params.search != querySearch ||
          _params.category != queryCategory) {
        return true;
      }
      _params.page += 1;
      _params.hasMore = res.hasMore;
      final existingIds = current.map((e) => e.id).toSet();
      final merged = [
        ...current,
        ...res.items.where((item) => !existingIds.contains(item.id)),
      ];
      emit(AsyncData(merged));
      return true;
    } catch (_) {
      return false;
    } finally {
      _params.loadingMore = false;
    }
  }

  @override
  Future<void> close() {
    _searchDebounce?.cancel();
    return super.close();
  }
}
