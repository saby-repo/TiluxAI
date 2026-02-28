import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../projects/domain/project_model.dart';

class UploadRepository {
  final Dio _dio = ApiClient().dio;

  Future<String> uploadRoomPhoto({
    required String projectId,
    required String filename,
    required Uint8List bytes,
    void Function(double)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename, contentType: DioMediaType('image', 'jpeg')),
    });

    final response = await _dio.post(
      ApiEndpoints.roomPhoto(projectId),
      data: formData,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call(sent / total);
      },
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return data['room_photo_url'] as String;
  }

  Future<List<TileModel>> uploadTiles({
    required String projectId,
    required List<({String name, Uint8List bytes})> files,
    void Function(double)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'files': files
          .map((f) => MultipartFile.fromBytes(f.bytes, filename: f.name, contentType: DioMediaType('image', 'jpeg')))
          .toList(),
    });

    final response = await _dio.post(
      ApiEndpoints.tiles(projectId),
      data: formData,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call(sent / total);
      },
    );
    final items = response.data['data'] as List<dynamic>;
    return items.map((j) => TileModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> deleteTile({required String projectId, required String tileId}) async {
    await _dio.delete(ApiEndpoints.tile(projectId, tileId));
  }
}
