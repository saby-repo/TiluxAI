import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../projects/domain/project_model.dart';

class CombinationsRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<CombinationModel>> listCombinations(
    String projectId, {
    String? mood,
    bool favoritesOnly = false,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.projectCombinations(projectId),
      queryParameters: {
        if (mood != null) 'mood': mood,
        if (favoritesOnly) 'favorites_only': true,
      },
    );
    final items = response.data['data'] as List<dynamic>;
    return items.map((j) => CombinationModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<CombinationModel> getCombination(String combinationId) async {
    final response = await _dio.get(ApiEndpoints.combination(combinationId));
    return CombinationModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<bool> toggleFavorite(String combinationId) async {
    final response = await _dio.patch(ApiEndpoints.toggleFavorite(combinationId));
    final data = response.data['data'] as Map<String, dynamic>;
    return data['is_favorite'] as bool;
  }
}
