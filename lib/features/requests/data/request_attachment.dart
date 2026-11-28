import '../../../core/network/json.dart';

class RequestAttachment {
  RequestAttachment.fromJson(Json json)
      : id = json.str('id'),
        name = json.str('name'),
        contentType = json.str('contentType'),
        size = json.integer('size');
  final String id;
  final String name;
  final String contentType;
  final int size;

  String get sizeLabel => size < 1024 * 1024
      ? '${(size / 1024).ceil()} KB'
      : '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
}
