import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

class EmployeeDocumentSummary {
  EmployeeDocumentSummary.fromJson(Json json)
      : id = json.str('id'),
        attachmentId = json.str('attachmentId'),
        category = json.str('category'),
        title = json.str('title'),
        documentNumber = json.strOrNull('documentNumber'),
        version = json.numOrNull('version')?.toInt() ?? 1,
        expiresAt = json.strOrNull('expiresAt'),
        fileName = json.str('fileName'),
        contentType =
            json.strOrNull('contentType') ?? 'application/octet-stream',
        attachmentUrl = json.str('attachmentUrl'),
        createdAt = json.str('createdAt');

  final String id;
  final String attachmentId;
  final String category;
  final String title;
  final String? documentNumber;
  final int version;
  final String? expiresAt;
  final String fileName;
  final String contentType;
  final String attachmentUrl;
  final String createdAt;
}

class DocumentsRepository {
  DocumentsRepository(this._api);
  final ApiClient _api;

  Future<List<EmployeeDocumentSummary>> myDocuments() async =>
      dataList(await _api.dio.get('/documents/me'))
          .map(EmployeeDocumentSummary.fromJson)
          .toList();

  Future<List<int>> downloadDocument(String attachmentId) async {
    final response = await _api.dio.get<List<int>>(
      '/files/attachments/$attachmentId',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data ?? const <int>[];
  }
}
