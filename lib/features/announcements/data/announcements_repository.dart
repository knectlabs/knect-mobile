import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

const announcementCategories = <String>[
  'GENERAL',
  'HR',
  'EVENT',
  'POLICY',
  'HOLIDAY',
];

String announcementCategoryLabel(String category) => switch (category) {
      'GENERAL' => 'General',
      'HR' => 'HR',
      'EVENT' => 'Event',
      'POLICY' => 'Policy',
      'HOLIDAY' => 'Holiday',
      _ => category,
    };

String stripHtmlTags(String html) {
  if (html.isEmpty) return '';
  var text = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</(p|div|h[1-6]|li|blockquote|tr)>', caseSensitive: false),
        '\n',
      )
      .replaceAll(RegExp(r'<[^>]*>'), '');
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
        final code = int.tryParse(m.group(1)!);
        return code != null && code > 0 ? String.fromCharCode(code) : m.group(0)!;
      })
      .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
        final code = int.tryParse(m.group(1)!, radix: 16);
        return code != null && code > 0 ? String.fromCharCode(code) : m.group(0)!;
      });
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _resolveBodyText(String? bodyText, String body) {
  if (bodyText != null && bodyText.trim().isNotEmpty) {
    return bodyText;
  }
  return stripHtmlTags(body);
}

class AnnouncementAttachment {
  const AnnouncementAttachment({
    required this.id,
    required this.name,
    required this.contentType,
    required this.size,
    required this.url,
  });

  AnnouncementAttachment.fromJson(Json json)
      : id = json.str('id'),
        name = json.str('name'),
        contentType =
            json.strOrNull('contentType') ?? 'application/octet-stream',
        size = json.intOrNull('size') ?? 0,
        url = json.str('url');

  final String id;
  final String name;
  final String contentType;
  final int size;
  final String url;
}

class AnnouncementAudience {
  const AnnouncementAudience({required this.type, required this.ids});

  AnnouncementAudience.fromJson(Json json)
      : type = json.strOrNull('type') ?? 'ALL',
        ids = json['ids'] is List
            ? (json['ids'] as List).whereType<String>().toList()
            : const <String>[];

  final String type;
  final List<String> ids;
}

/// A company announcement published to employees. The API only returns
/// PUBLISHED announcements to employees, organization-scoped. `authorUserId`
/// is never exposed.
class Announcement {
  Announcement.fromJson(Json json)
      : id = json.str('id'),
        title = json.str('title'),
        body = json.str('body'),
        bodyText = _resolveBodyText(
          json.strOrNull('bodyText'),
          json.str('body'),
        ),
        category = json.strOrNull('category') ?? 'GENERAL',
        status = json.str('status'),
        publishedAt = json.timeOrNull('publishedAt'),
        editedAt = json.timeOrNull('editedAt'),
        authorName = json.strOrNull('authorName'),
        attachments = json['attachments'] is List
            ? json
                .list('attachments')
                .map(AnnouncementAttachment.fromJson)
                .toList()
            : const <AnnouncementAttachment>[],
        audience = json.objOrNull('audience') == null
            ? null
            : AnnouncementAudience.fromJson(json.obj('audience')),
        createdAt = json.time('createdAt');

  final String id;
  final String title;
  final String body;
  final String bodyText;

  /// `GENERAL` | `HR` | `EVENT` | `POLICY` | `HOLIDAY`.
  final String category;

  /// `DRAFT` | `PUBLISHED`. Employee reads only ever see `PUBLISHED`.
  final String status;
  final DateTime? publishedAt;
  final DateTime? editedAt;
  final String? authorName;
  final List<AnnouncementAttachment> attachments;
  final AnnouncementAudience? audience;
  final DateTime createdAt;

  /// Prefer the publish time; fall back to creation for ordering/display.
  DateTime get displayDate => publishedAt ?? createdAt;
}

/// Resolves relative `/api/v1/files/...` or `/api/files/...` paths (and full
/// file URLs on any API host) against [api]'s configured base origin.
Uri? resolveApiFileUri(ApiClient api, String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  final base = Uri.parse(api.dio.options.baseUrl);
  var path = uri.path;
  if (path.startsWith('/api/files/')) {
    path = '/api/v1/files/${path.substring('/api/files/'.length)}';
  }
  if (path.startsWith('/api/v1/files/')) {
    return base.replace(path: path, query: null, fragment: null);
  }
  if (path.startsWith('/files/')) {
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(path: '$basePath$path', query: null, fragment: null);
  }
  return null;
}

/// Reads for published announcements (Home preview + full list + detail).
/// Business rules and PUBLISHED filtering live in the API.
class AnnouncementsRepository {
  AnnouncementsRepository(this._api);

  final ApiClient _api;

  ApiClient get api => _api;

  Future<({List<Announcement> items, bool hasMore})> listPage({
    String? search,
    String? category,
    int page = 1,
    int limit = 25,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _api.dio.get(
      '/announcements',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    final items = dataList(response).map(Announcement.fromJson).toList();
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

  Future<List<Announcement>> list({
    String? search,
    String? category,
    int page = 1,
    int limit = 25,
  }) async =>
      (await listPage(
        search: search,
        category: category,
        page: page,
        limit: limit,
      ))
          .items;

  Future<Announcement> getOne(String id) async =>
      Announcement.fromJson(data(await _api.dio.get('/announcements/$id')));
}
